-- Places every ship and guided weapon from server snapshots, and predicts the player's own ship.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local ShipMotion = require(shared:WaitForChild("ShipMotion"))
local MapData = require(shared:WaitForChild("MapData"))
local RigPose = require(script.Parent:WaitForChild("RigPose"))

local ShipView = {
	Ships = {}, -- id -> entry
	Projectiles = {}, -- id -> entry
	Own = nil, -- entry the player steers
	LockId = 0, LockProgress = 0, Threat = 0,
	Team = 1, -- the side whose view the server sends
	Delay = 0.12, -- how far in the past other ships are drawn
	Error = 0, -- last prediction error in studs
	ProjectileAdded = nil, ProjectileRemoved = nil,
	Spotted = nil, -- function(entry) when an enemy comes into view
	OwnAim = nil, -- where the player's guns point
	OwnFade = 0, -- 1 while looking through the gun sight
}
local localPlayer = Players.LocalPlayer
local INTERPOLATION = 0.06
local HIDDEN_Y = -300 -- ships out of sight wait far below the sea
local sequence, sendTimes = 0, {}
local history = {}
local ended = {}
local shift, pending = Vector3.zero, Vector3.zero

function ShipView.Islands()
	local map = MapData.Maps[shared:GetAttribute("MapIndex") or 1]
	return map.Islands
end

-- On a slow connection a model arrives in pieces. Anything built from half of one is broken for good.
local arrived = {}
function ShipView.Complete(model)
	arrived[model] = arrived[model] or os.clock()
	local complete = #model:GetDescendants() >= (model:GetAttribute("NavalParts") or 0) or os.clock() - arrived[model] > 8
	if complete then arrived[model] = nil end
	return complete
end

local function addShip(model)
	while not ShipView.Complete(model) do
		task.wait(0.05)
		if not model.Parent then
			arrived[model] = nil
			return
		end
	end
	local id = model:GetAttribute("NavalId")
	local root = model:WaitForChild("HumanoidRootPart", 10)
	local torso = model:WaitForChild("UpperTorso", 10)
	if not id or not root or not torso or not model.Parent then return end
	local class = model:GetAttribute("NavalClass")
	local start = model:GetAttribute("NavalStart")
	local entry = {
		Id = id, Model = model, Root = root, Class = class, Config = ShipConfig.Classes[class],
		Team = model:GetAttribute("NavalTeam"), Name = model:GetAttribute("NavalDisplayName"),
		Position = start, Yaw = model:GetAttribute("NavalYaw") or 0, Velocity = Vector3.zero,
		SurfaceY = model:GetAttribute("NavalSurfaceY") or 3, Health = model:GetAttribute("NavalHealth"),
		MaxHealth = model:GetAttribute("NavalMaxHealth"), Snaps = {}, Rig = RigPose.Add(model),
		Wake = root:FindFirstChild("Wake", true), Spray = root:FindFirstChild("Spray", true),
		Smoke = model:FindFirstChild("StackSmoke", true), Foam = {}, Skin = {},
		SeenAt = -10, Visible = false, Fade = 1, Drawn = 0,
	}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then table.insert(entry.Skin, item)
		elseif item:IsA("Trail") then table.insert(entry.Foam, item) end
	end
	for _, animator in model:GetDescendants() do
		if animator:IsA("Animator") then
			for _, track in animator:GetPlayingAnimationTracks() do track:Stop(0) end
		end
	end
	model:GetAttributeChangedSignal("NavalHealth"):Connect(function()
		local health = model:GetAttribute("NavalHealth")
		RigPose.Flinch(entry.Rig, math.clamp((entry.Health - health) / 40000, 0.1, 1))
		entry.Health = health
		if entry.Health <= 0 and not entry.SunkAt then entry.SunkAt = os.clock() end
	end)
	if entry.Health <= 0 then entry.SunkAt = os.clock() - 10 end
	local function claim()
		local mine = model:GetAttribute("NavalUserId") == localPlayer.UserId
		if mine then
			ShipView.Own = entry
			history, sendTimes, shift, pending = {}, {}, Vector3.zero, Vector3.zero
		elseif ShipView.Own == entry then
			ShipView.Own = nil
		end
	end
	model:GetAttributeChangedSignal("NavalUserId"):Connect(claim)
	ShipView.Ships[id] = entry
	claim()
