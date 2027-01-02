-- Battle screen: hull, weapons, radar, lock, warnings, plates, kill feed and touch controls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local UI = require(script.Parent:WaitForChild("UI"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local ShipView = require(script.Parent:WaitForChild("ShipView"))
local Controls = require(script.Parent:WaitForChild("Controls"))

local Hud = { OnLeave = nil, OnBoard = nil, WarnTop = 62, TopEdge = 62, Watching = false }
local LABELS = { Cannon = "CANNON", Missile = "MISSILE", Torpedo = "TORPEDO", Helicopter = "HELO", Strike = "AIR STRIKE", Defense = "DEFENSE" }
-- The camera viewport is the device safe area, so everything placed over the world lives in `overlay`,
-- which covers the same area. `edges` reaches under notches for full-screen shading.
local gui, overlay, edges
local parts = {}
local slots = {}
local plates, blips = {}, {}
local markerUntil, hurtUntil = 0, 0
local marks = {}
local lastBeep = 0
local fireInput, fireAt

local function buildHealth()
	local panel = UI.Frame(gui, "Health", UDim2.fromOffset(292, 112), UDim2.new(0, 14, 1, -14), Vector2.yAxis)
	UI.Skin(panel, "Panel", 0.2)
	parts.Health = panel
	parts.ShipName = UI.Label(panel, "ShipName", "", UDim2.fromOffset(190, 22), UDim2.fromOffset(32, 14), 14, nil, Enum.TextXAlignment.Left)
	parts.ShipName.Font = UI.Bold
	parts.ShipName.TextTruncate = Enum.TextTruncate.AtEnd
	parts.Speed = UI.Label(panel, "Speed", "", UDim2.fromOffset(70, 30), UDim2.fromOffset(190, 32), 26, UI.Amber, Enum.TextXAlignment.Right)
	parts.Speed.Font = UI.Bold
	UI.Label(panel, "Knots", "KNOTS", UDim2.fromOffset(70, 14), UDim2.fromOffset(190, 62), 10, UI.Dim, Enum.TextXAlignment.Right)
	-- The hull is the health bar: the bright silhouette drains from the bow over a dark copy.
	parts.HullBack = UI.Sprite(panel, "HullBack", "Destroyer", UDim2.fromOffset(150, 51), UDim2.fromOffset(30, 34), Color3.fromRGB(58, 80, 98))
	local clip = UI.Plain(panel, "Clip", UDim2.fromOffset(150, 51), UDim2.fromOffset(30, 34))
	clip.ClipsDescendants = true
	parts.HullClip = clip
	parts.HullFill = UI.Sprite(clip, "HullFill", "Destroyer", UDim2.fromOffset(150, 51), UDim2.new(), UI.Teal)
	parts.HealthValue = UI.Label(panel, "HealthValue", "", UDim2.fromOffset(180, 18), UDim2.fromOffset(32, 84), 13, nil, Enum.TextXAlignment.Left)
end

local function buildWeapons()
	parts.Weapons = UI.Frame(gui, "WeaponSlots", UDim2.fromOffset(460, 92), UDim2.new(0.5, 0, 1, -14), Vector2.new(0.5, 1))
	parts.Weapons.BackgroundTransparency, parts.Weapons.UIStroke.Enabled = 1, false
	for index, weapon in ShipConfig.WeaponOrder do
		local slot = UI.Frame(parts.Weapons, weapon, UDim2.fromOffset(84, 76), UDim2.fromOffset(8 + (index - 1) * 90, 8), Vector2.zero, 6)
		local skin = UI.Skin(slot, "Slot", 0.42)
		slot.ClipsDescendants = true
		local cooldown = Instance.new("Frame")
		cooldown.Name = "Cooldown"
		cooldown.AnchorPoint = Vector2.yAxis
		cooldown.Position = UDim2.fromScale(0, 1)
		cooldown.Size = UDim2.fromScale(1, 0)
		cooldown.BackgroundColor3 = UI.Edge
		cooldown.BackgroundTransparency = 0.55
		cooldown.BorderSizePixel = 0
		cooldown.Parent = slot
		local icon = UI.Icon(slot, weapon, UDim2.fromOffset(46, 46), UDim2.new(0.5, -23, 0, 13))
		local key = UI.Label(slot, "Key", Controls.KeyLabels[weapon], UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 2), 10, UI.Teal)
		local state = UI.Label(slot, "State", LABELS[weapon], UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 1, -19), 11)
		local press = Instance.new("TextButton")
		press.Name = "Press"
		press.Size = UDim2.fromScale(1, 1)
		press.BackgroundTransparency = 1
		press.Text = ""
		press.Parent = slot
		if weapon == "Cannon" then
			press.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.Touch or fireInput then return end
				-- The firing thumb keeps aiming while it holds the button; see buildTouch.
				fireInput, fireAt = input, input.Position
				Controls.FireHeld = true
			end)
		else
			press.Activated:Connect(function() if Controls.OnWeapon then Controls.OnWeapon(weapon) end end)
		end
		slots[weapon] = { Frame = slot, Cooldown = cooldown, Icon = icon, Key = key, Skin = skin, State = state, WasReady = true, Home = slot.Position, Size = slot.Size }
	end
end

local RADAR = 190
local function buildRadar()
	local map = UI.Frame(gui, "Radar", UDim2.fromOffset(RADAR, RADAR), UDim2.new(1, -14, 1, -14), Vector2.one, RADAR / 2)
	map.ClipsDescendants = false
	parts.Radar = map
	local inner = Instance.new("CanvasGroup")
	inner.Name = "Field"
	inner.Size = UDim2.fromScale(1, 1)
	inner.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = inner
	inner.Parent = map
	parts.RadarField = inner
	map.UIStroke.Enabled = false
	for _, at in { 0.25, 0.5, 0.75 } do
		for _, across in { true, false } do
			local line = Instance.new("Frame")
			line.Name = "Grid"
			line.Size = if across then UDim2.new(1, 0, 0, 1) else UDim2.new(0, 1, 1, 0)
			line.Position = if across then UDim2.fromScale(0, at) else UDim2.fromScale(at, 0)
			line.BackgroundColor3, line.BackgroundTransparency, line.BorderSizePixel = UI.Cyan, 0.86, 0
			line.Parent = inner
		end
	end
	local ring = UI.Frame(map, "Ring", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), RADAR)
	ring.BackgroundTransparency = 1
	parts.Cone = UI.Sprite(map, "Cone", "Cone", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), UI.Cyan, Vector2.new(0.5, 0.5))
	parts.Cone.ImageTransparency = 0.35
	UI.Sprite(map, "Dial", "Dial", UDim2.fromScale(1.08, 1.08), UDim2.fromScale(0.5, 0.5), UI.Cyan, Vector2.new(0.5, 0.5))
	parts.North = UI.Label(map, "North", "N", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 9), 14, UI.Amber)
	parts.North.Font = UI.Bold
	parts.OwnBlip = UI.Sprite(map, "Own", "Ship", UDim2.fromOffset(20, 20), UDim2.fromScale(0.5, 0.5), Color3.new(1, 1, 1), Vector2.new(0.5, 0.5))
	parts.RadarRange = UI.Label(map, "Range", "", UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 1, -20), 10, UI.Dim)
	-- Yellow badge while an enemy sees this ship.
	local seen = UI.Frame(map, "Seen", UDim2.fromOffset(132, 24), UDim2.new(0.5, 0, 0, -34), Vector2.new(0.5, 0), 4)
	seen.BackgroundTransparency = 0.05
	parts.Seen = seen
	parts.SeenIcon = UI.Sprite(seen, "Icon", "Eye", UDim2.fromOffset(20, 20), UDim2.fromOffset(6, 2), UI.Black)
	parts.SeenText = UI.Label(seen, "Text", "", UDim2.new(1, -30, 1, 0), UDim2.fromOffset(28, 0), 14, UI.Black)
	parts.SeenText.Font = UI.Bold
	parts.Islands = {}
