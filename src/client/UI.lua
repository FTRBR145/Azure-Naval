-- Shared look for every screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AzureNaval"):WaitForChild("AssetIds"))
local ShipConfig = require(ReplicatedStorage:WaitForChild("AzureNaval"):WaitForChild("ShipConfig"))

local UI = {
	Navy = Color3.fromRGB(10, 24, 37), Edge = Color3.fromRGB(68, 116, 139), Pale = Color3.fromRGB(220, 238, 246),
	Teal = Color3.fromRGB(57, 227, 180), Amber = Color3.fromRGB(255, 201, 105), Red = Color3.fromRGB(255, 96, 84),
	Blue = Color3.fromRGB(96, 178, 255), Dim = Color3.fromRGB(150, 176, 190),
	Cyan = Color3.fromRGB(96, 232, 255), Pink = Color3.fromRGB(255, 92, 200), Black = Color3.fromRGB(8, 14, 22),
	Squad = Color3.fromRGB(178, 255, 92), -- squadmates, everywhere
	Body = Enum.Font.BuilderSansMedium, Bold = Enum.Font.Oswald,
}
UI.Clicked = Instance.new("BindableEvent")

function UI.Screen(parent, name, order, insets)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = order
	gui.ScreenInsets = insets or Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = parent
	return gui
end

function UI.Frame(parent, name, size, position, anchor, round)
	local item = Instance.new("Frame")
	item.Name = name
	item.Size, item.Position, item.AnchorPoint = size, position, anchor or Vector2.zero
	item.BackgroundColor3 = UI.Navy
	item.BackgroundTransparency = 0.23
	item.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, round or 8)
	corner.Parent = item
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Transparency, stroke.Thickness = UI.Edge, 0.35, 1
	stroke.Parent = item
	item.Parent = parent
	return item
end

function UI.Plain(parent, name, size, position, anchor)
	local item = Instance.new("Frame")
	item.Name = name
	item.Size, item.Position, item.AnchorPoint = size, position, anchor or Vector2.zero
	item.BackgroundTransparency = 1
	item.BorderSizePixel = 0
	item.Parent = parent
	return item
end

function UI.Bar(parent, name, size, position, color)
	local track = Instance.new("Frame")
	track.Name = name
	track.Size, track.Position = size, position
	track.BackgroundColor3 = Color3.fromRGB(24, 44, 60)
	track.BorderSizePixel = 0
	track.Parent = parent
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = track
	return fill, track
end

function UI.Label(parent, name, text, size, position, fontSize, color, align)
	local item = Instance.new("TextLabel")
	item.Name = name
	item.Size, item.Position = size, position
	item.BackgroundTransparency = 1
	item.Text = text
	item.TextColor3 = color or UI.Pale
	item.TextSize = (fontSize or 16) + 1
	item.Font = UI.Body
	item.TextXAlignment = align or Enum.TextXAlignment.Center
	item.Parent = parent
	return item
end

function UI.Button(parent, name, text, size, position, action, color)
	local item = Instance.new("TextButton")
	item.Name = name
	item.Size, item.Position = size, position
	item.BackgroundColor3 = color or Color3.fromRGB(22, 48, 68)
	item.BackgroundTransparency = 0.05
	item.BorderSizePixel = 0
	item.Text = text
	item.TextColor3 = if color then UI.Navy else UI.Pale
	item.TextSize = 15
	item.Font = UI.Bold
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = item
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 172, 190))
	shade.Parent = item
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color, stroke.Transparency, stroke.Thickness = if color then UI.Pale else UI.Cyan, 0.45, 1.2
	stroke.Parent = item
	item.Activated:Connect(function()
		UI.Clicked:Fire()
		action()
	end)
	item.Parent = parent
	return item
end

function UI.Icon(parent, name, size, position)
	local item = Instance.new("ImageLabel")
	item.Name = "Icon"
	item.Size, item.Position = size, position
	item.BackgroundTransparency = 1
	item.ScaleType = Enum.ScaleType.Fit
	local rect = AssetIds.IconRects[name]
	if AssetIds.Images.WeaponIcons ~= 0 and rect then
		item.Image = "rbxassetid://" .. AssetIds.Images.WeaponIcons
		item.ImageRectOffset, item.ImageRectSize = rect[1], rect[2]
	end
	item.Parent = parent
	return item
