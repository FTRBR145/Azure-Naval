-- Everything that flashes, splashes or smokes. The server decides every hit; this only shows it.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UI = require(script.Parent:WaitForChild("UI"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local ShipView = require(script.Parent:WaitForChild("ShipView"))
local Controls = require(script.Parent:WaitForChild("Controls"))
local RigPose = require(script.Parent:WaitForChild("RigPose"))
local Rigging = require(ReplicatedStorage:WaitForChild("AzureNaval"):WaitForChild("Rigging"))

local Effects = { OnHit = nil, OnSunk = nil, OnNote = nil }
local models = ReplicatedStorage:WaitForChild("AzureNavalModels")
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local shells = {}
local folder = Instance.new("Folder")
folder.Name = "AzureNavalEffects"
folder.Parent = workspace

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local function burst(position, texture, color, count, size, speed, spread, lifetime, acceleration, glow)
	local mount = Instance.new("Attachment")
	mount.Position = position
	mount.Parent = workspace.Terrain
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(size * 0.5, size)
	emitter.Transparency = NumberSequence.new(0.15, 1)
	emitter.Speed = NumberRange.new(speed * 0.4, speed)
	emitter.SpreadAngle = Vector2.new(spread, spread)
	emitter.Lifetime = NumberRange.new(lifetime * 0.6, lifetime)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Acceleration = acceleration or Vector3.zero
	emitter.LightEmission = glow or 0
	emitter.Parent = mount
	emitter:Emit(count)
	Debris:AddItem(mount, lifetime + 0.5)
end

local function neon(shape, size, cframe, color)
	local part = Instance.new("Part")
	part.Shape, part.Size, part.CFrame, part.Color = shape, size, cframe, color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Parent = folder
	return part
end

local function flash(position, size, color, duration)
	local ball = neon(Enum.PartType.Ball, Vector3.one * size * 0.3, CFrame.new(position), color)
	TweenService:Create(ball, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * size, Transparency = 1 }):Play()
	Debris:AddItem(ball, duration)
end

local numberRow = 0
local function damageNumber(position, damage, sunk)
	local mount = Instance.new("Attachment")
	mount.Position = position
	mount.Parent = workspace.Terrain
	local board = Instance.new("BillboardGui")
	local unit = UI.Unit()
	board.Size = UDim2.fromOffset(160 * unit, 40 * unit)
	board.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	-- Stagger rows so every shell of a salvo stays readable.
	numberRow = (numberRow + 1) % 4
	board.SizeOffset = Vector2.new(0, 0.6 * numberRow)
	board.AlwaysOnTop = true
	board.Adornee = mount
	board.Parent = mount
	local text = UI.Label(board, "Damage", if sunk then "SUNK" else string.format("-%d", damage), UDim2.fromScale(1, 1), UDim2.new(), (if sunk then 26 else 20) * unit, if sunk then UI.Red else UI.Amber)
	text.Font = UI.Bold
	text.TextStrokeTransparency = 0.4
	TweenService:Create(board, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 14, 0) }):Play()
	TweenService:Create(text, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(mount, 1.3)
end

-- Fires a ship's guns on screen: barrels kick back, and every muzzle flashes. Returns the muzzles.
local tips = {}
function Effects.Guns(ship, point)
	if not ship.Visible then return {} end
	local list = RigPose.Fire(ship.Rig, point)
	for index, origin in list do
		local direction = (point - origin).Unit
		-- Big turrets have many barrels; a few smoke puffs are plenty.
		local size = 1.6 + ship.Config.Cannon.Damage / 14000
		local cone = neon(Enum.PartType.Block, Vector3.new(0.35, 0.35, 0.6) * size, CFrame.lookAlong(origin + direction * size * 0.3, direction), rgb(255, 214, 130))
		Instance.new("SpecialMesh", cone).MeshType = Enum.MeshType.Sphere
		TweenService:Create(cone, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.5, 0.5, 2.6) * size, CFrame = CFrame.lookAlong(origin + direction * size * 1.2, direction), Transparency = 1,
		}):Play()
		Debris:AddItem(cone, 0.14)
		if index <= 4 then burst(origin + direction, SMOKE, rgb(196, 196, 196), 5, size, 8, 35, 0.8) end
	end
	tips[ship.Id] = list
	return list
