-- Input, the chase camera and the aim point. Keyboard, gamepad and touch all end up in one place.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local ShipMotion = require(shared:WaitForChild("ShipMotion"))
local ShipView = require(script.Parent:WaitForChild("ShipView"))

local Controls = {
	Enabled = false, -- true while the player looks around in battle
	Yaw = 0, Pitch = math.rad(8), Aiming = false, Sensitivity = 1,
	AimPoint = nil, AimDistance = nil, FireHeld = false,
	AutoAim = true, Target = nil, -- enemy the guns follow by themselves
	Zoom = 1, -- magnification on screen right now
	OnWeapon = nil, OnHelp = nil, OnSpectate = nil,
	OnSignal = nil, -- function(kind): a fleet signal key
	OnBoard = nil, -- function(open): the fleet list is held open
	OnAnswer = nil, -- function(yes): reply to a squad invite
}
local focused = true
local lastCursor
local blend, drift, distance, zoom = 0, 0, 22, 22
local BASE_FOV = 70
local zoomLevel = 3
local lastLook = 0
local tracked, trackedYaw, trackedPitch
local context, moveAction, fireAction, aimAction, lookAction
local touchMove = Vector2.zero

local function binding(action, properties)
	local item = Instance.new("InputBinding")
	for key, value in properties do item[key] = value end
	item.Parent = action
	return item
end

local function action(name, kind, bindings)
	local item = Instance.new("InputAction")
	item.Name = name
	item.Type = kind
	for _, properties in bindings do binding(item, properties) end
	item.Parent = context
	return item
end

local K = Enum.KeyCode
local WEAPON_KEYS = {
	Missile = { K.Two, K.Q, K.ButtonL1 },
	Torpedo = { K.Three, K.E, K.ButtonR1 },
	Helicopter = { K.Four, K.R, K.ButtonY },
	Defense = { K.Five, K.F, K.ButtonX },
}
Controls.KeyLabels = { Cannon = "LMB", Missile = "2 / Q", Torpedo = "3 / E", Helicopter = "4 / R", Defense = "5 / F" }
local SIGNAL_KEYS = {
	Attack = { K.Z, K.DPadUp }, Help = { K.X, K.DPadRight }, Rally = { K.C, K.DPadLeft }, Nice = { K.V, K.DPadDown },
}
Controls.SignalLabels = { Attack = "Z", Help = "X", Rally = "C", Nice = "V" }

local function typing() return UserInputService:GetFocusedTextBox() ~= nil end

function Controls.Active()
	return Controls.Enabled and focused and not GuiService.MenuIsOpen and not typing()
end

function Controls.IsTouch()
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function Controls.Look(delta, sensitivity)
	if not Controls.Active() then return end
	if delta.Magnitude > 0.5 then lastLook = os.clock() end
	-- The same hand movement covers the same part of the picture at any magnification.
	sensitivity *= Controls.Sensitivity * math.min(1.25 / Controls.Zoom, 1)
	Controls.Yaw = (Controls.Yaw - delta.X * sensitivity + math.pi) % (2 * math.pi) - math.pi
	Controls.Pitch = math.clamp(Controls.Pitch + delta.Y * sensitivity, math.rad(-6), math.rad(65))
end

-- True while the player's own hand turns the view; aim assist turns it as well, but is no sign of life.
function Controls.Looking() return os.clock() - lastLook < 1 end

-- The gun sight opens at a magnification that suits the distance, and again for each new target,
-- until the player turns the wheel.
local suitedTo, wheelUsed
local function suit(range)
	zoomLevel = #ShipConfig.Zoom
	for index, power in ShipConfig.Zoom do
		if power * 50 >= range then
			zoomLevel = index
			break
		end
	end
end

function Controls.SetAiming(on)
	Controls.Aiming = on
	suitedTo, wheelUsed = nil, false
	if not on then return end
	suit(math.max(Controls.AimDistance or 0, 250))
	-- With nothing to follow, look out to the horizon rather than at the water ahead.
	if not Controls.Target then Controls.Pitch = math.min(Controls.Pitch, math.rad(0.5)) end
end

function Controls.SetTouchMove(vector) touchMove = vector end