end

-- One picture from the HUD sheet. `flip` mirrors it left to right.
function UI.Sprite(parent, name, key, size, position, color, anchor, flip)
	local item = Instance.new("ImageLabel")
	item.Name = name
	item.Size, item.Position, item.AnchorPoint = size, position, anchor or Vector2.zero
	item.BackgroundTransparency = 1
	item.ImageColor3 = color or Color3.new(1, 1, 1)
	UI.SetSprite(item, key, flip)
	item.Parent = parent
	return item
end

function UI.SetSprite(item, key, flip)
	-- A ship of a variant class is drawn as its hull class until it has a picture of its own.
	if ShipConfig.Classes[key] then key = ShipConfig.Classes[key].Hull end
	local rect = AssetIds.HudRects[key]
	item.Image = "rbxassetid://" .. AssetIds.Images.Hud
	item.ImageRectOffset = if flip then rect[1] + Vector2.new(rect[2].X, 0) else rect[1]
	item.ImageRectSize = if flip then rect[2] * Vector2.new(-1, 1) else rect[2]
end

-- Round portrait of a player, or a robot for a bot captain (user id 0).
function UI.Head(parent, size, position, anchor)
	local head = UI.Frame(parent, "Head", UDim2.fromOffset(size, size), position, anchor, size / 2)
	UI.Sprite(head, "Icon", "Person", UDim2.fromScale(0.62, 0.62), UDim2.fromScale(0.5, 0.5), UI.Dim, Vector2.new(0.5, 0.5))
	local photo = Instance.new("ImageLabel")
	photo.Name = "Photo"
	photo.Size = UDim2.fromScale(1, 1)
	photo.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = photo
	photo.Parent = head
	return head
end

function UI.SetHead(head, userId)
	if head:GetAttribute("User") == userId then return end
	head:SetAttribute("User", userId)
	UI.SetSprite(head.Icon, if userId == 0 then "Bot" else "Person")
	head.Photo.Image = if userId > 0 then string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", userId) else ""
end

-- True for the other members of the player's squad.
function UI.Squadmate(userId)
	local squad = Players.LocalPlayer:GetAttribute("Squad")
	if not squad or not userId or userId == 0 or userId == Players.LocalPlayer.UserId then return false end
	local other = Players:GetPlayerByUserId(userId)
	return other ~= nil and other:GetAttribute("Squad") == squad
end

-- Player and ship names go into rich text as they are.
function UI.Safe(text)
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Dresses a plain frame in the generated panel art ("Panel") or the small slot frame ("Slot").
function UI.Skin(frame, kind, scale)
	local skin = Instance.new("ImageLabel")
	skin.Name = "Skin"
	skin.Size = UDim2.fromScale(1, 1)
	skin.BackgroundTransparency = 1
	skin.ZIndex = 0
	skin.ScaleType = Enum.ScaleType.Slice
	if kind == "Panel" then
		skin.Image = "rbxassetid://" .. AssetIds.Images.Panel
		skin.SliceCenter = Rect.new(146, 146, 854, 458)
	else
		UI.SetSprite(skin, "Slot")
		skin.SliceCenter = Rect.new(48, 48, 80, 80)
	end
	skin.SliceScale = scale or 0.3
	skin.Parent = frame
	frame.BackgroundTransparency = 1
	local stroke = frame:FindFirstChildOfClass("UIStroke")
	if stroke then stroke.Enabled = false end
	return skin
end

-- Size of everything drawn over the sea (tags, sight, warnings), so it stays readable on a big screen.
function UI.Unit() return math.clamp(workspace.CurrentCamera.ViewportSize.Y / 640, 1, 1.5) end

function UI.Comma(value)
	local text = tostring(math.floor(value))
	repeat
		local count
		text, count = text:gsub("^(%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

function UI.Clock(seconds)
	seconds = math.max(math.ceil(seconds), 0)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return UI
