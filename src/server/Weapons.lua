-- Every weapon and all damage. Clients only ask to fire; hits are decided here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local ShipConfig = require(shared:WaitForChild("ShipConfig"))
local ShipMotion = require(shared:WaitForChild("ShipMotion"))
local World = require(script.Parent:WaitForChild("World"))
local Ships = require(script.Parent:WaitForChild("Ships"))

local Weapons = {}
Weapons.Active = false -- only true during battle
Weapons.Guided = {} -- missiles, torpedoes and helicopters by id
Weapons.OnSunk = nil -- function(victim, killer, weapon)

local FLAT = Vector3.new(1, 0, 1)
local CODE = { Missile = 1, Torpedo = 2, Helicopter = 3, Strike = 4, Fighter = 5 }
local AIR = { Helicopter = true, Strike = true, Fighter = true } -- what shells, anti-air and fighters can shoot down
local effects
local shells = {}
local nextId = 0
local random = Random.new()

local function newId()
	repeat nextId = nextId % 65000 + 1 until not shells[nextId] and not Weapons.Guided[nextId]
	return nextId
end

function Weapons.Init(effectsRemote)
	effects = effectsRemote
end

function Weapons.Clear()
	for id in Weapons.Guided do effects:FireAllClients("End", id, "Expired", Vector3.zero, 0, 0) end
	table.clear(shells)
	table.clear(Weapons.Guided)
end

-- `owner` is the attacking ship. Returns the damage dealt and whether it sank the target.
local function damage(target, amount, owner, weapon)
	if not Weapons.Active or target.Health <= 0 or target.Team == owner.Team then return 0, false end
	local dealt = math.min(math.round(amount), target.Health)
	target.Health -= dealt
	target.Model:SetAttribute("NavalHealth", target.Health)
	owner.Stats.Damage += dealt
	target.DamageFrom[owner] = (target.DamageFrom[owner] or 0) + dealt
	local sunk = target.Health <= 0
	if sunk then
		Ships.Wake(target) -- stops the clock on an autopilot
		owner.Stats.Kills += 1
		for helper, total in target.DamageFrom do
			if helper ~= owner and total >= target.MaxHealth * 0.15 then helper.Stats.Assists += 1 end
		end
		effects:FireAllClients("Sunk", target.Id, owner.Id, weapon, target.State.Position)
		if Weapons.OnSunk then Weapons.OnSunk(target, owner, weapon) end
	end
	return dealt, sunk
end

local function addShell(owner, origin, aimPoint, cannon, amount, weapon)
	local delta = aimPoint - origin
	if delta.Magnitude < 5 then delta = Ships.Box(owner).LookVector * 5 end
	if delta.Magnitude > cannon.MaxRange then delta = delta.Unit * cannon.MaxRange end
	local flight = delta.Magnitude / cannon.ShellSpeed
	local id = newId()
	local velocity = delta / flight + Vector3.yAxis * (0.5 * cannon.Gravity * flight)
	shells[id] = { Owner = owner, Position = origin, Velocity = velocity, Gravity = cannon.Gravity, Damage = amount, Weapon = weapon, Age = 0 }
	return id, velocity
end

local fire = {}

function fire.Cannon(ship, aimPoint)
	local cannon = ship.Config.Cannon
	local base = CFrame.new(ship.State.Position + Vector3.yAxis * 3) * CFrame.Angles(0, ship.State.Yaw, 0)
	local ids, origins, velocities = {}, {}, {}
	for index, offset in cannon.Muzzles do
		origins[index] = base * offset
		ids[index], velocities[index] = addShell(ship, origins[index], aimPoint, cannon, cannon.Damage, "Cannon")
	end
	effects:FireAllClients("Shot", ship.Id, ids, origins, velocities, cannon.Gravity)
	return true
end

