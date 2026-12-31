-- Every uploaded or library asset the game uses. 0 means "not set": callers must cope without it.
-- Sounds are from the Roblox, Pro Sound Effects and APM libraries on the Creator Store.
-- Roblox stores the 1672 pixel sheets at 1023 pixels wide; rects below are in source pixels.
local SCALE = 1023 / 1672
local function rect(x, y, width, height)
	return { Vector2.new(x, y) * SCALE, Vector2.new(width, height) * SCALE }
end

return {
	Images = {
		WeaponIcons = 74488477274623,
		Faces = { 88264502498170, 87828558630566, 115156246271209 }, -- bot captains; tools/draw_faces.py
		Logo = 91576959331523,
		Panel = 118135051610622, -- ForgeGUI frame, sliced
		Hud = 123256027278103, -- silhouettes, threat icons, dial, signals; tools/draw_hud_icons.py adds the last rows
	},
	-- Offset and size of each icon on the sheet.
	IconRects = {
		Cannon = rect(59, 331, 262, 262),
		Missile = rect(377, 348, 232, 232),
		Torpedo = rect(671, 336, 271, 271),
		Helicopter = rect(996, 292, 343, 343),
		Defense = rect(1388, 347, 232, 232),
	},
	HudRects = {
		Destroyer = { Vector2.new(4, 0), Vector2.new(248, 84) }, Cruiser = { Vector2.new(260, 0), Vector2.new(248, 84) },
		Carrier = { Vector2.new(516, 0), Vector2.new(248, 84) }, Battleship = { Vector2.new(772, 0), Vector2.new(248, 84) },
		Missile = { Vector2.new(8, 110), Vector2.new(96, 96) }, Torpedo = { Vector2.new(120, 110), Vector2.new(96, 96) },
		Helicopter = { Vector2.new(232, 110), Vector2.new(96, 96) }, Alert = { Vector2.new(344, 110), Vector2.new(96, 96) },
		Diamond = { Vector2.new(456, 110), Vector2.new(96, 96) }, Chevron = { Vector2.new(568, 110), Vector2.new(96, 96) },
		Ship = { Vector2.new(680, 110), Vector2.new(96, 96) }, Eye = { Vector2.new(792, 110), Vector2.new(96, 96) },
		Cone = { Vector2.new(8, 220), Vector2.new(200, 200) }, Dial = { Vector2.new(220, 220), Vector2.new(256, 256) },
		Stripes = { Vector2.new(490, 230), Vector2.new(512, 48) }, Vignette = { Vector2.new(490, 300), Vector2.new(256, 256) },
		Slot = { Vector2.new(760, 300), Vector2.new(128, 128) },
		Attack = { Vector2.new(8, 600), Vector2.new(96, 96) }, Help = { Vector2.new(120, 600), Vector2.new(96, 96) },
		Rally = { Vector2.new(232, 600), Vector2.new(96, 96) }, Nice = { Vector2.new(344, 600), Vector2.new(96, 96) },
		Chat = { Vector2.new(456, 600), Vector2.new(96, 96) }, Plus = { Vector2.new(568, 600), Vector2.new(96, 96) },
		Squad = { Vector2.new(680, 600), Vector2.new(96, 96) }, Person = { Vector2.new(792, 600), Vector2.new(96, 96) },
		Bot = { Vector2.new(904, 600), Vector2.new(96, 96) }, Check = { Vector2.new(8, 712), Vector2.new(96, 96) },
		Helm = { Vector2.new(120, 712), Vector2.new(96, 96) }, Star = { Vector2.new(232, 712), Vector2.new(96, 96) },
		Cross = { Vector2.new(344, 712), Vector2.new(96, 96) },
	},
	LogoRect = rect(30, 160, 1596, 560),
	Sounds = {
		Cannon = 3149249837,
		HitShip = 9117982781,
		HitRock = 9125869141,
		Splash = 9119482201,
		TorpedoLaunch = 9119477468,
		TorpedoHit = 9120314649,
		Sink = 9114224354,
		Creak = 9126148927,
		MissileLaunch = 12222065,
		MissileFly = 12222095,
		Helicopter = 9113417747,
		Ocean = 9117131718,
		Glide = 9120618008,
		LockTick = 9114281883,
		LockDone = 9114282278,
		Alarm = 9119103106,
		Defense = 9116361236,
		Reloaded = 9116339838,
		Click = 15675059323,
		Whoosh = 15675012262,
		Coin = 127645268874265,
		Horn = 9120385077,
	},
	Music = {
		Port = { 1836052528, 1842289384 },
		Battle = { 1848108091, 1840866450, 1846800656, 1842059120 },
		Victory = { 1836473398 },
		Defeat = { 1845410061 },
	},
}
