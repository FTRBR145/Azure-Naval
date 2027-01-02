-- Saved progress, unlocks and cosmetics. A profile that failed to load is never written back.
local AnalyticsService = game:GetService("AnalyticsService")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))

local PlayerData = {}
local VERSION = 1
local LOCK_TIME = 300
local AUTOSAVE = 120
local profiles = {} -- player -> { Data, CanSave }
local remote
local store
if game.GameId ~= 0 then
	local ok, result = pcall(function() return DataStoreService:GetDataStore("AzureNavalProfiles") end)
	if ok then store = result end
end

local function defaults()
	return {
		Version = VERSION, Coins = 0, Xp = 0, Battles = 0, Wins = 0, Kills = 0, Tutorial = false,
		Class = ShipConfig.DefaultClass, Ships = { [ShipConfig.DefaultClass] = true }, Upgrades = {},
		Paint = "Standard", Paints = { Standard = true }, Wake = "Foam", Wakes = { Foam = true },
	}
end

-- Fill gaps and drop anything that no longer exists, so old saves keep working.
local function repair(saved)
	local data = defaults()
	if type(saved) ~= "table" then return data end
	for _, key in { "Coins", "Xp", "Battles", "Wins", "Kills" } do
		local value = saved[key]
		if type(value) == "number" and value == value then data[key] = math.clamp(math.floor(value), 0, 1e9) end
	end
	data.Tutorial = saved.Tutorial == true
	local function owned(list, catalog, into)
		if type(list) ~= "table" then return end
		for name, value in list do if value == true and catalog[name] then into[name] = true end end
	end
	owned(saved.Ships, ShipConfig.Classes, data.Ships)
	owned(saved.Paints, ShipConfig.Paints, data.Paints)
	owned(saved.Wakes, ShipConfig.Wakes, data.Wakes)
	if type(saved.Upgrades) == "table" then
		for class, tracks in saved.Upgrades do
			if ShipConfig.Classes[class] and type(tracks) == "table" then
				data.Upgrades[class] = {}
				for _, track in ShipConfig.UpgradeOrder do
					data.Upgrades[class][track] = math.clamp(math.floor(tonumber(tracks[track]) or 0), 0, ShipConfig.UpgradeMax)
				end
			end
		end
	end
	if data.Ships[saved.Class] then data.Class = saved.Class end
	if data.Paints[saved.Paint] then data.Paint = saved.Paint end
	if data.Wakes[saved.Wake] then data.Wake = saved.Wake end
	return data
end

local function push(player)
	local profile = profiles[player]
	if not profile or not profile.Data then return end
	local data = profile.Data
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		stats.Level.Value = ShipConfig.LevelFromXp(data.Xp)
		stats.Wins.Value = data.Wins
	end
	player:SetAttribute("Ship", data.Class) -- for the captains list in port
	remote:FireClient(player, data, profile.CanSave)
end

local function economy(player, flow, amount, kind, item)
	pcall(function()
		AnalyticsService:LogEconomyEvent(player, flow, "Coins", amount, profiles[player].Data.Coins, kind.Name, item)
	end)
end

local function save(player, release)
	local profile = profiles[player]
	if not store or not profile or not profile.CanSave then return end
	local ok, problem
	for attempt = 1, 3 do
		ok, problem = pcall(function()
			store:UpdateAsync("User_" .. player.UserId, function(old)
				local lock = type(old) == "table" and old.Lock
				-- Another server took the profile over; its copy is newer.
				if lock and lock.Job ~= game.JobId and os.time() - lock.Time < LOCK_TIME then return nil end
				local copy = table.clone(profile.Data)
				copy.Lock = if release then nil else { Job = game.JobId, Time = os.time() }
				return copy, { player.UserId }
			end)
		end)
		if ok then return end
		task.wait(attempt * 2)
	end
	warn("Saving " .. player.Name .. " failed: " .. tostring(problem))
end

local function load(player)
	if not store then return defaults(), false end
	for attempt = 1, 6 do
		local result, held
		local ok, problem = pcall(function()
			store:UpdateAsync("User_" .. player.UserId, function(old)
				held = false
				local lock = type(old) == "table" and old.Lock
				if lock and lock.Job ~= game.JobId and os.time() - lock.Time < LOCK_TIME and attempt < 6 then
					held = true
					return nil
				end
				result = repair(old)
				local copy = table.clone(result)
				copy.Lock = { Job = game.JobId, Time = os.time() }
				return copy, { player.UserId }
			end)
		end)
		if ok and not held and result then return result, true end
		if not ok then warn("Loading " .. player.Name .. " failed: " .. tostring(problem)) end
		if not player.Parent then return defaults(), false end
		task.wait(3)
	end
	return defaults(), false
end

