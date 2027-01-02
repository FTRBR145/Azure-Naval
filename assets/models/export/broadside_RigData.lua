-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		Battery = { Centre = Vector3.new(3.946, -1.127, -0.747), Size = Vector3.new(2.989, 1.013, 1.602), Pivot = Vector3.new(3.14, -1.55, -0.56) },
		BatteryLeft = { Centre = Vector3.new(-3.946, -1.127, -0.747), Size = Vector3.new(2.989, 1.013, 1.602), Pivot = Vector3.new(-3.14, -1.55, -0.56) },
		BatteryRear = { Centre = Vector3.new(-0.621, -0.822, 2.5), Size = Vector3.new(2.725, 1.216, 1.484), Pivot = Vector3.new(-0, -1.43, 2.5) },
		GunBarrel = { Centre = Vector3.new(3.938, 1.025, 0.007), Size = Vector3.new(2.063, 0.372, 0.969), Pivot = Vector3.new(3.069, 0.998, 0.346) },
		GunBarrelLeft = { Centre = Vector3.new(-3.938, 1.025, 0.007), Size = Vector3.new(2.063, 0.372, 0.969), Pivot = Vector3.new(-3.069, 0.998, 0.346) },
		GunTurret = { Centre = Vector3.new(2.671, 0.873, 0.527), Size = Vector3.new(1.379, 1.013, 1.195), Pivot = Vector3.new(2.67, 0.45, 0.51) },
		GunTurretLeft = { Centre = Vector3.new(-2.671, 0.873, 0.527), Size = Vector3.new(1.379, 1.013, 1.195), Pivot = Vector3.new(-2.67, 0.45, 0.51) },
		Harness = { Centre = Vector3.new(-0, -0.593, 0.245), Size = Vector3.new(6.538, 2.411, 1.839), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 1.138, 0.86), Size = Vector3.new(0.75, 0.235, 0.277), Pivot = Vector3.new(-0, 1.06, 0.86) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.28, 1.953), Size = Vector3.new(2.096, 3.681, 2.915), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(4.937, 1.105, -0.466),
		GunBarrelLeft = Vector3.new(-4.937, 1.105, -0.466),
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