end

local function buildTop()
	local top = UI.Frame(gui, "MatchStatus", UDim2.fromOffset(400, 58), UDim2.new(0.5, 0, 0, 6), Vector2.new(0.5, 0))
	UI.Skin(top, "Slot", 0.45)
	parts.Top = top
	parts.Timer = UI.Label(top, "Timer", "", UDim2.fromOffset(100, 30), UDim2.new(0.5, -50, 0, 5), 25)
	parts.Timer.Font = UI.Bold
	parts.MapName = UI.Label(top, "Map", "", UDim2.fromOffset(120, 14), UDim2.new(0.5, -60, 0, 36), 10, UI.Dim)
	-- One silhouette per ship: friends face right, enemies face left, the sunk ones go dark.
	parts.Fleet = { {}, {} }
	for side = 1, 2 do
		for slot = 1, ShipConfig.TeamSize do
			local column, row = (slot - 1) % 2, (slot - 1) // 2
			local x = if side == 1 then 14 + column * 60 else -14 - 56 - column * 60
			parts.Fleet[side][slot] = UI.Sprite(top, "Ship", "Destroyer", UDim2.fromOffset(56, 19),
				UDim2.new(if side == 1 then 0 else 1, x, 0, 9 + row * 21), if side == 1 then UI.Teal else UI.Red, nil, side == 2)
		end
	end
	-- A tap on the score opens the fleet list; with a mouse and keyboard that is TAB.
	local press = Instance.new("TextButton")
	press.Name, press.Size, press.BackgroundTransparency, press.Text, press.ZIndex = "Press", UDim2.fromScale(1, 1), 1, "", 4
	press.Parent = top
	press.Activated:Connect(function() if Hud.OnBoard then Hud.OnBoard() end end)
	parts.Feed = UI.Plain(gui, "Feed", UDim2.fromOffset(300, 120), UDim2.new(1, -14, 0, 66), Vector2.new(1, 0))
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.Parent = parts.Feed
	parts.Help = UI.Button(gui, "HelpButton", "H  MENU", UDim2.fromOffset(84, 38), UDim2.new(1, -14, 0, 8), function() Hud.ToggleHelp() end)
	parts.Help.AnchorPoint = Vector2.xAxis
end

-- Gun sight: darkened edges, a ring, a horizon line with ticks, and a readout beside the ring.
local function buildScope()
	local scope = UI.Plain(overlay, "Scope", UDim2.fromScale(1, 1), UDim2.new())
	parts.Shades = UI.Plain(edges, "Shades", UDim2.fromScale(1, 1), UDim2.new())
	scope.ZIndex = 0
	scope.Visible = false
	parts.Scope = scope
	for _, side in { { UDim2.fromScale(0.3, 1), UDim2.new(), 0 }, { UDim2.fromScale(0.3, 1), UDim2.fromScale(0.7, 0), 180 },
		{ UDim2.fromScale(1, 0.2), UDim2.new(), 90 }, { UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.8), 270 } } do
		local shade = Instance.new("Frame")
		shade.Name = "Shade"
		shade.Size, shade.Position = side[1], side[2]
		shade.BackgroundColor3 = Color3.new()
		shade.BorderSizePixel = 0
		local fade = Instance.new("UIGradient")
		fade.Rotation = side[3]
		fade.Transparency = NumberSequence.new(0.15, 1)
		fade.Parent = shade
		shade.Parent = parts.Shades
	end
	local ring = UI.Plain(scope, "Ring", UDim2.fromScale(0.74, 0.74), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	Instance.new("UIAspectRatioConstraint", ring)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness, stroke.Transparency = UI.Pale, 2, 0.45
	stroke.Parent = ring
	local function line(size, position, transparency)
		local item = Instance.new("Frame")
		item.Name = "Line"
		item.AnchorPoint = Vector2.new(0.5, 0.5)
		item.Size, item.Position = size, position
		item.BackgroundColor3 = UI.Pale
		item.BackgroundTransparency = transparency
		item.BorderSizePixel = 0
		item.Parent = ring
	end
	for _, side in { -1, 1 } do
		line(UDim2.new(0.4, 0, 0, 1), UDim2.fromScale(0.5 + side * 0.29, 0.5), 0.4)
		for tick = 1, 4 do
			line(UDim2.fromOffset(1, if tick % 2 == 0 then 16 else 9), UDim2.fromScale(0.5 + side * (0.09 + tick * 0.09), 0.5), 0.35)
		end
	end
	line(UDim2.new(0, 1, 0.34, 0), UDim2.fromScale(0.5, 0.79), 0.4)
	parts.ScopeInfo = UI.Label(ring, "Info", "", UDim2.fromOffset(200, 76), UDim2.new(0.88, 12, 0.5, -110), 14, nil, Enum.TextXAlignment.Left)
	parts.ScopeInfo.RichText = true
	parts.ScopeInfo.LineHeight = 1.15
	parts.ScopeInfo.TextStrokeTransparency = 0.5
	parts.ScopePower = UI.Label(ring, "Power", "", UDim2.fromOffset(90, 30), UDim2.new(0.13, -45, 0.5, -44), 22)
	parts.ScopePower.Font = UI.Bold
	parts.ScopePower.TextStrokeTransparency = 0.5
end

local function buildCenter()
	buildScope()
	local reticle = UI.Plain(overlay, "Reticle", UDim2.fromOffset(44, 44), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	parts.Reticle = reticle
	for _, d in { { 2, 12, 21, 0 }, { 2, 12, 21, 32 }, { 12, 2, 0, 21 }, { 12, 2, 32, 21 } } do
		local line = Instance.new("Frame")
		line.Size, line.Position = UDim2.fromOffset(d[1], d[2]), UDim2.fromOffset(d[3], d[4])
		line.BorderSizePixel = 0
		line.BackgroundColor3 = UI.Pale
		line.Parent = reticle
	end
	parts.AimInfo = UI.Label(reticle, "AimInfo", "", UDim2.fromOffset(150, 24), UDim2.fromOffset(54, 10), 13, nil, Enum.TextXAlignment.Left)
	parts.Reload, parts.ReloadTrack = UI.Bar(reticle, "Reload", UDim2.fromOffset(60, 3), UDim2.fromOffset(-8, 54), UI.Teal)
	parts.HitMarker = UI.Label(reticle, "HitMarker", "×", UDim2.fromScale(1, 1), UDim2.new(), 40, UI.Amber)
	parts.HitMarker.Visible = false

	local lock = UI.Plain(overlay, "Lock", UDim2.fromOffset(56, 56), UDim2.new(), Vector2.new(0.5, 0.5))
	parts.Lock = lock
	for _, corner in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		for _, size in { UDim2.fromOffset(14, 2), UDim2.fromOffset(2, 14) } do
			local line = Instance.new("Frame")
			line.Name = "Edge"
			line.AnchorPoint = Vector2.new(corner[1], corner[2])
			line.Position = UDim2.fromScale(corner[1], corner[2])
			line.Size = size
			line.BorderSizePixel = 0
			line.Parent = lock
		end
	end
	parts.LockText = UI.Label(lock, "Text", "", UDim2.fromOffset(120, 16), UDim2.new(1, 6, 0, -3), 11, nil, Enum.TextXAlignment.Left)
	parts.LockText.TextStrokeTransparency = 0.5

	local lead = UI.Plain(overlay, "Lead", UDim2.fromOffset(12, 12), UDim2.new(), Vector2.new(0.5, 0.5))
	lead.Rotation = 45
	lead.BackgroundColor3 = UI.Amber
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = UI.Amber, 2
	stroke.Parent = lead
	parts.Lead, parts.LeadStroke = lead, stroke
	local outline = Instance.new("Highlight")
	outline.Name = "TargetOutline"
	outline.FillTransparency = 1
	outline.OutlineColor, outline.OutlineTransparency = UI.Red, 0.25
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = false
	outline.Parent = overlay
	parts.Outline = outline
	parts.Plates = UI.Plain(overlay, "Plates", UDim2.fromScale(1, 1), UDim2.new())

	parts.Shots = UI.Plain(overlay, "Shots", UDim2.fromScale(1, 1), UDim2.new())
	-- Hazard banners under the score panel: one for missiles, one for torpedoes.
	parts.Banners = {}
	for index = 1, 2 do
		local banner = UI.Sprite(overlay, "Hazard", "Stripes", UDim2.fromOffset(420, 36), UDim2.new(), UI.Red, Vector2.new(0.5, 0))
		banner.Visible = false
		local back = Instance.new("Frame")
		back.Name, back.ZIndex, back.Size, back.BorderSizePixel = "Back", 0, UDim2.fromScale(1, 1), 0
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.3), NumberSequenceKeypoint.new(0.75, 0.3), NumberSequenceKeypoint.new(1, 1) })
		fade.Parent = back
		back.Parent = banner
		for _, side in { 0, 1 } do
			UI.Sprite(banner, "Alert", "Alert", UDim2.fromOffset(24, 24), UDim2.new(0.14 + side * 0.72, 0, 0.5, 0), UI.Pale, Vector2.new(0.5, 0.5))
		end
		local text = UI.Label(banner, "Text", "", UDim2.fromScale(1, 1), UDim2.new(), 17)
		text.Font = UI.Bold
		text.TextStrokeTransparency = 0.3
		parts.Banners[index], parts["Banner" .. index] = banner, banner
	end
	-- Arrows on a ring around the crosshair, one per incoming weapon.
	parts.Threats = {}
	for index = 1, 6 do
		local arrow = UI.Sprite(overlay, "Threat", "Chevron", UDim2.fromOffset(34, 34), UDim2.new(), UI.Pink, Vector2.new(0.5, 0.5))
		local range = UI.Label(overlay, "ThreatRange", "", UDim2.fromOffset(60, 16), UDim2.new(), 12, UI.Pale)
		range.AnchorPoint = Vector2.new(0.5, 0.5)
		range.Font = UI.Bold
		range.TextStrokeTransparency = 0.3
		parts.Threats[index] = { Arrow = arrow, Range = range }
	end
	parts.Damage = UI.Frame(overlay, "Damage", UDim2.fromOffset(170, 26), UDim2.new(0.5, 150, 0.5, -92), Vector2.zero, 3)
	parts.Damage.BackgroundColor3, parts.Damage.BackgroundTransparency = UI.Pale, 0.12
	parts.DamageText = UI.Label(parts.Damage, "Text", "", UDim2.fromScale(1, 1), UDim2.new(), 15, UI.Black)
	parts.DamageText.Font = UI.Bold
	parts.Note = UI.Label(overlay, "Note", "", UDim2.fromOffset(220, 20), UDim2.new(0.5, 150, 0.5, -64), 14, UI.Teal, Enum.TextXAlignment.Left)
	parts.Note.Font = UI.Bold
	parts.Note.TextStrokeTransparency = 0.3
	parts.Danger = UI.Sprite(edges, "Danger", "Vignette", UDim2.fromScale(1, 1), UDim2.new(), UI.Red)
	parts.Danger.ImageTransparency = 1
	parts.Banner = UI.Label(overlay, "Banner", "", UDim2.fromOffset(700, 50), UDim2.new(0.5, -350, 0.32, 0), 34)
	parts.Banner.Font = UI.Bold
	parts.Banner.TextStrokeTransparency = 0.5
	parts.Hint = UI.Label(overlay, "Hint", "", UDim2.fromOffset(700, 24), UDim2.new(0.5, -350, 0.32, 50), 15, UI.Amber)
	parts.Hint.TextStrokeTransparency = 0.5
	local hurt = Instance.new("Frame")
	hurt.Name = "Hurt"
	hurt.Size = UDim2.fromScale(1, 1)
	hurt.BackgroundColor3 = UI.Red
	hurt.BackgroundTransparency = 1
	hurt.BorderSizePixel = 0
	hurt.ZIndex = 0
	hurt.Parent = edges
	parts.Hurt = hurt