end

-- Shown at once for the player's own guns, without waiting for the server.
function Effects.OwnCannon(ship, point)
	Effects.Guns(ship, point)
	Sounds.Play("Cannon", 0.5, 1.1 - ship.Config.Cannon.Damage / 100000)
	Controls.AddShake(0.25 + ship.Config.Cannon.Damage / 50000)
end

local handlers = {}

function handlers.Shot(shipId, ids, origins, velocities, gravity)
	local own = ShipView.Own and ShipView.Own.Id == shipId
	local ship = ShipView.Ships[shipId]
	if ship and not own then Effects.Guns(ship, origins[1] + velocities[1].Unit * 300) end
	local muzzles = ship and tips[shipId] or {}
	for index, id in ids do
		local origin, velocity = origins[index], velocities[index]
		local tracer = neon(Enum.PartType.Block, Vector3.new(0.6, 0.6, 6), CFrame.lookAlong(origin, velocity), UI.Amber)
		shells[id] = { Part = tracer, Position = origin, Velocity = velocity, Gravity = gravity, Age = 0 }
		-- The server fires from fixed points; the tracer starts at the barrel and joins that path.
		if #muzzles > 0 and ship.Visible then shells[id].Offset = muzzles[(index - 1) % #muzzles + 1] - origin end
	end
	if not own then Sounds.At("Cannon", origins[1], 0.75, 900, 4) end
end

local function splash(position, big)
	burst(position, SMOKE, UI.Pale, if big then 34 else 18, if big then 9 else 5, if big then 52 else 38, 9, 1.1, Vector3.yAxis * -45)
	burst(position, SMOKE, UI.Pale, 9, 6, 9, 80, 0.8)
end

local function shipHit(position, big, victimId)
	-- A full blast on the player's own hull would hide the fight; the red flash and shake tell enough.
	local own = ShipView.Own ~= nil and victimId == ShipView.Own.Id
	flash(position, if own then 4 elseif big then 18 else 9, rgb(255, 160, 70), 0.22)
	if own then return burst(position, FIRE, rgb(255, 170, 90), 5, 2.5, 14, 80, 0.35, nil, 0.8) end
	burst(position, FIRE, rgb(255, 170, 90), if big then 26 else 14, if big then 9 else 6, 15, 80, 0.6, nil, 0.8)
	burst(position, SMOKE, rgb(52, 52, 54), if big then 14 else 4, if big then 8 else 5, 12, 60, if big then 1.6 else 1.1, Vector3.yAxis * 6)
end

local function report(ownerId, victimId, position, damage, sunk, big)
	local own = ShipView.Own
	if damage <= 0 or not own then return end
	if ownerId == own.Id then
		damageNumber(position, damage, sunk)
		if Effects.OnHit then Effects.OnHit(sunk, damage) end
	end
	if victimId == own.Id then
		Controls.AddShake(if big then 0.9 else 0.45)
		if Effects.OnDamaged then Effects.OnDamaged(ownerId) end
	end
end

function handlers.Impact(id, kind, position, damage, sunk, ownerId, victimId)
	local shell = shells[id]
	if shell then
		shell.Part:Destroy()
		shells[id] = nil
	end
	if kind == "Water" then
		splash(position)
		Sounds.At("Splash", position, 0.35, 420)
	elseif kind == "Island" then
		burst(position, SMOKE, rgb(128, 118, 104), 18, 7, 16, 70, 1.3)
		Sounds.At("HitRock", position, 0.6, 500)
	elseif kind == "Ship" or kind == "Air" then
		shipHit(position, false, victimId)
		Sounds.At("HitShip", position, 0.8, 700)
	end
	report(ownerId, victimId, position, damage, sunk)
end