function Controls.Move()
	if not Controls.Active() then return Vector2.zero end
	local move = moveAction:GetState()
	if touchMove.Magnitude > 0 then move = touchMove end
	return if move.Magnitude > 1 then move.Unit else move
end

-- Walking in the lobby: the same keys and stick as steering a ship, but not tied to the battle camera.
function Controls.Walk()
	if not moveAction or not focused or GuiService.MenuIsOpen or typing() then return Vector2.zero end
	local move = moveAction:GetState()
	return if move.Magnitude > 1 then move.Unit else move
end

function Controls.FireDown()
	return Controls.Active() and (fireAction:GetState() or Controls.FireHeld)
end

function Controls.Start(gui)
	context = Instance.new("InputContext")
	context.Name = "Naval"
	context.Priority = 1000
	context.Sink = false
	context.Parent = gui
	local Kind = Enum.InputActionType
	moveAction = action("Move", Kind.Direction2D, {
		{ Up = K.W, Down = K.S, Left = K.A, Right = K.D },
		{ Up = K.Up, Down = K.Down, Left = K.Left, Right = K.Right },
		{ KeyCode = K.Thumbstick1 },
	})
	lookAction = action("Look", Kind.Direction2D, { { KeyCode = K.Thumbstick2 } })
	fireAction = action("Fire", Kind.Bool, { { KeyCode = K.MouseLeftButton }, { KeyCode = K.One }, { KeyCode = K.ButtonR2, PressedThreshold = 0.4, ReleasedThreshold = 0.2 } })
	aimAction = action("Aim", Kind.Bool, { { KeyCode = K.MouseRightButton }, { KeyCode = K.ButtonL2, PressedThreshold = 0.4, ReleasedThreshold = 0.2 } })
	aimAction.Pressed:Connect(function() if Controls.Active() then Controls.SetAiming(true) end end)
	aimAction.Released:Connect(function() Controls.Aiming = false end)
	for weapon, keys in WEAPON_KEYS do
		local bindings = {}
		for _, key in keys do table.insert(bindings, { KeyCode = key }) end
		action(weapon, Kind.Bool, bindings).Pressed:Connect(function()
			if Controls.Active() and Controls.OnWeapon then Controls.OnWeapon(weapon) end
		end)
	end
	action("Help", Kind.Bool, { { KeyCode = K.H }, { KeyCode = K.ButtonSelect } }).Pressed:Connect(function()
		if Controls.OnHelp then Controls.OnHelp() end
	end)
	action("Spectate", Kind.Bool, { { KeyCode = K.Space }, { KeyCode = K.ButtonA } }).Pressed:Connect(function()
		if Controls.OnSpectate then Controls.OnSpectate() end
	end)
	for kind, keys in SIGNAL_KEYS do
		action("Signal" .. kind, Kind.Bool, { { KeyCode = keys[1] }, { KeyCode = keys[2] } }).Pressed:Connect(function()
			if Controls.Active() and Controls.OnSignal then Controls.OnSignal(kind) end
		end)
	end
	local board = action("Board", Kind.Bool, { { KeyCode = K.Tab }, { KeyCode = K.ButtonR3 } })
	board.Pressed:Connect(function() if not typing() and Controls.OnBoard then Controls.OnBoard(true) end end)
	board.Released:Connect(function() if Controls.OnBoard then Controls.OnBoard(false) end end)
	for name, key in { Accept = K.Y, Decline = K.N } do
		action(name, Kind.Bool, { { KeyCode = key } }).Pressed:Connect(function()
			if not typing() and Controls.OnAnswer then Controls.OnAnswer(name == "Accept") end
		end)
	end

	UserInputService.WindowFocusReleased:Connect(function()
		focused = false
		Controls.Aiming = false
	end)
	UserInputService.WindowFocused:Connect(function() focused = true end)
	UserInputService.InputChanged:Connect(function(input)
		if not Controls.Active() then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			local cursor = Vector2.new(input.Position.X, input.Position.Y)
			local delta = Vector2.new(input.Delta.X, input.Delta.Y)
			if lastCursor and delta.Magnitude == 0 and lastCursor.X > 0 and lastCursor.Y > 0 then delta = cursor - lastCursor end
			lastCursor = cursor
			Controls.Look(delta, 0.0045)
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			if Controls.Aiming then
				zoomLevel = math.clamp(zoomLevel + math.sign(input.Position.Z), 1, #ShipConfig.Zoom)
				wheelUsed = true
			else
				zoom = math.clamp(zoom - input.Position.Z * 2, 14, 38)
			end
		end
	end)
end

function Controls.Cursor()
	local locked = Controls.Active() and not Controls.IsTouch()
	if not Controls.Active() then lastCursor = nil end
	UserInputService.MouseBehavior = if locked then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = not locked
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true

-- What the crosshair points at: terrain, a hostile hull or the water, whichever is nearest.
local function findAim(camera, own)
	local origin, look = camera.CFrame.Position, camera.CFrame.LookVector
	local reach = 2000
	params.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("AzureNavalScenery") }
	local best
	local hit = workspace:Raycast(origin, look * reach, params)
	if hit then best = hit.Distance end
	if look.Y < -0.001 then
		local t = -origin.Y / look.Y
		if t > 0 and t < (best or reach) then best = t end
	end
	for _, ship in ShipView.Ships do
		if ship.Health > 0 and ship.Visible and own and ship.Team ~= own.Team then
			local box = CFrame.new(ship.Position + Vector3.yAxis * 3) * CFrame.Angles(0, ship.Yaw, 0)
			local t = ShipMotion.SegmentBox(origin, origin + look * reach, box, ship.Config.HitSize)
			if t and t * reach < (best or reach) then best = t * reach end
		end
	end
	return origin + look * (best or reach), best
