-- All balance numbers. Weapons are per class; upgrades and cosmetics are at the bottom.
local ShipConfig = {}

local function class(data)
	data.Acceleration = data.Acceleration or 11
	data.Deceleration = data.Deceleration or 15
	data.HalfAheadSpeed = data.FullAheadSpeed * 0.5
	data.ReverseSpeed = data.FullAheadSpeed * 0.32
	data.CollisionRadius = data.CollisionRadius or 5
	return data
end

ShipConfig.TeamSize = 4
ShipConfig.Bounds = 800
ShipConfig.ClassOrder = { "Destroyer", "Cruiser", "Carrier", "Battleship" }
ShipConfig.WeaponOrder = { "Cannon", "Missile", "Torpedo", "Helicopter", "Defense" }

ShipConfig.Classes = {
	Destroyer = class({
		DisplayName = "AN D-01 Swiftwind",
		ClassName = "DESTROYER", Code = "DD",
		Role = "Fast scout. Heavy torpedo spread.",
		Price = 0,
		MaxHealth = 465000,
		FullAheadSpeed = 65,
		HitSize = Vector3.new(8, 8, 7),
		RadarRange = 480, Signature = 0.78,
		Cannon = { Damage = 17000, ReloadTime = 2.4, ShellSpeed = 420, Gravity = 40, MaxRange = 800,
			Muzzles = { Vector3.new(2.8, -0.1, -3.2), Vector3.new(3.1, -0.1, -3.2) } }, -- both from the one gun on her right
		Missile = { Count = 2, Damage = 20000, ReloadTime = 14 },
		Torpedo = { Count = 4, Damage = 20000, ReloadTime = 16, Spread = 5 },
		Helicopter = { Count = 1, Damage = 7000, ReloadTime = 40 },
		Defense = { Chance = 0.27, ReloadTime = 26 },
	}),
	Cruiser = class({
		DisplayName = "AN C-07 Tidewarden",
		ClassName = "CRUISER", Code = "CA",
		Role = "All-rounder. Missile salvos, strong air defense.",
		Price = 1500,
		MaxHealth = 470000,
		FullAheadSpeed = 52,
		HitSize = Vector3.new(8.5, 8, 7.5),
		RadarRange = 520, Signature = 1,
		Cannon = { Damage = 8500, ReloadTime = 3, ShellSpeed = 420, Gravity = 40, MaxRange = 950,
			Muzzles = { Vector3.new(2.8, -0.1, -3.2), Vector3.new(3.1, -0.1, -3.2), Vector3.new(-2.8, -0.1, -3.2), Vector3.new(-3.1, -0.1, -3.2) } }, -- a gun on each side, each leaving two shells
		Missile = { Count = 4, Damage = 20000, ReloadTime = 15 },
		Torpedo = { Count = 2, Damage = 23000, ReloadTime = 22, Spread = 6 },
		Helicopter = { Count = 1, Damage = 7000, ReloadTime = 38 },
		Defense = { Chance = 0.4, ReloadTime = 22 },
	}),
	Carrier = class({
		DisplayName = "AN V-03 Skyhaven",
		ClassName = "CARRIER", Code = "CV",
		Role = "Support. Air wing of bombers and fighters, long radar.",
		Price = 3500,
		MaxHealth = 470000,
		FullAheadSpeed = 42,
		HitSize = Vector3.new(9, 8, 8.5),
		RadarRange = 680, Signature = 1.05,
		Cannon = { Damage = 9000, ReloadTime = 2.8, ShellSpeed = 420, Gravity = 40, MaxRange = 900,
			Muzzles = { Vector3.new(2.85, -0.48, -2.2), Vector3.new(3.05, -0.48, -2.2) } }, -- the one small gun on her right
		Missile = { Count = 2, Damage = 20000, ReloadTime = 16 },
		Torpedo = { Count = 2, Damage = 26000, ReloadTime = 26, Spread = 5 },
		-- Her air wing instead of helicopters: Count strike aircraft carrying Bombs bombs of Damage each,
		-- and Fighters interceptors that only ever hunt enemy aircraft and helicopters.
		Helicopter = { Wing = true, Count = 3, Fighters = 3, Bombs = 6, Damage = 5500, ReloadTime = 32 },
		Defense = { Chance = 0.34, ReloadTime = 24 },
	}),
	Battleship = class({
		DisplayName = "AN B-02 Ironcrown",
		ClassName = "BATTLESHIP", Code = "BB",
		Role = "Front line. Slow, long-range heavy guns.",
		Price = 5000,
		MaxHealth = 610000,
		FullAheadSpeed = 38,
		HitSize = Vector3.new(9.5, 8.5, 9),
		RadarRange = 440, Signature = 1.12,
		Cannon = { Damage = 18000, ReloadTime = 7, ShellSpeed = 460, Gravity = 40, MaxRange = 1150,
			Muzzles = { Vector3.new(3.06, -0.55, -3.25), Vector3.new(3.74, -0.55, -3.25), Vector3.new(-3.06, -0.55, -3.25), Vector3.new(-3.74, -0.55, -3.25) } }, -- a triple turret on each side
		Missile = { Count = 2, Damage = 20000, ReloadTime = 19 },
		Torpedo = { Count = 2, Damage = 26000, ReloadTime = 28, Spread = 5 },
		Helicopter = { Count = 1, Damage = 7000, ReloadTime = 42 },
		Defense = { Chance = 0.3, ReloadTime = 26 },
	}),
}
ShipConfig.DefaultClass = "Destroyer"
-- The four original keys stay exactly as they are: saved profiles store them. Each one is also the Hull
-- (model, rig and HUD picture) and the first ship of its class.
for name, ship in ShipConfig.Classes do
	ship.Id, ship.Hull = name, name
	ship.BotRange = ({ Destroyer = 270, Cruiser = 340, Carrier = 480, Battleship = 420 })[name]
