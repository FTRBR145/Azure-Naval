-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		GunBarrel = { Centre = Vector3.new(3.14, 0.062, -2.83), Size = Vector3.new(1.045, 1.145, 3.266), Pivot = Vector3.new(3.14, -0.255, -1.349) },
		GunBarrelLeft = { Centre = Vector3.new(-3.14, 0.062, -2.83), Size = Vector3.new(1.045, 1.145, 3.266), Pivot = Vector3.new(-3.14, -0.255, -1.349) },
		GunTurret = { Centre = Vector3.new(3.14, -0.355, -0.402), Size = Vector3.new(1.936, 1.804, 1.981), Pivot = Vector3.new(3.14, -1.09, -0.38) },
		GunTurretLeft = { Centre = Vector3.new(-3.14, -0.355, -0.402), Size = Vector3.new(1.936, 1.804, 1.981), Pivot = Vector3.new(-3.14, -1.09, -0.38) },
		GunTurretLeft_Glow = { Centre = Vector3.new(-3.14, 0.43, -0.196), Size = Vector3.new(0.785, 0.107, 0.04), Pivot = Vector3.new(-3.14, -1.09, -0.38) },
		GunTurret_Glow = { Centre = Vector3.new(3.14, 0.43, -0.196), Size = Vector3.new(0.785, 0.107, 0.04), Pivot = Vector3.new(3.14, -1.09, -0.38) },
		Harness = { Centre = Vector3.new(-0, -0.469, 0.272), Size = Vector3.new(6.538, 1.739, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 1.493, 1.009), Size = Vector3.new(0.711, 0.285, 0.284), Pivot = Vector3.new(-0, 1.48, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.06), Size = Vector3.new(2.096, 3.483, 2.7), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(3.14, 0.446, -4.454),
		GunBarrelLeft = Vector3.new(-3.14, 0.446, -4.454),
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
