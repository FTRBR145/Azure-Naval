-- Bot captains. They steer and fire through the same Ship fields and Weapons.Fire as players.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local ShipMotion = require(shared:WaitForChild("ShipMotion"))
local World = require(script.Parent:WaitForChild("World"))
local Ships = require(script.Parent:WaitForChild("Ships"))
local Weapons = require(script.Parent:WaitForChild("Weapons"))

local Bots = {}
local FLAT = Vector3.new(1, 0, 1)
local random = Random.new()

-- Error: aim scatter in studs per 100 studs of range. Wait: extra seconds between uses.
Bots.Skills = {
	Recruit = { Error = 5.5, Lead = 0.55, Wait = 1.8, Special = 0.35, Dodge = false, Think = 0.5 },
	Regular = { Error = 3, Lead = 0.85, Wait = 0.8, Special = 0.7, Dodge = true, Think = 0.3 },
	Veteran = { Error = 1.7, Lead = 1, Wait = 0.25, Special = 1, Dodge = true, Think = 0.2 },
}
Bots.Names = { "Marlin", "Petrel", "Halcyon", "Kestrel", "Coral", "Nimbus", "Osprey", "Tempest", "Lagoon", "Zephyr", "Pelican", "Cinder", "Mistral", "Sable", "Orchid", "Quill" }

function Bots.New(skill)
	return { Skill = Bots.Skills[skill], Next = 0, Side = if random:NextNumber() < 0.5 then -1 else 1, SideUntil = 0, TargetUntil = 0, Goal = nil, GoalUntil = 0, Wait = {} }
end

-- The ship a fleet signal sent this bot to, while the order stands.
local function escorting(bot, now)
	return if bot.Escort and now < bot.EscortUntil and Ships.Alive(bot.Escort) then bot.Escort else nil
end

local function pickTarget(ship, bot, now)
	local best, bestScore = nil, math.huge
	local focus = if bot.Focus and now < bot.FocusUntil then bot.Focus else nil
	local escort = escorting(bot, now)
	for _, other in Ships.List do
		if other.Team ~= ship.Team and other.Health > 0 and Ships.Detected(ship.Team, other) then
			local distance = ((other.State.Position - ship.State.Position) * FLAT).Magnitude
			local score = distance * (0.6 + 0.4 * other.Health / other.MaxHealth) * random:NextNumber(0.85, 1.15)
			if ShipMotion.Blocked(ship.State.Position, other.State.Position, World.Islands) then score *= 1.5 end
			if other == focus then score *= 0.3 end
			-- Whoever is close to the ship under escort comes first.
			if escort then score *= 0.4 + math.min(((other.State.Position - escort.State.Position) * FLAT).Magnitude / 500, 1) end
			if score < bestScore then best, bestScore = other, score end
		end
	end
	return best
end

-- Bend a direction around islands and the arena edge.
local function steer(position, direction, radius)
	for _, island in World.Islands do
		local offset = (position - island.Position) * FLAT
		local gap = offset.Magnitude - island.Radius - radius
		if gap < 70 and direction:Dot(offset) < 0 then
			local out = offset.Unit
			local along = direction - out * direction:Dot(out)
			if along.Magnitude < 0.15 then along = Vector3.new(-out.Z, 0, out.X) end
			direction = along.Unit + out * math.clamp(1 - gap / 70, 0, 1) * 0.8
		end
	end
	local limit = ShipConfig.Bounds - 60
	if math.abs(position.X) > limit then direction += Vector3.new(-math.sign(position.X), 0, 0) end
	if math.abs(position.Z) > limit then direction += Vector3.new(0, 0, -math.sign(position.Z)) end
	return if direction.Magnitude > 0.05 then direction.Unit else Vector3.zero
end

local function cover(ship, enemy)
	local best, bestDistance = nil, 500
	for _, island in World.Islands do
		local away = (island.Position - enemy.State.Position) * FLAT
		if away.Magnitude < 1 then continue end
		local spot = island.Position + away.Unit * (island.Radius + 22)
		local distance = ((spot - ship.State.Position) * FLAT).Magnitude
		if distance < bestDistance then best, bestDistance = spot, distance end
	end
	return best
end

local function incoming(ship)
	local missile, torpedo
	for _, shot in Weapons.Guided do
		if shot.Owner.Team == ship.Team then continue end
		local offset = (ship.State.Position - shot.Position) * FLAT
		if shot.Kind == "Missile" and shot.Target == ship and offset.Magnitude < 320 then missile = shot end
		if shot.Kind == "Torpedo" and offset.Magnitude < 170 and shot.Direction:Dot(offset.Unit) > 0.9 then torpedo = shot end
	end
	return missile, torpedo
end

-- Nobody in sight: sail for a rough guess at where the enemy is, so fleets always find each other.
local function search(ship, bot, now)
	local position = ship.State.Position
	if bot.Goal and now < bot.GoalUntil and ((bot.Goal - position) * FLAT).Magnitude > 60 then return bot.Goal end
	local enemies = {}
	for _, other in Ships.List do
		if other.Team ~= ship.Team and other.Health > 0 then table.insert(enemies, other) end
	end
	if #enemies == 0 then return nil end
	local guess = enemies[random:NextInteger(1, #enemies)].State.Position
		+ Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1)) * 260
	local limit = ShipConfig.Bounds - 80
	bot.Goal = Vector3.new(math.clamp(guess.X, -limit, limit), 0, math.clamp(guess.Z, -limit, limit))
	bot.GoalUntil = now + random:NextNumber(7, 12)
	return bot.Goal
