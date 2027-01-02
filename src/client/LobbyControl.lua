-- Walking around the harbor lobby: the captain's own character, a follow camera, a small HUD and touch controls.
-- The port menu (Menu.lua) takes over when the player opens the store, a kiosk, or has no character yet.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local UI = require(script.Parent:WaitForChild("UI"))
local Controls = require(script.Parent:WaitForChild("Controls"))

local LobbyControl = { Mode = "Lobby" } -- "Lobby": walking; "Menu": the port screen is open
local player = Players.LocalPlayer
local menu -- the Menu module, given to Start
local hud, status, stickBase, stickKnob, jumpButton
local walking = false
local yaw, pitch, distance = 0, math.rad(22), 20
local orbiting, orbitFrom
local stickTouch, stickVector = nil, Vector2.zero
local jumpHeld = false

-- Golden afternoon for the harbor, set on this client only and put back when the captain leaves the lobby.
-- Values the server changed in the meantime (a new map) are left alone.
local rgb = Color3.fromRGB
local MOOD = {
	ClockTime = 16.5, Brightness = 2.5, Ambient = rgb(70, 80, 100), OutdoorAmbient = rgb(125, 140, 165),
	EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.5, ColorShift_Top = rgb(255, 215, 170),
}
local AIR = { Density = 0.3, Offset = 0.25, Haze = 1.5, Glare = 0.4, Color = rgb(230, 225, 215), Decay = rgb(255, 170, 110) }
local saved, savedAir = nil, nil
local bloom, grade

local function setMood(on)
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if on then
		saved, savedAir = {}, {}
		for key, value in MOOD do
			saved[key] = Lighting[key]
			Lighting[key] = value
		end
		if air then
			for key, value in AIR do
				savedAir[key] = air[key]
				air[key] = value
			end
		end
	elseif saved then
		for key, value in saved do
			if Lighting[key] == MOOD[key] then Lighting[key] = value end
		end
		if air then
			for key, value in savedAir do
				if air[key] == AIR[key] then air[key] = value end
			end
		end
		saved, savedAir = nil, nil
	end
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Name, bloom.Intensity, bloom.Size, bloom.Threshold = "AzureNavalLobbyBloom", 0.5, 18, 1.6
		bloom.Parent = Lighting
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name, grade.Saturation, grade.Contrast, grade.TintColor = "AzureNavalLobbyGrade", 0.1, 0.05, rgb(245, 250, 255)
		grade.Parent = Lighting
	end
	bloom.Enabled, grade.Enabled = on, on
end

local function body()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then return humanoid, root end
	return nil
end

-- True while the player walks in the lobby (and so the port screen is hidden).
function LobbyControl.Walking() return walking end

-- Opens the port screen from the lobby. kind is "Store", "Wardrobe" or "Squad".
function LobbyControl.Open(kind)
	LobbyControl.Mode = "Menu"
	if menu.OpenFrom then menu.OpenFrom(kind) end
end

function LobbyControl.Back() LobbyControl.Mode = "Lobby" end

