-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		GunBarrel = { Centre = Vector3.new(2.96, -0.622, -1.997), Size = Vector3.new(0.332, 0.412, 2.415), Pivot = Vector3.new(2.96, -0.653, -0.938) },
		GunTurret = { Centre = Vector3.new(2.96, -0.791, -0.478), Size = Vector3.new(1.22, 1.122, 1.362), Pivot = Vector3.new(2.96, -1.26, -0.46) },
		Harness = { Centre = Vector3.new(0.12, -0.554, 0.357), Size = Vector3.new(5.938, 1.909, 1.955), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 1.493, 1.009), Size = Vector3.new(0.711, 0.285, 0.284), Pivot = Vector3.new(-0, 1.48, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.06), Size = Vector3.new(2.096, 3.483, 2.7), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Vls = { Centre = Vector3.new(2.737, 0.369, 0.813), Size = Vector3.new(2.167, 2.794, 1.605), Pivot = Vector3.new(2.72, 0.22, 1.22) },
		VlsLeft = { Centre = Vector3.new(-2.737, 0.369, 0.813), Size = Vector3.new(2.167, 2.794, 1.605), Pivot = Vector3.new(-2.72, 0.22, 1.22) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(2.96, -0.535, -3.194),
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