function fire.Missile(ship)
	local target = Ships.Locked(ship)
	if not target then return false end
	local settings, shared = ship.Config.Missile, ShipConfig.Missile
	local base = CFrame.new(ship.State.Position + Vector3.yAxis * 4) * CFrame.Angles(0, ship.State.Yaw, 0)
	for index = 1, settings.Count do
		local side = if index % 2 == 0 then 1 else -1
		local direction = (base.LookVector * 0.55 + Vector3.yAxis * 0.8 + base.RightVector * side * 0.25 * math.ceil(index / 2)).Unit
		local id = newId()
		local missile = {
			Id = id, Kind = "Missile", Code = CODE.Missile, Owner = ship, Target = target, Damage = settings.Damage,
			Position = base * Vector3.new(side * 2, 1, 1), Direction = direction, Speed = shared.Launch,
			Age = -(index - 1) * 0.16, Health = 1,
		}
		Weapons.Guided[id] = missile
		effects:FireAllClients("Launch", id, CODE.Missile, ship.Id, target.Id, missile.Position)
	end
	return true
end

-- The missile lock if there is one, otherwise the seen enemy closest to the launch heading.
function Weapons.TorpedoTarget(ship, heading)
	local locked = Ships.Locked(ship)
	if locked then return locked end
	local best, bestAngle = nil, math.rad(22)
	for _, other in Ships.List do
		if other.Team ~= ship.Team and other.Health > 0 and Ships.Detected(ship.Team, other) then
			local offset = (other.State.Position - ship.State.Position) * FLAT
			if offset.Magnitude < ShipConfig.Torpedo.SeekRange and offset.Magnitude > 1 then
				local angle = heading:Angle(offset)
				if angle < bestAngle then best, bestAngle = other, angle end
			end
		end
	end
	return best
end

function fire.Torpedo(ship, aimPoint)
	local settings = ship.Config.Torpedo
	local heading = (aimPoint - ship.State.Position) * FLAT
	heading = if heading.Magnitude > 1 then heading.Unit else CFrame.Angles(0, ship.State.Yaw, 0).LookVector
	local target = Weapons.TorpedoTarget(ship, heading)
	for index = 1, settings.Count do
		local angle = math.rad((index - (settings.Count + 1) / 2) * settings.Spread)
		local direction = CFrame.Angles(0, angle, 0):VectorToWorldSpace(heading)
		local id = newId()
		Weapons.Guided[id] = {
			Id = id, Kind = "Torpedo", Code = CODE.Torpedo, Owner = ship, Damage = settings.Damage,
			Position = ship.State.Position + direction * 7 - Vector3.yAxis * 0.4, Direction = direction, Travelled = 0, Age = 0,
			Target = target, Error = random:NextNumber(-1, 1) * ShipConfig.Torpedo.Error, Drift = random:NextNumber(0, 6),
		}
		effects:FireAllClients("Launch", id, CODE.Torpedo, ship.Id, if target then target.Id else 0, Weapons.Guided[id].Position)
	end
	return true
end

local function nearestEnemy(team, point, range)
	local best, bestDistance = nil, range
	for _, other in Ships.List do
		if other.Team ~= team and other.Health > 0 and Ships.Detected(team, other) then
			local distance = ((other.State.Position - point) * FLAT).Magnitude
			if distance < bestDistance then best, bestDistance = other, distance end
		end
	end
	return best
end

