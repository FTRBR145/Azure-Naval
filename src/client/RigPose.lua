-- Brings every ship girl to life: skating, leaning, recoil, wounds, and turrets that track a target.
-- ShipView writes the wishes (Speed, Side, Ahead, Aim...) and this turns them into joint poses.
local RunService = game:GetService("RunService")

local RigPose = {}
local rigs = {}
local YAW_SPEED, PITCH_SPEED = math.rad(170), math.rad(80)
-- How far a mount may swing, measured outward from straight ahead.
local FRONT_ARC, AFT_ARC = { math.rad(-55), math.rad(150) }, { math.rad(25), math.rad(235) }

local function spring(stiffness, damping) return { p = 0, v = 0, k = stiffness, c = damping } end
local function settle(item, target, dt)
	item.v += ((target - item.p) * item.k - item.v * item.c) * dt
	item.p += item.v * dt
	return item.p
end

local function wrap(angle) return math.atan2(math.sin(angle), math.cos(angle)) end
local function approach(value, goal, step) return value + math.clamp(goal - value, -step, step) end

function RigPose.Add(model)
	local rig = {
		Model = model, Speed = 0, Side = 0, Ahead = 0, Turn = 0, Aim = nil, Hurt = 0, Down = false, Hidden = false,
		speed = 0, side = 0, ahead = 0, aim = 0, down = 0, point = 0, pointUntil = 0, fireUntil = 0,
		phase = math.random() * 6, stride = math.random() * 6,
		lean = spring(70, 9), bank = spring(60, 9), kick = spring(150, 13), flinch = spring(130, 11),
		joints = {}, hulls = {}, turrets = {}, radars = {}, rotors = {}, tails = {},
	}
	local mounts = {}
	for _, joint in model:GetDescendants() do
		if joint:IsA("AnimationConstraint") then rig.joints[joint.Name] = joint
		elseif joint:IsA("Motor6D") then
			if joint.Name == "Core" then rig.core = joint
			elseif joint.Name == "Radar" then table.insert(rig.radars, joint)
			elseif joint.Name == "Rotor" then table.insert(rig.rotors, joint)
			elseif joint.Name == "TailRotor" then table.insert(rig.tails, joint)
			elseif joint.Name == "Hull" then
				table.insert(rig.hulls, { Joint = joint, Side = joint:GetAttribute("Side") or 1, Heave = spring(55, 6), Tilt = spring(70, 7) })
			elseif joint.Name == "Yaw" then
				local aft = joint:GetAttribute("Aft") == true
				local turret = {
					Joint = joint, Side = joint:GetAttribute("Side") or 1, Kind = joint:GetAttribute("Kind") or "Guns", Aft = aft,
					Rest = if aft then math.pi else 0, Angle = if aft then math.pi else 0, Elevation = 0, Barrels = {},
					Reach = joint:GetAttribute("Reach") or 0, -- slides forward this far when swung inward
				}
				local low, high = joint:GetAttribute("Min"), joint:GetAttribute("Max")
				if low then turret.Arc = { math.rad(low), math.rad(high) } end
				mounts[joint.Part1] = turret
				table.insert(rig.turrets, turret)
			elseif joint.Name ~= "Pitch" and joint.Name ~= "Barrel" then rig.joints[joint.Name] = joint end
		end
	end
	local breeches = {}
	for _, joint in model:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Name == "Pitch" and mounts[joint.Part0] then
			mounts[joint.Part0].Pitch = joint
			breeches[joint.Part1] = mounts[joint.Part0]
		end
	end
	for _, joint in model:GetDescendants() do
		if joint:IsA("Motor6D") and joint.Name == "Barrel" and breeches[joint.Part0] then
			table.insert(breeches[joint.Part0].Barrels, {
				Joint = joint, Kick = 0, Muzzle = joint.Part1:FindFirstChild("Muzzle"),
				Travel = joint:GetAttribute("Travel") or joint.Part1.Size.X * 0.42,
			})
		end
	end
	rigs[model] = rig
	return rig
end

function RigPose.Remove(model) rigs[model] = nil end

-- Angle and elevation that would point a mount at a world position, and whether its arc allows it.
local function solve(turret, point)
	local base = turret.Joint.Part0.CFrame * turret.Joint.C0
	local offset = base:PointToObjectSpace(point)
	local flat = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)
	local outward = wrap(math.atan2(-offset.X, -offset.Z) * -turret.Side)
	local arc = turret.Arc or (if turret.Aft then AFT_ARC else FRONT_ARC)
	if turret.Aft and outward < math.rad(-90) then outward += 2 * math.pi end
	-- A wide arc is nearer from its far end for a target behind on the inner side.
	if turret.Arc and outward < (arc[1] + arc[2]) / 2 - math.pi then outward += 2 * math.pi end
	local clamped = math.clamp(outward, arc[1], arc[2])
	-- Shells arc, so the barrels sit a little above the straight line.
	local lift = math.atan2(offset.Y, math.max(flat, 1)) + math.min(flat * 0.00012, 0.16)
	return clamped, math.clamp(lift, math.rad(-7), math.rad(35)), math.abs(clamped - outward) < 0.1