function handlers.Launch(id, code, shipId, targetId, position)
	local ship = ShipView.Ships[shipId]
	if ship and ship ~= ShipView.Own then RigPose.Point(ship.Rig) end
	if code == 1 then
		burst(position, SMOKE, rgb(220, 220, 220), 12, 4, 12, 50, 1)
		Sounds.At("MissileLaunch", position, 0.8, 800)
	elseif code == 2 then
		splash(position)
		Sounds.At("TorpedoLaunch", position, 0.7, 500)
	elseif code >= 4 then
		Sounds.At("MissileLaunch", position, 0.25, 500)
	end
end

-- "End" closes a missile, torpedo or helicopter.
function handlers.End(id, kind, position, damage, ownerId, sunk, victimId)
	ShipView.RemoveProjectile(id)
	if kind == "Ship" then
		shipHit(position, true, victimId)
		Sounds.At("HitShip", position, 1, 900)
	elseif kind == "Torpedo" then
		if not (ShipView.Own and victimId == ShipView.Own.Id) then splash(position, true) end
		shipHit(position + Vector3.yAxis * 2, true, victimId)
		Sounds.At("TorpedoHit", position, 1, 900, 5)
	elseif kind == "Air" then
		flash(position, 8, rgb(255, 200, 120), 0.2)
		burst(position, SMOKE, rgb(70, 70, 74), 14, 5, 12, 90, 1)
		Sounds.At("HitShip", position, 0.5, 600)
	elseif kind == "Island" then
		burst(position, SMOKE, rgb(128, 118, 104), 22, 8, 18, 70, 1.3)
		Sounds.At("HitRock", position, 0.8, 600)
	elseif kind == "Water" then
		splash(position, true)
		Sounds.At("Splash", position, 0.6, 500)
	end
	report(ownerId, victimId, position, damage or 0, sunk, true)
end

function handlers.Sunk(victimId, killerId, weapon, position)
	-- The camera is right behind the player's own ship, where a full-size blast hides everything.
	local own = ShipView.Own ~= nil and ShipView.Own.Id == victimId
	flash(position + Vector3.yAxis * 3, if own then 9 else 34, rgb(255, 130, 60), 0.45)
	burst(position, FIRE, rgb(255, 150, 70), if own then 14 else 40, if own then 5 else 14, 32, 90, 1, nil, 0.8)
	burst(position, SMOKE, rgb(40, 40, 42), if own then 8 else 30, if own then 7 else 20, 18, 70, 3, Vector3.yAxis * 8)
	Sounds.At("Sink", position, 1, 1400, 8)
	Sounds.At("Creak", position, 0.7, 600, 7)
	if Effects.OnSunk then Effects.OnSunk(ShipView.Ships[victimId], ShipView.Ships[killerId], weapon) end
end

local lastGun = {}
function handlers.Defense(shipId, shotId, hit)
	local ship, shot = ShipView.Ships[shipId], ShipView.Projectiles[shotId]
	if not ship or not shot then return end
	if hit and ship == ShipView.Own and shot.Code == 1 and Effects.OnNote then Effects.OnNote("MISSILE DESTROYED") end
	local origin = ship.Position + Vector3.yAxis * 5
	local target = shot.Position + (if hit then Vector3.zero else Vector3.new(math.random(-6, 6), math.random(-4, 6), math.random(-6, 6)))
	local path = target - origin
	local tracer = neon(Enum.PartType.Block, Vector3.new(0.18, 0.18, path.Magnitude), CFrame.lookAt(origin + path / 2, target), rgb(255, 236, 160))
	TweenService:Create(tracer, TweenInfo.new(0.16), { Transparency = 1 }):Play()
	Debris:AddItem(tracer, 0.17)
	if os.clock() - (lastGun[shipId] or 0) > 0.3 then
		lastGun[shipId] = os.clock()
		Sounds.At("Defense", origin, 0.5, 450, 1)
	end
end

