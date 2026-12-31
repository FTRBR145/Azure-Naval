-- Both fleets on one screen: introduced before the battle, and a scoreboard while it runs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local MapData = require(shared:WaitForChild("MapData"))
local UI = require(script.Parent:WaitForChild("UI"))
local ShipView = require(script.Parent:WaitForChild("ShipView"))
local Controls = require(script.Parent:WaitForChild("Controls"))

local Roster = { Open = false } -- Open: the player asked for the scoreboard
local INTRO_ENDS = 3 -- seconds left on the countdown when the introduction makes room for the ship
local WIDTH, ROW = 424, 56
local gui, panel, scale
local parts, rows = {}, { {}, {} }
local updated = 0

local function buildRow(side, slot)
	local x = if side == 1 then 26 else 34 + WIDTH
	local frame = UI.Frame(panel, "Row", UDim2.fromOffset(WIDTH, ROW - 6), UDim2.fromOffset(x, 82 + (slot - 1) * ROW), nil, 5)
	local row = { Frame = frame, Head = UI.Head(frame, 40, UDim2.fromOffset(6, 5)) }
	row.Name = UI.Label(frame, "Name", "", UDim2.fromOffset(150, 22), UDim2.fromOffset(56, 5), 16, nil, Enum.TextXAlignment.Left)
	row.Name.Font = UI.Bold
	row.Name.TextTruncate = Enum.TextTruncate.AtEnd
	row.Info = UI.Label(frame, "Info", "", UDim2.fromOffset(170, 16), UDim2.fromOffset(56, 28), 11, UI.Dim, Enum.TextXAlignment.Left)
	row.Ship = UI.Sprite(frame, "Ship", "Destroyer", UDim2.fromOffset(112, 38), UDim2.new(1, -8, 0.5, 0), UI.Cyan, Vector2.new(1, 0.5))
	row.Score = UI.Plain(frame, "Score", UDim2.fromOffset(204, ROW - 6), UDim2.new(1, -4, 0, 0), Vector2.xAxis)
	row.Cells = {}
	for index, width in { 96, 52, 56 } do
		row.Cells[index] = UI.Label(row.Score, "Cell", "", UDim2.new(0, width, 1, 0), UDim2.fromOffset(if index == 1 then 0 elseif index == 2 then 96 else 148, 0), 15)
	end
	rows[side][slot] = row
end

local function list(team)
	local ships = {}
	for _, ship in ShipView.Ships do if ship.Team == team then table.insert(ships, ship) end end
	return ships
end

local function fill(row, ship, side, board)
	row.Frame.Visible = ship ~= nil
	if not ship then return end
	local model = ship.Model
	local userId = model:GetAttribute("NavalUserId") or 0
	local captain = userId ~= 0 and Players:GetPlayerByUserId(userId) or nil
	local mine, mate, sunk = ship == ShipView.Own, UI.Squadmate(userId), ship.Health <= 0
	local level = captain and captain:FindFirstChild("leaderstats") and captain.leaderstats:FindFirstChild("Level")
	UI.SetHead(row.Head, userId)
	row.Name.Text = ship.Name
	row.Name.TextColor3 = if sunk then UI.Dim elseif mine then Color3.new(1, 1, 1) elseif mate then UI.Squad else UI.Pale
	row.Info.Text = ship.Config.ClassName .. "  •  " .. (if captain then "LEVEL " .. (if level then level.Value else 1) else "BOT") .. (if mate then "  •  SQUAD" else "")
	row.Info.TextColor3 = if mate then UI.Squad else UI.Dim
	local tone = if side == 1 then UI.Blue else UI.Red
	row.Frame.BackgroundColor3 = tone:Lerp(UI.Navy, if sunk then 0.9 else 0.68)
	row.Frame.BackgroundTransparency = 0.15
	row.Frame.UIStroke.Color = if mine then Color3.new(1, 1, 1) elseif mate then UI.Squad else tone
	row.Frame.UIStroke.Transparency = if mine or mate then 0.1 else 0.7
	row.Ship.Visible, row.Score.Visible = not board, board
	if board then
		row.Cells[1].Text = UI.Comma(model:GetAttribute("NavalDamage") or 0)
		row.Cells[2].Text = tostring(model:GetAttribute("NavalKills") or 0)
		row.Cells[3].Text = if sunk then "LOST" else tostring(model:GetAttribute("NavalAssists") or 0)
		for index, cell in row.Cells do cell.TextColor3 = if sunk then (if index == 3 then UI.Red else UI.Dim) else UI.Pale end
	else
		UI.SetSprite(row.Ship, ship.Class, side == 2)
		row.Ship.ImageColor3 = if side == 1 then UI.Teal else UI.Red
	end
