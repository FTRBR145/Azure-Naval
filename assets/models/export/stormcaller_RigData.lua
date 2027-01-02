-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		Battery = { Centre = Vector3.new(2.93, -0.285, -0.195), Size = Vector3.new(1.57, 1.39, 2.03), Pivot = Vector3.new(2.93, -0.88, -0.11) },
		FlightDeck = { Centre = Vector3.new(-3.425, -0.641, 0.018), Size = Vector3.new(3.35, 3.196, 5.926), Pivot = Vector3.new(-3.43, -0.96, 0) },
		Harness = { Centre = Vector3.new(-0.25, -0.404, 0.272), Size = Vector3.new(6.618, 1.609, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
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
