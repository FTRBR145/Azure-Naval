-- The captains' wins board in the lobby: one integer per player in an OrderedDataStore keyed "User_<UserId>",
-- read back as the top ten. Where data stores cannot be used (Studio without API access, an outage), the board
-- shows the captains in this server instead.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local UserService = game:GetService("UserService")

local Leaderboards = {}
local STORE_NAME = "AzureNavalWins"
local TOP = 10
local REFRESH = 60 -- seconds between writes and reads; well inside the data store budgets
local store
local written = {} -- [userId] = wins last written
local names = {} -- [userId] = display name

local function key(userId) return "User_" .. userId end

local function lookUp(userIds)
	local missing = {}
	for _, userId in userIds do
		if not names[userId] then table.insert(missing, userId) end
	end
	if #missing == 0 then return end
	local ok, infos = pcall(function() return UserService:GetUserInfosByUserIdsAsync(missing) end)
	if not ok then return end
	for _, info in infos do names[info.Id] = info.DisplayName end
end

local function write(player, data)
	local userId = player.UserId
	if userId <= 0 or written[userId] == data.Wins then return end
	-- Never lower a stored total: a stale session cannot undo wins saved by a newer one.
	local wins = data.Wins
	local ok = pcall(function()
		store:UpdateAsync(key(userId), function(old)
			return math.max(tonumber(old) or 0, wins), { userId }
		end)
	end)
	if ok then written[userId] = wins end
end

local function readTop()
	local ok, page = pcall(function() return store:GetSortedAsync(false, TOP):GetCurrentPage() end)
	if not ok then return nil end
	local rows, ids = {}, {}
	for _, entry in page do
		local userId = tonumber(string.match(entry.key, "^User_(%d+)$"))
		if userId then
			table.insert(rows, { UserId = userId, Wins = entry.value })
			table.insert(ids, userId)
		end
	end
	lookUp(ids)
	for _, row in rows do row.Name = names[row.UserId] or "Captain" end
	return rows
end

local function here(PlayerData)
	local rows = {}
	for _, player in Players:GetPlayers() do
		local data = PlayerData.Get(player)
		if data then table.insert(rows, { UserId = player.UserId, Name = player.DisplayName, Wins = data.Wins }) end
	end
	table.sort(rows, function(a, b) return a.Wins > b.Wins end)
	while #rows > TOP do table.remove(rows) end
	return rows
end

-- onChanged(rows, global) is called after every refresh; rows are { UserId, Name, Wins }, best first.
function Leaderboards.Init(PlayerData, onChanged)
	local ok, result = pcall(function() return DataStoreService:GetOrderedDataStore(STORE_NAME) end)
	store = if ok then result else nil
	local function refresh()
		local rows
		if store then
			for _, player in Players:GetPlayers() do
				local data = PlayerData.Get(player)
				if data and PlayerData.CanSave(player) then write(player, data) end
			end
			rows = readTop()
		end
		if rows and #rows > 0 then
			onChanged(rows, true)
		else
			onChanged(here(PlayerData), false)
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		local data = PlayerData.Get(player)
		if store and data and PlayerData.CanSave(player) then task.spawn(write, player, data) end
	end)
	task.spawn(function()
		task.wait(5)
		while true do
			refresh()
			task.wait(REFRESH)
		end
	end)
end

return Leaderboards