local function grantPasses(player, data)
	for _, catalog in { { ShipConfig.Paints, data.Paints }, { ShipConfig.Wakes, data.Wakes } } do
		for name, item in catalog[1] do
			if item.GamePass and item.GamePass > 0 then
				local ok, owns = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.GamePass) end)
				if ok and owns then catalog[2][name] = true end
			end
		end
	end
end

local function join(player)
	if profiles[player] then return end
	profiles[player] = {}
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, name in { "Level", "Wins" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = folder
	end
	folder.Parent = player
	local data, canSave = load(player)
	grantPasses(player, data)
	if not player.Parent then return end
	profiles[player].Data, profiles[player].CanSave = data, canSave
	push(player)
end

function PlayerData.Init(profileRemote)
	remote = profileRemote
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do task.spawn(join, player) end
	Players.PlayerRemoving:Connect(function(player)
		save(player, true)
		profiles[player] = nil
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _, purchased)
		local profile = profiles[player]
		if purchased and profile and profile.Data then
			grantPasses(player, profile.Data)
			push(player)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player in table.clone(profiles) do task.spawn(save, player, false) end
		end
	end)
	game:BindToClose(function()
		local pending = 0
		for player in table.clone(profiles) do
			pending += 1
			task.spawn(function()
				save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do task.wait(0.1) end
	end)
end

function PlayerData.Get(player)
	local profile = profiles[player]
	return profile and profile.Data
end

-- False while the profile is only defaults (the store failed or was locked): nothing built on it may be written.
function PlayerData.CanSave(player)
	local profile = profiles[player]
	return profile ~= nil and profile.Data ~= nil and profile.CanSave == true
end

function PlayerData.Reward(player, coins, xp, won, kills)
	local data = PlayerData.Get(player)
	if not data then return end
	data.Coins += coins
	data.Xp += xp
	data.Battles += 1
	data.Kills += kills
	if won then data.Wins += 1 end
	push(player)
	economy(player, Enum.AnalyticsEconomyFlowType.Source, coins, Enum.AnalyticsEconomyTransactionType.Gameplay, "Battle")
	task.spawn(save, player, false)
end

local function spend(player, data, price, item)
	if data.Coins < price then return false end
	data.Coins -= price
	if price > 0 then economy(player, Enum.AnalyticsEconomyFlowType.Sink, price, Enum.AnalyticsEconomyTransactionType.Shop, item) end
	return true
end

-- Shop and loadout requests. Each returns true, or false and a short reason.
local actions = {}
function actions.Ship(player, data, name)
	local class = type(name) == "string" and ShipConfig.Classes[name]
	if not class then return false, "Unknown ship" end
	if not data.Ships[name] then
		-- No price has been decided for the new ships: they cannot be bought, and nothing unlocks them yet.
		if not ShipConfig.ForSale(name) then return false, "Not on sale yet" end
		if not spend(player, data, class.Price, name) then return false, "Not enough coins" end
		data.Ships[name] = true
	end
	data.Class = name
	return true
end

function actions.Upgrade(player, data, class, track)
	if type(class) ~= "string" or type(track) ~= "string" or not data.Ships[class] or not ShipConfig.Upgrades[track] then return false, "Unknown upgrade" end
	local levels = data.Upgrades[class] or {}
	local level = levels[track] or 0
	if level >= ShipConfig.UpgradeMax then return false, "Fully upgraded" end
	if not spend(player, data, ShipConfig.UpgradePrice(level), class .. track) then return false, "Not enough coins" end
	levels[track] = level + 1
	data.Upgrades[class] = levels
	return true
end

local function cosmetic(kind, plural)
	return function(player, data, name)
		local item = type(name) == "string" and ShipConfig[plural][name]
		if not item then return false, "Unknown item" end
		if not data[plural][name] then
			if not item.Price then
				if (item.GamePass or 0) <= 0 then return false, "Not available yet" end
				MarketplaceService:PromptGamePassPurchase(player, item.GamePass)
				return false, "Opening purchase"
			end
			if not spend(player, data, item.Price, kind .. name) then return false, "Not enough coins" end
			data[plural][name] = true
		end
		data[kind] = name
		return true
	end
end
actions.Paint = cosmetic("Paint", "Paints")
actions.Wake = cosmetic("Wake", "Wakes")

function actions.Tutorial(player, data, step)
	if type(step) ~= "number" or step ~= math.floor(step) or step < 1 or step > 6 then return false end
	pcall(function() AnalyticsService:LogOnboardingFunnelStepEvent(player, step, "Tutorial" .. step) end)
	if step == 6 then data.Tutorial = true end
	return true
end

function PlayerData.Action(player, name, ...)
	local data = PlayerData.Get(player)
	local action = type(name) == "string" and actions[name]
	if not data or not action then return false, "Not ready" end
	local ok, reason = action(player, data, ...)
	if ok then push(player) end
	return ok, reason
end

function PlayerData.Push(player) push(player) end
PlayerData.Repair = repair

return PlayerData
