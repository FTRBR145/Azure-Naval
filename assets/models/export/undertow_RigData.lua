-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		Autocannon = { Centre = Vector3.new(2.469, 0.949, 0.122), Size = Vector3.new(0.563, 0.888, 1.65), Pivot = Vector3.new(2.48, 0.58, 0.55) },
		Harness = { Centre = Vector3.new(-0, -0.54, 0.272), Size = Vector3.new(6.238, 2.498, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 1.493, 1.009), Size = Vector3.new(0.711, 0.285, 0.284), Pivot = Vector3.new(-0, 1.48, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.06), Size = Vector3.new(2.096, 3.483, 2.7), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
		TorpedoLeft = { Centre = Vector3.new(-3.032, -0.637, -0.402), Size = Vector3.new(2.16, 2.358, 3.877), Pivot = Vector3.new(-2.99, -1.54, -0.31) },
		TorpedoRight = { Centre = Vector3.new(3.032, -0.637, -0.402), Size = Vector3.new(2.16, 2.358, 3.877), Pivot = Vector3.new(2.99, -1.54, -0.31) },
	},
	Muzzles = {
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
