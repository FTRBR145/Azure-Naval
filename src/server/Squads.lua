-- Squads: up to four captains who always sail on the same side. Clients read the "Squad" attribute of
-- each player. Roblox parties and friends who came through an invite are put together without asking.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShipConfig = require(ReplicatedStorage:WaitForChild("AzureNaval"):WaitForChild("ShipConfig"))

local Squads = {}
local INVITE_TIME, REFUSED_TIME = 45, 60
local remote
local nextId = 0
local squads = {} -- player -> { Id, Members }
local invites = {} -- invited player -> inviter -> time it runs out
local refused = {} -- inviter -> invited player -> time until which there is no asking again

local function find(userId)
	for _, player in Players:GetPlayers() do
		if player.UserId == userId then return player end
	end
	return nil
end

local function leave(player)
	local squad = squads[player]
	if not squad then return end
	squads[player] = nil
	player:SetAttribute("Squad", nil)
	table.remove(squad.Members, table.find(squad.Members, player))
	for _, mate in squad.Members do remote:FireClient(mate, "Left", player.DisplayName) end
	-- One captain alone is no squad.
	if #squad.Members == 1 then
		local last = squad.Members[1]
		squads[last] = nil
		last:SetAttribute("Squad", nil)
	end
end

local function full(player)
	return squads[player] ~= nil and #squads[player].Members >= ShipConfig.TeamSize
end

local function join(player, host)
	if squads[player] and squads[player] == squads[host] then return true end
	if full(host) then return false, "That squad is full" end
	leave(player)
	local squad = squads[host]
	if not squad then
		nextId += 1
		squad = { Id = nextId, Members = { host } }
		squads[host] = squad
		host:SetAttribute("Squad", squad.Id)
	end
	for _, mate in squad.Members do remote:FireClient(mate, "Joined", player.DisplayName) end
	remote:FireClient(player, "Entered", host.DisplayName)
	table.insert(squad.Members, player)
	squads[player] = squad
	player:SetAttribute("Squad", squad.Id)
	pcall(function() AnalyticsService:LogCustomEvent(player, "SquadJoined", #squad.Members) end)
	return true
end

local function invite(player, target)
	if not target or target == player then return false, "Captain not found" end
	if squads[target] and squads[target] == squads[player] then return false, "Already in your squad" end
	local now = os.clock()
	-- Asking someone who already asked is a yes.
	if not squads[player] and invites[player] and (invites[player][target] or 0) > now then
		invites[player][target] = nil
		return join(player, target)
	end
	if squads[target] then return false, "Already in another squad" end
	if full(player) then return false, "Your squad is full" end
	if refused[player] and (refused[player][target] or 0) > now then return false, "Not right now" end
	invites[target] = invites[target] or {}
	if (invites[target][player] or 0) > now then return false, "Invite already sent" end
	invites[target][player] = now + INVITE_TIME
	remote:FireClient(target, "Invite", player.UserId, player.DisplayName, INVITE_TIME)
	return true
end

local actions = {}
function actions.SquadInvite(player, userId) return invite(player, find(userId)) end

function actions.SquadAccept(player, userId)
	local host = find(userId)
	if not host or not invites[player] or (invites[player][host] or 0) < os.clock() then return false, "That invite ran out" end
	invites[player][host] = nil
	return join(player, host)
end

function actions.SquadDecline(player, userId)
	local host = find(userId)
	if not host or not invites[player] or not invites[player][host] then return false end
	invites[player][host] = nil
	refused[host] = refused[host] or {}
	refused[host][player] = os.clock() + REFUSED_TIME
	return true
end

function actions.SquadLeave(player)
	leave(player)
	return true
end
Squads.Actions = actions

-- A player's squad, or just the player.
function Squads.Members(player)
	return if squads[player] then squads[player].Members else { player }
end

-- The given players, squad by squad.
function Squads.Groups(players)
	local groups, known = {}, {}
	for _, player in players do
		local squad = squads[player]
		local group = squad and known[squad]
		if not group then
			group = {}
			if squad then known[squad] = group end
			table.insert(groups, group)
		end
		table.insert(group, player)
	end
	return groups
end

-- Who invited this player, from the data Roblox hands over on joining; nil when nobody did.
function Squads.Inviter(data)
	local from = tonumber(string.match(tostring(data.LaunchData or ""), "^squad_(%-?%d+)$")) or data.ReferredByPlayerId
	return if from and from ~= 0 then from else nil
end

local function joinParty(player)
	local party = player.PartyId
	if party == "" then return end
	for _, other in Players:GetPlayers() do
		if other ~= player and other.PartyId == party and join(player, other) then return end
	end
end

local function arrive(player)
	player:GetPropertyChangedSignal("PartyId"):Connect(function() joinParty(player) end)
	joinParty(player)
	-- The invite data can arrive a few seconds after the player.
	for _ = 1, 10 do
		local from = Squads.Inviter(player:GetJoinData())
		if from then
			local host = find(from)
			if not host or host == player or squads[player] then return end
			-- Launch data can be typed into a link by anyone: only a friend walks straight in.
			local ok, friends = pcall(player.IsFriendsWithAsync, player, host.UserId)
			if ok and friends and host.Parent and join(player, host) then return end
			if host.Parent then invite(player, host) end
			return
		end
		task.wait(1)
		if not player.Parent then return end
	end
end

function Squads.Init(squadRemote)
	remote = squadRemote
	Players.PlayerAdded:Connect(arrive)
	for _, player in Players:GetPlayers() do task.spawn(arrive, player) end
	Players.PlayerRemoving:Connect(function(player)
		leave(player)
		invites[player], refused[player] = nil, nil
		for _, list in invites do list[player] = nil end
		for _, list in refused do list[player] = nil end
	end)
end

return Squads