end

local function removeShip(model)
	RigPose.Remove(model)
	local id = model:GetAttribute("NavalId")
	if ShipView.Ships[id] and ShipView.Ships[id].Model == model then
		if ShipView.Own == ShipView.Ships[id] then ShipView.Own = nil end
		ShipView.Ships[id] = nil
	end
end

function ShipView.NextInput()
	sequence = (sequence + 1) % 65536
	sendTimes[sequence] = os.clock()
	sendTimes[(sequence - 200) % 65536] = nil
	return sequence
end

-- Compare where the server says the ship was with where it was drawn at that same moment.
local function reconcile(entry, position, seq, age)
	local sent = sendTimes[seq]
	if not sent or #history == 0 then return end
	local moment = sent + age
	local past
	for index = #history, 1, -1 do
		past = history[index]
		if past.Time <= moment then
			local newer = history[index + 1]
			if newer then
				local t = (moment - past.Time) / math.max(newer.Time - past.Time, 1e-4)
				past = { Position = past.Position:Lerp(newer.Position, math.clamp(t, 0, 1)) }
			end
			break
		end
	end
	local off = position - (past.Position + shift)
	ShipView.Error = off.Magnitude
	if off.Magnitude > 25 then
		entry.Position += off
		history, pending = {}, Vector3.zero
	else
		pending = off
	end
end

