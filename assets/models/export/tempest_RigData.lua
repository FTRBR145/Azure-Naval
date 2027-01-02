-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		GunBarrel = { Centre = Vector3.new(2.936, -0.09, -2.884), Size = Vector3.new(0.593, 0.452, 2.646), Pivot = Vector3.new(2.823, -0.123, -1.74) },
		GunBarrelLeft = { Centre = Vector3.new(-2.936, -0.09, -2.884), Size = Vector3.new(0.593, 0.452, 2.646), Pivot = Vector3.new(-2.823, -0.123, -1.74) },
		GunTurret = { Centre = Vector3.new(2.719, -0.457, -1), Size = Vector3.new(1.453, 1.596, 2.519), Pivot = Vector3.new(2.75, -0.79, -1.22) },
		GunTurretLeft = { Centre = Vector3.new(-2.719, -0.457, -1), Size = Vector3.new(1.453, 1.596, 2.519), Pivot = Vector3.new(-2.75, -0.79, -1.22) },
		Harness = { Centre = Vector3.new(-0, -1.009, -0.085), Size = Vector3.new(5.758, 2.819, 2.5), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 0.902, 0.874), Size = Vector3.new(0.54, 0.214, 0.304), Pivot = Vector3.new(-0, 0.831, 0.874) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.388, 2.076), Size = Vector3.new(1.509, 3.349, 3.207), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.328, 2.609), Size = Vector3.new(0.842, 0.942, 2.161), Pivot = Vector3.new(-0, -1.48, 0.72) },
		TorpedoRight = { Centre = Vector3.new(2.59, -1.737, 0.381), Size = Vector3.new(0.798, 1.076, 2.037), Pivot = Vector3.new(2.59, -2.17, 0.37) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(3.155, -0.002, -4.196),
		GunBarrelLeft = Vector3.new(-3.155, -0.002, -4.196),
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