end

-- ===== The 16 variants (SHIPS.md, section 2) =====
-- Every number below is the proposed multiplier of SHIPS.md applied to the first ship of the class.
-- None of it is final balance: it waits for the bot simulation of tools/playtest/README.md.
-- Assumptions where SHIPS.md gives no number:
--   * "meriam Nx" without a noun scales Cannon.Damage; the muzzle layout stays the hull's own
--     (Broadside is the exception: 6 barrels), because the variants still wear their hull's model.
--   * "reload Nx" and "jeda Nx" scale ReloadTime (below 1 means faster); "jangkauan" scales MaxRange.
--   * "pertahanan 0,8x / 1,2x" scales Defense.Chance; "pertahanan 0,65 / 0,45" are absolute chances.
--   * "radar", "signature", "HP", "kecepatan" scale RadarRange, Signature, MaxHealth, FullAheadSpeed.
--   * Bomb count is the bombs one aircraft carries, dropped BombsPerPass at a time (see Weapons.lua).
-- Price: none of the 16 has a decided price. Price stays nil (not for sale, not unlocked by anything);
-- ProposedPrice is only what SHIPS.md suggested for the five of stage 1.
local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, item in value do result[key] = copy(item) end
	return result
end

local function scale(into, factors)
	for key, factor in factors do into[key] = into[key] * factor end
end

local function variant(id, baseName, spec)
	local base = ShipConfig.Classes[baseName]
	local ship = copy(base)
	ship.Id, ship.Hull, ship.Base = id, base.Hull, baseName
	ship.DisplayName, ship.Role, ship.Price = spec.DisplayName, spec.Role, nil
	ship.ProposedPrice, ship.BotRange = spec.ProposedPrice, spec.BotRange or base.BotRange
	ship.MaxHealth = math.round(ship.MaxHealth * (spec.Health or 1))
	ship.FullAheadSpeed = ship.FullAheadSpeed * (spec.Speed or 1)
	ship.RadarRange = math.round(ship.RadarRange * (spec.Radar or 1))
	ship.Signature = ship.Signature * (spec.Signature or 1)
	for weapon, factors in spec.Scale or {} do scale(ship[weapon], factors) end
	for weapon, values in spec.Set or {} do
		for key, value in values do ship[weapon][key] = value end
	end
	for _, weapon in { "Cannon", "Missile", "Torpedo", "Helicopter" } do
		if ship[weapon].Damage then ship[weapon].Damage = math.round(ship[weapon].Damage) end
		if ship[weapon].MaxRange then ship[weapon].MaxRange = math.round(ship[weapon].MaxRange) end
	end
	ship.HalfAheadSpeed = ship.FullAheadSpeed * 0.5
	ship.ReverseSpeed = ship.FullAheadSpeed * 0.32
	ShipConfig.Classes[id] = ship
end

