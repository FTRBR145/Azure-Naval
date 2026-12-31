-- Fleet signals: four fixed messages to the own side. Bot captains act on them.
local Players = game:GetService("Players")
local Ships = require(script.Parent:WaitForChild("Ships"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))

local Signals = {}
local KINDS = { Attack = true, Help = true, Rally = true, Nice = true }
local GAP, MOST, WINDOW = 1.2, 6, 25 -- seconds between signals, and how many fit in how many seconds
local FLAT = Vector3.new(1, 0, 1)
local remote
local recent = {} -- player -> times of the last signals

local function tell(team, kind, ship, target)
	for _, player in Players:GetPlayers() do
		local own = Ships.Of(player)
		if own and own.Team == team then remote:FireClient(player, kind, ship.Id, if target then target.Id else 0) end
	end
end

local function order(sender, kind, target)
	local crew, distance = {}, {}
	for _, ship in Ships.List do
		if (ship.Bot or ship.Auto) and ship ~= sender and ship.Team == sender.Team and ship.Health > 0 then
			table.insert(crew, ship)
			distance[ship] = ((ship.State.Position - sender.State.Position) * FLAT).Magnitude
		end
	end
	table.sort(crew, function(a, b) return distance[a] < distance[b] end)
	local now = Ships.Now()
	for index, ship in crew do
		local bot = ship.Bot or ship.Auto
		if kind == "Attack" then
			bot.Focus, bot.FocusUntil = target, now + 15
		elseif kind == "Rally" or index <= 2 then
			-- A call for help brings the two nearest; a rally brings everyone.
			bot.Escort, bot.EscortUntil = sender, now + 20
		else
			continue
		end
		bot.TargetUntil, bot.Next = 0, math.min(bot.Next, now + 0.3)
	end
	local first = crew[1]
	if first then
		task.delay(0.8, function()
			if Ships.Alive(first) then tell(sender.Team, "Roger", first) end
		end)
	end
end

local function allowed(player)
	local now = os.clock()
	local times = recent[player] or {}
	recent[player] = times
	while times[1] and now - times[1] > WINDOW do table.remove(times, 1) end
	if #times >= MOST or (times[#times] and now - times[#times] < GAP) then return false end
	table.insert(times, now)
	return true
end

function Signals.Send(player, kind, targetId)
	local ship = Ships.Of(player)
	if type(kind) ~= "string" or not KINDS[kind] or not ship or not Weapons.Active then return false end
	local target
	if kind == "Attack" then
		target = if type(targetId) == "number" then Ships.List[targetId] else nil
		if not Ships.Alive(target) or target.Team == ship.Team or not Ships.Detected(ship.Team, target) then return false end
	end
	-- A lost ship can still cheer, nothing else.
	if kind ~= "Nice" and not Ships.Alive(ship) then return false end
	if not allowed(player) then return false end
	tell(ship.Team, kind, ship, target)
	if kind ~= "Nice" then order(ship, kind, target) end
	return true
end

function Signals.Init(signalRemote)
	remote = signalRemote
	remote.OnServerEvent:Connect(Signals.Send)
	Players.PlayerRemoving:Connect(function(player) recent[player] = nil end)
end

return Signals