-- A fighter's burst of cannon fire: a quick streak to the hit or just past it.
function handlers.Gun(from, to, hit)
	local path = to - from
	if path.Magnitude < 1 then return end
	local tracer = neon(Enum.PartType.Block, Vector3.new(0.3, 0.3, math.min(path.Magnitude, 90)), CFrame.lookAt(from + path.Unit * math.min(path.Magnitude, 90) / 2, to), rgb(255, 226, 140))
	TweenService:Create(tracer, TweenInfo.new(0.14), { Transparency = 1 }):Play()
	Debris:AddItem(tracer, 0.15)
	if hit then flash(to, 5, rgb(255, 200, 120), 0.12) end
end

function handlers.Boost(shipId, duration)
	local ship = ShipView.Ships[shipId]
	if not ship then return end
	local ring = neon(Enum.PartType.Cylinder, Vector3.new(0.2, 16, 16), CFrame.new(ship.Position + Vector3.yAxis * 0.6) * CFrame.Angles(0, 0, math.rad(90)), UI.Teal)
	ring.Transparency = 0.6
	TweenService:Create(ring, TweenInfo.new(duration), { Transparency = 1 }):Play()
	Debris:AddItem(ring, duration)
end

-- Bodies for guided weapons, drawn at the interpolated position.
local LENGTH = { 5.5, 5, 11, 9, 9 }
local TEMPLATE = { "Missile", "Torpedo", "HeliBody", "Attacker", "Fighter" }
-- The aircraft meshes are modelled nose towards +Z in Roblox; this turns them to point to the flight direction.
local AIR_TURN = CFrame.Angles(0, math.pi, 0)
local TAIL = 4.5 -- where the contrail starts, studs behind the middle
local function projectileAdded(shot)
	local template = models:FindFirstChild(TEMPLATE[shot.Code])
	if not template then return end
	local body = template:Clone()
	body.Size = template.Size * (LENGTH[shot.Code] / math.max(template.Size.X, template.Size.Y, template.Size.Z))
	if shot.Code == 2 then body.Size *= Vector3.new(0.55, 0.45, 1) end
	body.Anchored = true
	body.CFrame = CFrame.new(shot.Position)
	local mount = Instance.new("Attachment")
	mount.Position = if shot.Code == 1 then Vector3.new(0, -2.6, 0) elseif shot.Code >= 4 then (AIR_TURN:Inverse() * CFrame.new(0, 0, TAIL)).Position else Vector3.new(0, 0, 2.5)
	mount.Parent = body
	if shot.Code ~= 3 then
		local trail = Instance.new("ParticleEmitter")
		trail.Texture = SMOKE
		trail.Rate = if shot.Code == 1 then 95 elseif shot.Code >= 4 then 38 else 45
		trail.Lifetime = NumberRange.new(0.7, if shot.Code == 1 then 1.3 elseif shot.Code >= 4 then 1.6 else 2.2)
		trail.Speed = NumberRange.new(0, 1.5)
		trail.SpreadAngle = Vector2.new(180, 180)
		trail.Size = NumberSequence.new(if shot.Code >= 4 then 0.7 else 1.2, if shot.Code == 1 then 3.4 elseif shot.Code >= 4 then 2.2 else 4.5)
		trail.Transparency = NumberSequence.new(if shot.Code == 1 then 0.35 else 0.5, 1)
		-- Trails carry the side too: greenish for friends, reddish for enemies.
		local friend = ShipView.Own ~= nil and shot.Team == ShipView.Own.Team
		trail.Color = ColorSequence.new(if friend then rgb(150, 255, 220) else rgb(255, 150, 135), rgb(236, 242, 246))
		trail.Parent = mount
	end
	body.Parent = folder
	shot.Body = body
	if shot.Code == 3 then shot.Rotor = Rigging.Rotor(body, 11, body) end
	if shot.Code == 1 then Sounds.Loop("MissileFly", mount, 0.4, 260)
	elseif shot.Code == 3 then Sounds.Loop("Helicopter", mount, 0.55, 320) end
end