end

local function buildHelp()
	local panel = UI.Frame(gui, "HelpPanel", UDim2.fromOffset(400, 372), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	UI.Skin(panel, "Slot", 0.6)
	panel.Visible = false
	panel.ZIndex = 5
	parts.HelpPanel = panel
	UI.Label(panel, "Title", "CAPTAIN'S HANDBOOK", UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 8), 18, UI.Teal)
	parts.HelpText = UI.Label(panel, "Text", "", UDim2.new(1, -36, 0, 176), UDim2.fromOffset(18, 42), 13, nil, Enum.TextXAlignment.Left)
	parts.HelpText.TextYAlignment = Enum.TextYAlignment.Top
	parts.HelpText.TextWrapped = true
	parts.HelpText.LineHeight = 1.25
	local music, effects, speed
	music = UI.Button(panel, "Music", "MUSIC: ON", UDim2.fromOffset(176, 34), UDim2.fromOffset(18, 226), function()
		Sounds.SetMusic(not Sounds.MusicOn)
		music.Text = if Sounds.MusicOn then "MUSIC: ON" else "MUSIC: OFF"
	end)
	effects = UI.Button(panel, "Effects", "SOUND: ON", UDim2.fromOffset(176, 34), UDim2.fromOffset(206, 226), function()
		Sounds.EffectsOn = not Sounds.EffectsOn
		effects.Text = if Sounds.EffectsOn then "SOUND: ON" else "SOUND: OFF"
	end)
	local levels = { 0.6, 0.8, 1, 1.3, 1.7 }
	local level = 3
	speed = UI.Button(panel, "Sensitivity", "AIM SPEED: 3 / 5", UDim2.fromOffset(176, 34), UDim2.fromOffset(18, 268), function()
		level = level % #levels + 1
		Controls.Sensitivity = levels[level]
		speed.Text = "AIM SPEED: " .. level .. " / 5"
	end)
	local auto
	auto = UI.Button(panel, "AutoAim", "AUTO AIM: ON", UDim2.fromOffset(176, 34), UDim2.fromOffset(206, 268), function()
		Controls.AutoAim = not Controls.AutoAim
		auto.Text = if Controls.AutoAim then "AUTO AIM: ON" else "AUTO AIM: OFF"
	end)
	UI.Button(panel, "Leave", "RETURN TO PORT", UDim2.fromOffset(176, 40), UDim2.fromOffset(18, 316), function()
		Hud.ToggleHelp(false)
		if Hud.OnLeave then Hud.OnLeave() end
	end)
	UI.Button(panel, "Resume", "RESUME", UDim2.fromOffset(176, 40), UDim2.fromOffset(206, 316), function() Hud.ToggleHelp(false) end, UI.Teal)
end