-- The carrier's sortie: strike aircraft that bomb the target and fighters that guard the fleet.
local function launchWing(ship, target)
	local wing, box = ship.Config.Helicopter, Ships.Box(ship)
	for index = 1, wing.Count + wing.Fighters do
		local fighter = index > wing.Count
		local slot = if fighter then index - wing.Count else index
		local kindCount = if fighter then wing.Fighters else wing.Count -- the row of this kind sits centred on the deck
		local settings = if fighter then ShipConfig.Fighter else ShipConfig.Strike
		local id = newId()
		local shot = {
			Id = id, Kind = if fighter then "Fighter" else "Strike", Code = if fighter then CODE.Fighter else CODE.Strike, Owner = ship,
			Target = if fighter then nil else target, Damage = wing.Damage, Health = settings.Health,
			-- They leave the deck one after another, catapult style.
			Position = box * Vector3.new((slot - (kindCount + 1) / 2) * math.min(3.2, 7 / math.max(kindCount - 1, 1)), 4, 7 - (if fighter then 3 else 0)), Direction = box.LookVector, Speed = 60,
			Age = -(index - 1) * 0.45, Phase = if fighter then "Patrol" else "Run", Bombs = 0,
			-- One aircraft carries wing.Bombs bombs and drops them BombsPerPass at a time, so the passes follow the load.
			BombsLeft = wing.Bombs or 6, Passes = math.ceil((wing.Bombs or 6) / ShipConfig.Strike.BombsPerPass),
			Angle = slot * 2.1, NextGun = 0,
		}
		Weapons.Guided[id] = shot
		effects:FireAllClients("Launch", id, shot.Code, ship.Id, if fighter then 0 else target.Id, shot.Position)
	end
	return true
end

function fire.Helicopter(ship, aimPoint)
	local target = Ships.Locked(ship) or nearestEnemy(ship.Team, aimPoint, 260) or nearestEnemy(ship.Team, ship.State.Position, ShipConfig.Helicopter.Range)
	if not target or (target.State.Position - ship.State.Position).Magnitude > ShipConfig.Helicopter.Range then return false end
	-- A ship without helicopters or aircraft (Undertow) cannot use the slot, and must not spend its reload on it.
	if (ship.Config.Helicopter.Count or 0) + (ship.Config.Helicopter.Fighters or 0) <= 0 then return false end
	if ship.Config.Helicopter.Wing then return launchWing(ship, target) end
	for index = 1, ship.Config.Helicopter.Count do
		local id = newId()
		Weapons.Guided[id] = {
			Id = id, Kind = "Helicopter", Code = CODE.Helicopter, Owner = ship, Target = target, Damage = ship.Config.Helicopter.Damage,
			Position = Ships.Box(ship) * Vector3.new(index * 14 - 21, 8, -16), Velocity = Vector3.zero, Phase = "Go",
			Health = ShipConfig.Helicopter.Health, Age = 0, AttackFor = 0, NextShot = 0, Side = if index % 2 == 0 then 1 else -1,
		}
		effects:FireAllClients("Launch", id, CODE.Helicopter, ship.Id, target.Id, Weapons.Guided[id].Position)
	end
	return true
end

function fire.Defense(ship)
	ship.BoostUntil = Ships.Now() + ShipConfig.Defense.BoostTime
	effects:FireAllClients("Boost", ship.Id, ShipConfig.Defense.BoostTime)
	return true
end

-- Validates and fires. `aimPoint` comes from the client, so it is only ever a direction and range.
function Weapons.Fire(ship, weapon, aimPoint)
	local action = fire[weapon]
	if not action or not Weapons.Active or not Ships.Alive(ship) then return false end
	if typeof(aimPoint) ~= "Vector3" or not (aimPoint.Magnitude < 10000) then return false end
	local now = Ships.Now()
	if now < (ship.ReadyAt[weapon] or 0) then return false end
	if not action(ship, aimPoint) then return false end
	if weapon ~= "Defense" then ship.RevealUntil = now + ShipConfig.Detection.FiringTime end
	local reload = ship.Config[weapon].ReloadTime * ship.Multipliers.Reload
	ship.ReadyAt[weapon] = now + reload
	ship.Model:SetAttribute("NavalReady" .. weapon, workspace:GetServerTimeNow() + reload)
	return true
end

