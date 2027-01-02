-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		Autocannon = { Centre = Vector3.new(2.807, -0.897, -0.952), Size = Vector3.new(0.66, 1.042, 1.936), Pivot = Vector3.new(2.82, -1.33, -0.45) },
		AutocannonLeft = { Centre = Vector3.new(-2.833, -0.897, -0.952), Size = Vector3.new(0.66, 1.042, 1.936), Pivot = Vector3.new(-2.82, -1.33, -0.45) },
		GunBarrel = { Centre = Vector3.new(2.55, 1.075, -0.723), Size = Vector3.new(0.5, 0.365, 0.912), Pivot = Vector3.new(2.55, 0.995, -0.316) },
		GunBarrelLeft = { Centre = Vector3.new(-2.55, 1.075, -0.723), Size = Vector3.new(0.5, 0.365, 0.912), Pivot = Vector3.new(-2.55, 0.995, -0.316) },
		GunTurret = { Centre = Vector3.new(2.55, 0.928, 0.189), Size = Vector3.new(1.032, 0.934, 1.053), Pivot = Vector3.new(2.55, 0.55, 0.2) },
		GunTurretLeft = { Centre = Vector3.new(-2.55, 0.928, 0.189), Size = Vector3.new(1.032, 0.934, 1.053), Pivot = Vector3.new(-2.55, 0.55, 0.2) },
		Harness = { Centre = Vector3.new(-0, -0.433, 0.272), Size = Vector3.new(5.898, 2.292, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 1.493, 1.009), Size = Vector3.new(0.711, 0.285, 0.284), Pivot = Vector3.new(-0, 1.48, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.06), Size = Vector3.new(2.096, 3.483, 2.7), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(2.55, 1.196, -1.171),
		GunBarrelLeft = Vector3.new(-2.55, 1.196, -1.171),
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