local function statusText()
	local phase, queued = shared:GetAttribute("Phase"), player:GetAttribute("Queued")
	local left = math.max(math.ceil((shared:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()), 0)
	if queued then
		if phase == "Queue" then return "IN QUEUE  •  BATTLE STARTS IN " .. left, UI.Amber end
		return "IN QUEUE  •  WAITING FOR THE NEXT BATTLE", UI.Amber
	elseif phase == "Battle" and player:GetAttribute("Berth") == true then
		return "YOUR SHIP IS STILL FIGHTING  •  WALK TO THE PIER TO RETURN", UI.Teal
	elseif phase == "Battle" then
		return "BATTLE IN PROGRESS  •  WALK TO THE PIER TO JOIN", UI.Teal
	elseif phase == "Queue" then
		return "CAPTAINS ARE GATHERING  •  STARTS IN " .. left, UI.Teal
	end
	return "WALK TO THE PIER TO SET SAIL", UI.Teal
end

local function buildHud(playerGui)
	hud = UI.Screen(playerGui, "AzureNavalLobby", 3)
	hud.Enabled = false
	local bar = UI.Frame(hud, "Status", UDim2.fromOffset(460, 40), UDim2.new(0.5, 0, 1, -16), Vector2.new(0.5, 1))
	status = UI.Label(bar, "Text", "", UDim2.fromScale(1, 1), UDim2.new(), 14, UI.Teal)
	status.Font = UI.Bold
	local open = UI.Button(hud, "Menu", "MENU", UDim2.fromOffset(120, 44), UDim2.new(1, -16, 1, -16), function()
		LobbyControl.Open("Store")
	end, UI.Amber)
	open.AnchorPoint = Vector2.one
	open.TextSize = 20

	-- Touch: a stick on the left for walking and a jump button on the right. The rest of the screen turns the camera.
	stickBase = UI.Frame(hud, "Stick", UDim2.fromOffset(150, 150), UDim2.new(0, 40, 1, -40), Vector2.new(0, 1), 75)
	stickBase.BackgroundTransparency = 0.6
	stickKnob = UI.Frame(stickBase, "Knob", UDim2.fromOffset(64, 64), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 32)
	stickKnob.BackgroundColor3 = UI.Teal
	stickKnob.BackgroundTransparency = 0.3
	jumpButton = UI.Button(hud, "Jump", "JUMP", UDim2.fromOffset(84, 84), UDim2.new(1, -40, 1, -84), function() end)
	jumpButton.AnchorPoint = Vector2.one
	jumpButton.UICorner.CornerRadius = UDim.new(0.5, 0)
	jumpButton.MouseButton1Down:Connect(function() jumpHeld = true end)
	jumpButton.MouseButton1Up:Connect(function() jumpHeld = false end)

	stickBase.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then stickTouch = input end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not walking then return end
		if input == stickTouch then
			local center = stickBase.AbsolutePosition + stickBase.AbsoluteSize / 2
			local offset = Vector2.new(input.Position.X, input.Position.Y) - center
			local radius = stickBase.AbsoluteSize.X / 2
			if offset.Magnitude > radius then offset = offset.Unit * radius end
			stickKnob.Position = UDim2.new(0.5, offset.X, 0.5, offset.Y)
			stickVector = Vector2.new(offset.X, -offset.Y) / radius
		elseif orbiting and (input.UserInputType == Enum.UserInputType.MouseMovement or input == orbiting) then
			local point = Vector2.new(input.Position.X, input.Position.Y)
			local delta = if input.UserInputType == Enum.UserInputType.MouseMovement then Vector2.new(input.Delta.X, input.Delta.Y) else point - orbitFrom
			orbitFrom = point
			yaw -= delta.X * 0.008
			pitch = math.clamp(pitch + delta.Y * 0.006, math.rad(5), math.rad(60))
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			distance = math.clamp(distance - input.Position.Z * 2, 10, 34)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not walking then return end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			orbiting = true
		elseif input.UserInputType == Enum.UserInputType.Touch and not processed and input ~= stickTouch then
			orbiting, orbitFrom = input, Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == stickTouch then
			stickTouch, stickVector = nil, Vector2.zero
			stickKnob.Position = UDim2.fromScale(0.5, 0.5)
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 or input == orbiting then orbiting = nil end
	end)
end

-- Kiosks carry a LobbyAction attribute; the SET SAIL pad is handled on the server.
local function promptTriggered(prompt)
	local kind = prompt:GetAttribute("LobbyAction")
	if walking and (kind == "Store" or kind == "Wardrobe" or kind == "Squad") then LobbyControl.Open(kind) end
end

function LobbyControl.Start(playerGui, menuModule)
	menu = menuModule
	buildHud(playerGui)
	ProximityPromptService.PromptTriggered:Connect(promptTriggered)
	player.CharacterAdded:Connect(function(character)
		-- Face the pier (the lobby is built facing -Z) on every spawn.
		yaw = 0
		character:WaitForChild("HumanoidRootPart", 5)
	end)
end

-- Called every frame while the player is in port. Returns true when the lobby owns the screen this frame.
function LobbyControl.Update(dt, inPort)
	local humanoid, root = body()
	local want = inPort and LobbyControl.Mode == "Lobby" and humanoid ~= nil
	if want ~= walking then
		walking = want
		hud.Enabled = want
		setMood(want)
		menu.SetVisible(inPort and not want)
		if not want then
			orbiting, stickTouch, stickVector, jumpHeld = nil, nil, Vector2.zero, false
			if humanoid then humanoid:Move(Vector3.zero) end
		end
	end
	if not walking then return false end

	local touch = Controls.IsTouch()
	stickBase.Visible, jumpButton.Visible = touch, touch
	local text, color = statusText()
	if status.Text ~= text then status.Text = text end
	status.TextColor3 = color

	local move = if stickVector.Magnitude > 0.05 then stickVector else Controls.Walk()
	local turn = CFrame.Angles(0, yaw, 0)
	humanoid:Move(turn:VectorToWorldSpace(Vector3.new(move.X, 0, -move.Y)), false)
	local typing = UserInputService:GetFocusedTextBox() ~= nil
	if jumpHeld or (not typing and UserInputService:IsKeyDown(Enum.KeyCode.Space)) then humanoid.Jump = true end

	UserInputService.MouseBehavior = if orbiting == true then Enum.MouseBehavior.LockCurrentPosition else Enum.MouseBehavior.Default
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	if camera.FieldOfView ~= 70 then camera.FieldOfView = 70 end
	local focus = root.Position + Vector3.yAxis * 2.5
	local wanted = CFrame.new(focus) * turn * CFrame.Angles(-pitch, 0, 0) * CFrame.new(0, 0, distance)
	camera.CFrame = camera.CFrame:Lerp(wanted, math.min(dt * 12, 1))
	camera.Focus = CFrame.new(focus)
	return true
end

return LobbyControl