local function shellImpact(id, shell, kind, position, target)
	shells[id] = nil
	local dealt, sunk = 0, false
	local victim = target
	if target then
		dealt, sunk = damage(target, shell.Damage, shell.Owner, shell.Weapon)
	elseif kind == "Water" then
		local near = ShipConfig.NearMiss
		for _, ship in Ships.List do
			if ship.Health > 0 and ship.Team ~= shell.Owner.Team then
				local gap = ((ship.State.Position - position) * FLAT).Magnitude - ship.Config.HitSize.X / 2
				if gap < near.Radius then
					dealt, sunk = damage(ship, shell.Damage * near.Fraction, shell.Owner, shell.Weapon)
					victim = ship
					break
				end
			end
		end
	end
	effects:FireAllClients("Impact", id, kind, position, dealt, sunk, shell.Owner.Id, if victim then victim.Id else 0)
end

local function stepShells(dt)
	for id, shell in shells do
		local from = shell.Position
		local gravity = Vector3.yAxis * -shell.Gravity
		local to = from + shell.Velocity * dt + gravity * (0.5 * dt * dt)
		local path = to - from
		local best, kind, target = math.huge, nil, nil
		if to.Y <= 0 then best, kind = if from.Y <= 0 then 0 else from.Y / (from.Y - to.Y), "Water" end
		local rock = World.Raycast(from, path)
		if rock then
			local t = rock.Distance / path.Magnitude
			if t < best then best, kind = t, "Island" end
		end
		for _, ship in Ships.List do
			if ship.Health > 0 and ship.Team ~= shell.Owner.Team then
				local t = ShipMotion.SegmentBox(from, to, Ships.Box(ship), ship.Config.HitSize)
				if t and t < best then best, kind, target = t, "Ship", ship end
			end
		end
		for _, shot in Weapons.Guided do
			if AIR[shot.Kind] and shot.Owner.Team ~= shell.Owner.Team then
				local t = ShipMotion.SegmentBox(from, to, CFrame.new(shot.Position), Vector3.one * 9)
				if t and t < best then
					best, kind, target = t, "Air", nil
					shot.Health -= 2
				end
			end
		end
		shell.Age += dt
		if kind then
			shellImpact(id, shell, kind, from + path * best, target)
		elseif shell.Age > 6 then
			shellImpact(id, shell, "Expired", to, nil)
		else
			shell.Position = to
			shell.Velocity += gravity * dt
		end
	end
end

local function finish(shot, kind, position, target)
	if not Weapons.Guided[shot.Id] then return end
	Weapons.Guided[shot.Id] = nil
	local dealt, sunk = 0, false
	if target then dealt, sunk = damage(target, shot.Damage, shot.Owner, shot.Kind) end
	effects:FireAllClients("End", shot.Id, kind, position, dealt, shot.Owner.Id, sunk, if target then target.Id else 0)
end

local function turn(direction, wanted, limit)
	local angle = direction:Angle(wanted)
	if angle <= limit then return wanted end
	local axis = direction:Cross(wanted)
	if axis.Magnitude < 1e-3 then axis = Vector3.yAxis end
	return CFrame.fromAxisAngle(axis.Unit, limit):VectorToWorldSpace(direction).Unit
end

local function stepMissile(shot, dt)
	local settings = ShipConfig.Missile
	shot.Age += dt
	if shot.Age < 0 then return end
	if shot.Age > settings.Life then return finish(shot, "Air", shot.Position) end
	shot.Speed = math.min(shot.Speed + settings.Boost * dt, settings.Speed)
	local target = shot.Target
	if Ships.Alive(target) then
		if shot.Age > 0.45 then
			local aim = target.State.Position + Vector3.yAxis * 3
			local distance = ((aim - shot.Position) * FLAT).Magnitude
			-- Skim at cruise height, then dive onto the hull.
			if distance > 130 then aim += Vector3.yAxis * settings.Cruise end
			shot.Direction = turn(shot.Direction, (aim - shot.Position).Unit, settings.TurnRate * dt)
		end
	end
	local from = shot.Position
	local path = shot.Direction * shot.Speed * dt
	local to = from + path
	if to.Y <= 0 then return finish(shot, "Water", to * FLAT) end
	local rock = World.Raycast(from, path)
	if rock then return finish(shot, "Island", rock.Position) end
	for _, ship in Ships.List do
		if ship.Health > 0 and ship.Team ~= shot.Owner.Team
			and ShipMotion.SegmentBox(from, to, Ships.Box(ship), ship.Config.HitSize + Vector3.one * 2) then
			return finish(shot, "Ship", to, ship)
		end
	end
	shot.Position = to