-- Guns of Broadside: the battleship's four barrels plus one more on each flank, six in a salvo.
local BROADSIDE_MUZZLES = {
	Vector3.new(3.06, -0.55, -3.25), Vector3.new(3.74, -0.55, -3.25), Vector3.new(3.4, -0.55, -0.4),
	Vector3.new(-3.06, -0.55, -3.25), Vector3.new(-3.74, -0.55, -3.25), Vector3.new(-3.4, -0.55, -0.4),
}

-- Destroyers (base Swiftwind)
variant("Hailstorm", "Destroyer", {
	DisplayName = "AN D-09 Hailstorm", Role = "Rapid-fire gunboat. Rains small shells, few torpedoes.", ProposedPrice = 800,
	Health = 0.9, BotRange = 230,
	Scale = { Cannon = { ReloadTime = 0.45, Damage = 0.4, MaxRange = 0.8 } },
	Set = { Torpedo = { Count = 2 } },
})
variant("Sparkgrass", "Destroyer", {
	DisplayName = "AN D-05 Sparkgrass", Role = "Radar picket. Sees far, hard to see, weak guns.", BotRange = 330,
	Radar = 1.45, Signature = 0.65,
	Scale = { Cannon = { Damage = 0.6 } },
})
variant("Undertow", "Destroyer", {
	DisplayName = "AN D-12 Undertow", Role = "Torpedo boat. One big strike, then away. No helicopter.", BotRange = 300,
	Scale = { Torpedo = { Damage = 1.2, ReloadTime = 1.3 }, Cannon = { Damage = 0.5 } },
	Set = { Torpedo = { Count = 6, Spread = 4 }, Helicopter = { Count = 0 } },
})
variant("Mirage", "Destroyer", {
	DisplayName = "AN D-16 Mirage", Role = "Infiltrator. Nearly unseen until it fires. Four missiles.", BotRange = 300,
	Signature = 0.5, Radar = 0.9,
	Set = { Missile = { Count = 4 } },
})

-- Cruisers (base Tidewarden)
variant("Lancer", "Cruiser", {
	DisplayName = "AN C-11 Lancer", Role = "Missile cruiser. Long-range salvos of eight.", ProposedPrice = 2800, BotRange = 420,
	Scale = { Missile = { ReloadTime = 0.85 }, Cannon = { Damage = 0.6 }, Defense = { Chance = 0.8 } },
	Set = { Missile = { Count = 8 } },
})
variant("Bulwark", "Cruiser", {
	DisplayName = "AN C-14 Bulwark", Role = "Air-defense cruiser. Counters carrier wings and missiles.", ProposedPrice = 3200, BotRange = 330,
	Speed = 0.92,
	Scale = { Defense = { ReloadTime = 0.6 } },
	Set = { Defense = { Chance = 0.65, Ammo = 12 }, Missile = { Count = 2 } }, -- ShipConfig.Defense.Ammo 8 + 50%
})
variant("Harrier", "Cruiser", {
	DisplayName = "AN C-18 Harrier", Role = "Helicopter cruiser. Two helicopters at once.", BotRange = 360,
	Scale = { Helicopter = { ReloadTime = 0.8 }, Cannon = { Damage = 0.5 } },
	Set = { Helicopter = { Count = 2 } },
})
variant("Thunderhead", "Cruiser", {
	DisplayName = "AN C-22 Thunderhead", Role = "Heavy cruiser. Big guns, slow.", BotRange = 400,
	Health = 1.15, Speed = 0.88,
	Scale = { Cannon = { Damage = 1.8, ReloadTime = 1.5, MaxRange = 1.1 } },
})

-- Carriers (base Skyhaven: 3 bombers and 3 fighters)
variant("Wrenlet", "Carrier", {
	DisplayName = "AN V-06 Wrenlet", Role = "Light carrier. Many fighters, few bombers.", ProposedPrice = 2200, BotRange = 440,
	Health = 0.8, Speed = 1.15, Radar = 0.9,
	Set = { Helicopter = { Count = 2, Fighters = 5 } },
})
variant("Stormcaller", "Carrier", {
	DisplayName = "AN V-10 Stormcaller", Role = "Strike carrier. Bombers only, no fighters.", BotRange = 480,
	Scale = { Helicopter = { ReloadTime = 1.2 } },
	Set = { Helicopter = { Count = 5, Fighters = 0, Bombs = 8 } },
})
variant("Sentinel", "Carrier", {
	DisplayName = "AN V-13 Sentinel", Role = "Air watch. Longest radar, strong air defense.", BotRange = 500,
	Radar = 1.35,
	Set = { Helicopter = { Count = 2, Fighters = 2 }, Defense = { Chance = 0.45 } },
})
variant("Dawnbreaker", "Carrier", {
	DisplayName = "AN V-17 Dawnbreaker", Role = "Fleet carrier. Biggest wing, slowest.", BotRange = 480,
	Health = 1.2, Speed = 0.85,
	Set = { Helicopter = { Count = 4, Fighters = 4 } },
})

