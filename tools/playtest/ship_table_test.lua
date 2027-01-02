-- Table test for the 20 ships. Run it from the command bar in Studio (Edit mode, place open):
--   loadstring(<this file>)()   or paste it. Prints FAIL lines and a summary; never touches the place.
-- It checks what can be checked without a battle: the table of ShipConfig against SHIPS.md (section 2),
-- the four old keys, and that old save data still repairs. Mechanics (weapons, bots, HUD) need a Play run.
local ShipConfig = require(game.ReplicatedStorage.AzureNaval.ShipConfig)
local fails, checks = 0, 0
local function check(ok, text)
	checks += 1
	if not ok then fails += 1; warn("FAIL " .. text) end
end
local function near(a, b) return math.abs(a - b) <= math.max(1, math.abs(b) * 1e-6) end

check(#ShipConfig.ShipOrder == 20, "ShipOrder has 20 ships")
local perHull = {}
for _, id in ShipConfig.ShipOrder do
	local ship = ShipConfig.Classes[id]
	check(ship ~= nil, id .. " exists")
	if ship then
		perHull[ship.Hull] = (perHull[ship.Hull] or 0) + 1
		check(ship.Id == id, id .. " Id")
		check(table.find(ShipConfig.ClassOrder, ship.Hull) ~= nil, id .. " hull is one of the four classes")
		check(ship.MaxHealth > 0 and ship.FullAheadSpeed > 0 and ship.RadarRange > 0, id .. " basic numbers")
		check(near(ship.HalfAheadSpeed, ship.FullAheadSpeed * 0.5) and near(ship.ReverseSpeed, ship.FullAheadSpeed * 0.32), id .. " derived speeds")
		check(#ship.Cannon.Muzzles >= 1 and ship.Cannon.MaxRange > 0 and ship.Cannon.ReloadTime > 0, id .. " cannon")
		check(ship.Missile.Count >= 0 and ship.Torpedo.Count >= 0 and (ship.Helicopter.Count or 0) >= 0, id .. " counts")
		check(ship.Defense.Chance > 0 and ship.Defense.Chance <= 1 and ship.Defense.ReloadTime > 0, id .. " defense")
		check(ship.BotRange and ship.BotRange > 0, id .. " BotRange")
		check(ship.Price == nil or ship.Hull == id, id .. " only the four old ships have a price")
	end
end
for _, hull in ShipConfig.ClassOrder do check(perHull[hull] == 5, hull .. " has five ships") end
for _, old in { "Destroyer", "Cruiser", "Carrier", "Battleship" } do
	check(ShipConfig.Classes[old] and ShipConfig.Classes[old].Hull == old, old .. " key kept")
end
check(ShipConfig.Classes.Destroyer.Price == 0 and ShipConfig.Classes.Cruiser.Price == 1500 and ShipConfig.Classes.Carrier.Price == 3500 and ShipConfig.Classes.Battleship.Price == 5000, "old prices unchanged")

-- Multipliers of SHIPS.md against the base of the class: { id, field path, expected ratio or absolute }.
local C = ShipConfig.Classes
local function ratio(id, base, get) return get(C[id]) / get(C[base]) end
local expect = {
	{ "Hailstorm", "Destroyer", function(s) return s.Cannon.ReloadTime end, 0.45 },
	{ "Hailstorm", "Destroyer", function(s) return s.Cannon.Damage end, 0.4 },
	{ "Hailstorm", "Destroyer", function(s) return s.Cannon.MaxRange end, 0.8 },
	{ "Hailstorm", "Destroyer", function(s) return s.MaxHealth end, 0.9 },
	{ "Sparkgrass", "Destroyer", function(s) return s.RadarRange end, 1.45 },
	{ "Sparkgrass", "Destroyer", function(s) return s.Signature end, 0.65 },
	{ "Sparkgrass", "Destroyer", function(s) return s.Cannon.Damage end, 0.6 },
	{ "Undertow", "Destroyer", function(s) return s.Torpedo.Damage end, 1.2 },
	{ "Undertow", "Destroyer", function(s) return s.Torpedo.ReloadTime end, 1.3 },
	{ "Undertow", "Destroyer", function(s) return s.Cannon.Damage end, 0.5 },
	{ "Mirage", "Destroyer", function(s) return s.Signature end, 0.5 },
	{ "Mirage", "Destroyer", function(s) return s.RadarRange end, 0.9 },
	{ "Lancer", "Cruiser", function(s) return s.Missile.ReloadTime end, 0.85 },
	{ "Lancer", "Cruiser", function(s) return s.Cannon.Damage end, 0.6 },
	{ "Lancer", "Cruiser", function(s) return s.Defense.Chance end, 0.8 },
	{ "Bulwark", "Cruiser", function(s) return s.Defense.ReloadTime end, 0.6 },
	{ "Bulwark", "Cruiser", function(s) return s.FullAheadSpeed end, 0.92 },
	{ "Harrier", "Cruiser", function(s) return s.Helicopter.ReloadTime end, 0.8 },
	{ "Harrier", "Cruiser", function(s) return s.Cannon.Damage end, 0.5 },
	{ "Thunderhead", "Cruiser", function(s) return s.Cannon.Damage end, 1.8 },
	{ "Thunderhead", "Cruiser", function(s) return s.Cannon.ReloadTime end, 1.5 },
	{ "Thunderhead", "Cruiser", function(s) return s.Cannon.MaxRange end, 1.1 },
	{ "Thunderhead", "Cruiser", function(s) return s.MaxHealth end, 1.15 },
	{ "Thunderhead", "Cruiser", function(s) return s.FullAheadSpeed end, 0.88 },
	{ "Wrenlet", "Carrier", function(s) return s.MaxHealth end, 0.8 },
	{ "Wrenlet", "Carrier", function(s) return s.FullAheadSpeed end, 1.15 },
	{ "Wrenlet", "Carrier", function(s) return s.RadarRange end, 0.9 },
	{ "Stormcaller", "Carrier", function(s) return s.Helicopter.ReloadTime end, 1.2 },
	{ "Sentinel", "Carrier", function(s) return s.RadarRange end, 1.35 },
	{ "Dawnbreaker", "Carrier", function(s) return s.MaxHealth end, 1.2 },
	{ "Dawnbreaker", "Carrier", function(s) return s.FullAheadSpeed end, 0.85 },
	{ "Bastion", "Battleship", function(s) return s.MaxHealth end, 1.35 },
	{ "Bastion", "Battleship", function(s) return s.FullAheadSpeed end, 0.85 },
	{ "Bastion", "Battleship", function(s) return s.Cannon.Damage end, 0.8 },
	{ "Bastion", "Battleship", function(s) return s.Defense.Chance end, 1.2 },
	{ "Longspear", "Battleship", function(s) return s.Cannon.MaxRange end, 1.3 },
	{ "Longspear", "Battleship", function(s) return s.Cannon.ShellSpeed end, 1.15 },
	{ "Longspear", "Battleship", function(s) return s.Cannon.Damage end, 1.5 },
	{ "Longspear", "Battleship", function(s) return s.Cannon.ReloadTime end, 1.4 },
	{ "Longspear", "Battleship", function(s) return s.RadarRange end, 1.15 },
	{ "Longspear", "Battleship", function(s) return s.MaxHealth end, 0.85 },
	{ "Tempest", "Battleship", function(s) return s.FullAheadSpeed end, 1.3 },
	{ "Tempest", "Battleship", function(s) return s.MaxHealth end, 0.8 },
	{ "Tempest", "Battleship", function(s) return s.Cannon.Damage end, 0.75 },
	{ "Broadside", "Battleship", function(s) return s.Cannon.Damage end, 0.8 },
	{ "Broadside", "Battleship", function(s) return s.Cannon.ReloadTime end, 0.85 },
	{ "Broadside", "Battleship", function(s) return s.Cannon.MaxRange end, 0.75 },
}
for _, row in expect do
	local got = ratio(row[1], row[2], row[3])
	-- Damage and range are rounded to whole numbers, so allow that much slack.
	check(math.abs(got - row[4]) < 0.001, string.format("%s vs %s: ratio %.4f, expected %.4f", row[1], row[2], got, row[4]))
end
local absolute = {
	{ "Hailstorm", C.Hailstorm.Torpedo.Count, 2 }, { "Undertow torpedoes", C.Undertow.Torpedo.Count, 6 },
	{ "Undertow helicopters", C.Undertow.Helicopter.Count, 0 }, { "Mirage missiles", C.Mirage.Missile.Count, 4 },
	{ "Lancer missiles", C.Lancer.Missile.Count, 8 }, { "Bulwark chance", C.Bulwark.Defense.Chance, 0.65 },
	{ "Bulwark ammo", ShipConfig.DefenseAmmo(C.Bulwark), ShipConfig.Defense.Ammo * 1.5 }, { "Bulwark missiles", C.Bulwark.Missile.Count, 2 },
	{ "Harrier helicopters", C.Harrier.Helicopter.Count, 2 },
	{ "Wrenlet fighters", C.Wrenlet.Helicopter.Fighters, 5 }, { "Wrenlet bombers", C.Wrenlet.Helicopter.Count, 2 },
	{ "Stormcaller bombers", C.Stormcaller.Helicopter.Count, 5 }, { "Stormcaller bombs", C.Stormcaller.Helicopter.Bombs, 8 },
	{ "Stormcaller fighters", C.Stormcaller.Helicopter.Fighters, 0 },
	{ "Sentinel bombers", C.Sentinel.Helicopter.Count, 2 }, { "Sentinel fighters", C.Sentinel.Helicopter.Fighters, 2 }, { "Sentinel chance", C.Sentinel.Defense.Chance, 0.45 },
	{ "Dawnbreaker bombers", C.Dawnbreaker.Helicopter.Count, 4 }, { "Dawnbreaker fighters", C.Dawnbreaker.Helicopter.Fighters, 4 },
	{ "Tempest torpedoes", C.Tempest.Torpedo.Count, 3 }, { "Broadside barrels", #C.Broadside.Cannon.Muzzles, 6 },
}
for _, row in absolute do check(near(row[2], row[3]), row[1] .. ": " .. tostring(row[2]) .. " expected " .. tostring(row[3])) end
-- The base ships are untouched by the copies.
check(#C.Battleship.Cannon.Muzzles == 4 and C.Battleship.Cannon.Damage == 18000 and C.Destroyer.Torpedo.Count == 4, "base ships not mutated by variants")

-- Save data (PlayerData.Repair) and the shop need the running server: see the Play checks in the Obsidian log.
print(string.format("ship table test: %d checks, %d failed", checks, fails))
