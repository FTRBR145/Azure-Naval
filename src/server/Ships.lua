-- Every ship in the arena, player or bot. The server keeps positions as plain data and streams
-- them to clients, which place the models; the models themselves never move on the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local ShipMotion = require(shared:WaitForChild("ShipMotion"))
local Rigging = require(shared:WaitForChild("Rigging"))
local World = require(script.Parent:WaitForChild("World"))

local Ships = {}
Ships.List = {}
Ships.Frozen = false -- ships hold still during the countdown
Ships.Seen = { {}, {} } -- team -> enemy id -> time until which the team still sees it
Ships.Now = os.clock -- the one clock for reloads and bots; tests replace it to run faster than real time
Ships.Side = function() return 1 end -- function(player): the team whose view a player without a ship gets

local folder = Instance.new("Folder")
folder.Name = "AzureNavalShips"
folder.Parent = workspace
local MAX_ID = 15 -- a guided weapon names its prey in four bits; see pack()
local nextId = 0

-- Goes round in circles, so a number is never used again right after its ship is gone.
local function freeId()
	repeat nextId = nextId % MAX_ID + 1 until not Ships.List[nextId]
	return nextId
end

function Ships.Create(options)
	-- An unknown key (a removed ship) sails as the default ship rather than failing the whole battle.
	if not ShipConfig.Classes[options.Class] then options.Class = ShipConfig.DefaultClass end
	local config = ShipConfig.Classes[options.Class]
	local multipliers = ShipConfig.Multipliers(options.Upgrades or {})
	local id = freeId()
	local model = options.Model
	local paint = ShipConfig.Paints[options.Paint] or ShipConfig.Paints.Standard
	local wake = ShipConfig.Wakes[options.Wake] or ShipConfig.Wakes.Foam
	Rigging.Attach(model, options.Class, paint.Color, wake.Color)
	local maxHealth = math.round(config.MaxHealth * multipliers.Hull)
	local ship = {
		Id = id, Model = model, Class = options.Class, Config = config, Multipliers = multipliers,
		Team = options.Team, Name = options.Name, Player = options.Player, Bot = options.Bot,
		State = { Position = options.Position, Yaw = options.Yaw, Velocity = Vector3.zero },
		Move = Vector2.zero, TargetYaw = options.Yaw,
		InputSeq = nil, InputAt = Ships.Now(),
		Auto = nil, ActiveAt = Ships.Now(), AutoSince = 0, AutoTime = 0, -- a bot steers while the player is away
		MaxHealth = maxHealth, Health = math.round(maxHealth * (options.HealthFraction or 1)),
		ReadyAt = {}, RevealUntil = 0, LockId = 0, LockProgress = 0,
		Ammo = ShipConfig.DefenseAmmo(config), MaxAmmo = ShipConfig.DefenseAmmo(config), DefenseAt = 0, RefillAt = nil, BoostUntil = 0,
		Stats = { Damage = 0, Kills = 0, Assists = 0 }, DamageFrom = {},
	}
	model.Name = "Ship" .. id
	model:PivotTo(CFrame.new(options.Position + Vector3.yAxis * (model:GetAttribute("NavalSurfaceY") or 3)) * CFrame.Angles(0, options.Yaw, 0))
	for key, value in {
		NavalId = id, NavalClass = options.Class, NavalTeam = options.Team, NavalDisplayName = options.Name,
		NavalUserId = if options.Player then options.Player.UserId else 0,
		NavalEngine = multipliers.Engine, NavalReload = multipliers.Reload,
		NavalMaxHealth = maxHealth, NavalHealth = ship.Health, NavalAmmo = ship.Ammo, NavalYaw = options.Yaw,
		NavalStart = options.Position,
		NavalParts = #model:GetDescendants(), -- lets clients tell when the whole model has arrived
	} do model:SetAttribute(key, value) end
	Ships.List[id] = ship
	model:AddTag("NavalShip")
	model.Parent = folder
	return ship
end

function Ships.Destroy(ship)
	if Ships.List[ship.Id] ~= ship then return end
	Ships.List[ship.Id] = nil
	ship.Removed = true
	Ships.Seen[1][ship.Id], Ships.Seen[2][ship.Id] = nil, nil
	ship.Model:Destroy()
end

function Ships.Clear()
	for _, ship in Ships.List do Ships.Destroy(ship) end
end

function Ships.Of(player)
	for _, ship in Ships.List do
		if ship.Player == player then return ship end
	end
	return nil
end

function Ships.Alive(ship)
	return ship and not ship.Removed and ship.Health > 0 or false
end