-- Battleships (base Ironcrown)
variant("Bastion", "Battleship", {
	DisplayName = "AN B-05 Bastion", Role = "Fleet shield. Very tough, slow.", BotRange = 380,
	Health = 1.35, Speed = 0.85,
	Scale = { Cannon = { Damage = 0.8 }, Defense = { Chance = 1.2 } },
})
variant("Longspear", "Battleship", {
	DisplayName = "AN B-08 Longspear", Role = "Sniper. Longest reach, slow reload.", ProposedPrice = 6500, BotRange = 560,
	Health = 0.85, Radar = 1.15,
	Scale = { Cannon = { MaxRange = 1.3, ShellSpeed = 1.15, Damage = 1.5, ReloadTime = 1.4 } },
})
variant("Tempest", "Battleship", {
	DisplayName = "AN B-11 Tempest", Role = "Fast battleship. Agile but fragile.", BotRange = 360,
	Health = 0.8, Speed = 1.3,
	Scale = { Cannon = { Damage = 0.75 } },
	Set = { Torpedo = { Count = 3 } },
})
variant("Broadside", "Battleship", {
	DisplayName = "AN B-15 Broadside", Role = "Side batteries. Six barrels, deadly up close.", BotRange = 300,
	Scale = { Cannon = { Damage = 0.8, ReloadTime = 0.85, MaxRange = 0.75 } },
	Set = { Cannon = { Muzzles = BROADSIDE_MUZZLES } },
})

-- Menu order: the class by class list of SHIPS.md. HullShips lists the ships of one class in that order.
ShipConfig.ShipOrder = {
	"Destroyer", "Hailstorm", "Sparkgrass", "Undertow", "Mirage",
	"Cruiser", "Lancer", "Bulwark", "Harrier", "Thunderhead",
	"Carrier", "Wrenlet", "Stormcaller", "Sentinel", "Dawnbreaker",
	"Battleship", "Bastion", "Longspear", "Tempest", "Broadside",
}
ShipConfig.HullShips = {}
for _, id in ShipConfig.ShipOrder do
	local hull = ShipConfig.Classes[id].Hull
	ShipConfig.HullShips[hull] = ShipConfig.HullShips[hull] or {}
	table.insert(ShipConfig.HullShips[hull], id)
end

-- Can this ship be bought in port? Only ships with a price decided by the owner can.
function ShipConfig.ForSale(id)
	local ship = ShipConfig.Classes[id]
	return ship ~= nil and ship.Price ~= nil
end
-- The model, rig and HUD picture a ship wears: its hull's (the variants have no uploaded model yet).
function ShipConfig.HullOf(id)
	local ship = ShipConfig.Classes[id]
	return if ship then ship.Hull else id
end
-- How many defense shots a ship holds before the refill.
function ShipConfig.DefenseAmmo(ship)
	return ship.Defense.Ammo or ShipConfig.Defense.Ammo
end