end

local function stepTorpedo(shot, dt)
	local settings = ShipConfig.Torpedo
	local step = settings.Speed * dt
	shot.Age += dt
	if shot.Target and shot.Age > settings.Arm then
		local offset = (shot.Target.State.Position - shot.Position) * FLAT
		if not Ships.Alive(shot.Target) or offset.Magnitude < 1 or shot.Direction:Angle(offset) > settings.SeekAngle then
			shot.Target = nil -- shaken off; it runs straight on
		else
			-- Aims a little ahead and a wandering distance beside the hull.
			local ahead = offset + shot.Target.State.Velocity * math.min(offset.Magnitude / settings.Speed, 2) * 0.55
			local side = Vector3.new(-offset.Z, 0, offset.X).Unit
			local wander = shot.Error + math.sin(shot.Age * 0.9 + shot.Drift) * settings.Error * 0.6
			local wanted = ahead + side * wander
			local turned = turn(shot.Direction, wanted.Unit, settings.TurnRate * dt) * FLAT
			shot.Direction = turned.Unit
		end
	end
	shot.Position += shot.Direction * step
	shot.Travelled += step
	local position = shot.Position
	if shot.Travelled > settings.Range then return finish(shot, "Expired", position) end
	for _, island in World.Islands do
		if ((position - island.Position) * FLAT).Magnitude < island.Radius * 0.96 then return finish(shot, "Water", position) end
	end
	for _, ship in Ships.List do
		if ship.Health > 0 and ship.Team ~= shot.Owner.Team
			and ((ship.State.Position - position) * FLAT).Magnitude < ship.Config.HitSize.X / 2 + 2 then
			return finish(shot, "Torpedo", position, ship)
		end
	end
end

local function stepHelicopter(shot, dt)
	local settings = ShipConfig.Helicopter
	shot.Age += dt
	if shot.Health <= 0 then return finish(shot, "Air", shot.Position) end
	if shot.Age > 60 then return finish(shot, "Expired", shot.Position) end
	local goal
	if shot.Phase == "Go" then
		if not Ships.Alive(shot.Target) then shot.Target = nearestEnemy(shot.Owner.Team, shot.Position, 500) end
		if not shot.Target or not Weapons.Active then
			shot.Phase = "Back"
		else
			local center = shot.Target.State.Position
			local away = (shot.Position - center) * FLAT
			away = if away.Magnitude > 1 then away.Unit else Vector3.xAxis
			local orbit = CFrame.Angles(0, 0.35 * shot.Side, 0):VectorToWorldSpace(away)
			goal = center + orbit * settings.Standoff + Vector3.yAxis * settings.Altitude
			if ((shot.Position - center) * FLAT).Magnitude < settings.Standoff * 1.6 then
				shot.AttackFor += dt
				shot.NextShot -= dt
				if shot.NextShot <= 0 then
					shot.NextShot = settings.Interval
					local state = shot.Target.State
					local cannon = { ShellSpeed = 260, Gravity = 20, MaxRange = 400 }
					local aim = ShipMotion.Lead(shot.Position, state.Position + Vector3.yAxis * 2, state.Velocity, cannon.ShellSpeed, 0)
						+ Vector3.new(random:NextNumber(-5, 5), 0, random:NextNumber(-5, 5))
					local id, velocity = addShell(shot.Owner, shot.Position, aim, cannon, shot.Damage, "Helicopter")
					effects:FireAllClients("Shot", 0, { id }, { shot.Position }, { velocity }, cannon.Gravity)
				end
				if shot.AttackFor > settings.Attack then shot.Phase = "Back" end
			end
		end
	end
	if shot.Phase == "Back" then
		if not Ships.Alive(shot.Owner) then return finish(shot, "Expired", shot.Position) end
		goal = shot.Owner.State.Position + Vector3.yAxis * 12
		if ((goal - shot.Position) * FLAT).Magnitude < 14 then return finish(shot, "Expired", shot.Position) end
	end
	local offset = goal - shot.Position
	local wanted = if offset.Magnitude > 1 then offset.Unit * math.min(settings.Speed, offset.Magnitude * 2) else Vector3.zero
	shot.Velocity = shot.Velocity:Lerp(wanted, 1 - math.exp(-2.2 * dt))
	shot.Position += shot.Velocity * dt
	-- Climb over islands instead of flying through them.
	local ground = World.Raycast(shot.Position + Vector3.yAxis * 80, Vector3.yAxis * -95)
	if ground and shot.Position.Y < ground.Position.Y + 10 then
		shot.Position = Vector3.new(shot.Position.X, ground.Position.Y + 10, shot.Position.Z)
	end
