-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		Decoy = { Centre = Vector3.new(-2.5, -0.193, 0.227), Size = Vector3.new(0.865, 0.614, 0.89), Pivot = Vector3.new(-2.5, -0.38, 0.24) },
		GunBarrel = { Centre = Vector3.new(2.63, -0.469, -1.496), Size = Vector3.new(0.246, 0.304, 1.785), Pivot = Vector3.new(2.63, -0.491, -0.714) },
		GunTurret = { Centre = Vector3.new(2.63, -0.593, -0.374), Size = Vector3.new(0.902, 0.83, 1.006), Pivot = Vector3.new(2.63, -0.94, -0.36) },
		Harness = { Centre = Vector3.new(0.065, -0.402, 0.272), Size = Vector3.new(5.388, 1.604, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 2.164, 1), Size = Vector3.new(3.004, 1.519, 0.985), Pivot = Vector3.new(-0, 2.29, 1) },
		Radar_Glow = { Centre = Vector3.new(-0.019, 2.51, 0.933), Size = Vector3.new(3.152, 0.07, 0.992), Pivot = Vector3.new(-0, 2.29, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.06), Size = Vector3.new(2.096, 3.483, 2.7), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(2.63, -0.404, -2.381),
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