local function onSnapshot(data)
	local stamp = buffer.readf64(data, 0)
	local seq, age = buffer.readu16(data, 8), buffer.readu16(data, 10) / 1000
	if stamp <= (ShipView.Stamp or 0) then return end
	ShipView.Stamp = stamp
	ShipView.LockId = buffer.readu8(data, 12)
	ShipView.LockProgress = buffer.readu8(data, 13) / 255
	local flags = buffer.readu8(data, 14)
	ShipView.Threat, ShipView.Team = flags % 4, flags // 4
	-- Stay just behind the newest data; back off when the connection jitters.
	local late = workspace:GetServerTimeNow() - stamp + INTERPOLATION
	ShipView.Delay += (math.clamp(late, 0.08, 0.6) - ShipView.Delay) * (if late > ShipView.Delay then 0.25 else 0.04)
	local at = 17
	for _ = 1, buffer.readu8(data, 15) do
		local entry = ShipView.Ships[buffer.readu8(data, at)]
		if entry then
			local position = Vector3.new(buffer.readf32(data, at + 1), 0, buffer.readf32(data, at + 5))
			local velocity = Vector3.new(buffer.readi16(data, at + 11) / 100, 0, buffer.readi16(data, at + 13) / 100)
			-- Back in view after a while: start fresh instead of sliding in from the old place.
			if stamp - entry.SeenAt > 0.6 then table.clear(entry.Snaps) end
			entry.SeenAt = stamp
			table.insert(entry.Snaps, { Time = stamp, Position = position, Yaw = buffer.readi16(data, at + 9) / 10000, Velocity = velocity })
			if #entry.Snaps > 16 then table.remove(entry.Snaps, 1) end
			if entry == ShipView.Own then reconcile(entry, position, seq, age) end
		end
		at += 15
	end
	for _ = 1, buffer.readu8(data, 16) do
		local id, packed = buffer.readu16(data, at), buffer.readu8(data, at + 2)
		local code = packed % 8
		local position = Vector3.new(buffer.readf32(data, at + 3), buffer.readf32(data, at + 7), buffer.readf32(data, at + 11))
		local shot = ShipView.Projectiles[id]
		at += 15
		-- A late snapshot must not bring back something that already ended.
		if not shot and os.clock() - (ended[id] or -10) < 1.5 then continue end
		if not shot then
			shot = { Id = id, Code = code, Team = packed // 8 % 2 + 1, Snaps = {}, Position = position, Direction = Vector3.zAxis }
			ShipView.Projectiles[id] = shot
			if ShipView.ProjectileAdded then ShipView.ProjectileAdded(shot) end
		end
		shot.Seen = os.clock()
		shot.TargetId = packed // 16
		table.insert(shot.Snaps, { Time = stamp, Position = position })
		if #shot.Snaps > 16 then table.remove(shot.Snaps, 1) end
	end
end

local function sample(snaps, moment)
	local count = #snaps
	if count == 0 then return nil end
	local last = snaps[count]
	if moment >= last.Time then return last, nil, math.min(moment - last.Time, 0.25) end
	for index = count - 1, 1, -1 do
		local from = snaps[index]
		if from.Time <= moment then
			local to = snaps[index + 1]
			return from, to, (moment - from.Time) / (to.Time - from.Time)
		end
	end
	return snaps[1], nil, 0
end

local function lerpAngle(a, b, t)
	local d = b - a
	return a + math.atan2(math.sin(d), math.cos(d)) * t
end

local function setEffects(entry, afloat, speed)
	if entry.Wake then entry.Wake.Enabled = afloat and speed > 4 end
	if entry.Spray then entry.Spray.Enabled = afloat and speed > 22 end
	if entry.Smoke then entry.Smoke.Enabled = afloat and speed > 8 and entry.Fade < 0.5 end
	for _, foam in entry.Foam do foam.Enabled = afloat and speed > 6 end
end

-- Enemies only exist on screen while the server keeps reporting them. Compared with the newest
-- snapshot, not the clock, so a connection hiccup does not blink every ship out.
local function updateSight(entry, dt)
	local visible = entry == ShipView.Own or (ShipView.Stamp or 0) - entry.SeenAt < 0.35
	if visible and not entry.Visible and entry.Health > 0 and ShipView.Spotted then ShipView.Spotted(entry) end
	entry.Visible = visible
	local goal = if entry == ShipView.Own then ShipView.OwnFade elseif visible then 0 else 1
	entry.Fade += math.clamp(goal - entry.Fade, -dt * 4, dt * 4)
	if math.abs(entry.Fade - entry.Drawn) > 0.01 or (entry.Fade == goal and entry.Drawn ~= goal) then
		entry.Drawn = entry.Fade
		for _, item in entry.Skin do item.LocalTransparencyModifier = entry.Fade end
	end
	return visible or entry.Fade < 1
end

-- Turrets of other ships follow whoever is closest on the opposing side.
local function guessAim(entry)
	local best, bestDistance = nil, 900
	for _, other in ShipView.Ships do
		if other.Team ~= entry.Team and other.Health > 0 and other.Visible then
			local distance = (other.Position - entry.Position).Magnitude
			if distance < bestDistance then best, bestDistance = other, distance end
		end
	end
	return best and best.Position + Vector3.yAxis * 3
end

-- Runs before the camera each frame. `move` and `yaw` are this frame's input.
function ShipView.Update(dt, move, yaw)
	local islands = ShipView.Islands()
	local moment = workspace:GetServerTimeNow() - ShipView.Delay
	for _, entry in ShipView.Ships do
		local rig, model = entry.Rig, entry.Model
		if not updateSight(entry, dt) then
			if not rig.Hidden then
				rig.Hidden = true
				setEffects(entry, false, 0)
				entry.Root.CFrame = CFrame.new(entry.Position.X, HIDDEN_Y, entry.Position.Z)
			end
			continue
		end
		if rig.Hidden then
			rig.Hidden = false
			for _, foam in entry.Foam do foam:Clear() end
		end
		local yawBefore = entry.Yaw
		-- On autopilot the server steers, so the own ship is drawn like any other.
		if entry == ShipView.Own and entry.Health > 0 and not model:GetAttribute("NavalAuto") then
			local engine = entry.Model:GetAttribute("NavalEngine") or 1
			ShipMotion.Step(entry, entry.Config, engine, move, yaw, dt, islands, ShipConfig.Bounds)
			for _, other in ShipView.Ships do
				if other ~= entry and other.Health > 0 and other.Visible then
					ShipMotion.Separate(entry, entry.Config.CollisionRadius, other.Position, other.Yaw, other.Config.HitSize, 1)
				end
			end
			local fix = pending * (1 - math.exp(-8 * dt))
			entry.Position += fix
			shift += fix
			pending -= fix
			table.insert(history, { Time = os.clock(), Position = entry.Position - shift })
			while #history > 240 do table.remove(history, 1) end
		else
			if entry == ShipView.Own and #history > 0 then history, shift, pending = {}, Vector3.zero, Vector3.zero end
			local from, to, t = sample(entry.Snaps, moment)
			if from and to then
				entry.Position = from.Position:Lerp(to.Position, t)
				entry.Yaw = lerpAngle(from.Yaw, to.Yaw, t)
				entry.Velocity = from.Velocity:Lerp(to.Velocity, t)
			elseif from then
				entry.Position = from.Position + from.Velocity * t
				entry.Yaw, entry.Velocity = from.Yaw, from.Velocity
			end
		end
		local facing = CFrame.Angles(0, entry.Yaw, 0)
		local speed = entry.Velocity.Magnitude
		local turn = math.atan2(math.sin(entry.Yaw - yawBefore), math.cos(entry.Yaw - yawBefore)) / math.max(dt, 1e-3)
		rig.Turn += (math.clamp(turn, -3, 3) - rig.Turn) * (1 - math.exp(-8 * dt))
		rig.Speed = math.min(speed / 60, 1)
		rig.Side = math.clamp(entry.Velocity:Dot(facing.RightVector) / 32, -1, 1)
		rig.Ahead = math.clamp(entry.Velocity:Dot(facing.LookVector) / 60, -1, 1)
		rig.Hurt = math.clamp((0.45 - entry.Health / entry.MaxHealth) / 0.35, 0, 1)
		rig.Down = entry.Health <= 0
		if entry == ShipView.Own then rig.Aim = ShipView.OwnAim elseif os.clock() > rig.fireUntil then rig.Aim = guessAim(entry) end
		setEffects(entry, entry.Health > 0, speed)
		local wave = time() * 1.35 + entry.Id * 1.7
		local height, pitch = math.sin(wave) * 0.22, math.cos(wave) * 0.02
		-- The whole body banks into a strafe or a turn, like a skater on an edge.
		local roll = math.sin(wave * 0.8) * 0.025 - rig.side * 0.11 + math.clamp(rig.Turn, -2, 2) * 0.05
		if entry.SunkAt then
			local progress = math.min((os.clock() - entry.SunkAt) / 5, 1)
			height -= 13 * progress * progress
			roll += math.rad(70) * progress
		end
		entry.Root.CFrame = CFrame.new(entry.Position.X, entry.SurfaceY + height, entry.Position.Z) * facing * CFrame.Angles(pitch, 0, roll)
	end
	local now = os.clock()
	for id, shot in ShipView.Projectiles do
		if now - shot.Seen > 0.7 then
			ShipView.RemoveProjectile(id)
			continue
		end
		local from, to, t = sample(shot.Snaps, moment)
		local position = if to then from.Position:Lerp(to.Position, t) else from.Position
		local step = position - shot.Position
		if step.Magnitude > 0.02 then
			shot.Direction = step.Unit
			shot.Speed = step.Magnitude / math.max(dt, 1e-3)
		end
		shot.Position = position
	end
end

function ShipView.RemoveProjectile(id)
	ended[id] = os.clock()
	local shot = ShipView.Projectiles[id]
	if not shot then return end
	ShipView.Projectiles[id] = nil
	if ShipView.ProjectileRemoved then ShipView.ProjectileRemoved(shot) end
end

function ShipView.Start(remote)
	CollectionService:GetInstanceAddedSignal("NavalShip"):Connect(function(model) task.spawn(addShip, model) end)
	CollectionService:GetInstanceRemovedSignal("NavalShip"):Connect(removeShip)
	for _, model in CollectionService:GetTagged("NavalShip") do task.spawn(addShip, model) end
	remote.OnClientEvent:Connect(onSnapshot)
end

return ShipView