end

local ESCORT_RANGE = 110
local function think(ship, bot, now)
	local skill = bot.Skill
	if now > bot.TargetUntil or not Ships.Alive(bot.Target) or not Ships.Detected(ship.Team, bot.Target) then
		bot.Target = pickTarget(ship, bot, now)
		bot.TargetUntil = now + random:NextNumber(4, 7)
	end
	local target = bot.Target
	local position = ship.State.Position
	local escort = escorting(bot, now)
	local toEscort = if escort then (escort.State.Position - position) * FLAT else nil
	if not target then
		ship.LockId = 0
		local goal = if escort then escort.State.Position else search(ship, bot, now)
		local way = if goal then (goal - position) * FLAT else Vector3.zero
		-- In formation: sail along with the ship under escort.
		if escort and way.Magnitude < ESCORT_RANGE then way = escort.State.Velocity * 0.02 end
		bot.Direction = if way.Magnitude > 0.05 then steer(position, way.Unit, ship.Config.CollisionRadius) else Vector3.zero
		return
	end
	bot.Goal = nil
	local offset = (target.State.Position - position) * FLAT
	local distance = math.max(offset.Magnitude, 1)
	local ahead = offset / distance
	local right = Vector3.new(-ahead.Z, 0, ahead.X)
	local blocked = ShipMotion.Blocked(position, target.State.Position, World.Islands)
	if now > bot.SideUntil then
		bot.Side = -bot.Side
		bot.SideUntil = now + random:NextNumber(2.5, 6)
	end

	local wanted = ship.Config.BotRange
	local direction = right * bot.Side
	if blocked or distance > wanted + 40 then direction = ahead + right * bot.Side * 0.45
	elseif distance < wanted - 70 then direction = -ahead * 0.8 + right * bot.Side end
	if escort and toEscort.Magnitude > ESCORT_RANGE then direction = toEscort.Unit + direction.Unit * 0.35 end
	if ship.Health < ship.MaxHealth * 0.28 and skill.Dodge then
		local spot = cover(ship, target)
		if spot then
			local way = (spot - position) * FLAT
			direction = if way.Magnitude > 15 then way.Unit else Vector3.zero
		end
	end
	local missile, torpedo = incoming(ship)
	if torpedo and skill.Dodge then
		local side = Vector3.new(-torpedo.Direction.Z, 0, torpedo.Direction.X)
		direction = side * (if side:Dot(position - torpedo.Position) >= 0 then 1 else -1)
	end
	if direction.Magnitude > 0.05 then direction = steer(position, direction.Unit, ship.Config.CollisionRadius) end

	ship.LockId = target.Id
	bot.Direction = direction
	bot.Blocked, bot.Distance = blocked, distance

	local function ready(weapon)
		return now >= (ship.ReadyAt[weapon] or 0) and now >= (bot.Wait[weapon] or 0)
	end
	local function use(weapon, aim)
		if Weapons.Fire(ship, weapon, aim) then
			local extra = if weapon == "Cannon" then skill.Wait * random:NextNumber(0.3, 1.2) else random:NextNumber(1, 7) / skill.Special
			bot.Wait[weapon] = now + ship.Config[weapon].ReloadTime + extra
		end
	end
	local function aimAt(speed)
		local origin = position + Vector3.yAxis * 3
		local point = ShipMotion.Lead(origin, target.State.Position + Vector3.yAxis * 3, target.State.Velocity * skill.Lead, speed, 0)
		local scatter = skill.Error * distance / 100
		return point + Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1)) * scatter
	end
	if missile and ready("Defense") and random:NextNumber() < skill.Special * 0.5 then use("Defense", position) end
	if not blocked then
		if ready("Cannon") and distance < ship.Config.Cannon.MaxRange * 0.75 then use("Cannon", aimAt(ship.Config.Cannon.ShellSpeed)) end
		if ready("Missile") and Ships.Locked(ship) then use("Missile", position) end
		if ready("Torpedo") and distance < 430 then use("Torpedo", aimAt(ShipConfig.Torpedo.Speed)) end
	end
	local air = ship.Config.Helicopter
	if ready("Helicopter") and (air.Count or 0) + (air.Fighters or 0) > 0 and distance < ShipConfig.Helicopter.Range * 0.9 then use("Helicopter", target.State.Position) end
end

Bots.IdleTime = 30 -- seconds without any input before a bot takes a player's helm
function Bots.Step()
	local now = Ships.Now()
	for _, ship in Ships.List do
		if ship.Health <= 0 then continue end
		if ship.Player and not ship.Auto and now - ship.ActiveAt > Bots.IdleTime then Ships.Rest(ship, Bots.New("Regular")) end
		local bot = ship.Bot or ship.Auto
		if not bot then continue end
		if now >= bot.Next then
			bot.Next = now + bot.Skill.Think * random:NextNumber(0.8, 1.2)
			think(ship, bot, now)
		end
		local target = bot.Target
		if bot.Direction then
			local facing = if target then target.State.Position - ship.State.Position else bot.Direction
			if facing.Magnitude > 0.05 then ship.TargetYaw = math.atan2(-facing.X, -facing.Z) end
			local frame = CFrame.Angles(0, ship.State.Yaw, 0)
			local move = Vector2.new(frame.RightVector:Dot(bot.Direction), frame.LookVector:Dot(bot.Direction))
			ship.Move = if move.Magnitude > 1 then move.Unit else move
		end
	end
end

return Bots
