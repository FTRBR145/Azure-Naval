-- Rounds: queue, countdown, battle, results. Four ships a side; squads stay together and bots fill
-- every empty place.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local MapData = require(shared:WaitForChild("MapData"))
local World = require(script.Parent:WaitForChild("World"))
local Ships = require(script.Parent:WaitForChild("Ships"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))
local Bots = require(script.Parent:WaitForChild("Bots"))
local Avatars = require(script.Parent:WaitForChild("Avatars"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Squads = require(script.Parent:WaitForChild("Squads"))

local Match = {}
Match.Times = { Queue = 10, Countdown = 8, Battle = 300, Results = 14, NoHumans = 20 }

local random = Random.new()
local status = shared -- phase, clock and team counts are attributes on this folder
local remote
local ready = {} -- players waiting for a place
local records = {} -- player -> { Ship, Class, Left } for the current round
local berths = {} -- UserId -> the ship that captain took into this round, to return to after leaving
local startedAt = 0
local sides = {} -- Team objects; they give each fleet its own chat channel
local mapIndex = 0
local skill = "Recruit"
local crewNumber = 0

local function setPhase(name, duration)
	status:SetAttribute("Phase", name)
	status:SetAttribute("EndsAt", if duration then workspace:GetServerTimeNow() + duration else 0)
end

local function wait(duration, done)
	local finish = os.clock() + duration
	while os.clock() < finish do
		if done and done() then return end
		task.wait(0.1)
	end
end

-- The avatar has to be there too, so that nobody's slow loading ever holds up a battle.
local function isReady(player)
	return ready[player] and player.Parent and player.Presence == Enum.PlayerPresence.Connected
		and PlayerData.Get(player) ~= nil and Avatars.Ready(player)
end

local function readyPlayers()
	local list = {}
	for player in ready do
		if not player.Parent then ready[player] = nil elseif isReady(player) then table.insert(list, player) end
	end
	return list
end

local function spawnPoint(team, slot)
	local side = if team == 1 then 1 else -1
	local x = (slot - (ShipConfig.TeamSize + 1) / 2) * MapData.SpawnGap
	return Vector3.new(x * side, 0, MapData.SpawnZ * side), if team == 1 then 0 else math.pi
end

local function seat(player, ship)
	records[player] = { Ship = ship, Class = ship.Class }
	berths[player.UserId] = ship
	ready[player] = nil
	player.Team = sides[ship.Team]
	player:SetAttribute("InBattle", true)
	player:SetAttribute("Queued", false)
end

local function createPlayerShip(player, team, position, yaw, fraction)
	local data = PlayerData.Get(player)
	local template = Avatars.Load(player)
	if not data or not template then return nil end
	local ship = Ships.Create({
		Model = template:Clone(), Class = data.Class, Upgrades = data.Upgrades[data.Class], Paint = data.Paint, Wake = data.Wake,
		Team = team, Name = player.DisplayName, Player = player, Position = position, Yaw = yaw, HealthFraction = fraction,
	})
	seat(player, ship)
	return ship
end

-- Someone who left or lost the connection finds a bot at the helm of their ship and takes over again.
local function returnToBerth(player)
	local ship = berths[player.UserId]
	if not Ships.Alive(ship) or ship.Player then return false end
	Ships.Captain(ship, player, nil)
	seat(player, ship)
	return true
end

local function createBotShip(team, position, yaw, class)
	crewNumber += 1
	return Ships.Create({
		Model = Avatars.Crew(crewNumber), Class = class, Team = team,
		Name = Bots.Names[(crewNumber - 1) % #Bots.Names + 1], Bot = Bots.New(skill), Position = position, Yaw = yaw,
	})
end

local function counts()
	local alive, health, humans = { 0, 0 }, { 0, 0 }, 0
	for _, ship in Ships.List do
		if ship.Health > 0 then
			alive[ship.Team] += 1
			health[ship.Team] += ship.Health / ship.MaxHealth
			if ship.Player then humans += 1 end
		end
	end
	return alive, health, humans
end

local function publishCounts()
	local alive, health, humans = counts()
	status:SetAttribute("Alive1", alive[1])
	status:SetAttribute("Alive2", alive[2])
	-- The port offers the way back to a ship that is still afloat.
	for _, player in Players:GetPlayers() do
		local ship = berths[player.UserId]
		player:SetAttribute("Berth", if Ships.Alive(ship) and not ship.Player then true else nil)
	end
	return alive, health, humans
end

-- For the scoreboard on every screen.
local function publishScores()
	for _, ship in Ships.List do
		for name, value in ship.Stats do ship.Model:SetAttribute("Naval" .. name, value) end
	end
end

local function experience(player)
	return math.min(ShipConfig.LevelFromXp(PlayerData.Get(player).Xp), 30)
end

-- Seats for both sides. Squads stay whole; of all ways to split the groups, take the one with the most
-- even sides, then the one with the closest experience.
function Match.Divide(players)
	local size, groups = ShipConfig.TeamSize, Squads.Groups(players)
	random:Shuffle(groups)
	while true do
		local best, bestScore = nil, math.huge
		for mask = 0, 2 ^ #groups - 1 do
			local count, level = { 0, 0 }, { 0, 0 }
			for index, group in groups do
				local side = bit32.extract(mask, index - 1) + 1
				count[side] += #group
				for _, player in group do level[side] += experience(player) end
			end
			local score = math.abs(count[1] - count[2]) * 1000 + math.abs(level[1] - level[2])
			if count[1] <= size and count[2] <= size and score < bestScore then best, bestScore = mask, score end
		end
		if best then
			local seats = { {}, {} }
			for index, group in groups do
				for _, player in group do table.insert(seats[bit32.extract(best, index - 1) + 1], player) end
			end
			return seats
		end
		-- No way to fit, for example squads of 3, 3 and 2: the smallest squad sails apart this time.
		table.sort(groups, function(a, b) return #a > #b end)
		for index = #groups, 1, -1 do
			if #groups[index] > 1 then
				for _, player in table.remove(groups, index) do table.insert(groups, { player }) end
				break
			end
		end
	end
end

local function buildTeams(players)
	random:Shuffle(players)
	-- Anyone over the limit stays in the queue.
	while #players > ShipConfig.TeamSize * 2 do table.remove(players) end
	local seats = Match.Divide(players)
	-- Both sides draw their bots from the same shuffled list of hull classes, so the classes stay even;
	-- each bot then sails one of the five ships of its class, picked at random.
	local classes = table.clone(ShipConfig.ClassOrder)
	random:Shuffle(classes)
	local function botShip(hull)
		local ships = ShipConfig.HullShips[hull]
		return ships[random:NextInteger(1, #ships)]
	end
	for team = 1, 2 do
		for slot = 1, ShipConfig.TeamSize do
			local position, yaw = spawnPoint(team, slot)
			local player = seats[team][slot]
			local ship = player and player.Parent and createPlayerShip(player, team, position, yaw)
			if not ship then createBotShip(team, position, yaw, botShip(classes[slot])) end
		end
	end
end

local function pickSkill(players)
	local battles = 0
	for _, player in players do battles += PlayerData.Get(player).Battles end
	local average = battles / math.max(#players, 1)
	return if average < 3 then "Recruit" elseif average < 15 then "Regular" else "Veteran"
end

-- The bot a late player should replace: next to their squad, otherwise on the side with fewer people,
-- and rather not a ship whose own captain may still come back.
local function vacancy(player)
	local people, mates, left = { 0, 0 }, { 0, 0 }, {}
	for _, ship in Ships.List do if ship.Player then people[ship.Team] += 1 end end
	for _, mate in Squads.Members(player) do
		local ship = if mate ~= player then Ships.Of(mate) else nil
		if ship then mates[ship.Team] += 1 end
	end
	for _, ship in berths do left[ship] = true end
	local best, bestScore = nil, -math.huge
	for _, ship in Ships.List do
		if not ship.Bot or ship.Health <= ship.MaxHealth * 0.4 then continue end
		local score = mates[ship.Team] * 100 - people[ship.Team] * 10 - (if left[ship] then 5 else 0) + ship.Health / ship.MaxHealth
		if score > bestScore then best, bestScore = ship, score end
	end
	return best
end

local function admitLate()
	for player in ready do
		if not isReady(player) then continue end
		-- One ship per battle: whoever already had one returns to it, or waits for the next battle.
		if berths[player.UserId] then
			returnToBerth(player)
			continue
		end
		if status:GetAttribute("EndsAt") - workspace:GetServerTimeNow() < 60 then continue end
		local place = vacancy(player)
		if not place or not Avatars.Load(player) or not Ships.Alive(place) or place.Player then continue end
		local state, team, fraction = place.State, place.Team, place.Health / place.MaxHealth
		Ships.Destroy(place)
		if not createPlayerShip(player, team, state.Position, state.Yaw, fraction) then
			createBotShip(team, state.Position, state.Yaw, place.Class)
		end
	end
end

local function finish()
	local alive, health = counts()
	local winner, reason = 0, "TIME UP"
	if alive[1] == 0 or alive[2] == 0 then
		reason = "FLEET DESTROYED"
		winner = if alive[1] > 0 then 1 elseif alive[2] > 0 then 2 else 0
	elseif math.abs(health[1] - health[2]) > 0.01 then
		winner = if health[1] > health[2] then 1 else 2
	end
	local rows, humans, length = {}, 0, math.max(Ships.Now() - startedAt, 1)
	for _, ship in Ships.List do
		if ship.Player then humans += 1 end
		table.insert(rows, {
			Name = ship.Name, Team = ship.Team, Class = ship.Class, Bot = ship.Bot ~= nil, UserId = if ship.Player then ship.Player.UserId else 0,
			Damage = ship.Stats.Damage, Kills = ship.Stats.Kills, Assists = ship.Stats.Assists, Sunk = ship.Health <= 0,
		})
	end
	table.sort(rows, function(a, b) return a.Damage > b.Damage end)
	-- The lobby podium shows the best three (LobbyWorld).
	if Match.OnFinish then task.spawn(Match.OnFinish, rows, winner) end
	for player, record in records do
		if not player.Parent or record.Left then continue end
		local ship, rates = record.Ship, ShipConfig.Rewards
		local won = ship.Team == winner
		local coins = rates.Base + (if won then rates.Win else 0) + ship.Stats.Kills * rates.Kill + ship.Stats.Assists * rates.Assist
			+ math.floor(ship.Stats.Damage / rates.DamagePerCoin)
		-- Nothing is earned for the time a bot stood in for an idle captain.
		Ships.Wake(ship)
		coins = math.floor(coins * (1 - math.min(ship.AutoTime / length, 1)))
		PlayerData.Reward(player, coins, coins, won, ship.Stats.Kills)
		-- Whoever is back in port already, or even in the queue, only gets a short report there.
		remote:FireClient(player, if player:GetAttribute("InBattle") then "Results" else "Report",
			{ Winner = winner, Reason = reason, Team = ship.Team, Rows = rows, Coins = coins })
		pcall(function() AnalyticsService:LogCustomEvent(player, "BattleFinished_" .. record.Class, if won then 1 else 0) end)
		pcall(function() AnalyticsService:LogCustomEvent(player, "CaptainsInBattle", humans) end)
	end
	return winner
end

local function endRound()
	for _, player in Players:GetPlayers() do
		player.Team = nil
		player:SetAttribute("InBattle", false)
		player:SetAttribute("Berth", nil)
	end
	records, berths = {}, {}
end

local function round()
	setPhase("Port")
	repeat task.wait(0.2) until #readyPlayers() > 0
	setPhase("Queue", Match.Times.Queue)
	-- No reason to wait once everyone in the server is in the queue.
	wait(Match.Times.Queue, function()
		local count = #readyPlayers()
		return count == 0 or (count >= #Players:GetPlayers() and status:GetAttribute("EndsAt") - workspace:GetServerTimeNow() < Match.Times.Queue - 3)
	end)
	local players = readyPlayers()
	if #players == 0 then return end

	setPhase("Loading")
	mapIndex = mapIndex % #MapData.Maps + 1
	World.Load(mapIndex)
	-- Someone may have left while the map was built.
	players = readyPlayers()
	if #players == 0 then return end
	skill = pickSkill(players)
	records, berths = {}, {}
	Ships.Frozen, Weapons.Active = true, false
	buildTeams(players)
	publishCounts()
	publishScores()
	setPhase("Countdown", Match.Times.Countdown)
	wait(Match.Times.Countdown)

	Ships.Frozen, Weapons.Active = false, true
	startedAt = Ships.Now()
	setPhase("Battle", Match.Times.Battle)
	local tick = 0
	while true do
		task.wait(0.2)
		tick += 1
		if tick % 5 == 0 then publishScores() end
		admitLate()
		local alive, _, humans = publishCounts()
		local now = workspace:GetServerTimeNow()
		if alive[1] == 0 or alive[2] == 0 or now >= status:GetAttribute("EndsAt") then break end
		if humans == 0 then
			local watching = false
			for player, record in records do if player.Parent and not record.Left then watching = true end end
			if not watching then break end
			if status:GetAttribute("EndsAt") - now > Match.Times.NoHumans then
				status:SetAttribute("EndsAt", now + Match.Times.NoHumans)
			end
		end
	end
	Weapons.Active = false
	Ships.Frozen = true
	publishScores()
	finish()
	setPhase("Results", Match.Times.Results)
	wait(Match.Times.Results, function()
		-- Skip ahead when everyone has gone back to port.
		for player in records do if player.Parent and player:GetAttribute("InBattle") then return false end end
		return true
	end)
	Weapons.Clear()
	Ships.Clear()
	endRound()
end

-- Hand a ship to a bot captain when its player leaves mid-battle.
local function release(player)
	ready[player] = nil
	player.Team = nil
	local record = records[player]
	if not record then return end
	local ship = record.Ship
	if Ships.Alive(ship) and ship.Player == player and status:GetAttribute("Phase") ~= "Results" then
		record.Left = true
		Ships.Captain(ship, nil, Bots.New(skill))
	end
end

function Match.Action(player, name)
	if name == "Deploy" then
		if player:GetAttribute("InBattle") or not PlayerData.Get(player) then return false end
		ready[player] = true
		player:SetAttribute("Queued", true)
		return true
	elseif name == "Cancel" then
		ready[player] = nil
		player:SetAttribute("Queued", false)
		return true
	elseif name == "Leave" then
		release(player)
		player:SetAttribute("InBattle", false)
		player:SetAttribute("Queued", false)
		return true
	end
	return false
end

function Match.Init(matchRemote)
	remote = matchRemote
	setPhase("Port")
	-- Plain colors: on screen the own fleet is always blue and the other one red, whichever side it is.
	for team, look in { { "Fleet A", "Institutional white" }, { "Fleet B", "Light stone grey" } } do
		local side = Instance.new("Team")
		side.Name, side.TeamColor, side.AutoAssignable = look[1], BrickColor.new(look[2]), false
		side.Parent = Teams
		sides[team] = side
	end
	-- Someone who only watches sees the battle from the side of their squad.
	Ships.Side = function(player)
		for _, mate in Squads.Members(player) do
			local ship = Ships.Of(mate)
			if ship then return ship.Team end
		end
		return 1
	end
	Players.PlayerRemoving:Connect(function(player)
		release(player)
		Avatars.Forget(player)
	end)
	local function join(player) Avatars.Load(player) end
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do task.spawn(join, player) end
end

function Match.Run()
	while true do
		local ok, problem = xpcall(round, debug.traceback)
		if not ok then
			-- Never leave players stuck in a broken round.
			warn("Round failed: " .. problem)
			Weapons.Active = false
			Weapons.Clear()
			Ships.Clear()
			endRound()
			task.wait(2)
		end
	end
end

return Match