local function buildTouch()
	local stick = UI.Frame(gui, "Stick", UDim2.fromOffset(130, 130), UDim2.new(0, 34, 1, -112), Vector2.yAxis, 65)
	stick.BackgroundTransparency = 0.55
	local knob = UI.Frame(stick, "Knob", UDim2.fromOffset(54, 54), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 27)
	knob.BackgroundColor3 = UI.Edge
	parts.Stick = stick
	local active, lookInput, lookAt
	local function moveKnob(position)
		local center = stick.AbsolutePosition + stick.AbsoluteSize / 2
		local offset = (Vector2.new(position.X, position.Y) - center) / (stick.AbsoluteSize.X / 2)
		if offset.Magnitude > 1 then offset = offset.Unit end
		knob.Position = UDim2.fromScale(0.5 + offset.X * 0.38, 0.5 + offset.Y * 0.38)
		Controls.SetTouchMove(if offset.Magnitude < 0.18 then Vector2.zero else Vector2.new(offset.X, -offset.Y))
	end
	-- A button, not the frame: buttons claim the touch, so the camera does not take it too.
	local press = Instance.new("TextButton")
	press.Name = "Press"
	press.Size = UDim2.fromScale(1, 1)
	press.BackgroundTransparency = 1
	press.Text = ""
	press.ZIndex = 3
	press.Parent = stick
	press.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and not active then
			active = input
			moveKnob(input.Position)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.Touch and not processed and input ~= active and not lookInput then
			lookInput, lookAt = input, input.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == active then moveKnob(input.Position)
		elseif input == fireInput then
			local delta = input.Position - fireAt
			fireAt = input.Position
			Controls.Look(Vector2.new(delta.X, delta.Y), 0.006)
		elseif input == lookInput then
			local delta = input.Position - lookAt
			lookAt = input.Position
			Controls.Look(Vector2.new(delta.X, delta.Y), 0.006)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == active then
			active = nil
			knob.Position = UDim2.fromScale(0.5, 0.5)
			Controls.SetTouchMove(Vector2.zero)
		elseif input == fireInput then
			fireInput = nil
			Controls.FireHeld = false
		elseif input == lookInput then lookInput = nil end
	end)
	parts.Zoom = UI.Button(gui, "Zoom", "ZOOM", UDim2.fromOffset(58, 44), UDim2.new(1, -330, 1, -64), function() Controls.SetAiming(not Controls.Aiming) end)
	parts.SpectateButton = UI.Button(gui, "Next", "NEXT SHIP", UDim2.fromOffset(140, 52), UDim2.new(1, -176, 1, -84), function() if Controls.OnSpectate then Controls.OnSpectate() end end)
end

-- Phones get thumb-sized weapon buttons around the lower right corner.
local TOUCH_SLOTS = {
	Cannon = { 92, UDim2.new(1, -146, 1, -106) }, Missile = { 64, UDim2.new(1, -226, 1, -89) }, Torpedo = { 64, UDim2.new(1, -202, 1, -155) },
	Helicopter = { 64, UDim2.new(1, -139, 1, -186) }, Defense = { 64, UDim2.new(1, -72, 1, -164) },
}
local scales = {}
local function layout()
	local size, touch = gui.AbsoluteSize, Controls.IsTouch()
	local scale = math.clamp(math.min(size.Y / 640, size.X / 1110), 0.5, 1.4)
	for _, name in { "Health", "Weapons", "Radar", "Top", "Feed", "HelpPanel", "Stick", "Zoom", "Help" } do
		scales[name] = scales[name] or Instance.new("UIScale", parts[name])
		scales[name].Scale = scale
	end
	parts.HelpPanel.UIScale.Scale = math.clamp(math.min(size.Y / 390, size.X / 420), 0.5, 1.4)
	-- Whatever hangs over the sea grows with the screen as well.
	local unit = UI.Unit()
	for _, name in { "Reticle", "Lead", "Damage", "Note", "ScopeInfo", "ScopePower", "Banner1", "Banner2" } do
		scales[name] = scales[name] or Instance.new("UIScale", parts[name])
		scales[name].Scale = unit
	end
	parts.Damage.Position = UDim2.new(0.5, 150 * unit, 0.5, -92 * unit)
	parts.Note.Position = UDim2.new(0.5, 150 * unit, 0.5, -64 * unit)
	parts.ScopeInfo.Position = UDim2.new(0.88, 12, 0.5, -110 * unit)
	parts.ScopePower.Position = UDim2.new(0.13, -45 * unit, 0.5, -44 * unit)
	parts.Banner.TextSize, parts.Hint.TextSize = 34 * unit, 15 * unit
	parts.LockText.TextSize, parts.LockText.Size = 11 * unit, UDim2.fromOffset(120 * unit, 16 * unit)
	for _, item in parts.Threats do item.Range.TextSize = 12 * unit end
	for _, slot in slots do
		slot.Cooldown.Visible = not touch
		-- Round thumb buttons on phones, framed slots everywhere else.
		slot.Skin.Visible = not touch
		slot.Frame.BackgroundTransparency = if touch then 0.3 else 1
		slot.Frame.UIStroke.Enabled = touch
		slot.Frame.UIStroke.Color = UI.Cyan
		slot.State.TextSize = if touch then 15 else 11
		slot.State.TextStrokeTransparency = if touch then 0.5 else 1
	end
	if touch then
		for _, name in { "Top", "Feed", "Help" } do scales[name].Scale = math.max(scale, 0.78) end
	end
	Hud.TopEdge = 4 + 58 * scales.Top.Scale
	parts.Feed.Position = UDim2.new(1, -14, 0, 24 + 38 * scales.Help.Scale)
	if touch then
		-- A full-screen holder lets the slots sit in the corner; scale is applied to the slots.
		scales.Weapons.Scale = 1
		parts.Weapons.Size, parts.Weapons.Position = UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 1)
		local k = math.clamp(size.Y / 400, 0.8, 1.5)
		for weapon, slot in slots do
			local spot = TOUCH_SLOTS[weapon]
			slot.Frame.Size = UDim2.fromOffset(spot[1] * k, spot[1] * k)
			slot.Frame.Position = UDim2.new(1, spot[2].X.Offset * k, 1, spot[2].Y.Offset * k)
			slot.Icon.Size, slot.Icon.Position = UDim2.fromScale(0.66, 0.66), UDim2.fromScale(0.17, 0.12)
			slot.Key.Visible = false
			slot.Frame.UICorner.CornerRadius = UDim.new(0.5, 0)
		end
		parts.Stick.Position = UDim2.new(0, 26 * k, 1, -26 * k)
		scales.Stick.Scale = k
		parts.Zoom.Position = UDim2.new(1, -278 * k, 1, -140 * k)
		-- Radar and hull move up, out of reach of the thumbs.
		parts.Radar.AnchorPoint, parts.Radar.Position = Vector2.zero, UDim2.fromOffset(10, 56) -- below Roblox's own buttons
		scales.Radar.Scale = math.clamp(size.Y / 700, 0.5, 0.9)
		parts.Seen.Position = UDim2.new(0.5, 0, 1, 12)
		parts.Health.AnchorPoint, parts.Health.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -8)
		scales.Health.Scale = math.clamp(size.Y / 560, 0.6, 0.95)
	else
		parts.Weapons.Size, parts.Weapons.Position = UDim2.fromOffset(460, 92), UDim2.new(0.5, 0, 1, -14)
		for weapon, slot in slots do
			slot.Frame.Size, slot.Frame.Position = slot.Size, slot.Home
			slot.Icon.Size, slot.Icon.Position = UDim2.fromOffset(46, 46), UDim2.new(0.5, -23, 0, 13)
			slot.Key.Visible = true
			slot.Frame.UICorner.CornerRadius = UDim.new(0, 6)
		end
		parts.Radar.AnchorPoint, parts.Radar.Position = Vector2.one, UDim2.new(1, -14, 1, -14)
		parts.Seen.Position = UDim2.new(0.5, 0, 0, -36)
		parts.Health.AnchorPoint, parts.Health.Position = Vector2.yAxis, UDim2.new(0, 14, 1, -14)
		-- Narrow windows: lift the weapon bar over the two corner panels.
		if size.X < 1040 * scale then
			parts.Weapons.Position = UDim2.new(0.5, 0, 1, -14 - 92 * scale)
			scales.Radar.Scale = math.min(scale, 0.62)
		end
	end
	parts.HelpText.Text = if touch
		then "LEFT STICK  glide in any direction\nDRAG  look and aim\nBIG BUTTON  hold to fire the cannons\nZOOM  gun sight\n\nEnemies appear only inside your fleet's radar range, and firing gives a ship away. Face an enemy and your guns lead it for you. Keep facing it until LOCKED, then tap the missile. Defense shoots missiles down faster for four seconds.\nTorpedoes home in as well: turn hard when one is close.\nTap the round button beside the radar to signal your fleet, and the score for both fleets."
		else "WASD  glide        MOUSE  look and aim        TAB  both fleets\nLMB  cannons        RMB  gun sight        WHEEL  zoom\n2 / Q  missiles     3 / E  torpedoes     4 / R  helicopter     5 / F  defense\nZ X C V  signal your fleet: attack, help, rally, nice\n\nEnemies appear only inside your fleet's radar range, and firing gives a ship away. Face an enemy and your guns lead it for you. Keep facing it until LOCKED, then launch missiles. Defense shoots missiles down faster for four seconds.\nTorpedoes home in as well: turn hard when one is close.\nIslands block radar, shells, locks and torpedoes."
