-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		FlightDeck = { Centre = Vector3.new(-3.485, -0.39, 0.005), Size = Vector3.new(2.26, 2.513, 3.459), Pivot = Vector3.new(-3.43, -0.96, 0) },
		Harness = { Centre = Vector3.new(-0.245, -0.345, 0.272), Size = Vector3.new(6.628, 1.987, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Phalanx = { Centre = Vector3.new(2.528, 1.157, 0.575), Size = Vector3.new(0.671, 1.49, 1.284), Pivot = Vector3.new(2.54, 0.49, 0.9) },
		PhalanxLeft = { Centre = Vector3.new(-2.552, 1.157, 0.575), Size = Vector3.new(0.671, 1.49, 1.284), Pivot = Vector3.new(-2.54, 0.49, 0.9) },
		Radar = { Centre = Vector3.new(0.004, 2.043, 0.994), Size = Vector3.new(2.709, 1.395, 2.707), Pivot = Vector3.new(-0, 2.18, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		SeaRam = { Centre = Vector3.new(2.923, -0.095, -0.217), Size = Vector3.new(0.989, 2.22, 1.066), Pivot = Vector3.new(2.94, -1.09, -0.15) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.06), Size = Vector3.new(2.096, 3.483, 2.7), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