-- Hands the helm to a player, or to a bot captain when `player` is nil.
function Ships.Captain(ship, player, bot)
	Ships.Wake(ship)
	ship.Player, ship.Bot = player, bot
	ship.InputSeq, ship.InputAt = nil, Ships.Now()
	ship.Move, ship.LockId = Vector2.zero, 0
	ship.Model:SetAttribute("NavalUserId", if player then player.UserId else 0)
end

-- A player who has not touched anything for a while gets a bot at the helm; any real input ends it.
function Ships.Rest(ship, bot)
	ship.Auto, ship.AutoSince = bot, Ships.Now()
	ship.Model:SetAttribute("NavalAuto", true)
end

function Ships.Wake(ship)
	local now = Ships.Now()
	ship.ActiveAt = now
	if not ship.Auto then return end
	ship.AutoTime += now - ship.AutoSince
	ship.Auto, ship.Move, ship.LockId = nil, Vector2.zero, 0
	ship.Model:SetAttribute("NavalAuto", nil)
end

-- `looking`: the player turned the view just now. Only used to tell whether anyone is there.
function Ships.Input(player, seq, move, yaw, lockId, looking)
	if type(seq) ~= "number" or seq ~= seq or seq < 0 or seq > 65535 then return end
	if typeof(move) ~= "Vector2" or not (move.Magnitude <= 1.01) then return end
	if type(yaw) ~= "number" or not (math.abs(yaw) <= math.pi + 0.001) then return end
	if type(lockId) ~= "number" or lockId ~= lockId then return end
	local ship = Ships.Of(player)
	if not ship then return end
	-- Sequence numbers wrap; drop packets that arrive out of order. The first packet for a ship sets
	-- the count, because a client keeps counting from one battle to the next.
	if ship.InputSeq and (seq - ship.InputSeq) % 65536 > 32768 then return end
	ship.InputSeq, ship.InputAt = seq, Ships.Now()
	if move.Magnitude > 0.05 or looking == true then Ships.Wake(ship) end
	if ship.Auto then return end
	ship.Move, ship.TargetYaw, ship.LockId = move, yaw, lockId
end

-- Teams share what they see.
function Ships.Detected(team, ship)
	return ship.Team == team or (Ships.Seen[team][ship.Id] or 0) > Ships.Now()
end

local scanAt = 0
local function scan()
	local now, settings = Ships.Now(), ShipConfig.Detection
	-- The clock can be swapped for a slower one between tests.
	if now < scanAt and scanAt - now < 1 then return end
	scanAt = now + settings.Interval
	for _, ship in Ships.List do
		if ship.Health <= 0 then continue end
		local range = ship.Config.RadarRange
		for _, other in Ships.List do
			if other.Team == ship.Team or other.Health <= 0 then continue end
			local from, to = ship.State.Position, other.State.Position
			local distance = (to - from).Magnitude
			local reach = range * other.Config.Signature * (if now < other.RevealUntil then settings.FiringBoost else 1)
			if distance <= settings.Near or (distance <= reach and not ShipMotion.Blocked(from, to, World.Islands)) then
				Ships.Seen[ship.Team][other.Id] = now + settings.Linger
			end
		end
	end
end

local function stepLock(ship, dt)
	local target = Ships.List[ship.LockId]
	local lock = ShipConfig.Lock
	local valid = false
	if Ships.Alive(target) and target.Team ~= ship.Team and Ships.Detected(ship.Team, target) then
		local offset = target.State.Position - ship.State.Position
		local look = CFrame.Angles(0, ship.TargetYaw, 0).LookVector
		valid = offset.Magnitude <= lock.Range
			and (offset.Magnitude < 20 or look:Dot(offset.Unit) >= math.cos(lock.HalfAngle * 1.6))
			and not ShipMotion.Blocked(ship.State.Position, target.State.Position, World.Islands)
	end
	if ship.LockedId ~= ship.LockId and valid then
		ship.LockedId, ship.LockProgress = ship.LockId, 0
	end
	local rate = if valid then 1 / lock.Time else -2 / lock.Time
	ship.LockProgress = math.clamp(ship.LockProgress + rate * dt, 0, 1)
	if ship.LockProgress <= 0 and not valid then ship.LockedId = nil end
end

function Ships.Locked(ship)
	local target = if ship.LockProgress >= 1 and ship.LockedId then Ships.List[ship.LockedId] else nil
	return if Ships.Alive(target) then target else nil
end