end

-- Flight for the aircraft: constant speed, limited turn rate and climb angle.
local function steer(shot, goal, speed, rate, dt)
	local offset = goal - shot.Position
	if offset.Magnitude > 1 then
		local direction = turn(shot.Direction, offset.Unit, rate * dt)
		local flat = direction * FLAT
		if flat.Magnitude > 0.05 then
			local climb = math.clamp(direction.Y, -0.5, 0.5)
			direction = flat.Unit * math.sqrt(1 - climb * climb) + Vector3.yAxis * climb
		end
		shot.Direction = direction
	end
	shot.Speed += (speed - shot.Speed) * (1 - math.exp(-1.5 * dt))
	shot.Position += shot.Direction * shot.Speed * dt
	shot.Velocity = shot.Direction * shot.Speed
	-- Never through an island or into the sea.
	local ground = World.Raycast(shot.Position + Vector3.yAxis * 80, Vector3.yAxis * -95)
	local floor = if ground then ground.Position.Y + 12 else 8
	if shot.Position.Y < floor then shot.Position = Vector3.new(shot.Position.X, floor, shot.Position.Z) end
end

-- A bomb falls for a moment, then hits the first enemy hull under it or the water.
local function dropBomb(shot, point, damageEach)
	task.delay(0.45, function()
		if not Weapons.Active then return end
		for _, ship in Ships.List do
			if ship.Health > 0 and ship.Team ~= shot.Owner.Team
				and ShipMotion.SegmentBox(point + Vector3.yAxis * 30, point - Vector3.yAxis * 30, Ships.Box(ship), ship.Config.HitSize + Vector3.new(2, 0, 2)) then
				local dealt, sunk = damage(ship, damageEach, shot.Owner, "Strike")
				effects:FireAllClients("Impact", 0, "Ship", point * FLAT + Vector3.yAxis * 4, dealt, sunk, shot.Owner.Id, ship.Id)
				return
			end
		end
		effects:FireAllClients("Impact", 0, "Water", point * FLAT, 0, false, shot.Owner.Id, 0)
	end)
end

local function land(shot, dt, settings)
	if not Ships.Alive(shot.Owner) then return finish(shot, "Air", shot.Position) end
	local home = shot.Owner.State.Position
	local distance = ((home - shot.Position) * FLAT).Magnitude
	-- Final approach comes in low along the deck.
	steer(shot, home + Vector3.yAxis * (if distance < 160 then 7 else 30), if distance < 120 then settings.Speed * 0.6 else settings.Speed, settings.TurnRate, dt)
	if distance < 22 and shot.Position.Y < 16 then return finish(shot, "Expired", shot.Position) end
