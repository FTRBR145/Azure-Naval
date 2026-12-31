-- Playing together: the squad strip and the captains list in port, squad invites, inviting friends.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local StarterGui = game:GetService("StarterGui")
local ShipConfig = require(ReplicatedStorage:WaitForChild("AzureNaval"):WaitForChild("ShipConfig"))
local UI = require(script.Parent:WaitForChild("UI"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Social = { OnInfo = nil } -- function(text, color): shows a short message wherever the player is
local player = Players.LocalPlayer
local ROW = 48
local request
local gui, strip, panel, shade, toast
local parts, rows, seats = {}, {}, {}
local friends = {} -- UserId -> on the friends list
local asked = {} -- UserId -> when an invite went out
local pending = {} -- open invites to this player: { UserId, Name, From, Until }
local updated = 0

local function info(text, color) if Social.OnInfo then Social.OnInfo(string.upper(text), color) end end

local function ask(name, ...)
	local good, reason = request(name, ...)
	if not good and reason then info(reason, UI.Amber) end
	return good
end

local function state(other)
	if other:GetAttribute("InBattle") then return "IN BATTLE", UI.Amber end
	if other:GetAttribute("Queued") then return "READY", UI.Teal end
	return "IN PORT", UI.Dim
end

local function level(other)
	local stats = other:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Level")
	return if value then math.max(value.Value, 1) else 1
end

local function invited(userId)
	for index, item in pending do if item.UserId == userId then return index end end
	return nil
end

-- Yes or no to the invite on screen, or to the one from `userId`.
function Social.Answer(yes, userId)
	local index = if userId then invited(userId) else 1
	local item = index and table.remove(pending, index)
	if not item then return end
	updated = 0
	ask(if yes then "SquadAccept" else "SquadDecline", item.UserId)
end

local function press(other)
	local userId = other.UserId
	if invited(userId) then return Social.Answer(true, userId) end
	if ask("SquadInvite", userId) then
		asked[userId] = os.clock()
		info("INVITE SENT TO " .. other.DisplayName, UI.Teal)
	end
	updated = 0
end

-- Roblox's own window for inviting friends into this server. Whoever comes in through it is put into
-- this player's squad; see Squads on the server.
local function inviteFriends()
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if not ok or not can then return info("INVITES ARE NOT AVAILABLE HERE", UI.Amber) end
	local options = Instance.new("ExperienceInviteOptions")
	options.PromptMessage = "Friends you invite join your squad"
	options.LaunchData = "squad_" .. player.UserId
	if not pcall(SocialService.PromptGameInvite, SocialService, player, options) then info("COULD NOT OPEN THE INVITE WINDOW", UI.Amber) end
end

-- The list of captains in this server.
function Social.Open(on)
	panel.Visible, shade.Visible = on, on
	updated = 0
end

local function buildStrip()
	strip = UI.Frame(gui, "Squad", UDim2.fromOffset(300, 86), UDim2.new(0.5, 0, 0, 10), Vector2.new(0.5, 0))
	UI.Skin(strip, "Slot", 0.4)
	parts.Caption = UI.Label(strip, "Caption", "YOUR SQUAD", UDim2.fromOffset(130, 16), UDim2.fromOffset(16, 9), 12, UI.Squad, Enum.TextXAlignment.Left)
	parts.Count = UI.Label(strip, "Count", "", UDim2.fromOffset(150, 16), UDim2.new(1, -166, 0, 9), 12, UI.Dim, Enum.TextXAlignment.Right)
	for index = 1, ShipConfig.TeamSize do
		local head = UI.Head(strip, 46, UDim2.fromOffset(16 + (index - 1) * 56, 30))
		local plus = UI.Sprite(head, "Plus", "Plus", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UI.Dim, Vector2.new(0.5, 0.5))
		local dot = UI.Frame(head, "State", UDim2.fromOffset(13, 13), UDim2.fromScale(1, 1), Vector2.one, 7)
		dot.BackgroundTransparency = 0
		seats[index] = { Head = head, Plus = plus, Dot = dot }
	end
	local list = UI.Button(strip, "List", "", UDim2.fromOffset(46, 46), UDim2.fromOffset(240, 30), function() Social.Open(not panel.Visible) end)
	UI.Sprite(list, "Icon", "Squad", UDim2.fromScale(0.74, 0.74), UDim2.fromScale(0.5, 0.5), UI.Pale, Vector2.new(0.5, 0.5))
	-- The whole strip opens the list.
	local cover = Instance.new("TextButton")
	cover.Name, cover.Size, cover.BackgroundTransparency, cover.Text, cover.ZIndex = "Open", UDim2.fromScale(1, 1), 1, "", 3
	cover.Parent = strip
	cover.Activated:Connect(function()
		UI.Clicked:Fire()
		Social.Open(not panel.Visible)
	end)
	parts.StripScale = Instance.new("UIScale", strip)
end

local function buildPanel()
	shade = Instance.new("TextButton")
	shade.Name, shade.Size, shade.Text, shade.ZIndex = "Shade", UDim2.fromScale(1, 1), "", 9
	shade.BackgroundColor3, shade.BackgroundTransparency, shade.BorderSizePixel = UI.Black, 0.45, 0
	shade.AutoButtonColor, shade.Visible = false, false
	shade.Parent = gui
	shade.Activated:Connect(function() Social.Open(false) end)
	panel = UI.Frame(gui, "Captains", UDim2.fromOffset(440, 460), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	UI.Skin(panel, "Slot", 0.6)
	panel.Active, panel.Visible, panel.ZIndex = true, false, 10
	panel.BackgroundTransparency = 0.04
	parts.PanelScale = Instance.new("UIScale", panel)
	local title = UI.Label(panel, "Title", "CAPTAINS IN THIS SERVER", UDim2.fromOffset(330, 26), UDim2.fromOffset(20, 14), 18, UI.Teal, Enum.TextXAlignment.Left)
	title.Font = UI.Bold
	parts.Tip = UI.Label(panel, "Tip", "SQUADMATES ALWAYS SAIL ON YOUR SIDE", UDim2.fromOffset(330, 16), UDim2.fromOffset(20, 40), 11, UI.Dim, Enum.TextXAlignment.Left)
	local close = UI.Button(panel, "Close", "", UDim2.fromOffset(38, 38), UDim2.new(1, -54, 0, 14), function() Social.Open(false) end)
	UI.Sprite(close, "Icon", "Cross", UDim2.fromScale(0.6, 0.6), UDim2.fromScale(0.5, 0.5), UI.Pale, Vector2.new(0.5, 0.5))
	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.Size, list.Position = UDim2.new(1, -32, 0, 322), UDim2.fromOffset(16, 66)
	list.BackgroundTransparency, list.BorderSizePixel, list.ScrollBarThickness = 1, 0, 4
	list.ScrollBarImageColor3 = UI.Cyan
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	parts.List = list
	parts.Empty = UI.Label(panel, "Empty", "NOBODY ELSE IS HERE YET\n\nINVITE YOUR FRIENDS: THEY JOIN THIS SERVER\nAND YOUR SQUAD", UDim2.new(1, -40, 0, 120), UDim2.fromOffset(20, 150), 14, UI.Dim)
	parts.Friends = UI.Button(panel, "Friends", "INVITE FRIENDS", UDim2.fromOffset(262, 46), UDim2.new(0, 20, 1, -62), inviteFriends, UI.Teal)
	parts.Quit = UI.Button(panel, "Quit", "LEAVE SQUAD", UDim2.fromOffset(130, 46), UDim2.new(1, -150, 1, -62), function()
		ask("SquadLeave")
		updated = 0
	end)
end

local function row(index)
	if rows[index] then return rows[index] end
	local frame = UI.Frame(parts.List, "Captain", UDim2.new(1, -8, 0, ROW - 6), UDim2.fromOffset(0, (index - 1) * ROW), nil, 5)
	frame.BackgroundTransparency = 0.45
	local item = { Frame = frame, Head = UI.Head(frame, 34, UDim2.fromOffset(6, 4)) }
	item.Name = UI.Label(frame, "Name", "", UDim2.fromOffset(210, 20), UDim2.fromOffset(50, 3), 14, nil, Enum.TextXAlignment.Left)
	item.Name.TextTruncate = Enum.TextTruncate.AtEnd
	item.Info = UI.Label(frame, "Info", "", UDim2.fromOffset(230, 16), UDim2.fromOffset(50, 22), 11, UI.Dim, Enum.TextXAlignment.Left)
	item.Info.RichText = true
	item.Button = UI.Button(frame, "Ask", "", UDim2.fromOffset(104, 32), UDim2.new(1, -110, 0, 5), function()
		if item.Player and item.Player.Parent then press(item.Player) end
	end)
	item.Button.TextSize = 13
	rows[index] = item
	return item
end

local function refreshPanel(others)
	parts.Empty.Visible = #others == 0
	parts.Quit.Visible = player:GetAttribute("Squad") ~= nil
	parts.Friends.Size = UDim2.fromOffset(if parts.Quit.Visible then 262 else 400, 46)
	parts.List.CanvasSize = UDim2.fromOffset(0, #others * ROW)
	local mine = player:GetAttribute("Squad")
	for index = 1, math.max(#others, #rows) do
		local item, other = row(index), others[index]
		item.Frame.Visible, item.Player = other ~= nil, other
		if not other then continue end
		local userId, theirs = other.UserId, other:GetAttribute("Squad")
		local mate = mine ~= nil and theirs == mine
		local text, color = state(other)
		local class = ShipConfig.Classes[other:GetAttribute("Ship")]
		UI.SetHead(item.Head, userId)
		item.Name.Text = other.DisplayName
		item.Name.TextColor3 = if mate then UI.Squad else UI.Pale
		item.Info.Text = string.format('<font color="#%s">%s</font>  •  LEVEL %d%s%s', color:ToHex(), text, level(other),
			if class then "  •  " .. class.ClassName else "", if friends[userId] then '  •  <font color="#60e8ff">FRIEND</font>' else "")
		local label, usable = "+  SQUAD", true
		if mate then label, usable = "SQUADMATE", false
		elseif invited(userId) then label = "JOIN"
		elseif theirs then label, usable = "IN A SQUAD", false
		elseif os.clock() - (asked[userId] or -100) < 45 then label, usable = "INVITED", false end
		item.Button.Text = label
		item.Button.Active, item.Button.AutoButtonColor = usable, usable
		item.Button.BackgroundColor3 = if not usable then UI.Navy elseif label == "JOIN" then UI.Squad else Color3.fromRGB(22, 48, 68)
		item.Button.TextColor3 = if mate then UI.Squad elseif not usable then UI.Dim elseif label == "JOIN" then UI.Navy else UI.Pale
	end
end

local function refresh()
	local squad = player:GetAttribute("Squad")
	local members, others = { player }, {}
	for _, other in Players:GetPlayers() do
		if other == player then continue end
		table.insert(others, other)
		if squad and other:GetAttribute("Squad") == squad then table.insert(members, other) end
		if friends[other.UserId] == nil then
			friends[other.UserId] = false
			task.spawn(function()
				local ok, yes = pcall(player.IsFriendsWithAsync, player, other.UserId)
				friends[other.UserId] = ok and yes
			end)
		end
	end
	local function rank(other)
		return if squad and other:GetAttribute("Squad") == squad then 0 elseif friends[other.UserId] then 1 else 2
	end
	table.sort(others, function(a, b)
		local x, y = rank(a), rank(b)
		return if x ~= y then x < y else a.DisplayName:lower() < b.DisplayName:lower()
	end)
	parts.Count.Text = if #others == 0 then "INVITE FRIENDS" else string.format("%d CAPTAINS HERE", #others + 1)
	for index, seat in seats do
		local member = members[index]
		seat.Plus.Visible = member == nil
		seat.Head.Icon.Visible, seat.Head.Photo.Visible, seat.Dot.Visible = member ~= nil, member ~= nil, member ~= nil
		seat.Head.UIStroke.Color = if member and squad then UI.Squad else UI.Edge
		if member then
			local _, color = state(member)
			UI.SetHead(seat.Head, member.UserId)
			seat.Dot.BackgroundColor3 = color
		end
	end
	if panel.Visible then refreshPanel(others) end
end

-- One of the squad is waiting in the queue while this player is not.
function Social.Awaited()
	local squad = player:GetAttribute("Squad")
	if not squad then return false end
	for _, other in Players:GetPlayers() do
		if other ~= player and other:GetAttribute("Squad") == squad and (other:GetAttribute("Queued") or other:GetAttribute("InBattle")) then return true end
	end
	return false
end

local function buildToast(playerGui)
	local screen = UI.Screen(playerGui, "AzureNavalSocial", 6)
	toast = UI.Frame(screen, "Invite", UDim2.fromOffset(340, 104), UDim2.new(), Vector2.zero)
	toast.BackgroundTransparency = 0.08
	toast.UIStroke.Color, toast.UIStroke.Transparency = UI.Squad, 0.1
	toast.Visible = false
	parts.ToastHead = UI.Head(toast, 42, UDim2.fromOffset(12, 10))
	parts.ToastName = UI.Label(toast, "Name", "", UDim2.fromOffset(268, 22), UDim2.fromOffset(64, 9), 16, UI.Squad, Enum.TextXAlignment.Left)
	parts.ToastName.TextTruncate = Enum.TextTruncate.AtEnd
	UI.Label(toast, "Text", "INVITES YOU TO A SQUAD", UDim2.fromOffset(268, 18), UDim2.fromOffset(64, 31), 12, nil, Enum.TextXAlignment.Left)
	parts.Yes = UI.Button(toast, "Yes", "", UDim2.fromOffset(152, 34), UDim2.fromOffset(12, 60), function() Social.Answer(true) end, UI.Squad)
	parts.No = UI.Button(toast, "No", "", UDim2.fromOffset(152, 34), UDim2.fromOffset(176, 60), function() Social.Answer(false) end)
	parts.ToastTime = UI.Bar(toast, "Time", UDim2.new(1, -24, 0, 3), UDim2.new(0, 12, 1, -6), UI.Squad)
	parts.ToastScale = Instance.new("UIScale", toast)
end

-- Runs every frame, in port and in battle. `covered`: something else needs the place of the invite.
function Social.Update(inBattle, touch, covered)
	while pending[1] and os.clock() > pending[1].Until do table.remove(pending, 1) end
	local item = pending[1]
	toast.Visible = item ~= nil and not covered
	if item then
		local size = workspace.CurrentCamera.ViewportSize
		parts.ToastScale.Scale = math.clamp(math.min(size.X / 1200, size.Y / 620), 0.68, 1.4)
		-- Beside the fight in battle, under the squad strip in port.
		toast.AnchorPoint = if inBattle then Vector2.new(0, 0.5) else Vector2.new(0.5, 0.5)
		toast.Position = if inBattle then UDim2.new(0, 14, if touch then 0.5 else 0.44, 0) else UDim2.new(0, parts.Center, 0.55, 0)
		UI.SetHead(parts.ToastHead, item.UserId)
		parts.ToastName.Text = item.Name
		parts.Yes.Text = if touch then "JOIN" else "Y   JOIN"
		parts.No.Text = if touch then "NOT NOW" else "N   NOT NOW"
		parts.ToastTime.Size = UDim2.fromScale(math.clamp((item.Until - os.clock()) / item.Time, 0, 1), 1)
	end
	if inBattle and panel.Visible then Social.Open(false) end
	if os.clock() - updated < 0.3 then return end
	updated = os.clock()
	if not inBattle then refresh() end
end

-- `x`, `y` and `scale` for the strip come from the port layout.
function Social.Layout(x, y, scale)
	strip.Position = UDim2.fromOffset(x, y)
	parts.Center, parts.StripScale.Scale = x, scale
	local size = gui.AbsoluteSize
	parts.PanelScale.Scale = math.clamp(math.min(size.X / 470, size.Y / 480), 0.5, 1.4)
end

function Social.Start(portGui, playerGui, requestAction, squadRemote)
	gui, request = portGui, requestAction
	buildStrip()
	buildPanel()
	buildToast(playerGui)
	squadRemote.OnClientEvent:Connect(function(event, a, b, c)
		updated = 0
		if event == "Invite" then
			-- Nobody blocked on Roblox gets through.
			local ok, blocked = pcall(StarterGui.GetCore, StarterGui, "GetBlockedUserIds")
			if ok and type(blocked) == "table" and table.find(blocked, a) then return end
			if invited(a) then table.remove(pending, invited(a)) end
			table.insert(pending, { UserId = a, Name = b, Time = c, Until = os.clock() + c })
			Sounds.Play("LockDone", 0.35, 1.2)
		elseif event == "Joined" then info(a .. " joined your squad", UI.Squad) Sounds.Play("Coin", 0.35)
		elseif event == "Entered" then info("You sail with " .. a .. " now", UI.Squad) Sounds.Play("Coin", 0.35)
		elseif event == "Left" then info(a .. " left your squad", UI.Amber) end
	end)
	Players.PlayerRemoving:Connect(function(other)
		if invited(other.UserId) then table.remove(pending, invited(other.UserId)) end
	end)
end

return Social
