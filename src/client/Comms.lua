-- Fleet signals on screen: the buttons, the marks over ships and the lines in the feed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local UI = require(script.Parent:WaitForChild("UI"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local ShipView = require(script.Parent:WaitForChild("ShipView"))
local Controls = require(script.Parent:WaitForChild("Controls"))
local Hud = require(script.Parent:WaitForChild("Hud"))

local Comms = {}
local ORDER = { "Attack", "Help", "Rally", "Nice" }
local LOOK = {
	Attack = { Label = "ATTACK", Line = "ATTACK", Icon = "Attack", Color = UI.Amber, Time = 14 },
	Help = { Label = "HELP", Line = "NEEDS HELP", Icon = "Help", Color = UI.Amber, Time = 14 },
	Rally = { Label = "RALLY", Line = "RALLY ON ME", Icon = "Rally", Color = UI.Teal, Time = 14 },
	Nice = { Label = "NICE", Line = "WELL DONE", Icon = "Nice", Color = UI.Teal, Time = 3 },
	Roger = { Line = "ON IT", Icon = "Check", Color = UI.Teal, Time = 3 },
}
local remote, bar, toggle, layer
local slots = {}
local marks = {} -- ship id -> { Kind, Until, Icon }
local lastSent = 0

local function send(kind)
	local own = ShipView.Own
	if not own or shared:GetAttribute("Phase") ~= "Battle" or os.clock() - lastSent < 1.3 then return end
	if own.Health <= 0 and kind ~= "Nice" then return end
	if kind == "Attack" and not Controls.Target then return Hud.Note("FACE AN ENEMY TO MARK IT", UI.Amber) end
	lastSent = os.clock()
	remote:FireServer(kind, if kind == "Attack" then Controls.Target.Id else 0)
	if toggle.Visible then bar.Visible = false end
end

local function receive(kind, shipId, targetId)
	local look, ship, target = LOOK[kind], ShipView.Ships[shipId], ShipView.Ships[targetId]
	if not look or not ship then return end
	local color = if ship == ShipView.Own then "#ffffff" elseif UI.Squadmate(ship.Model:GetAttribute("NavalUserId")) then "#b2ff5c" else "#60b2ff"
	local text = string.format('<font color="%s">%s</font>  <font color="#%s">%s</font>', color, UI.Safe(ship.Name), look.Color:ToHex(), look.Line)
	if target then text ..= string.format('  <font color="#ff6054">%s %s</font>', target.Config.Code, UI.Safe(target.Name)) end
	Hud.Line(text, nil, 6)
	local id = if kind == "Attack" then targetId else shipId
	-- The own ship needs no mark: the player knows where that is.
	if ship ~= ShipView.Own or kind == "Attack" then
		local mark = marks[id] or {}
		mark.Kind, mark.Until = kind, os.clock() + look.Time
		marks[id] = mark
	end
	Sounds.Play(if kind == "Nice" or kind == "Roger" then "LockTick" else "LockDone", 0.35, if kind == "Help" then 0.8 else 1.15)
end

-- Marks hang on the tag of their ship; when it is off screen they wait at the edge on its side.
function Comms.Update(focus)
	local camera = workspace.CurrentCamera
	local half = camera.ViewportSize / 2
	local pulse, unit = 0.5 + 0.5 * math.sin(time() * 7), UI.Unit()
	for id, mark in marks do
		local ship = ShipView.Ships[id]
		local over = os.clock() > mark.Until or not ship or ship.Health <= 0
		if over or not focus or not ship.Visible then
			if mark.Icon then mark.Icon.Visible = false end
			if over then
				if mark.Icon then mark.Icon:Destroy() end
				marks[id] = nil
			end
			continue
		end
		local look = LOOK[mark.Kind]
		if not mark.Icon then
			mark.Icon = UI.Sprite(layer, "Mark", look.Icon, UDim2.fromOffset(26, 26), UDim2.new(), look.Color, Vector2.new(0.5, 0.5))
			mark.Range = UI.Label(mark.Icon, "Range", "", UDim2.fromOffset(90 * unit, 14 * unit), UDim2.new(0.5, -45 * unit, 1, 0), 11 * unit)
			mark.Range.Font = UI.Bold
			mark.Range.TextStrokeTransparency = 0.3
		end
		UI.SetSprite(mark.Icon, look.Icon)
		mark.Icon.ImageColor3 = look.Color
		local point = camera:WorldToViewportPoint(ship.Root.Position + Vector3.yAxis * 6)
		local spot = Vector2.new(point.X, point.Y) - half
		if point.Z < 0 then spot = Vector2.new(-spot.X, math.abs(spot.Y) + half.Y) end
		spot -= Vector2.new(0, 58 * unit)
		local limit = half - Vector2.new(60, 90) * unit
		local outside = math.max(math.abs(spot.X) / limit.X, math.abs(spot.Y) / limit.Y)
		if outside > 1 then spot /= outside end
		-- Short replies only show over a ship that is in view.
		mark.Icon.Visible = outside <= 1 or look.Time > 5
		local plate = if outside <= 1 then Hud.Plate(id) else nil
		local size = ((if plate then 18 else 26) + (if look.Time > 5 then 5 * pulse else 0)) * unit
		mark.Icon.Size = UDim2.fromOffset(size, size)
		mark.Icon.Parent = plate or layer
		mark.Icon.Position = if plate then UDim2.fromOffset(-14 * unit, plate.Size.Y.Offset * 0.36) else UDim2.fromOffset(half.X + spot.X, half.Y + spot.Y)
		mark.Range.Text = if not plate and look.Time > 5 and ship ~= focus then string.format("%s  %d", look.Label, (ship.Position - focus.Position).Magnitude) else ""
	end
	local steering = ShipView.Own ~= nil and ShipView.Own.Health > 0
	if Controls.IsTouch() then
		toggle.Visible = steering
		bar.Visible = bar.Visible and steering
	else
		toggle.Visible, bar.Visible = false, steering
	end
	local ready = os.clock() - lastSent > 1.3
	for kind, slot in slots do
		local usable = ready and (kind ~= "Attack" or Controls.Target ~= nil)
		slot.Icon.ImageTransparency = if usable then 0 else 0.55
		slot.Label.TextTransparency = if usable then 0 else 0.45
	end
end

-- The signal menu on phones.
function Comms.MenuOpen() return toggle.Visible and bar.Visible end

function Comms.Clear()
	for id, mark in marks do
		if mark.Icon then mark.Icon:Destroy() end
		marks[id] = nil
	end
end

function Comms.Start(playerGui, signalRemote)
	remote = signalRemote
	local gui = playerGui:WaitForChild("AzureNavalBattle")
	layer = UI.Plain(playerGui:WaitForChild("AzureNavalOverlay"), "Marks", UDim2.fromScale(1, 1), UDim2.new())
	bar = UI.Plain(gui, "Signals", UDim2.fromOffset(292, 34), UDim2.new())
	local scale = Instance.new("UIScale", bar)
	for index, kind in ORDER do
		local look = LOOK[kind]
		local slot = UI.Frame(bar, kind, UDim2.fromOffset(70, 34), UDim2.fromOffset((index - 1) * 74, 0), nil, 5)
		slot.BackgroundTransparency = 0.35
		local icon = UI.Sprite(slot, "Icon", look.Icon, UDim2.fromOffset(18, 18), UDim2.fromOffset(6, 8), look.Color)
		local label = UI.Label(slot, "Label", "", UDim2.new(1, -28, 1, 0), UDim2.fromOffset(27, 0), 11, nil, Enum.TextXAlignment.Left)
		local press = Instance.new("TextButton")
		press.Name, press.Size, press.BackgroundTransparency, press.Text = "Press", UDim2.fromScale(1, 1), 1, ""
		press.Parent = slot
		press.Activated:Connect(function() send(kind) end)
		slots[kind] = { Frame = slot, Icon = icon, Label = label }
	end
	-- Phones keep the four signals behind one button.
	toggle = UI.Button(gui, "SignalToggle", "", UDim2.fromOffset(44, 44), UDim2.new(), function() bar.Visible = not bar.Visible end)
	toggle.UICorner.CornerRadius = UDim.new(0.5, 0)
	UI.Sprite(toggle, "Icon", "Chat", UDim2.fromScale(0.62, 0.62), UDim2.fromScale(0.5, 0.5), UI.Pale, Vector2.new(0.5, 0.5))
	local function layout()
		local size, touch = gui.AbsoluteSize, Controls.IsTouch()
		local fit = math.clamp(math.min(size.Y / 640, size.X / 1110), 0.5, 1.4)
		for index, kind in ORDER do
			local slot, width = slots[kind], if touch then 96 else 70
			slot.Frame.Size = UDim2.fromOffset(width, if touch then 44 else 34)
			slot.Frame.Position = if touch then UDim2.fromOffset(0, (index - 1) * 48) else UDim2.fromOffset((index - 1) * (width + 4), 0)
			slot.Icon.Position = UDim2.new(0, 6, 0.5, -9)
			slot.Label.Text = if touch then LOOK[kind].Label else Controls.SignalLabels[kind] .. "  " .. LOOK[kind].Label
			slot.Label.TextSize = if touch then 14 else 11
		end
		if touch then
			-- Right of the radar, which sits below Roblox's own buttons. The signals hang below their
			-- button, clear of the warnings in the middle and of the stick.
			local radar = 10 + 190 * math.clamp(size.Y / 700, 0.5, 0.9)
			toggle.Position = UDim2.fromOffset(radar + 12, 60)
			bar.AnchorPoint, bar.Position, scale.Scale = Vector2.zero, UDim2.fromOffset(radar + 36, 112), math.max(fit, 0.8)
		else
			bar.AnchorPoint, bar.Position, scale.Scale = Vector2.yAxis, UDim2.new(0, 14, 1, -14 - 120 * fit), fit
		end
		bar.Visible = false
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	layout()
	Controls.OnSignal = send
	remote.OnClientEvent:Connect(receive)
end

return Comms