end

-- Guns kick, the hulls rock and the captain leans back. Returns where the shells leave the barrels.
function RigPose.Fire(rig, point)
	rig.Aim = point
	rig.fireUntil = os.clock() + 1.6
	local tips, rows = {}, {}
	for _, turret in rig.turrets do
		if turret.Kind ~= "Guns" then continue end
		local _, _, bears = solve(turret, point)
		if turret.Aft and not bears then continue end
		for index, barrel in turret.Barrels do
			barrel.Kick = 1
			if barrel.Muzzle then
				rows[index] = rows[index] or {}
				table.insert(rows[index], barrel.Muzzle.WorldPosition)
			end
		end
	end
	-- Port and starboard take turns, so a two-shell salvo leaves from both sides.
	for _, row in rows do
		for _, tip in row do table.insert(tips, tip) end
	end
	local punch = math.min(0.5 + #tips * 0.12, 1.6)
	rig.kick.v += 1.5 * punch
	for _, hull in rig.hulls do
		hull.Heave.v += 0.9 * punch
		hull.Tilt.v += 0.5 * punch
	end
	return tips
end

-- Arm out toward the target: the order to launch missiles, torpedoes or aircraft.
function RigPose.Point(rig) rig.pointUntil = os.clock() + 0.9 end

function RigPose.Flinch(rig, strength)
	rig.flinch.v += 3.2 * strength
	for _, hull in rig.hulls do hull.Tilt.v += (math.random() - 0.3) * 2.4 * strength end
end

local function poseRig(rig, dt, now)
	local ease = 1 - math.exp(-7 * dt)
	local before = rig.ahead
	rig.speed += (rig.Speed - rig.speed) * ease
	rig.side += (rig.Side - rig.side) * ease
	rig.ahead += (rig.Ahead - rig.ahead) * ease
	rig.down = approach(rig.down, if rig.Down then 1 else 0, dt * 0.8)
	rig.point += ((if now < rig.pointUntil then 1 else 0) - rig.point) * (1 - math.exp(-12 * dt))
	local surge = math.clamp((rig.ahead - before) / math.max(dt, 1e-3), -2, 2)
	local glide = math.clamp(rig.speed * 1.3, 0, 1) * (1 - rig.down)
	rig.stride += dt * (2.2 + 4.2 * rig.speed)
	local t = now + rig.phase
	local breath = math.sin(t * 1.9) * (0.02 + 0.03 * rig.Hurt)
	local stroke = math.sin(rig.stride)
	local kick = settle(rig.kick, 0, dt)
	local flinch = settle(rig.flinch, 0, dt)
	local lean = settle(rig.lean, -0.04 - 0.3 * math.max(rig.ahead, 0) - 0.14 * math.min(rig.ahead, 0) - 0.09 * surge - 0.13 * rig.Hurt, dt)
	local bank = settle(rig.bank, -rig.side * 0.24 + math.clamp(rig.Turn, -3, 3) * 0.07, dt)

	-- Head and shoulders follow the target.
	local look = 0
	local root = rig.Model.PrimaryPart
	if rig.Aim and root and not rig.Down then
		local offset = root.CFrame:PointToObjectSpace(rig.Aim)
		look = math.clamp(math.atan2(-offset.X, -offset.Z), -1.1, 1.1)
	end
	rig.aim += (look - rig.aim) * (1 - math.exp(-6 * dt))

	local joints = rig.joints
	local limp = rig.down
	local function pose(name, x, y, z, lift)
		local joint = joints[name]
		if joint then joint.Transform = CFrame.new(0, lift or 0, 0) * CFrame.Angles(x, y, z) end
	end
	pose("Root", 0, 0, stroke * 0.05 * glide, -0.1 * glide + 0.05 * math.abs(stroke) * glide + breath * 0.6)
	pose("Waist", lean + breath + kick * 0.5 - flinch * 0.35 + limp * 0.6, rig.aim * 0.35 + 0.28 * rig.point + stroke * 0.07 * glide, bank + flinch * 0.25 - stroke * 0.05 * glide)
	pose("Neck", -lean * 0.75 - breath + flinch * 0.3 + limp * 0.5, rig.aim * 0.5 - 0.25 * rig.point, -bank * 0.55)
	for _, side in { -1, 1 } do
		local prefix = if side < 0 then "Left" else "Right"
		local swing = stroke * side
		local reach = if side > 0 then rig.point else 0
		-- Arms trail behind in a glide, swing with each stroke, and shield the body when badly hurt.
		local shoulder = -0.08 - 0.42 * glide * math.max(rig.ahead, 0) - swing * 0.2 * glide + kick * 0.5 + 0.5 * flinch + (if side < 0 then 0.55 * rig.Hurt else 0)
		local spread = 0.24 + 0.22 * glide + breath * 1.2 + math.abs(rig.side) * 0.12
		local elbow = 0.28 + 0.3 * glide + kick * 0.4 + (if side < 0 then 0.9 * rig.Hurt else 0)
		shoulder += (1.5 - rig.aim * 0.1 - shoulder) * reach
		spread += (0.05 - spread) * reach
		elbow += (0.06 - elbow) * reach
		shoulder += (2.3 + swing * 0.2 - shoulder) * limp
		pose(prefix .. "Shoulder", shoulder, 0, side * (spread + 0.35 * limp))
		pose(prefix .. "Elbow", elbow, 0, 0)
		pose(prefix .. "Wrist", -0.12 * glide + 0.25 * reach, 0, 0)
		-- Skating: one leg pushes out and back while the other glides with a bent knee.
		local push, carry = math.max(-swing, 0) * glide, math.max(swing, 0) * glide
		local hip = side * 0.07 * (1 - glide) + glide * 0.16 + 0.34 * carry - 0.42 * push
		local knee = -0.08 - 0.26 * glide - 0.38 * carry - 0.12 * push - 0.2 * rig.Hurt
		pose(prefix .. "Hip", hip - lean * 0.15 + 0.3 * limp, 0, side * (0.09 + 0.24 * push) - bank * 0.5)
		pose(prefix .. "Knee", knee - 0.4 * limp, 0, 0)
		pose(prefix .. "Ankle", math.clamp(-(hip + knee) * 0.85 - 0.25 * push, -0.6, 0.6), 0, 0)
	end

	-- The rig keeps itself level on its ball joints and lags behind the body.
	if rig.core then rig.core.Transform = CFrame.Angles(-lean * 0.35 + kick * 0.2, 0, -bank * 0.35) end
	for _, hull in rig.hulls do
		local side = hull.Side
		local heave = settle(hull.Heave, -lean * 0.4 + 0.05 * surge + math.sin(t * 1.5 + side) * 0.022, dt)
		local tilt = settle(hull.Tilt, 0.05 + 0.1 * glide + rig.side * side * 0.12 + math.sin(t * 1.1 + side * 2) * 0.02, dt)
		hull.Joint.Transform = CFrame.Angles(heave - limp * 0.5, -side * (0.07 + 0.05 * glide) - rig.Turn * 0.03, side * tilt)
	end
	for _, radar in rig.radars do radar.Transform = CFrame.Angles(0, now * 2.1 % (2 * math.pi), 0) end
	for _, rotor in rig.rotors do rotor.Transform = CFrame.Angles(0, now * 5 % (2 * math.pi), 0) end
	for _, rotor in rig.tails do rotor.Transform = CFrame.Angles(now * 9 % (2 * math.pi), 0, 0) end

	for index, turret in rig.turrets do
		local goal, elevation = turret.Rest, 0.05
		if rig.Aim and not rig.Down then
			goal, elevation = solve(turret, rig.Aim)
		else
			goal += math.sin(t * 0.5 + index * 1.3) * 0.22
			elevation += math.sin(t * 0.7 + index) * 0.05
			if turret.Arc then goal = math.clamp(goal, turret.Arc[1], turret.Arc[2]) end
		end
		-- Both ends ease, so a turret starts and stops with some weight.
		turret.Angle = approach(turret.Angle, turret.Angle + (goal - turret.Angle) * (1 - math.exp(-9 * dt)), YAW_SPEED * dt)
		turret.Elevation = approach(turret.Elevation, elevation, PITCH_SPEED * dt)
		turret.Off = math.abs(goal - turret.Angle)
		local reach = turret.Reach * math.clamp(-turret.Angle / (math.pi / 2), 0, 1)
		local yaw = CFrame.new(0, 0, -reach) * CFrame.Angles(0, turret.Angle * -turret.Side, 0)
		if turret.Pitch then
			turret.Joint.Transform = yaw
			turret.Pitch.Transform = CFrame.Angles(turret.Elevation, 0, 0)
			for _, barrel in turret.Barrels do
				barrel.Kick *= math.exp(-5.5 * dt)
				barrel.Joint.Transform = CFrame.new(0, 0, barrel.Kick * barrel.Travel)
			end
		else
			-- Launchers of a fitted rig are modelled at their angle already and only turn.
			turret.Joint.Transform = yaw * CFrame.Angles(if turret.Arc then 0 else math.clamp(turret.Elevation, 0, 0.12), 0, 0)
		end
	end
end

RunService.PreSimulation:Connect(function(dt)
	dt = math.min(dt, 0.05)
	local now = os.clock()
	for _, rig in rigs do
		if not rig.Hidden then poseRig(rig, dt, now) end
	end
end)

return RigPose
