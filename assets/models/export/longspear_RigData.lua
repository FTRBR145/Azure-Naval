-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		GunBarrel = { Centre = Vector3.new(3, 0.093, -3.346), Size = Vector3.new(0.744, 1.496, 5.449), Pivot = Vector3.new(3, -0.27, -0.688) },
		GunBarrelLeft = { Centre = Vector3.new(-3, 0.093, -3.346), Size = Vector3.new(0.744, 1.496, 5.449), Pivot = Vector3.new(-3, -0.27, -0.688) },
		GunTurret = { Centre = Vector3.new(3, -0.33, 0.14), Size = Vector3.new(1.771, 1.489, 2.219), Pivot = Vector3.new(3, -0.96, 0.14) },
		GunTurretLeft = { Centre = Vector3.new(-3, -0.33, 0.14), Size = Vector3.new(1.771, 1.489, 2.219), Pivot = Vector3.new(-3, -0.96, 0.14) },
		GunTurretLeft_Glow = { Centre = Vector3.new(-3, 0.305, 0.186), Size = Vector3.new(1.449, 0.115, 0.04), Pivot = Vector3.new(-3, -0.96, 0.14) },
		GunTurret_Glow = { Centre = Vector3.new(3, 0.305, 0.186), Size = Vector3.new(1.449, 0.115, 0.04), Pivot = Vector3.new(3, -0.96, 0.14) },
		Harness = { Centre = Vector3.new(-0, -0.411, 0.272), Size = Vector3.new(6.258, 1.621, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 1.802, 0.865), Size = Vector3.new(0.952, 0.357, 0.346), Pivot = Vector3.new(-0, 1.684, 0.865) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, 0.162, 1.909), Size = Vector3.new(2.096, 4.565, 3.001), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(3, 0.538, -6.06),
		GunBarrelLeft = Vector3.new(-3, 0.538, -6.06),
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
