-- A light preview for ships and cosmetics: one ship in a ViewportFrame on a plain dark gradient, turned by
-- dragging. While it is open the port does not draw the ocean ship (see Menu), so the only 3D work is this one model.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local Rigging = require(shared:WaitForChild("Rigging"))
local UI = require(script.Parent:WaitForChild("UI"))
local ShipView = require(script.Parent:WaitForChild("ShipView"))

local Showroom = {}
local player = Players.LocalPlayer
local backdrop, panel, view, camera, title, caption
local ship, shipKey, shipCenter
local build = 0 -- bumped on every request, so a slow build that was overtaken is thrown away
local yaw, pitch = math.pi - 0.5, 0.12
local dragging, lastPoint
local spin

-- What cannot be drawn flat: emitters, beams, sounds, scripts and the captain's humanoid.
local STRIP = { "ParticleEmitter", "Trail", "Beam", "Sound", "Script", "LocalScript", "BillboardGui", "Humanoid", "PointLight", "SpotLight" }

-- A ViewportFrame does not run joints, so the rig is posed once in the world, far above the sea, and then frozen.
local function settle(model)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch, item.Massless = false, false, false, false, true
		end
	end
	model.PrimaryPart.Anchored = true
	model:PivotTo(CFrame.new(0, 6000, 0))
	model.Parent = workspace
	for _ = 1, 3 do RunService.Heartbeat:Wait() end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then item.Anchored = true end
	end
	model.Parent = nil
end

local function clean(model)
	for _, item in model:GetDescendants() do
		for _, class in STRIP do
			if item:IsA(class) then
				item:Destroy()
				break
			end
		end
	end
end

local function place()
	if not ship then return end
	ship:PivotTo(CFrame.Angles(pitch, yaw, 0) * CFrame.new(-shipCenter))
end

local function frameCamera(radius)
	local fov = camera.FieldOfView
	local distance = radius / math.sin(math.rad(fov / 2)) * 0.8
	camera.CFrame = CFrame.lookAt(Vector3.new(0, radius * 0.18, distance), Vector3.zero)
end

function Showroom.IsOpen() return panel ~= nil and backdrop.Enabled end

-- Shows one ship with these cosmetics. Cheap when nothing changed.
function Showroom.Show(class, paint, wake, set, label)
	title.Text = label or ShipConfig.Classes[class].DisplayName
	backdrop.Enabled = true
	panel.Visible = true
	if not spin then
		spin = RunService.Heartbeat:Connect(function(dt)
			if ship and not dragging then
				yaw += dt * 0.35
				place()
			end
		end)
	end
	local key = table.concat({ class, paint, wake, set or "" }, "|")
	if key == shipKey and ship and ship.Parent then return end
	shipKey = key
	build += 1
	local mine = build
	caption.Text = if ship then caption.Text else "LOADING..."
	task.spawn(function()
		local folder = ReplicatedStorage:FindFirstChild("AzureNavalAvatars")
		local template = folder and folder:FindFirstChild("Avatar_" .. player.UserId)
		if not template or not ShipView.Complete(template) or mine ~= build then return end
		local model = template:Clone()
		Rigging.Attach(model, class, ShipConfig.Paints[paint].Color, ShipConfig.Wakes[wake].Color)
		clean(model)
		settle(model)
		if mine ~= build or not panel.Visible then
			model:Destroy()
			return
		end
		local at, size = model:GetBoundingBox()
		shipCenter = model:GetPivot():PointToObjectSpace(at.Position)
		if ship then ship:Destroy() end
		ship = model
		ship.Parent = view
		frameCamera(size.Magnitude / 2)
		place()
		caption.Text = "DRAG TO TURN"
	end)
end

-- Hides the modal and frees the model. The port draws its own ship again.
function Showroom.Hide()
	if not panel then return end
	build += 1
	backdrop.Enabled = false
	panel.Visible = false
	if spin then
		spin:Disconnect()
		spin = nil
	end
	if ship then ship:Destroy() end
	ship, shipKey = nil, nil
	dragging = false
end

-- gui is the port screen the panel sits in; onClose runs when the player presses the cross.
function Showroom.Start(gui, playerGui, onClose)
	backdrop = UI.Screen(playerGui, "AzureNavalShowroom", 2)
	backdrop.Enabled = false
	local fill = Instance.new("Frame")
	fill.Name = "Backdrop"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 14, 22)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(12, 28, 42)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 52, 72)),
	})
	gradient.Parent = fill
	fill.Parent = backdrop

	panel = UI.Plain(gui, "Showroom", UDim2.new(0.36, 0, 1, -390), UDim2.new(0.5, 0, 0.5, 50), Vector2.new(0.5, 0.5))
	panel.Visible = false
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize, limit.MaxSize = Vector2.new(260, 240), Vector2.new(560, 520)
	limit.Parent = panel
	view = Instance.new("ViewportFrame")
	view.Name = "View"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(120, 134, 148)
	view.LightColor = Color3.fromRGB(255, 248, 238)
	view.LightDirection = Vector3.new(-0.6, -1, -0.5)
	view.Parent = panel
	camera = Instance.new("Camera")
	camera.FieldOfView = 32
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 3, 30), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera

	title = UI.Label(panel, "Title", "", UDim2.new(1, -60, 0, 24), UDim2.fromOffset(8, 0), 16, UI.Teal, Enum.TextXAlignment.Left)
	caption = UI.Label(panel, "Caption", "", UDim2.new(1, -60, 0, 14), UDim2.fromOffset(8, 24), 11, UI.Dim, Enum.TextXAlignment.Left)
	local close = UI.Button(panel, "Close", "X", UDim2.fromOffset(30, 26), UDim2.new(1, -32, 0, 0), function()
		Showroom.Hide()
		if onClose then onClose() end
	end)
	close.TextSize = 14

	view.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, lastPoint = true, input.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - lastPoint
			lastPoint = input.Position
			yaw += delta.X * 0.012
			pitch = math.clamp(pitch + delta.Y * 0.006, -0.35, 0.7)
			place()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

return Showroom