end

local function wrap(angle) return math.atan2(math.sin(angle), math.cos(angle)) end

-- While the player zooms or fires, the view stays with the target. Any mouse movement wins:
-- the pull only starts once the hand rests, and looking far enough away lets the target go.
local function assist(dt, eye)
	local target = Controls.Target
	if not target or not Controls.AutoAim or not (Controls.Aiming or Controls.FireDown()) then
		tracked = nil
		return
	end
	local offset = target.Position + Vector3.yAxis * 3.5 - eye
	local yaw = math.atan2(-offset.X, -offset.Z)
	local pitch = math.asin(math.clamp(-offset.Y / math.max(offset.Magnitude, 1), -1, 1))
	if tracked == target then
		Controls.Yaw += wrap(yaw - trackedYaw)
		Controls.Pitch += pitch - trackedPitch
	end
	tracked, trackedYaw, trackedPitch = target, yaw, pitch
	if os.clock() - lastLook > 0.12 then
		local pull = 1 - math.exp(-(if Controls.Aiming then 7 else 3) * dt)
		Controls.Yaw += wrap(yaw - Controls.Yaw) * pull
		Controls.Pitch += (pitch - Controls.Pitch) * pull
	end
	Controls.Yaw = wrap(Controls.Yaw)
	Controls.Pitch = math.clamp(Controls.Pitch, math.rad(-6), math.rad(65))
end

