-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		BoxLauncher = { Centre = Vector3.new(2.95, -0.425, 1.21), Size = Vector3.new(0.803, 0.949, 1.127), Pivot = Vector3.new(2.95, -0.9, 1.2) },
		FlightDeck = { Centre = Vector3.new(-3.73, -0.432, -0.6), Size = Vector3.new(2.54, 2.366, 5.4), Pivot = Vector3.new(-3.75, -1.1, -0.6) },
		GunBarrel = { Centre = Vector3.new(2.95, -0.743, -1.353), Size = Vector3.new(0.239, 0.295, 1.732), Pivot = Vector3.new(2.95, -0.764, -0.593) },
		GunTurret = { Centre = Vector3.new(2.95, -0.83, -0.263), Size = Vector3.new(0.875, 0.739, 0.977), Pivot = Vector3.new(2.95, -1.2, -0.25) },
		Harness = { Centre = Vector3.new(-0.1, -0.961, 0.333), Size = Vector3.new(6.412, 2.722, 2.123), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0.025, -1.15, 0.15), Size = Vector3.new(6.003, 1.161, 1.812), Pivot = Vector3.new(-0, -3.2, 0) },
		Helicopter = { Centre = Vector3.new(-4.03, -0.825, 1.356), Size = Vector3.new(0.504, 0.539, 1.528), Pivot = Vector3.new(-4.03, -1.1, 1.12) },
		MainRotor = { Centre = Vector3.new(-4.03, -0.577, 1.104), Size = Vector3.new(1.441, 0.126, 1.441), Pivot = Vector3.new(-4.03, -0.556, 1.104) },
		Phalanx = { Centre = Vector3.new(2.238, 1.042, 0.658), Size = Vector3.new(0.705, 1.484, 1.349), Pivot = Vector3.new(2.25, 0.3, 1) },
		Radar = { Centre = Vector3.new(-2.82, 0.7, -0.35), Size = Vector3.new(0.722, 0.28, 0.305), Pivot = Vector3.new(-2.82, 0.62, -0.36) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		SeaRam = { Centre = Vector3.new(-2.262, 1.05, 0.952), Size = Vector3.new(0.705, 1.501, 0.76), Pivot = Vector3.new(-2.25, 0.3, 1) },
		TailRotor = { Centre = Vector3.new(-3.986, -0.62, 2.064), Size = Vector3.new(0.048, 0.286, 0.286), Pivot = Vector3.new(-3.986, -0.62, 2.064) },
		TorpedoLeft = { Centre = Vector3.new(-1.52, -1.821, -0.392), Size = Vector3.new(0.623, 0.758, 1.591), Pivot = Vector3.new(-1.52, -2.2, -0.4) },
		TorpedoRight = { Centre = Vector3.new(1.52, -1.821, -0.392), Size = Vector3.new(0.623, 0.758, 1.591), Pivot = Vector3.new(1.52, -2.2, -0.4) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(2.95, -0.68, -2.211),
	},
	Funnel = Vector3.new(-2.82, -0.05, 0.05),
	SmokeOn = "FlightDeck",
}
