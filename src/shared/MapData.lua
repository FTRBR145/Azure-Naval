-- Arena layouts. Islands are shoreline circles; World.lua grows terrain inside them.
-- Layouts are symmetric through the center so neither team starts with better cover.
local function islands(center, half)
	local list = {}
	local function add(x, z, radius, height)
		table.insert(list, { Position = Vector3.new(x, 0, z), Radius = radius, Height = height })
	end
	for _, item in center do add(table.unpack(item)) end
	for _, item in half do
		local x, z, radius, height = table.unpack(item)
		add(x, z, radius, height)
		add(-x, -z, radius, height)
	end
	return list
end

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

return {
	Port = Vector3.new(0, 0, 1450),
	SpawnZ = 640,
	SpawnGap = 70,
	Maps = {
		{
			Name = "EMERALD ISLES",
			Islands = islands({ { 0, 0, 95, 52 } }, { { 330, -180, 80, 44 }, { 300, 330, 60, 30 }, { 570, 60, 55, 34 }, { 130, 330, 34, 14 } }),
			Palms = 7, Cliffs = 3,
			Lighting = { ClockTime = 13.2, Brightness = 2.6, Ambient = rgb(92, 104, 118), OutdoorAmbient = rgb(128, 142, 158) },
			Atmosphere = { Density = 0.27, Color = rgb(196, 222, 238), Decay = rgb(118, 158, 190), Haze = 1.4, Glare = 0.1 },
			Water = rgb(20, 104, 140),
		},
		{
			Name = "CRIMSON STRAIT",
			Islands = islands({}, { { 245, 0, 110, 58 }, { 250, -290, 88, 46 }, { 265, 280, 82, 42 }, { 560, 180, 52, 26 }, { 40, 170, 26, 12 } }),
			Palms = 3, Cliffs = 6,
			Lighting = { ClockTime = 17.55, Brightness = 2.2, Ambient = rgb(112, 92, 104), OutdoorAmbient = rgb(148, 120, 124) },
			Atmosphere = { Density = 0.31, Color = rgb(255, 196, 150), Decay = rgb(150, 92, 100), Haze = 2, Glare = 0.35 },
			Water = rgb(34, 72, 108),
		},
		{
			Name = "IRON HARBOR",
			Islands = islands({ { 0, 0, 74, 0 } }, { { 190, 190, 46, 20 }, { 190, -190, 46, 20 }, { 440, 0, 72, 40 }, { 60, 390, 50, 26 }, { 560, 340, 48, 24 } }),
			Harbor = true, Palms = 2, Cliffs = 3,
			Lighting = { ClockTime = 7.4, Brightness = 1.9, Ambient = rgb(98, 108, 124), OutdoorAmbient = rgb(132, 144, 164) },
			Atmosphere = { Density = 0.36, Color = rgb(202, 212, 224), Decay = rgb(124, 138, 160), Haze = 2.4, Glare = 0 },
			Water = rgb(36, 82, 104),
		},
	},
}
