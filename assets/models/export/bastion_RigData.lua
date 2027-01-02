-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		Battery = { Centre = Vector3.new(3.18, -1.005, -0.373), Size = Vector3.new(1.98, 2.55, 1.555), Pivot = Vector3.new(3.18, -2.18, -0.36) },
		BatteryLeft = { Centre = Vector3.new(-3.18, -1.005, -0.373), Size = Vector3.new(1.98, 2.55, 1.555), Pivot = Vector3.new(-3.18, -2.18, -0.36) },
		GunTurret = { Centre = Vector3.new(3.18, 0.883, -0.976), Size = Vector3.new(1.472, 1.207, 2.704), Pivot = Vector3.new(3.18, 0.28, -0.36) },
		GunTurretLeft = { Centre = Vector3.new(-3.18, 0.883, -0.976), Size = Vector3.new(1.472, 1.207, 2.704), Pivot = Vector3.new(-3.18, 0.28, -0.36) },
		Harness = { Centre = Vector3.new(-0, -1.014, 0.272), Size = Vector3.new(6.618, 2.829, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 0.767, 0.86), Size = Vector3.new(0.75, 0.167, 0.277), Pivot = Vector3.new(-0, 0.712, 0.86) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.526, 1.953), Size = Vector3.new(2.096, 3.187, 2.915), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
