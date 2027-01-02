-- Port screen (ships, upgrades, cosmetics, deploy) and the results screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local MapData = require(shared:WaitForChild("MapData"))
local AssetIds = require(shared:WaitForChild("AssetIds"))
local Rigging = require(shared:WaitForChild("Rigging"))
local UI = require(script.Parent:WaitForChild("UI"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local ShipView = require(script.Parent:WaitForChild("ShipView"))
local RigPose = require(script.Parent:WaitForChild("RigPose"))
local Social = require(script.Parent:WaitForChild("Social"))
local Showroom = require(script.Parent:WaitForChild("Showroom"))

local Menu = { Data = nil, Saved = true, OnWatch = nil, OnLobby = nil }
local player = Players.LocalPlayer
local action
local gui, results
local parts, cards, upgrades, swatches = {}, {}, {}, {}
local viewing -- class on show; may differ from the selected one
local tryPaint, tryWake
local preview, previewKey
local showroomWanted = false -- the player opened the flat preview (it hides itself on pages it cannot show)
local started = os.clock()

local function request(...)
	local ok, good, reason = pcall(action.InvokeServer, action, ...)
	if not ok then good, reason = false, "Connection problem, try again" end
	return good, reason
end

local function notice(text, color, life)
	parts.Notice.Text = text
	parts.Notice.TextColor3 = color or UI.Amber
	parts.NoticeEnds = os.clock() + (life or 3)
end

local function buy(message, ...)
	local good, reason = request(...)
	if good then
		Sounds.Play("Coin", 0.5)
		if message then notice(message, UI.Teal) end
	elseif reason then
		notice(string.upper(reason))
	end
	return good
end

local function dropPreview()
	if not preview then return end
	RigPose.Remove(preview)
	preview:Destroy()
	preview, previewKey = nil, nil
end

-- The flat preview (Showroom) replaces the ocean ship while it is open.
local function syncShowroom()
	local data = Menu.Data
	if showroomWanted and gui.Enabled and data then
		dropPreview()
		Showroom.Show(viewing, tryPaint or data.Paint, tryWake or data.Wake)
	elseif Showroom.IsOpen() then
		Showroom.Hide()
	end
end

-- Player's ship on the water beside the pier.
local function updatePreview()
	if Showroom.IsOpen() then return end
	local data = Menu.Data
	local folder = ReplicatedStorage:FindFirstChild("AzureNavalAvatars")
	local template = folder and folder:FindFirstChild("Avatar_" .. player.UserId)
	if not data or not template then return end
	if not preview and not ShipView.Complete(template) then return end
	local paint, wake = tryPaint or data.Paint, tryWake or data.Wake
	local key = viewing .. paint .. wake
	if previewKey == key and preview and preview.Parent then return end
	previewKey = key
	if preview then
		RigPose.Remove(preview)
		preview:Destroy()
	end
	preview = template:Clone()
	preview.Name = "PortPreview"
	Rigging.Attach(preview, viewing, ShipConfig.Paints[paint].Color, ShipConfig.Wakes[wake].Color)
	preview.Parent = workspace
	local wakeEmitter = preview:FindFirstChild("Wake", true)
	if wakeEmitter then wakeEmitter.Enabled = true end
	RigPose.Add(preview)
end

local function statRow(parent, index, text)
	local y = 62 + index * 24
	UI.Label(parent, text, text, UDim2.fromOffset(80, 18), UDim2.fromOffset(16, y), 11, UI.Dim, Enum.TextXAlignment.Left)
	return UI.Bar(parent, text .. "Bar", UDim2.fromOffset(200, 7), UDim2.fromOffset(98, y + 6), UI.Teal)
end

local STATS = {
	{ "HULL", function(c) return c.MaxHealth / 610000 end },
	{ "SPEED", function(c) return c.FullAheadSpeed / 65 end },
	{ "GUNS", function(c) return #c.Cannon.Muzzles * c.Cannon.Damage / c.Cannon.ReloadTime / 14200 end },
	{ "MISSILES", function(c) return c.Missile.Count * c.Missile.Damage / c.Missile.ReloadTime / 5400 end },
	{ "TORPEDOES", function(c) return c.Torpedo.Count * c.Torpedo.Damage / c.Torpedo.ReloadTime / 8000 end },
	{ "AIR WING", function(c) return c.Helicopter.Count * c.Helicopter.Damage * (if c.Helicopter.Wing then 0.6 else 1) / c.Helicopter.ReloadTime / 467 end },
	{ "DEFENSE", function(c) return c.Defense.Chance / 0.4 end },
}

-- A ship without a decided price cannot be bought: the server refuses it as well.
local function priceText(class)
	return if class.Price then UI.Comma(class.Price) .. " COINS" else "NOT ON SALE"
end

local function refresh()
	local data = Menu.Data
	if not data then return end
	local class = ShipConfig.Classes[viewing]
	parts.Coins.Text = UI.Comma(data.Coins)
	local level = ShipConfig.LevelFromXp(data.Xp)
	local floor, ceiling = ShipConfig.XpForLevel(level), ShipConfig.XpForLevel(level + 1)
	parts.Level.Text = "LEVEL " .. level
	parts.XpBar.Size = UDim2.fromScale((data.Xp - floor) / (ceiling - floor), 1)
	parts.Record.Text = string.format("%d WINS  •  %d BATTLES  •  %d SUNK", data.Wins, data.Battles, data.Kills)
	for name, card in cards do
		local owned = data.Ships[name]
		card.Status.Text = if name == data.Class then "SELECTED" elseif owned then "OWNED" else priceText(ShipConfig.Classes[name])
		card.Status.TextColor3 = if name == data.Class then UI.Teal elseif owned then UI.Pale else UI.Amber
		card.Frame.Skin.ImageColor3 = if name == viewing then Color3.new(1, 1, 1) else Color3.fromRGB(120, 142, 160)
		card.Frame.Silhouette.ImageTransparency = if name == viewing then 0.1 else 0.6
	end
	parts.ShipName.Text = class.DisplayName
	parts.Role.Text = class.Role
	for index, stat in STATS do parts.Stats[index].Size = UDim2.fromScale(math.clamp(stat[2](class), 0.04, 1), 1) end
	local owned = data.Ships[viewing]
	parts.Select.Visible = viewing ~= data.Class
	parts.Select.Text = if owned then "SELECT SHIP" elseif class.Price then "BUY  •  " .. UI.Comma(class.Price) .. " COINS" else "NOT ON SALE YET"
	local levels = data.Upgrades[viewing] or {}
	for track, row in upgrades do
		local value = levels[track] or 0
		for index, pip in row.Pips do pip.BackgroundColor3 = if index <= value then UI.Teal else Color3.fromRGB(38, 62, 80) end
		row.Button.Text = if value >= ShipConfig.UpgradeMax then "MAX" else UI.Comma(ShipConfig.UpgradePrice(value))
		row.Button.Visible = owned == true
	end
	for kind, list in swatches do
		for name, swatch in list do
			local has = data[kind .. "s"][name]
			swatch.Button.UIStroke.Color = if data[kind] == name then UI.Teal else UI.Edge
			swatch.Button.UIStroke.Thickness = if data[kind] == name then 3 else 1
			local item = ShipConfig[kind .. "s"][name]
			swatch.Price.Text = if data[kind] == name then "ON" elseif has then "OWNED" elseif item.Price then tostring(item.Price) else "ROBUX"
		end
	end
	parts.SaveWarning.Visible = not Menu.Saved
	syncShowroom()
	if gui.Enabled then updatePreview() end
end

local compact, page = false, 1
local function showPage(index)
	page = index
	parts.StatPage.Visible = not compact or page == 1
	parts.ShopPage.Visible = not compact or page == 2
	parts.ShopPage.Position = UDim2.fromOffset(0, if compact then -216 else 0)
	for number, tab in parts.Tabs do
		tab.Visible = compact
		tab.BackgroundColor3 = if number == page then UI.Teal else Color3.fromRGB(22, 48, 68)
		tab.TextColor3 = if number == page then UI.Navy else UI.Pale
	end
end

local function buildPort(playerGui, squadRemote)
	gui = UI.Screen(playerGui, "AzureNavalPort", 3)
	Social.Start(gui, playerGui, request, squadRemote)
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.BackgroundTransparency = 1
	logo.Size = UDim2.fromOffset(330, 116)
	logo.Position = UDim2.fromOffset(14, 6)
	logo.ScaleType = Enum.ScaleType.Fit
	logo.Image = "rbxassetid://" .. AssetIds.Images.Logo
	logo.ImageRectOffset, logo.ImageRectSize = AssetIds.LogoRect[1], AssetIds.LogoRect[2]
	logo.Parent = gui
	parts.Logo = logo

	local bar = UI.Frame(gui, "Profile", UDim2.fromOffset(330, 74), UDim2.new(1, -14, 0, 10), Vector2.xAxis)
	UI.Skin(bar, "Slot", 0.4)
	parts.Profile = bar
	parts.Level = UI.Label(bar, "Level", "", UDim2.fromOffset(120, 24), UDim2.fromOffset(14, 6), 16, UI.Teal, Enum.TextXAlignment.Left)
	parts.XpBar = UI.Bar(bar, "Xp", UDim2.fromOffset(150, 6), UDim2.fromOffset(14, 34), UI.Teal)
	parts.Record = UI.Label(bar, "Record", "", UDim2.fromOffset(300, 18), UDim2.fromOffset(14, 48), 11, UI.Dim, Enum.TextXAlignment.Left)
	parts.Coins = UI.Label(bar, "Coins", "", UDim2.fromOffset(130, 28), UDim2.new(1, -144, 0, 6), 22, UI.Amber, Enum.TextXAlignment.Right)
	UI.Label(bar, "CoinsCaption", "COINS", UDim2.fromOffset(130, 14), UDim2.new(1, -144, 0, 32), 10, UI.Dim, Enum.TextXAlignment.Right)

	local list = UI.Plain(gui, "Ships", UDim2.fromOffset(250, 340), UDim2.new(0, 14, 0.5, 30), Vector2.new(0, 0.5))
	parts.Ships = list
	-- Twenty ships do not fit the column: the cards scroll inside it.
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name, scroll.Size, scroll.BackgroundTransparency, scroll.BorderSizePixel = "Scroll", UDim2.fromScale(1, 1), 1, 0
	scroll.CanvasSize, scroll.ScrollBarThickness, scroll.ScrollingDirection = UDim2.fromOffset(0, #ShipConfig.ShipOrder * 86), 4, Enum.ScrollingDirection.Y
	scroll.Parent = list
	for index, name in ShipConfig.ShipOrder do
		local class = ShipConfig.Classes[name]
		local card = UI.Frame(scroll, name, UDim2.fromOffset(250, 76), UDim2.fromOffset(0, (index - 1) * 86))
		UI.Skin(card, "Slot", 0.4)
		UI.Sprite(card, "Silhouette", name, UDim2.fromOffset(92, 31), UDim2.new(1, -12, 1, -10), UI.Cyan, Vector2.one).ImageTransparency = 0.45
		UI.Label(card, "Class", class.ClassName, UDim2.fromOffset(220, 24), UDim2.fromOffset(14, 8), 17, nil, Enum.TextXAlignment.Left)
		UI.Label(card, "Name", class.DisplayName, UDim2.fromOffset(220, 16), UDim2.fromOffset(14, 31), 11, UI.Dim, Enum.TextXAlignment.Left)
		local state = UI.Label(card, "Status", "", UDim2.fromOffset(220, 18), UDim2.fromOffset(14, 51), 12, nil, Enum.TextXAlignment.Left)
		local press = Instance.new("TextButton")
		press.Size = UDim2.fromScale(1, 1)
		press.BackgroundTransparency = 1
		press.Text = ""
		press.Parent = card
		press.Activated:Connect(function()
			UI.Clicked:Fire()
			viewing = name
			if Menu.Data.Ships[name] and Menu.Data.Class ~= name then buy(nil, "Ship", name) end
			refresh()
		end)
		cards[name] = { Frame = card, Status = state }
	end

	local info = UI.Frame(gui, "Info", UDim2.fromOffset(330, 512), UDim2.new(1, -14, 0.5, 40), Vector2.new(1, 0.5))
	UI.Skin(info, "Slot", 0.5)
	parts.Info = info
	parts.ShipName = UI.Label(info, "ShipName", "", UDim2.fromOffset(300, 24), UDim2.fromOffset(16, 10), 17, UI.Teal, Enum.TextXAlignment.Left)
	parts.Role = UI.Label(info, "Role", "", UDim2.fromOffset(300, 18), UDim2.fromOffset(16, 34), 12, UI.Dim, Enum.TextXAlignment.Left)
	parts.View = UI.Button(info, "View", "VIEW", UDim2.fromOffset(64, 24), UDim2.fromOffset(250, 8), function()
		showroomWanted = not showroomWanted
		refresh()
	end)
	parts.View.TextSize = 13
	Showroom.Start(gui, playerGui, function()
		showroomWanted, previewKey = false, nil
		refresh()
	end)
	-- Two pages stacked on a large screen; phones show one at a time so the text stays readable.
	local statPage = UI.Plain(info, "StatPage", UDim2.fromScale(1, 1), UDim2.new())
	local shopPage = UI.Plain(info, "ShopPage", UDim2.fromScale(1, 1), UDim2.new())
	parts.StatPage, parts.ShopPage = statPage, shopPage
	parts.Tabs = {}
	for index, name in { "SHIP", "UPGRADES" } do
		parts.Tabs[index] = UI.Button(info, "Tab" .. index, name, UDim2.fromOffset(145, 34), UDim2.fromOffset(16 + (index - 1) * 153, 300), function() showPage(index) end)
	end
	parts.Stats = {}
	for index, stat in STATS do parts.Stats[index] = statRow(statPage, index - 1, stat[1]) end
	parts.Select = UI.Button(statPage, "Select", "", UDim2.fromOffset(298, 34), UDim2.fromOffset(16, 234), function()
		if buy("NEW SHIP READY", "Ship", viewing) then refresh() end
	end, UI.Amber)
	UI.Label(shopPage, "UpgradeTitle", "UPGRADES", UDim2.fromOffset(200, 18), UDim2.fromOffset(16, 274), 12, UI.Teal, Enum.TextXAlignment.Left)
	for index, track in ShipConfig.UpgradeOrder do
		local y = 294 + (index - 1) * 30
		UI.Label(shopPage, track, ShipConfig.Upgrades[track].Label, UDim2.fromOffset(120, 24), UDim2.fromOffset(16, y), 11, nil, Enum.TextXAlignment.Left)
		local row = { Pips = {} }
		for pip = 1, ShipConfig.UpgradeMax do
			local dot = Instance.new("Frame")
			dot.Size, dot.Position = UDim2.fromOffset(14, 8), UDim2.fromOffset(128 + pip * 18, y + 8)
			dot.BorderSizePixel = 0
			dot.Parent = shopPage
			row.Pips[pip] = dot
		end
		row.Button = UI.Button(shopPage, track .. "Buy", "", UDim2.fromOffset(66, 24), UDim2.fromOffset(248, y), function()
			buy(ShipConfig.Upgrades[track].Text:upper(), "Upgrade", viewing, track)
		end)
		row.Button.TextSize = 12
		upgrades[track] = row
	end
	for row, kind in { "Paint", "Wake" } do
		local y = 386 + (row - 1) * 60
		UI.Label(shopPage, kind .. "Title", if kind == "Paint" then "HULL PAINT" else "WAKE COLOR", UDim2.fromOffset(200, 16), UDim2.fromOffset(16, y), 12, UI.Teal, Enum.TextXAlignment.Left)
		swatches[kind] = {}
		local x = 16
		for _, name in ShipConfig[kind .. "Order"] do
			local item = ShipConfig[kind .. "s"][name]
			if not item.Price and (item.GamePass or 0) <= 0 then continue end
			local button = UI.Button(shopPage, name, "", UDim2.fromOffset(44, 24), UDim2.fromOffset(x, y + 18), function()
				if buy(string.upper(item.Label) .. " APPLIED", kind, name) then
					tryPaint, tryWake = nil, nil
				else
					-- Show it on the ship even when it is not owned yet.
					if kind == "Paint" then tryPaint = name else tryWake = name end
					updatePreview()
				end
			end, item.Color)
			local price = UI.Label(shopPage, name .. "Price", "", UDim2.fromOffset(50, 12), UDim2.fromOffset(x - 3, y + 43), 9, UI.Dim)
			swatches[kind][name] = { Button = button, Price = price }
			x += 50
		end
	end

	-- Back to walking in the harbor lobby (LobbyControl), when the captain has a body there.
	parts.Lobby = UI.Button(gui, "Lobby", "< LOBBY", UDim2.fromOffset(120, 40), UDim2.new(0, 14, 1, -14), function()
		if Menu.OnLobby then Menu.OnLobby() end
	end, UI.Amber)
	parts.Lobby.AnchorPoint = Vector2.new(0, 1)
	parts.Lobby.TextSize = 17

	parts.Deploy = UI.Button(gui, "Deploy", "SET SAIL", UDim2.fromOffset(280, 62), UDim2.new(0.5, 0, 1, -28), function()
		if player:GetAttribute("Queued") then request("Cancel") else request("Deploy") end
	end, UI.Teal)
	parts.Deploy.AnchorPoint = Vector2.new(0.5, 1)
	parts.Deploy.TextSize = 24
	parts.Watch = UI.Button(gui, "Watch", "WATCH", UDim2.fromOffset(86, 62), UDim2.new(), function() if Menu.OnWatch then Menu.OnWatch() end end)
	parts.Watch.AnchorPoint, parts.Watch.Visible = Vector2.yAxis, false
	parts.Status = UI.Label(gui, "Status", "", UDim2.fromOffset(520, 24), UDim2.new(0.5, -260, 1, -114), 14)
	parts.Status.TextStrokeTransparency = 0.6
	parts.Notice = UI.Label(gui, "Notice", "", UDim2.fromOffset(520, 28), UDim2.new(0.5, -260, 1, -146), 16, UI.Amber)
	parts.Notice.TextStrokeTransparency = 0.5
	parts.SaveWarning = UI.Label(gui, "SaveWarning", "PROGRESS IS NOT SAVED HERE", UDim2.fromOffset(520, 14), UDim2.new(0.5, -260, 1, -20), 10, UI.Amber)

	local scaled = {}
	for _, name in { "Logo", "Profile", "Ships", "Info", "Deploy", "Watch" } do scaled[name] = Instance.new("UIScale", parts[name]) end
	local function layout()
		local size = gui.AbsoluteSize
		compact = size.Y < 540
		local scale = if compact then math.clamp(math.min(size.Y / 450, size.X / 800), 0.5, 1.1)
			else math.clamp(math.min(size.Y / 690, size.X / 1080), 0.42, 1.4)
		for _, item in scaled do item.Scale = scale end
		scaled.Deploy.Scale = math.max(scale * (if compact then 0.8 else 1), 0.6)
		-- Roblox's own buttons cover the top left corner, 164 by 58 pixels.
		if compact then
			local middle = (size.X - 344 * scale + 172) / 2
			scaled.Logo.Scale = math.clamp((size.X - 344 * scale - 190) / 330, 0.3, 0.8)
			parts.Logo.AnchorPoint, parts.Logo.Position = Vector2.new(0.5, 0), UDim2.fromOffset(middle, 4)
			parts.Info.Size = UDim2.fromOffset(330, 344)
			parts.Info.AnchorPoint, parts.Info.Position = Vector2.one, UDim2.new(1, -14, 1, -8)
			parts.Ships.AnchorPoint, parts.Ships.Position = Vector2.yAxis, UDim2.new(0, 14, 1, -8)
			Social.Layout((size.X - 140 * scale) / 2, 8 + 116 * scaled.Logo.Scale, scale * 0.8)
		else
			-- The upper left corner belongs to Roblox's chat window.
			scaled.Logo.Scale = scale * 0.8
			parts.Logo.AnchorPoint, parts.Logo.Position = Vector2.new(0.5, 0), UDim2.fromOffset(size.X / 2, 4)
			parts.Info.Size = UDim2.fromOffset(330, 512)
			parts.Info.AnchorPoint, parts.Info.Position = Vector2.new(1, 0.5), UDim2.new(1, -14, 0.5, 44 * scale)
			parts.Ships.AnchorPoint, parts.Ships.Position = Vector2.new(0, 0.5), UDim2.new(0, 14, 0.5, 44 * scale)
			Social.Layout(size.X / 2, 8 + 116 * scaled.Logo.Scale, scale * 0.9)
		end
		parts.Ships.Size = UDim2.fromOffset(if compact then 190 else 250, 334)
		for _, card in cards do card.Frame.Size = UDim2.fromOffset(if compact then 190 else 250, 76) end
		local width = if compact then size.X - 534 * scale - 44 else 520
		local center = if compact then (size.X - 140 * scale) / 2 else size.X / 2
		-- With WATCH beside it the main button gives up a third of its width.
		scaled.Watch.Scale = scaled.Deploy.Scale
		local function buttons()
			local both, unit = parts.Watch.Visible, scaled.Deploy.Scale
			parts.Deploy.Size = UDim2.fromOffset(if both then 186 else 280, 62)
			parts.Deploy.Position = UDim2.new(0, center - (if both then 47 * unit else 0), 1, -28)
			parts.Watch.Position = UDim2.new(0, center + 54 * unit, 1, -28)
		end
		parts.PlaceButtons = buttons
		buttons()
		for name, text in { Status = 14, Notice = 16, SaveWarning = 10 } do
			parts[name].TextSize = text * math.max(scale, 1)
			parts[name].Size = UDim2.fromOffset(width, if name == "SaveWarning" then 14 else 40)
			parts[name].TextWrapped = true
			parts[name].TextYAlignment = Enum.TextYAlignment.Bottom
		end
		parts.Status.Position = UDim2.new(0, center - width / 2, 1, -76 - 62 * scaled.Deploy.Scale)
		parts.Notice.Position = UDim2.new(0, center - width / 2, 1, -96 - 20 * math.max(scale, 1) - 62 * scaled.Deploy.Scale)
		parts.SaveWarning.Position = UDim2.new(0, center - width / 2, 1, -20)
		showPage(page)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end

local function buildResults(playerGui)
	results = UI.Screen(playerGui, "AzureNavalResults", 4)
	results.Enabled = false
	local panel = UI.Frame(results, "Panel", UDim2.fromOffset(640, 500), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	UI.Skin(panel, "Panel", 0.32)
	parts.ResultPanel = panel
	parts.ResultTitle = UI.Label(panel, "Title", "", UDim2.new(1, 0, 0, 52), UDim2.fromOffset(0, 12), 42)
	parts.ResultTitle.Font = UI.Bold
	parts.ResultReason = UI.Label(panel, "Reason", "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 62), 14, UI.Dim)
	parts.ResultRows = UI.Plain(panel, "Rows", UDim2.new(1, -40, 0, 300), UDim2.fromOffset(20, 90))
	parts.ResultCoins = UI.Label(panel, "Coins", "", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 398), 22, UI.Amber)
	UI.Button(panel, "Port", "RETURN TO PORT", UDim2.fromOffset(268, 44), UDim2.fromOffset(44, 428), function() request("Leave") end)
	UI.Button(panel, "Again", "NEXT BATTLE", UDim2.fromOffset(268, 44), UDim2.fromOffset(328, 428), function()
		request("Leave")
		task.wait(0.2)
		request("Deploy")
	end, UI.Teal)
	local scale = Instance.new("UIScale", panel)
	local function layout()
		local size = results.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.Y / 520, size.X / 660), 0.45, 1.4)
	end
	results:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end

-- For someone who went back to port before the battle was over.
function Menu.Report(payload)
	local won, draw = payload.Winner == payload.Team, payload.Winner == 0
	notice(string.format("LAST BATTLE:  %s  •  +%s COINS", if draw then "DRAW" elseif won then "VICTORY" else "DEFEAT", UI.Comma(payload.Coins)),
		if won then UI.Teal else UI.Amber, 7)
	Sounds.Play("Coin", 0.5)
end

function Menu.ShowResults(payload)
	local won, draw = payload.Winner == payload.Team, payload.Winner == 0
	parts.ResultTitle.Text = if draw then "DRAW" elseif won then "VICTORY" else "DEFEAT"
	parts.ResultTitle.TextColor3 = if draw then UI.Amber elseif won then UI.Teal else UI.Red
	parts.ResultReason.Text = payload.Reason
	parts.ResultCoins.Text = "+" .. UI.Comma(payload.Coins) .. " COINS"
	parts.ResultRows:ClearAllChildren()
	local function row(index, cells, color, background, userId)
		local line = UI.Plain(parts.ResultRows, "Row", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, (index - 1) * 33))
		if background then
			line.BackgroundColor3 = background
			line.BackgroundTransparency = 0.82
			UI.SetHead(UI.Head(line, 26, UDim2.fromOffset(6, 2)), userId)
		end
		local x = 34
		for column, width in { 170, 110, 106, 60, 70, 50 } do
			UI.Label(line, "Cell", cells[column], UDim2.fromOffset(width - 10, 30), UDim2.fromOffset(x + 8, 0), if index == 1 then 11 else 14, color, if column == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center).TextTruncate = Enum.TextTruncate.AtEnd
			x += width
		end
	end
	row(1, { "CAPTAIN", "SHIP", "DAMAGE", "SUNK", "ASSISTS", "" }, UI.Dim)
	for index, data in payload.Rows do
		local mine = data.UserId == player.UserId
		row(index + 1, { data.Name, ShipConfig.Classes[data.Class].ClassName, UI.Comma(data.Damage), tostring(data.Kills), tostring(data.Assists), if data.Sunk then "LOST" else "" },
			if mine then UI.Teal elseif UI.Squadmate(data.UserId) then UI.Squad else UI.Pale, if data.Team == payload.Team then UI.Blue else UI.Red, data.UserId)
	end
	results.Enabled = true
	Sounds.Music(if won then "Victory" elseif draw then nil else "Defeat")
end

function Menu.HideResults() results.Enabled = false end
function Menu.ResultsOpen() return results.Enabled end

function Menu.SetVisible(visible)
	if gui.Enabled == visible and Menu.Shown == visible then return end
	Menu.Shown = visible
	gui.Enabled = visible
	if visible then
		viewing = if Menu.Data then Menu.Data.Class else viewing
		tryPaint, tryWake, previewKey, showroomWanted = nil, nil, nil, false
		refresh()
	else
		showroomWanted = false
		Showroom.Hide()
		dropPreview()
	end
end

-- Opened from a lobby kiosk: the wardrobe shows the flat preview.
function Menu.OpenFrom(kind)
	if kind == "Wardrobe" then
		showroomWanted = true
		if compact then showPage(2) end
	end
	if gui.Enabled then refresh() end
end

-- Slow orbit around the ship at the pier, plus the queue text.
function Menu.Update()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 50
	local base = MapData.Port + Vector3.yAxis * 3
	local t = os.clock() - started
	if preview and preview.PrimaryPart then
		local surface = preview:GetAttribute("NavalSurfaceY") or 3
		preview.PrimaryPart.CFrame = CFrame.new(MapData.Port + Vector3.yAxis * (surface + math.sin(t * 1.3) * 0.15))
			* CFrame.Angles(math.sin(t) * 0.015, math.pi - 0.5 + math.sin(t * 0.25) * 0.35, math.sin(t * 0.9) * 0.02)
	end
	local aspect = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local back = if aspect < 1.2 then 24 else 15
	local side = if compact then 1.9 else 0 -- keeps the ship centered between the panels
	if Showroom.IsOpen() then
		-- The flat preview covers the screen: look at empty sky so the sea, its reflections and shadows cost nothing.
		camera.CFrame = CFrame.lookAt(base, base + Vector3.yAxis, Vector3.xAxis)
	else
		camera.CFrame = CFrame.lookAt(base + Vector3.new(side, 1.6, back), base + Vector3.new(side, 0.3, 0))
	end
	local phase, queued = shared:GetAttribute("Phase"), player:GetAttribute("Queued")
	local left = (shared:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()
	-- A ship left behind in this battle is still sailing under a bot; the button leads back to it.
	local back = phase == "Battle" and player:GetAttribute("Berth") == true
	local waiting = 0
	for _, other in Players:GetPlayers() do if other:GetAttribute("Queued") then waiting += 1 end end
	parts.Deploy.Text = if queued then "CANCEL" elseif back then "RETURN TO SHIP" else "SET SAIL"
	parts.Deploy.BackgroundColor3 = if queued then UI.Amber else UI.Teal
	parts.Deploy.Visible = Menu.Data ~= nil
	local watch = phase == "Battle" and Menu.Data ~= nil and left > 5
	if parts.Watch.Visible ~= watch then
		parts.Watch.Visible = watch
		parts.PlaceButtons()
	end
	parts.Status.Text = if not Menu.Data then "PREPARING YOUR SHIP..."
		elseif queued then (if phase == "Queue" then string.format("BATTLE STARTS IN %d%s", math.max(math.ceil(left), 1), if waiting > 1 then "  •  " .. waiting .. " CAPTAINS READY" else "")
			elseif phase == "Battle" or phase == "Results" then "NO FREE SHIP  •  NEXT BATTLE IN " .. UI.Clock(left + (if phase == "Battle" then 14 else 0))
			else "PREPARING THE FLEET...")
		elseif back then "YOUR SHIP IS STILL FIGHTING"
		elseif Social.Awaited() then "YOUR SQUAD IS WAITING FOR YOU"
		elseif phase == "Battle" then (if left > 60 then "BATTLE IN PROGRESS  •  JOIN ANY TIME" else "THIS BATTLE ENDS IN " .. UI.Clock(left))
		elseif phase == "Queue" then string.format("%d CAPTAINS READY  •  BATTLE STARTS IN %d", waiting, math.max(math.ceil(left), 1))
		else "4 V 4 FLEET BATTLE"
	if os.clock() > (parts.NoticeEnds or 0) then parts.Notice.Text = "" end
	if not preview and Menu.Data then updatePreview() end
end

function Menu.Start(playerGui, actionRemote, profileRemote, squadRemote)
	action = actionRemote
	viewing = ShipConfig.DefaultClass
	buildPort(playerGui, squadRemote)
	buildResults(playerGui)
	profileRemote.OnClientEvent:Connect(function(data, saved)
		if not Menu.Data then viewing = data.Class end
		Menu.Data, Menu.Saved = data, saved
		refresh()
	end)
	-- Ask until the profile arrives; it may still be loading on the server.
	task.spawn(function()
		while not Menu.Data do
			request("Hello")
			task.wait(1)
		end
	end)
end

Menu.Request = request
Menu.Notice = notice
return Menu
