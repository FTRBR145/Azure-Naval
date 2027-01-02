-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		FlightDeck = { Centre = Vector3.new(-3.22, -0.825, -0.08), Size = Vector3.new(1.95, 1.03, 3.96), Pivot = Vector3.new(-3.22, -0.95, -0.08) },
		Harness = { Centre = Vector3.new(-0.235, -0.253, 0.272), Size = Vector3.new(6.228, 2.312, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Rack2 = { Centre = Vector3.new(-2.72, 0.967, 0.51), Size = Vector3.new(1.08, 0.655, 1.92), Pivot = Vector3.new(-2.72, 0.74, 0.51) },
		Rack3 = { Centre = Vector3.new(2.72, 0.967, 0.51), Size = Vector3.new(1.08, 0.655, 2.88), Pivot = Vector3.new(2.72, 0.74, 0.51) },
		Radar = { Centre = Vector3.new(-0, 1.493, 1.009), Size = Vector3.new(0.711, 0.285, 0.284), Pivot = Vector3.new(-0, 1.48, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		SeaRam = { Centre = Vector3.new(2.738, -0.468, -0.546), Size = Vector3.new(0.688, 1.544, 0.742), Pivot = Vector3.new(2.75, -1.16, -0.5) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.06), Size = Vector3.new(2.096, 3.483, 2.7), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