end

local function stepStrike(shot, dt)
	local settings = ShipConfig.Strike
	shot.Age += dt
	if shot.Health <= 0 then return finish(shot, "Air", shot.Position) end
	if shot.Age < 0 then return end -- waiting for the catapult
	if shot.Age > 80 then return finish(shot, "Expired", shot.Position) end
	if shot.Phase == "Back" or not Weapons.Active then return land(shot, dt, settings) end
	if not Ships.Alive(shot.Target) then
		shot.Target = nearestEnemy(shot.Owner.Team, shot.Position, 700)
		if not shot.Target then shot.Phase = "Back" return land(shot, dt, settings) end
	end
	local target = shot.Target
	local aim = target.State.Position + target.State.Velocity * 0.5
	local offset = (aim - shot.Position) * FLAT
	local distance = offset.Magnitude
	if shot.Age < 1.2 then
		-- The launch: straight ahead, climbing away from the deck.
		steer(shot, shot.Position + shot.Direction * 100 + Vector3.yAxis * 26, settings.Speed, settings.TurnRate, dt)
	elseif shot.Phase == "Run" then
		local height = settings.LowAltitude + (settings.Altitude - settings.LowAltitude) * math.clamp((distance - 90) / 330, 0, 1)
		steer(shot, aim + Vector3.yAxis * height, settings.Speed, settings.TurnRate, dt)
		if shot.Bombs <= 0 and distance < settings.Release + 14 and distance > settings.Release - 14 and distance > 1
			and shot.Direction:Dot(offset.Unit) > 0.93 then
			local count = math.min(settings.BombsPerPass, shot.BombsLeft)
			shot.Bombs = count
			shot.BombsLeft -= count
			shot.Passes -= 1
			-- The bombs leave in a stick, spaced along the line of flight.
			local forward = (shot.Direction * FLAT).Unit
			local ahead = shot.Position * FLAT + forward * shot.Speed * 0.45
			for bomb = 1, count do
				dropBomb(shot, ahead + forward * (bomb - 2) * 7, shot.Damage)
			end
			shot.Phase = "Climb"
			shot.Bombs = 0
		end
	elseif shot.Phase == "Climb" then
		steer(shot, shot.Position + shot.Direction * 300 + Vector3.yAxis * settings.Altitude, settings.Speed, settings.TurnRate * 0.6, dt)
		if distance > 280 then
			shot.Phase = if shot.Passes > 0 and shot.BombsLeft > 0 then "Run" else "Back"
		end
	end
end

local function nearestAir(owner, point, range)
	local best, bestDistance = nil, range
	for _, other in Weapons.Guided do
		if AIR[other.Kind] and other.Owner.Team ~= owner.Team and other.Health > 0 and other.Age > 0 then
			local distance = (other.Position - point).Magnitude
			if distance < bestDistance then best, bestDistance = other, distance end
		end
	end
	return best
end

