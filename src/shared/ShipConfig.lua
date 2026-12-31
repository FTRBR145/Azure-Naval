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