function Ships.Step(dt)
	local list = Ships.List
	for _, ship in list do
		if ship.Health <= 0 then
			ship.State.Velocity = Vector3.zero
			ship.LockProgress, ship.LockedId = 0, nil
			continue
		end
		local fresh = ship.Bot or ship.Auto or Ships.Now() - ship.InputAt < 0.5
		local move = if fresh and not Ships.Frozen then ship.Move else Vector2.zero
		ShipMotion.Step(ship.State, ship.Config, ship.Multipliers.Engine, move, ship.TargetYaw, dt, World.Islands, ShipConfig.Bounds)
		stepLock(ship, dt)
	end
	for _, ship in list do
		if ship.Health <= 0 then continue end
		local touched = false
		for _, other in list do
			if other ~= ship and other.Health > 0 then
				touched = ShipMotion.Separate(ship.State, ship.Config.CollisionRadius, other.State.Position, other.State.Yaw, other.Config.HitSize, 1) or touched
			end
		end
		-- Shorelines last, so another ship can never push this one onto an island.
		if touched then ShipMotion.Confine(ship.State, ship.Config.CollisionRadius, World.Islands, ShipConfig.Bounds) end
	end
	scan()
end

function Ships.Box(ship)
	return CFrame.new(ship.State.Position + Vector3.yAxis * 3) * CFrame.Angles(0, ship.State.Yaw, 0)
end

local HEADER = 17
local function pack(team, shots)
	local ships = {}
	for _, ship in Ships.List do
		if ship.Health <= 0 or Ships.Detected(team, ship) then table.insert(ships, ship) end
	end
	local data = buffer.create(HEADER + #ships * 15 + #shots * 15)
	buffer.writef64(data, 0, workspace:GetServerTimeNow())
	buffer.writeu8(data, 15, #ships)
	buffer.writeu8(data, 16, #shots)
	local at = HEADER
	for _, ship in ships do
		local state = ship.State
		local yaw = math.atan2(math.sin(state.Yaw), math.cos(state.Yaw))
		buffer.writeu8(data, at, ship.Id)
		buffer.writef32(data, at + 1, state.Position.X)
		buffer.writef32(data, at + 5, state.Position.Z)
		buffer.writei16(data, at + 9, math.round(yaw * 10000))
		buffer.writei16(data, at + 11, math.round(state.Velocity.X * 100))
		buffer.writei16(data, at + 13, math.round(state.Velocity.Z * 100))
		at += 15
	end
	for _, shot in shots do
		buffer.writeu16(data, at, shot.Id)
		-- Kind in three bits, the owner's team (1 or 2) in one, the hunted ship in four.
		-- Fighters hunt aircraft, so only a ship counts as hunted.
		local hunted = if shot.Target and shot.Target.Health and shot.Target.Team then shot.Target.Id else 0
		buffer.writeu8(data, at + 2, shot.Code + (shot.Owner.Team - 1) * 8 + hunted * 16)
		buffer.writef32(data, at + 3, shot.Position.X)
		buffer.writef32(data, at + 7, shot.Position.Y)
		buffer.writef32(data, at + 11, shot.Position.Z)
		at += 15
	end
	return data
end

-- 20 Hz snapshot: a header for the receiving player, then guided weapons and the ships that
-- player's team can see. Hidden enemies are never sent, so a modified client cannot reveal them.
function Ships.Broadcast(remote, projectiles)
	local shots, threats = {}, {}
	for _, shot in projectiles do
		if #shots < 70 then table.insert(shots, shot) end
	end
	for _, ship in Ships.List do
		if ship.LockedId and ship.LockProgress > 0.15 then threats[ship.LockedId] = 1 end
	end
	local views = { pack(1, shots), pack(2, shots) }
	for _, player in Players:GetPlayers() do
		local ship = Ships.Of(player)
		local team = if ship then ship.Team else Ships.Side(player)
		local data = views[team]
		local packet = buffer.create(buffer.len(data))
		buffer.copy(packet, 0, data)
		buffer.writeu16(packet, 8, if ship then ship.InputSeq or 0 else 0)
		buffer.writeu16(packet, 10, if ship then math.clamp(math.round((Ships.Now() - ship.InputAt) * 1000), 0, 65535) else 0)
		buffer.writeu8(packet, 12, if ship and ship.LockedId then ship.LockedId else 0)
		buffer.writeu8(packet, 13, if ship then math.round(ship.LockProgress * 255) else 0)
		-- 1: being locked, 2: seen by the enemy; the team whose view this is sits in the bits above
		local threat = 0
		if ship and ship.Health > 0 then
			threat = (threats[ship.Id] or 0) + (if Ships.Detected(3 - ship.Team, ship) then 2 else 0)
		end
		buffer.writeu8(packet, 14, threat + team * 4)
		remote:FireClient(player, packet)
	end
end

return Ships