-- Shared weapon behavior.
ShipConfig.NearMiss = { Radius = 7, Fraction = 0.3 } -- shells that splash beside a hull
-- An enemy shows up when any ship of the team has it in radar range with no island between.
-- Signature scales the range at which a class is picked up: destroyers slip closer than battleships.
-- Firing gives a ship away from further off; Near is close enough to notice past a shoreline.
ShipConfig.Detection = { Near = 90, FiringBoost = 1.4, FiringTime = 3, Linger = 2.5, Interval = 0.2 }
-- Guns lead a target by themselves. It is picked near the crosshair and kept until TrackAngle.
ShipConfig.AutoAim = { HalfAngle = math.rad(9), TouchHalfAngle = math.rad(13), TrackAngle = math.rad(18) }
ShipConfig.Zoom = { 2, 4, 6, 9, 12, 16 } -- gun sight magnifications
ShipConfig.Lock = { Time = 1.5, Range = 1100, HalfAngle = math.rad(14) }
ShipConfig.Missile = { Speed = 190, Launch = 70, Boost = 130, TurnRate = 1.9, Life = 11, Cruise = 16 }
-- Torpedoes home, but turn slowly, aim up to Error studs beside the hull and lose a target that
-- gets outside SeekAngle, so a hard turn at the right moment shakes them off.
ShipConfig.Torpedo = { Speed = 92, Range = 700, WarnRange = 260, TurnRate = 0.4, Arm = 0.7, Error = 9, SeekAngle = math.rad(55), SeekRange = 620 }
ShipConfig.Helicopter = { Speed = 85, Range = 1100, Altitude = 30, Attack = 14, Interval = 1.3, Health = 4, Standoff = 100 }
-- The carrier's aircraft fly at Speed and turn at most TurnRate radians a second, so they swing wide
-- after a pass. Strike aircraft drop their bombs about Release studs before the target.
ShipConfig.Strike = { Speed = 150, TurnRate = 1.7, Altitude = 45, LowAltitude = 18, Release = 66, Health = 3, Passes = 2, BombsPerPass = 3 }
ShipConfig.Fighter = { Speed = 175, TurnRate = 2.6, Altitude = 42, Orbit = 120, Health = 3, SeekRange = 760, GunRange = 170, GunInterval = 0.22, GunChance = 0.5, Time = 75 }
ShipConfig.Defense = { Range = 220, Interval = 0.5, Ammo = 8, Refill = 12, BoostTime = 4, BoostChance = 0.8, BoostInterval = 0.25 }

-- Small capped upgrades: level 5 is +10%.
ShipConfig.UpgradeOrder = { "Hull", "Engine", "Reload" }
ShipConfig.Upgrades = {
	Hull = { Label = "HULL PLATING", Text = "+2% max hull" },
	Engine = { Label = "TURBINES", Text = "+2% speed" },
	Reload = { Label = "AUTOLOADERS", Text = "-2% reload time" },
}
ShipConfig.UpgradeStep = 0.02
ShipConfig.UpgradeMax = 5
function ShipConfig.UpgradePrice(level) return 250 * (level + 1) end

ShipConfig.Rewards = { Base = 60, Win = 150, Kill = 60, Assist = 30, DamagePerCoin = 4000 }
function ShipConfig.LevelFromXp(xp) return math.floor(math.sqrt(xp / 250)) + 1 end
function ShipConfig.XpForLevel(level) return 250 * (level - 1) ^ 2 end

-- Cosmetics never change combat. GamePass > 0 sells the item for Robux instead of coins;
-- items with neither a coin price nor a pass id stay hidden.
ShipConfig.PaintOrder = { "Standard", "Arctic", "Crimson", "Midnight", "Jade", "Royal" }
ShipConfig.Paints = {
	Standard = { Label = "Standard", Color = Color3.fromRGB(255, 255, 255), Price = 0 },
	Arctic = { Label = "Arctic", Color = Color3.fromRGB(196, 232, 255), Price = 400 },
	Crimson = { Label = "Crimson", Color = Color3.fromRGB(255, 118, 112), Price = 600 },
	Midnight = { Label = "Midnight", Color = Color3.fromRGB(92, 98, 140), Price = 600 },
	Jade = { Label = "Jade", Color = Color3.fromRGB(120, 235, 190), Price = 800 },
	Royal = { Label = "Royal Gold", Color = Color3.fromRGB(255, 208, 96), GamePass = 0 },
}
ShipConfig.WakeOrder = { "Foam", "Azure", "Rose", "Ember", "Aurora" }
ShipConfig.Wakes = {
	Foam = { Label = "Sea Foam", Color = Color3.fromRGB(225, 242, 248), Price = 0 },
	Azure = { Label = "Azure", Color = Color3.fromRGB(90, 200, 255), Price = 400 },
	Rose = { Label = "Rose", Color = Color3.fromRGB(255, 150, 190), Price = 400 },
	Ember = { Label = "Ember", Color = Color3.fromRGB(255, 170, 90), Price = 700 },
	Aurora = { Label = "Aurora", Color = Color3.fromRGB(130, 255, 200), GamePass = 0 },
}

-- Speed and reload multipliers travel on the ship model so the client can predict movement.
function ShipConfig.Multipliers(upgrades)
	local step = ShipConfig.UpgradeStep
	return {
		Hull = 1 + step * (upgrades.Hull or 0),
		Engine = 1 + step * (upgrades.Engine or 0),
		Reload = 1 - step * (upgrades.Reload or 0),
	}
end

return ShipConfig