-- Chase camera, and the gun sight: a view from the bridge, over the ship girl's head.
-- In the chase view the ship slides across the screen opposite to its strafe, so it leans into the turn.
function Controls.UpdateCamera(dt, target, move)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local stick = lookAction:GetState()
	if stick.Magnitude > 0.12 then
		lastLook = os.clock()
		Controls.Look(Vector2.new(stick.X, -stick.Y) * dt * 2.4, 1)
	end
	if target ~= ShipView.Own or target.Health <= 0 then Controls.Aiming = false end
	local ease = 1 - math.exp(-10 * dt)
	blend += ((if Controls.Aiming then 1 else 0) - blend) * (1 - math.exp(-14 * dt))
	if blend < 0.001 then blend = 0 end
	drift += (move.X - drift) * ease
	distance += (zoom - distance) * ease
	if Controls.Aiming and Controls.Target and Controls.Target ~= suitedTo and not wheelUsed then
		suitedTo = Controls.Target
		suit((suitedTo.Position - target.Position).Magnitude)
	end
	-- Ease the magnification by ratio, so 2 to 4 feels like 4 to 8.
	local power = if Controls.Aiming then ShipConfig.Zoom[zoomLevel] else 1
	Controls.Zoom *= (power / Controls.Zoom) ^ (1 - math.exp(-13 * dt))
	camera.FieldOfView = math.deg(2 * math.atan(math.tan(math.rad(BASE_FOV / 2)) / Controls.Zoom))
	ShipView.OwnFade = if blend > 0.35 then 1 else 0

	local deck = target.Position + Vector3.yAxis * target.SurfaceY
	local bridge = deck + Vector3.yAxis * 9
	assist(dt, if blend > 0.5 then bridge else camera.CFrame.Position)
	local orbit = CFrame.fromEulerAnglesYXZ(-Controls.Pitch, Controls.Yaw, 0)
	local height = 2 * distance * math.tan(math.rad(BASE_FOV / 2))
	local aspect = math.min(camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1), 1.85)
	local focus = deck - orbit.RightVector * (height * aspect * 0.14 * drift) + orbit.UpVector * (height * 0.075 + 2.9)
	local position = (focus - orbit.LookVector * distance):Lerp(bridge, blend)
	-- Never let the camera slip under the waves.
	if position.Y < 1.5 then position = Vector3.new(position.X, 1.5, position.Z) end
	camera.CFrame = CFrame.new(position) * orbit + Controls.Shake(dt) / Controls.Zoom
	camera.Focus = CFrame.new(focus)
	Controls.AimPoint, Controls.AimDistance = findAim(camera, ShipView.Own)
	if Controls.AimDistance then Controls.AimDistance = (Controls.AimPoint - target.Position).Magnitude end
end

local shake = 0
function Controls.AddShake(amount) shake = math.min(shake + amount, 1.2) end
function Controls.Shake(dt)
	shake *= math.exp(-7 * dt)
	if shake < 0.01 then return Vector3.zero end
	return Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * shake
end

-- Pick the enemy the guns and the missile lock work on: the one closest to the crosshair, and
-- once picked it stays picked until the player clearly looks away.
function Controls.UpdateTarget()
	local own = ShipView.Own
	local current = Controls.Target
	Controls.Target = nil
	if not own or own.Health <= 0 then return end
	local camera, settings = workspace.CurrentCamera, ShipConfig.AutoAim
	local islands = ShipView.Islands()
	local reach = if Controls.IsTouch() then settings.TouchHalfAngle else settings.HalfAngle
	local best, bestScore = nil, math.huge
	for _, ship in ShipView.Ships do
		if ship.Team == own.Team or ship.Health <= 0 or not ship.Visible then continue end
		local range = (ship.Position - own.Position).Magnitude
		if range > ShipConfig.Lock.Range then continue end
		local angle = camera.CFrame.LookVector:Angle(ship.Position + Vector3.yAxis * 3 - camera.CFrame.Position)
		if angle > (if ship == current then settings.TrackAngle else reach) then continue end
		local score = (if ship == current then angle * 0.45 else angle) + range * 0.00004
		if score < bestScore and not ShipMotion.Blocked(own.Position, ship.Position, islands) then best, bestScore = ship, score end
	end
	Controls.Target = best
end

-- Where a weapon should aim: ahead of the target when one is picked, otherwise at the crosshair.
-- The second result tells whether the target is within reach.
function Controls.Solution(weapon)
	local own, target = ShipView.Own, Controls.Target
	if not own or not target then return Controls.AimPoint, false end
	if weapon == "Helicopter" or weapon == "Missile" then return target.Position, true end
	local speed = if weapon == "Torpedo" then ShipConfig.Torpedo.Speed else own.Config.Cannon.ShellSpeed
	local reach = if weapon == "Torpedo" then ShipConfig.Torpedo.Range else own.Config.Cannon.MaxRange
	local origin = own.Position + Vector3.yAxis * 3
	local delay = ShipView.Delay + Players.LocalPlayer:GetNetworkPing()
	local point = ShipMotion.Lead(origin, target.Position + Vector3.yAxis * 3, target.Velocity, speed, delay)
	local inside = (point - origin).Magnitude < reach
	return if Controls.AutoAim and inside then point else Controls.AimPoint, inside, point
end

return Controls