end

function Hud.ToggleHelp(open)
	-- Someone who only watches has nothing to look up here; the key takes them back to port.
	if Hud.Watching and open == nil then return Hud.OnLeave() end
	if open == nil then open = not parts.HelpPanel.Visible end
	parts.HelpPanel.Visible = open and gui.Enabled
end
function Hud.HelpOpen() return parts.HelpPanel.Visible end

-- One line of news in the upper right corner. The text may hold rich text tags.
local lines, lineOrder = {}, 0
function Hud.Line(text, color, life)
	local line = UI.Label(parts.Feed, "Line", text, UDim2.fromOffset(300, 22), UDim2.new(), 13, color, Enum.TextXAlignment.Right)
	line.RichText = true
	line.TextStrokeTransparency = 0.6
	lineOrder += 1
	line.LayoutOrder = lineOrder
	table.insert(lines, line)
	if #lines > 6 then table.remove(lines, 1):Destroy() end
	task.delay(life or 5, function()
		local index = table.find(lines, line)
		if index then table.remove(lines, index):Destroy() end
	end)
end

function Hud.Feed(killer, victim, weapon)
	if not victim then return end
	local function color(ship) return if ship and ship.Team == Hud.Team then "#60b2ff" else "#ff6054" end
	Hud.Line(string.format('<font color="%s">%s</font>  <font color="#96b0be">%s</font>  <font color="%s">%s</font>',
		color(killer), if killer then UI.Safe(killer.Name) else "?", LABELS[weapon] or "", color(victim), UI.Safe(victim.Name)), nil, 6)
end

-- A line in the feed when the fleet picks up an enemy; not again for the same ship right away.
local reported = {}
function Hud.Spotted(ship)
	if not Hud.Team or ship.Team == Hud.Team or shared:GetAttribute("Phase") ~= "Battle" then return end
	if os.clock() - (reported[ship.Model] or -100) < 20 then return end
	reported[ship.Model] = os.clock()
	Hud.Line("CONTACT  " .. ship.Config.ClassName, UI.Amber, 4)
	Sounds.Play("LockTick", 0.2, 0.9)
end

-- Running total of a salvo beside the crosshair.
local dealt, dealtUntil, noteUntil = 0, 0, 0
function Hud.Note(text, color)
	parts.Note.Text, parts.Note.TextColor3, noteUntil = text, color or UI.Teal, os.clock() + 1.8
end

function Hud.HitMarker(sunk, damage)
	if os.clock() > dealtUntil then dealt = 0 end
	dealt += damage or 0
	dealtUntil = os.clock() + 2
	parts.DamageText.Text = "DAMAGE  " .. UI.Comma(dealt)
	if sunk then Hud.Note("ENEMY SUNK", UI.Amber) end
	markerUntil = os.clock() + (if sunk then 0.6 else 0.25)
	parts.HitMarker.TextColor3 = if sunk then UI.Red else UI.Amber
end
function Hud.Damaged() hurtUntil = os.clock() + 0.3 end

-- Tags over ships. Only the target spells out its name; everyone else gets a small class tag, and
-- tags that would cover each other are stacked, nearest ship lowest.
local TAG, FULL, MATE = Vector2.new(34, 20), Vector2.new(150, 38), Vector2.new(110, 20)
local function newPlate()
	local frame = UI.Plain(parts.Plates, "Plate", UDim2.fromOffset(TAG.X, TAG.Y), UDim2.new(), Vector2.new(0.5, 1))
	local name = UI.Label(frame, "Name", "", UDim2.new(1, 0, 0, 14), UDim2.new(), 12)
	name.Font = UI.Bold
	name.TextStrokeTransparency = 0.35
	local fill, track = UI.Bar(frame, "Track", UDim2.new(1, 0, 0, 3), UDim2.new(0, 0, 1, -4), UI.Red)
	return { Frame = frame, Name = name, Fill = fill, Track = track, Lift = 0 }
end

local function updatePlates(dt, own, focus)
	local camera = workspace.CurrentCamera
	local list = {}
	for id, ship in ShipView.Ships do
		if ship == own or ship == focus or ship.Health <= 0 or not ship.Visible then continue end
		local point = camera:WorldToViewportPoint(ship.Root.Position + Vector3.yAxis * 6)
		if point.Z <= 0 then continue end
		-- The target is placed first, so its tag never moves; the others make room for it.
		local order, y = point.Z, point.Y - 4
		if ship == Controls.Target then
			-- Above the lock brackets.
			local middle = camera:WorldToViewportPoint(ship.Position + Vector3.yAxis * 3.5)
			order, y = 0, math.min(y, middle.Y - parts.Lock.Size.Y.Offset / 2 - 4)
		end
		table.insert(list, { Id = id, Ship = ship, X = point.X, Y = y, Order = order })
	end
	table.sort(list, function(a, b) return a.Order < b.Order end)
	local center, unit = camera.ViewportSize / 2, UI.Unit()
	local taken, used = {}, {}
	for _, item in list do
		local ship, id = item.Ship, item.Id
		local plate = plates[id]
		if not plate then
			plate = newPlate()
			plates[id] = plate
		end
		used[id] = true
		local friend = ship.Team == Hud.Team
		local mate = UI.Squadmate(ship.Model:GetAttribute("NavalUserId"))
		-- Friends introduce themselves only when looked at directly, and never next to a target.
		-- Squadmates always show their name.
		local full = ship == Controls.Target or (friend and not Controls.Target and math.abs(item.X - center.X) < 34 * unit and math.abs(item.Y - center.Y) < 60 * unit)
		local size = (if full then FULL elseif mate then MATE else TAG) * unit
		local lift, moved = 0, true
		while moved and lift < 160 * unit do
			moved = false
			for _, box in taken do
				if math.abs(item.X - box.X) < (size.X + box.W) / 2 + 3 and item.Y - lift > box.Y - box.H - 2 and item.Y - lift - size.Y < box.Y + 2 then
					lift = item.Y - (box.Y - box.H - 3)
					moved = true
				end
			end
		end
		table.insert(taken, { X = item.X, Y = item.Y - lift, W = size.X, H = size.Y })
		if ship == Controls.Target then
			-- Nothing may sit inside the lock brackets either.
			local lock = parts.Lock.Size.Y.Offset
			table.insert(taken, { X = item.X, Y = item.Y + lock + 4, W = lock, H = lock })
		end
		plate.Lift += (lift - plate.Lift) * (1 - math.exp(-12 * dt))
		local color = if mate then UI.Squad elseif friend then UI.Blue else UI.Red
		plate.Frame.Visible = true
		plate.Frame.Size = UDim2.fromOffset(size.X, size.Y)
		plate.Frame.Position = UDim2.fromOffset(item.X, item.Y - plate.Lift)
		plate.Name.TextColor3 = color
		plate.Name.TextSize = (if full then 14 else 12) * unit
		plate.Name.Size = UDim2.new(1, 0, 0, (if full then 26 else 14) * unit)
		plate.Name.TextTransparency = if friend and not full and not mate then 0.3 else 0
		plate.Name.Text = if full then string.format("%s  %s  %d", ship.Config.Code, ship.Name, (ship.Position - focus.Position).Magnitude) elseif mate then ship.Name else ship.Config.Code
		plate.Track.Size = UDim2.new(1, 0, 0, (if full then 5 else 3) * unit)
		plate.Track.Position = UDim2.new(0, 0, 1, (if full then -10 else -4) * unit)
		plate.Fill.BackgroundColor3 = color
		plate.Fill.Size = UDim2.fromScale(ship.Health / ship.MaxHealth, 1)
	end
	for id, plate in plates do
		if used[id] then continue end
		if ShipView.Ships[id] then
			plate.Frame.Visible = false
		else
			plate.Frame:Destroy()
			plates[id] = nil
		end
	end
