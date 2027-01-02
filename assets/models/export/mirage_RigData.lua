-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		BoxLauncher = { Centre = Vector3.new(2.566, -0.332, 0.183), Size = Vector3.new(1.177, 1.099, 1.678), Pivot = Vector3.new(2.56, -0.76, 0.21) },
		BoxLauncherLeft = { Centre = Vector3.new(-2.566, -0.332, 0.183), Size = Vector3.new(1.177, 1.099, 1.678), Pivot = Vector3.new(-2.56, -0.76, 0.21) },
		Harness = { Centre = Vector3.new(-0, -0.322, 0.272), Size = Vector3.new(5.378, 1.444, 1.785), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Radar = { Centre = Vector3.new(-0, 1.106, 0.992), Size = Vector3.new(0.555, 0.248, 0.267), Pivot = Vector3.new(-0, 1.095, 0.983) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.522, 1.98), Size = Vector3.new(1.635, 3.03, 2.538), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.334, 2.334), Size = Vector3.new(0.913, 0.9, 1.847), Pivot = Vector3.new(-0, -1.48, 0.72) },
	},
	Muzzles = {
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