local function stepFighter(shot, dt)
	local settings = ShipConfig.Fighter
	shot.Age += dt
	if shot.Health <= 0 then return finish(shot, "Air", shot.Position) end
	if shot.Age < 0 then return end
	if shot.Age > settings.Time + 25 then return finish(shot, "Expired", shot.Position) end
	if not Weapons.Active then return land(shot, dt, settings) end
	if shot.Age > settings.Time and shot.Phase ~= "Back" then shot.Phase = "Back" end
	if shot.Phase == "Back" then return land(shot, dt, settings) end
	if shot.Age < 1.2 then
		return steer(shot, shot.Position + shot.Direction * 100 + Vector3.yAxis * 30, settings.Speed, settings.TurnRate, dt)
	end
	local home = if Ships.Alive(shot.Owner) then shot.Owner.State.Position else shot.Position
	-- The nearest enemy aircraft or helicopter near the fleet; fighters never attack ships.
	local prey = shot.Prey
	if not prey or prey.Health <= 0 or not Weapons.Guided[prey.Id] then
		prey = nearestAir(shot.Owner, shot.Position, settings.SeekRange)
		if prey and ((prey.Position - home) * FLAT).Magnitude > settings.SeekRange + settings.Orbit then prey = nil end
		shot.Prey = prey
	end
	shot.Target = prey
	if prey then
		local velocity = prey.Velocity or Vector3.zero
		local aim = prey.Position + velocity * 0.45
		local distance = (aim - shot.Position).Magnitude
		-- Close in fast, then match speed so a slow helicopter is not overshot every pass.
		local speed = if distance < 140 then math.max(velocity.Magnitude * 1.25, 95) else settings.Speed
		steer(shot, aim, speed, settings.TurnRate, dt)
		shot.NextGun -= dt
		if distance < settings.GunRange and shot.Direction:Dot((prey.Position - shot.Position).Unit) > 0.9 and shot.NextGun <= 0 then
			shot.NextGun = settings.GunInterval
			local hit = random:NextNumber() < settings.GunChance
			if hit then prey.Health -= 1 end
			effects:FireAllClients("Gun", shot.Position, if hit then prey.Position else prey.Position + Vector3.new(random:NextNumber(-9, 9), random:NextNumber(-5, 5), random:NextNumber(-9, 9)), hit)
		end
	else
		-- Patrol: circle over the carrier, always aiming a little ahead on the circle.
		local relative = (shot.Position - home) * FLAT
		local angle = math.atan2(relative.Z, relative.X) + 0.7
		steer(shot, home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * settings.Orbit + Vector3.yAxis * settings.Altitude, settings.Speed * 0.8, settings.TurnRate, dt)
	end
end

local function stepDefense(ship, now)
	local settings = ShipConfig.Defense
	if ship.RefillAt and now >= ship.RefillAt then
		ship.RefillAt, ship.Ammo = nil, ship.MaxAmmo
		ship.Model:SetAttribute("NavalAmmo", ship.Ammo)
	end
	local boosted = now < ship.BoostUntil
	if now < ship.DefenseAt or (ship.Ammo <= 0 and not boosted) then return end
	local best, bestDistance = nil, settings.Range
	for _, shot in Weapons.Guided do
		if shot.Owner.Team ~= ship.Team and shot.Kind ~= "Torpedo" and shot.Health > 0 and shot.Age > 0.3 then
			local distance = (shot.Position - ship.State.Position).Magnitude
			-- Missiles aimed at this ship come first.
			if shot.Target == ship then distance *= 0.6 end
			if distance < bestDistance then best, bestDistance = shot, distance end
		end
	end
	if not best then return end
	ship.DefenseAt = now + (if boosted then settings.BoostInterval else settings.Interval)
	if not boosted then
		ship.Ammo -= 1
		ship.Model:SetAttribute("NavalAmmo", ship.Ammo)
		if ship.Ammo <= 0 then ship.RefillAt = now + settings.Refill end
	end
	local hit = random:NextNumber() < (if boosted then settings.BoostChance else ship.Config.Defense.Chance)
	effects:FireAllClients("Defense", ship.Id, best.Id, hit)
	if hit then
		best.Health -= 1
		if best.Health <= 0 then finish(best, "Air", best.Position) end
	end
end

function Weapons.Step(dt)
	stepShells(dt)
	for _, shot in Weapons.Guided do
		if shot.Kind == "Missile" then stepMissile(shot, dt)
		elseif shot.Kind == "Torpedo" then stepTorpedo(shot, dt)
		elseif shot.Kind == "Strike" then stepStrike(shot, dt)
		elseif shot.Kind == "Fighter" then stepFighter(shot, dt)
		else stepHelicopter(shot, dt) end
	end
	if Weapons.Active then
		local now = Ships.Now()
		for _, ship in Ships.List do
			if ship.Health > 0 then stepDefense(ship, now) end
		end
	end
end

return Weapons