end

-- The tag over a ship, while it has one; fleet signals hang their icon on it.
function Hud.Plate(id)
	local plate = plates[id]
	return if plate and plate.Frame.Visible then plate.Frame else nil
end

local ICONS = { "Missile", "Torpedo", "Helicopter", "Helicopter", "Helicopter" }
local NAMES = { "MISSILE", "TORPEDO", "HELO", "STRIKE", "FIGHTER" }
-- A weapon counts as a threat when it hunts this ship, or when a torpedo is simply about to hit it.
local function threatens(shot, own)
	if not own or own.Health <= 0 or shot.Team == own.Team or shot.Code == 3 or shot.Code == 5 then return false end
	if shot.TargetId == own.Id then return true end
	if shot.Code ~= 2 then return false end
	local offset = (own.Position - shot.Position) * Vector3.new(1, 0, 1)
	return offset.Magnitude > 1 and offset.Magnitude < ShipConfig.Torpedo.WarnRange and shot.Direction:Dot(offset.Unit) > 0.86
end

local function blip(key, kind, size, color, offset, rotation, scale)
	local item = blips[key]
	if not item then
		item = UI.Sprite(parts.RadarField, "Blip", kind, UDim2.fromOffset(size, size), UDim2.new(), color, Vector2.new(0.5, 0.5))
		blips[key] = item
	end
	local spot = Vector2.new(offset.X, offset.Z) * scale
	-- Contacts reported by teammates beyond this ship's own radar sit on the rim.
	local limit = RADAR / 2 - 8
	local ship = key:sub(1, 1) == "s"
	item.Visible = ship or spot.Magnitude < limit
	item.ImageTransparency = if spot.Magnitude > limit then 0.45 else 0
	if spot.Magnitude > limit then spot = spot.Unit * limit end
	item.Position = UDim2.new(0.5, spot.X, 0.5, spot.Y)
	item.Rotation = rotation or 0
	item.ImageColor3 = color
	item:SetAttribute("Frame", time())
	return item
end

