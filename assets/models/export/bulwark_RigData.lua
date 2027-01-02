-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		Guard = { Centre = Vector3.new(3.106, -0.582, -0.66), Size = Vector3.new(0.783, 1.738, 1.498), Pivot = Vector3.new(3.12, -1.36, -0.28) },
		GuardLeft = { Centre = Vector3.new(-3.134, -0.582, -0.66), Size = Vector3.new(0.783, 1.738, 1.498), Pivot = Vector3.new(-3.12, -1.36, -0.28) },
		Harness = { Centre = Vector3.new(-0, -0.515, 0.272), Size = Vector3.new(6.498, 2.187, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Phalanx = { Centre = Vector3.new(2.468, 1.13, 0.304), Size = Vector3.new(0.714, 1.585, 1.366), Pivot = Vector3.new(2.48, 0.42, 0.65) },
		PhalanxLeft = { Centre = Vector3.new(-2.492, 1.13, 0.304), Size = Vector3.new(0.714, 1.585, 1.366), Pivot = Vector3.new(-2.48, 0.42, 0.65) },
		Radar = { Centre = Vector3.new(-0, 1.89, 1), Size = Vector3.new(2.35, 1.02, 0.2), Pivot = Vector3.new(-0, 1.95, 1) },
		Radar_Glow = { Centre = Vector3.new(-0, 2.13, 0.89), Size = Vector3.new(2.1, 0.036, 0.025), Pivot = Vector3.new(-0, 1.95, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.06), Size = Vector3.new(2.096, 3.483, 2.7), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