end

-- True while the introduction covers the view.
function Roster.Intro()
	local left = (shared:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow()
	return shared:GetAttribute("Phase") == "Countdown" and left > INTRO_ENDS
end

function Roster.Update(team)
	local intro = Roster.Intro()
	local board = Roster.Open and shared:GetAttribute("Phase") == "Battle"
	local open = intro or board
	if gui.Enabled ~= open then
		gui.Enabled = open
		updated = 0
	end
	if not open or os.clock() - updated < 0.25 then return end
	updated = os.clock()
	local map = MapData.Maps[shared:GetAttribute("MapIndex") or 1]
	parts.Middle.Text = if intro then "VS" else UI.Clock((shared:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow())
	parts.Map.Text = if map and intro then map.Name else ""
	parts.Hint.Text = if intro then "FIND AND SINK THE ENEMY FLEET" elseif Controls.IsTouch() then "TAP TO CLOSE" else ""
	for side = 1, 2 do
		parts.Heads[side].Visible = board
		local ships = list(if side == 1 then team else 3 - team)
		table.sort(ships, function(a, b)
			if board then
				local x, y = a.Model:GetAttribute("NavalDamage") or 0, b.Model:GetAttribute("NavalDamage") or 0
				if x ~= y then return x > y end
			end
			return a.Id < b.Id
		end)
		for slot, row in rows[side] do fill(row, ships[slot], side, board) end
	end
end

function Roster.Hide() gui.Enabled = false end

function Roster.Start(playerGui)
	gui = UI.Screen(playerGui, "AzureNavalRoster", 3)
	gui.Enabled = false
	panel = UI.Frame(gui, "Panel", UDim2.fromOffset(60 + WIDTH * 2, 124 + ROW * ShipConfig.TeamSize), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	UI.Skin(panel, "Panel", 0.24)
	scale = Instance.new("UIScale", panel)
	parts.Heads = {}
	for side, name in { "YOUR FLEET", "ENEMY FLEET" } do
		local x = if side == 1 then 34 else 42 + WIDTH
		local title = UI.Label(panel, "Title", name, UDim2.fromOffset(200, 30), if side == 1 then UDim2.fromOffset(x, 28) else UDim2.new(1, -234, 0, 28), 22,
			if side == 1 then UI.Teal else UI.Red, if side == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right)
		title.Font = UI.Bold
		local heads = UI.Plain(panel, "Heads", UDim2.fromOffset(204, 16), UDim2.fromOffset(x + WIDTH - 216, 62))
		for index, text in { "DAMAGE", "SUNK", "ASSISTS" } do
			UI.Label(heads, text, text, UDim2.fromOffset(if index == 1 then 96 elseif index == 2 then 52 else 56, 16), UDim2.fromOffset(if index == 1 then 0 elseif index == 2 then 96 else 148, 0), 10, UI.Dim)
		end
		parts.Heads[side] = heads
		for slot = 1, ShipConfig.TeamSize do buildRow(side, slot) end
	end
	parts.Middle = UI.Label(panel, "Middle", "VS", UDim2.fromOffset(120, 34), UDim2.new(0.5, 0, 0, 20), 30)
	parts.Middle.AnchorPoint = Vector2.new(0.5, 0)
	parts.Middle.Font = UI.Bold
	parts.Map = UI.Label(panel, "Map", "", UDim2.fromOffset(200, 16), UDim2.new(0.5, 0, 0, 56), 11, UI.Dim)
	parts.Map.AnchorPoint = Vector2.new(0.5, 0)
	parts.Hint = UI.Label(panel, "Hint", "", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 1, -36), 13, UI.Amber)
	-- On phones a tap anywhere on the board closes it.
	local close = Instance.new("TextButton")
	close.Size, close.BackgroundTransparency, close.Text, close.ZIndex = UDim2.fromScale(1, 1), 1, "", 5
	close.Parent = panel
	close.Activated:Connect(function() Roster.Open = false end)
	local function layout()
		local size = gui.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.X / 940, size.Y / 400), 0.4, 1.4)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end

return Roster