local function updateRadar(focus)
	local range = focus.Config.RadarRange
	local scale = (RADAR / 2) / range
	parts.RadarRange.Text = range .. " STUDS"
	parts.OwnBlip.Rotation = -math.deg(focus.Yaw)
	parts.Cone.Rotation = -math.deg(Controls.Yaw)
	local islands = ShipView.Islands()
	for index = 1, math.max(#islands, #parts.Islands) do
		local dot = parts.Islands[index]
		if not dot then
			dot = Instance.new("Frame")
			dot.Name = "Island"
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.BackgroundColor3 = Color3.fromRGB(122, 146, 128)
			dot.BackgroundTransparency = 0.35
			dot.BorderSizePixel = 0
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = dot
			dot.Parent = parts.RadarField
			parts.Islands[index] = dot
		end
		local island = islands[index]
		dot.Visible = island ~= nil
		if island then
			local offset = (island.Position - focus.Position) * scale
			dot.Position = UDim2.new(0.5, offset.X, 0.5, offset.Z)
			dot.Size = UDim2.fromOffset(island.Radius * 2 * scale, island.Radius * 2 * scale)
		end
	end
	for id, ship in ShipView.Ships do
		if ship ~= focus and ship.Health > 0 and ship.Visible then
			local color = if UI.Squadmate(ship.Model:GetAttribute("NavalUserId")) then UI.Squad elseif ship.Team == Hud.Team then UI.Teal else UI.Red
			blip("s" .. id, "Ship", 17, color, ship.Position - focus.Position, -math.deg(ship.Yaw), scale)
		end
	end
	for id, shot in ShipView.Projectiles do
		blip("p" .. id, if shot.Code >= 3 then "Helicopter" else "Diamond", if shot.Code >= 3 then 13 else 7,
			if threatens(shot, ShipView.Own) then UI.Pink elseif shot.Team == Hud.Team then UI.Teal else UI.Red, shot.Position - focus.Position, 0, scale)
	end
	for key, item in blips do
		if item:GetAttribute("Frame") ~= time() then
			item:Destroy()
			blips[key] = nil
		end
	end
end

local function project(point)
	local screen, visible = workspace.CurrentCamera:WorldToViewportPoint(point)
	return UDim2.fromOffset(screen.X, screen.Y), visible
end

local function updateWeapons(own, active)
	local now = workspace:GetServerTimeNow()
	local reload = own.Model:GetAttribute("NavalReload") or 1
	for weapon, slot in slots do
		local left = math.max((own.Model:GetAttribute("NavalReady" .. weapon) or 0) - now, 0)
		local total = own.Config[weapon].ReloadTime * reload
		slot.Cooldown.Size = UDim2.fromScale(1, math.clamp(left / total, 0, 1))
		-- On touch the icon fills the button, so only numbers are written over it.
		local touch = Controls.IsTouch()
		local text = if left > 0 then string.format("%.1f", left) elseif touch then "" elseif weapon == "Helicopter" and (own.Config.Helicopter.Count or 0) + (own.Config.Helicopter.Fighters or 0) <= 0 then "NONE" elseif weapon == "Helicopter" and own.Config.Helicopter.Wing then "AIR WING" else LABELS[weapon]
		if weapon == "Defense" and left <= 0 then text = (if touch then "×" else "DEFENSE ") .. (own.Model:GetAttribute("NavalAmmo") or 0) end
		slot.State.Text = text
		slot.State.TextColor3 = if left > 0 then UI.Amber else UI.Teal
		local usable = left <= 0 and (weapon ~= "Missile" or ShipView.LockProgress >= 1)
		slot.Icon.ImageTransparency = if usable then 0 else 0.5
		slot.Skin.ImageColor3 = if usable then Color3.new(1, 1, 1) else Color3.fromRGB(120, 138, 156)
		if left <= 0 and not slot.WasReady and weapon ~= "Cannon" then Sounds.Play("Reloaded", 0.35) end
		slot.WasReady = left <= 0
		if weapon == "Cannon" then
			parts.Reload.Size = UDim2.fromScale(1 - math.clamp(left / total, 0, 1), 1)
			parts.Reload.BackgroundColor3 = if left > 0 then UI.Amber else UI.Teal
		end
	end
end

local wasLocked = false
local function updateLock(own, active)
	local target = Controls.Target
	parts.Lock.Visible, parts.Lead.Visible = false, false
	parts.Scope.Visible = active and Controls.Zoom > 1.6
	parts.Shades.Visible = parts.Scope.Visible
	parts.Outline.Adornee = target and target.Model or nil
	parts.Outline.Enabled = active and target ~= nil
	if not active or not target then
		wasLocked = false
		parts.ScopeInfo.Text = ""
		return
	end
	local progress = if ShipView.LockId == target.Id then ShipView.LockProgress else 0
	local locked = progress >= 1
	local position, visible = project(target.Position + Vector3.yAxis * 3.5)
	parts.Lock.Visible = visible
	parts.Lock.Position = position
	-- The brackets hug the ship as it grows in the gun sight, and close in while locking.
	local camera = workspace.CurrentCamera
	local depth = math.max((target.Position - camera.CFrame.Position).Magnitude, 1)
	local hull = 9 / (2 * depth * math.tan(math.rad(camera.FieldOfView / 2))) * camera.ViewportSize.Y
	local size = math.clamp(hull * 1.25, 46 * UI.Unit(), camera.ViewportSize.Y * 0.5) * (1.5 - 0.5 * progress)
	parts.Lock.Size = UDim2.fromOffset(size, size)
	local color = if locked then UI.Red elseif progress > 0.02 then UI.Amber else UI.Pale
	for _, line in parts.Lock:GetChildren() do if line.Name == "Edge" then line.BackgroundColor3 = color end end
	parts.LockText.Text = if locked then "LOCKED" elseif progress > 0.02 then string.format("LOCKING %d%%", progress * 100) else "TARGET"
	parts.LockText.TextColor3 = color
	if locked and not wasLocked then Sounds.Play("LockDone", 0.4)
	elseif not locked and progress > 0.02 and os.clock() - lastBeep > 0.35 then
		lastBeep = os.clock()
		Sounds.Play("LockTick", 0.18, 1.3)
	end
	wasLocked = locked

	-- Where the shells are going to land: teal when the guns take care of it, amber to aim by hand.
	local _, inside, lead = Controls.Solution("Cannon")
	if inside and lead then
		local spot, shown = project(lead)
		local tone = if Controls.AutoAim then UI.Teal else UI.Amber
		parts.Lead.Visible = shown
		parts.Lead.Position = spot
		parts.Lead.BackgroundColor3, parts.LeadStroke.Color = tone, tone
		parts.Lead.BackgroundTransparency = if Controls.AutoAim then 1 else 0
	end
	local range = (target.Position - own.Position).Magnitude
	parts.ScopeInfo.Text = string.format('<font color="#ff6054"><b>%s</b></font>\nRANGE  %d%s\nHULL  %d%%\nSPEED  %d KTS', target.Config.ClassName, range,
		if inside then "" else "  <font color=\"#ffc969\">TOO FAR</font>", math.ceil(target.Health / target.MaxHealth * 100), target.Velocity.Magnitude)
end

-- Markers over every guided weapon: small green diamonds for friends, red icons for enemies,
-- pink icons with name and distance for the ones hunting this ship.
local function updateShots(own, focus)
	local camera, unit = workspace.CurrentCamera, UI.Unit()
	local pulse = 0.5 + 0.5 * math.sin(time() * 12)
	local dangers = {}
	for id, shot in ShipView.Projectiles do
		local point, shown = camera:WorldToViewportPoint(shot.Position + (if shot.Code == 2 then Vector3.yAxis * 1.5 else Vector3.zero))
		local mark = marks[id]
		if not mark then
			mark = { Icon = UI.Sprite(parts.Shots, "Shot", "Diamond", UDim2.fromOffset(12, 12), UDim2.new(), UI.Teal, Vector2.new(0.5, 0.5)) }
			mark.Text = UI.Label(mark.Icon, "Text", "", UDim2.fromOffset(120 * unit, 14 * unit), UDim2.new(0.5, 0, 1, 2), 11 * unit, UI.Pale)
			mark.Text.AnchorPoint = Vector2.new(0.5, 0)
			mark.Text.Font = UI.Bold
			mark.Text.TextStrokeTransparency = 0.3
			marks[id] = mark
		end
		mark.Seen = time()
		local friend, danger = shot.Team == Hud.Team, threatens(shot, own)
		shot.InView = shown and (shot.Position - camera.CFrame.Position).Magnitude > 12
		mark.Icon.Visible = shot.InView
		mark.Icon.Position = UDim2.fromOffset(point.X, point.Y - (if shot.Code == 2 then 10 * unit else 0))
		local kind = if friend then "Diamond" else ICONS[shot.Code]
		if mark.Kind ~= kind then
			mark.Kind = kind
			UI.SetSprite(mark.Icon, kind)
		end
		local size = (if danger then 26 + 6 * pulse elseif friend then 11 else 18) * unit
		mark.Icon.Size = UDim2.fromOffset(size, size)
		mark.Icon.ImageColor3 = if danger then UI.Pink elseif friend then UI.Teal else UI.Red
		mark.Icon.ImageTransparency = if friend then 0.25 else 0
		mark.Text.Text = ""
		if danger and shot.InView then
			table.insert(dangers, { Text = mark.Text, Name = NAMES[shot.Code], X = point.X, Y = point.Y, Range = (shot.Position - focus.Position).Magnitude })
		end
	end
	-- In a salvo only the closest weapon of each bunch spells out its name and distance.
	table.sort(dangers, function(a, b) return a.Range < b.Range end)
	for index, item in dangers do
		local free = true
		for other = 1, index - 1 do
			local near = dangers[other]
			if near.Labeled and math.abs(near.X - item.X) < 88 * unit and math.abs(near.Y - item.Y) < 34 * unit then free = false end
		end
		item.Labeled = free
		if free then item.Text.Text = string.format("%s  %d", item.Name, item.Range) end
	end
	for id, mark in marks do
		if mark.Seen ~= time() then
			mark.Icon:Destroy()
			marks[id] = nil
		end
	end
end

local function updateWarnings(own)
	local list, count, nearest = {}, { 0, 0, 0 }, { math.huge, math.huge, math.huge }
	for _, shot in ShipView.Projectiles do
		if threatens(shot, own) then
			local range = (shot.Position - own.Position).Magnitude
			table.insert(list, { Shot = shot, Range = range })
			local slot = if shot.Code == 4 then 3 else shot.Code
			count[slot] += 1
			nearest[slot] = math.min(nearest[slot], range)
		end
	end
	table.sort(list, function(a, b) return a.Range < b.Range end)
	Hud.Incoming = count[1] > 0
	local rows = {}
	if count[1] > 0 then table.insert(rows, { string.format("MISSILE INCOMING  ×%d   %d", count[1], nearest[1]), UI.Red }) end
	if count[2] > 0 then table.insert(rows, { string.format(if nearest[2] < 130 then "TORPEDO  ×%d   %d   TURN HARD!" else "TORPEDO  ×%d   %d", count[2], nearest[2]), Color3.fromRGB(255, 128, 48) }) end
	if count[3] > 0 then table.insert(rows, { string.format("AIR STRIKE  ×%d   %d", count[3], nearest[3]), Color3.fromRGB(255, 150, 60) }) end
	if #rows == 0 and ShipView.Threat % 2 == 1 then table.insert(rows, { "ENEMY LOCK", UI.Amber }) end
	local blink, unit = 0.5 + 0.5 * math.sin(time() * 14), UI.Unit()
	for index, banner in parts.Banners do
		local row = rows[index]
		banner.Visible = row ~= nil
		if row then
			banner.Position = UDim2.new(0.5, 0, 0, Hud.WarnTop + 6 + (index - 1) * 40 * unit)
			banner.ImageColor3 = row[2]
			banner.Back.BackgroundColor3 = row[2]:Lerp(UI.Black, if #list > 0 then 0.75 - 0.35 * blink else 0.75)
			banner.ImageTransparency = if #list > 0 then 0.35 * blink else 0.3
			banner.Text.Text = row[1]
		end
	end
	local radius = math.min(130 * unit, workspace.CurrentCamera.ViewportSize.Y * 0.27)
	local shown = {}
	for index, item in parts.Threats do
		-- Weapons already in view carry their own icon; arrows are for the ones that are not.
		local threat = list[index]
		local hidden, angle = threat ~= nil and not threat.Shot.InView, 0
		if hidden then
			-- Arrow around the crosshair pointing at the threat, relative to the view. One arrow, for the
			-- closest weapon, is enough for a whole salvo from the same side.
			local look = CFrame.Angles(0, Controls.Yaw, 0):PointToObjectSpace(threat.Shot.Position - own.Position)
			angle = math.atan2(look.X, -look.Z)
			for _, other in shown do
				if math.cos(other - angle) > 0.93 then hidden = false end
			end
		end
		item.Arrow.Visible, item.Range.Visible = hidden, hidden
		if hidden then
			table.insert(shown, angle)
			local color = if threat.Shot.Code == 1 then UI.Pink else Color3.fromRGB(255, 150, 60)
			local size = (if index == 1 then 32 + 6 * blink else 24) * unit
			item.Arrow.Size = UDim2.fromOffset(size, size)
			item.Arrow.Position = UDim2.new(0.5, math.sin(angle) * radius, 0.5, -math.cos(angle) * radius)
			item.Arrow.Rotation = math.deg(angle)
			item.Arrow.ImageColor3, item.Range.TextColor3 = color, color
			item.Range.Position = UDim2.new(0.5, math.sin(angle) * (radius + 30 * unit), 0.5, -math.cos(angle) * (radius + 26 * unit))
			item.Range.Text = tostring(math.floor(threat.Range))
		end
	end
	local close = if list[1] then math.clamp(1 - list[1].Range / 260, 0, 1) else 0
	parts.Danger.ImageTransparency = 1 - close * (0.35 + 0.35 * blink)
	if list[1] and os.clock() - lastBeep > 0.2 + 0.4 * (1 - close) then
		lastBeep = os.clock()
		Sounds.Play("Alarm", 0.3)
	end
end

-- `focus` is the ship on camera: the player's own, or a teammate while spectating.
function Hud.Update(dt, focus)
	local phase = shared:GetAttribute("Phase")
	local own = ShipView.Own
	Hud.Team = if own then own.Team else ShipView.Team
	local alive = own ~= nil and own.Health > 0
	local active = alive and Controls.Active()
	parts.Reticle.Visible = active
	local touch = Controls.IsTouch()
	parts.Weapons.Visible = alive and (touch or gui.AbsoluteSize.X > 420)
	parts.Stick.Visible, parts.Zoom.Visible = touch and alive, touch and alive
	parts.SpectateButton.Visible = not alive and touch and phase == "Battle"
	parts.Help.Text = (if touch then "" else "H  ") .. (if Hud.Watching then "LEAVE" else "MENU")
	parts.Hurt.BackgroundTransparency = 1 - 0.28 * math.max((hurtUntil - os.clock()) / 0.3, 0)

	local left = (shared:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()
	parts.Timer.Text = UI.Clock(left)
	parts.Timer.TextColor3 = if phase == "Battle" and left < 60 then UI.Red else UI.Pale
	local index = shared:GetAttribute("MapIndex")
	parts.MapName.Text = Hud.MapNames[index] or ""
	local team = Hud.Team or 1
	for side = 1, 2 do
		local list = {}
		for _, ship in ShipView.Ships do
			if (ship.Team == team) == (side == 1) then table.insert(list, ship) end
		end
		table.sort(list, function(a, b) return a.Id < b.Id end)
		for slot, icon in parts.Fleet[side] do
			local ship = list[slot]
			icon.Visible = ship ~= nil
			if ship then
				UI.SetSprite(icon, ship.Class, side == 2)
				local sunk = ship.Health <= 0
				icon.ImageColor3 = if sunk then Color3.fromRGB(86, 100, 114) elseif ship == own then Color3.new(1, 1, 1)
					elseif UI.Squadmate(ship.Model:GetAttribute("NavalUserId")) then UI.Squad elseif side == 1 then UI.Teal else UI.Red
				icon.ImageTransparency = if sunk then 0.55 else 0
			end
		end
	end

	local banner, hint = "", ""
	if phase == "Countdown" then
		-- The fleet list covers the first seconds; see Roster.
		banner = if left > 3 then "" else tostring(math.max(math.ceil(left), 0))
	elseif phase == "Battle" and alive and own.Model:GetAttribute("NavalAuto") then
		banner, hint = "AUTOPILOT", "MOVE OR LOOK AROUND TO TAKE THE HELM"
	elseif phase == "Battle" and Hud.Watching then
		hint = if focus then "WATCHING " .. string.upper(focus.Name) .. (if touch then "" else "   •   SPACE  NEXT SHIP   •   H  LEAVE") else ""
	elseif phase == "Battle" and not alive then
		banner = "SHIP SUNK"
		hint = if focus and focus ~= own then "WATCHING " .. string.upper(focus.Name) .. (if touch then "" else "   •   SPACE  NEXT SHIP") else ""
		if own and own.SunkAt and os.clock() - own.SunkAt > 4 then banner = "" end
	end
	parts.Banner.Text, parts.Hint.Text = banner, hint
	-- Whoever is only watching keeps a clear view: the weapon bar is gone, so there is room below.
	parts.Hint.Position = if alive then UDim2.new(0.5, -350, 0.32, 20 + 30 * UI.Unit()) else UDim2.new(0.5, -350, 1, if touch then -36 - 112 * scales.Health.Scale - 10 * UI.Unit() else -58)

	parts.Health.Visible = focus ~= nil
	parts.Radar.Visible = focus ~= nil
	if focus then
		parts.ShipName.Text = if focus == own then focus.Config.DisplayName else focus.Name
		parts.Speed.Text = string.format("%.0f", focus.Velocity.Magnitude)
		parts.HealthValue.Text = UI.Comma(focus.Health) .. " / " .. UI.Comma(focus.MaxHealth)
		local fraction = focus.Health / focus.MaxHealth
		parts.HullClip.Size = UDim2.fromOffset(150 * math.clamp(fraction, 0, 1), 51)
		if parts.HullClass ~= focus.Class then
			parts.HullClass = focus.Class
			UI.SetSprite(parts.HullBack, focus.Class)
			UI.SetSprite(parts.HullFill, focus.Class)
		end
		parts.HullFill.ImageColor3 = if fraction < 0.3 then UI.Red elseif fraction < 0.6 then UI.Amber else UI.Teal
		updateRadar(focus)
	end
	if focus then
		updatePlates(dt, own, focus)
		updateShots(own, focus)
	end
	parts.Damage.Visible = alive and os.clock() < dealtUntil
	parts.Note.Visible = alive and os.clock() < noteUntil
	local seen = ShipView.Threat >= 2
	parts.Seen.Visible = alive and phase == "Battle"
	parts.SeenText.Text = if seen then "DETECTED" else "HIDDEN"
	parts.Seen.BackgroundColor3 = if seen then UI.Amber else UI.Navy
	parts.SeenText.TextColor3 = if seen then UI.Black else UI.Teal
	parts.SeenIcon.ImageColor3 = parts.SeenText.TextColor3
	parts.Zoom.Text = if Controls.Aiming then "BACK" else "ZOOM"
	parts.ScopePower.Text = string.format("%.0f×", Controls.Zoom)
	if alive then
		updateWeapons(own, active)
		updateWarnings(own)
		local range = if Controls.Target then (Controls.Target.Position - own.Position).Magnitude else Controls.AimDistance
		local far = range and range > own.Config.Cannon.MaxRange
		-- The target's own tag already shows its distance.
		parts.AimInfo.Visible = Controls.Zoom < 1.6 and (far or not Controls.Target)
		parts.AimInfo.Text = if range then string.format("%.0f", range) .. (if far then "  OUT OF RANGE" else "") else "--"
		parts.AimInfo.TextColor3 = if far then UI.Amber else UI.Pale
		parts.HitMarker.Visible = os.clock() < markerUntil
	else
		for _, banner in parts.Banners do banner.Visible = false end
		for _, item in parts.Threats do item.Arrow.Visible, item.Range.Visible = false, false end
		parts.Danger.ImageTransparency = 1
	end
	updateLock(own, active)
end

function Hud.SetVisible(visible)
	gui.Enabled, overlay.Enabled, edges.Enabled = visible, visible, visible
	if not visible then
		parts.HelpPanel.Visible = false
		parts.Outline.Enabled = false
		Hud.Team = nil
		table.clear(reported)
	end
end

function Hud.Start(playerGui, mapNames)
	Hud.MapNames = mapNames
	gui = UI.Screen(playerGui, "AzureNavalBattle", 2)
	overlay = UI.Screen(playerGui, "AzureNavalOverlay", 1)
	edges = UI.Screen(playerGui, "AzureNavalEdges", 0, Enum.ScreenInsets.None)
	buildHealth()
	buildWeapons()
	buildRadar()
	buildTop()
	buildCenter()
	buildHelp()
	buildTouch()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	layout()
	Hud.SetVisible(false)
end

return Hud
