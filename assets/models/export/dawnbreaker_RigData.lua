-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		BoxLauncher = { Centre = Vector3.new(3.1, -0.69, -0.524), Size = Vector3.new(1.236, 1.581, 1.734), Pivot = Vector3.new(3.1, -1.36, -0.54) },
		FlightDeck = { Centre = Vector3.new(-3.485, -0.536, 0.008), Size = Vector3.new(2.26, 2.862, 7.354), Pivot = Vector3.new(-3.43, -0.96, 0) },
		Harness = { Centre = Vector3.new(-0.165, -0.604, 0.255), Size = Vector3.new(6.788, 2.009, 1.819), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Phalanx = { Centre = Vector3.new(2.575, 1.151, 0.3), Size = Vector3.new(0.886, 1.967, 1.695), Pivot = Vector3.new(2.59, 0.27, 0.73) },
		Radar = { Centre = Vector3.new(-0, 1.493, 1.009), Size = Vector3.new(0.711, 0.285, 0.284), Pivot = Vector3.new(-0, 1.48, 1) },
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