local function projectileRemoved(shot)
	if not shot.Body then return end
	local body = shot.Body
	-- Leave the last of the trail behind.
	local trail = body:FindFirstChildWhichIsA("ParticleEmitter", true)
	if trail then trail.Enabled = false end
	for _, item in body:GetDescendants() do if item:IsA("AudioPlayer") then item:Destroy() end end
	body.Transparency = 1
	for _, item in body:GetDescendants() do if item:IsA("BasePart") then item.Transparency = 1 end end
	Debris:AddItem(body, 1.5)
end

local function render(dt)
	-- Tracers stay thin streaks when the gun sight magnifies them.
	local width = math.max(0.6 / Controls.Zoom ^ 0.65, 0.12)
	for id, shell in shells do
		shell.Age += dt
		shell.Position += shell.Velocity * dt - Vector3.yAxis * (0.5 * shell.Gravity * dt * dt)
		shell.Velocity -= Vector3.yAxis * shell.Gravity * dt
		if shell.Age > 6.5 then
			shell.Part:Destroy()
			shells[id] = nil
		else
			-- Hide below the surface while the server's impact message is on its way.
			shell.Part.Transparency = if shell.Position.Y < 0 then 1 else 0
			if math.abs(shell.Part.Size.X - width) > 0.02 then shell.Part.Size = Vector3.new(width, width, 6) end
			local offset = if shell.Offset then shell.Offset * math.max(1 - shell.Age / 0.35, 0) else Vector3.zero
			shell.Part.CFrame = CFrame.lookAlong(shell.Position + offset, shell.Velocity)
		end
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	for _, shot in ShipView.Projectiles do
		local body = shot.Body
		if not body then continue end
		body.LocalTransparencyModifier = if (shot.Position - eye).Magnitude < 14 then 0.8 else 0
		if shot.Code == 1 then
			body.CFrame = CFrame.lookAlong(shot.Position, shot.Direction) * CFrame.Angles(-math.pi / 2, 0, 0)
		elseif shot.Code == 2 then
			body.CFrame = CFrame.lookAlong(shot.Position, shot.Direction)
		elseif shot.Code >= 4 then
			-- Banks into every turn: roll follows how fast the heading swings.
			local flat = shot.Direction * Vector3.new(1, 0, 1)
			local heading = if flat.Magnitude > 0.1 then math.atan2(-flat.X, -flat.Z) else (shot.Heading or 0)
			local swing = math.atan2(math.sin(heading - (shot.Heading or heading)), math.cos(heading - (shot.Heading or heading))) / math.max(dt, 1e-3)
			shot.Heading = heading
			shot.Bank = (shot.Bank or 0) + (math.clamp(swing * 0.55, -1.15, 1.15) - (shot.Bank or 0)) * (1 - math.exp(-5 * dt))
			body.CFrame = CFrame.lookAlong(shot.Position, shot.Direction) * CFrame.Angles(0, 0, shot.Bank) * AIR_TURN
		else
			local flat = shot.Direction * Vector3.new(1, 0, 1)
			if flat.Magnitude > 0.2 then
				local wanted = math.atan2(-flat.X, -flat.Z)
				local gap = wanted - (shot.Yaw or wanted)
				shot.Yaw = (shot.Yaw or wanted) + math.atan2(math.sin(gap), math.cos(gap)) * (1 - math.exp(-3 * dt))
			end
			body.CFrame = CFrame.new(shot.Position) * CFrame.Angles(0, shot.Yaw or 0, 0) * CFrame.Angles(math.rad(-9), 0, 0)
			-- Fast enough to read as spinning without strobing at 60 frames a second.
			if shot.Rotor then shot.Rotor.C0 *= CFrame.Angles(0, 19 * dt, 0) end
		end
	end
end

function Effects.Start(remote)
	ShipView.ProjectileAdded, ShipView.ProjectileRemoved = projectileAdded, projectileRemoved
	remote.OnClientEvent:Connect(function(event, ...)
		if handlers[event] then handlers[event](...) end
	end)
	RunService.PreRender:Connect(render)
end

return Effects
