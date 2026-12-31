-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		Abl = { Centre = Vector3.new(-3.05, -0.888, 1.986), Size = Vector3.new(0.864, 1.278, 1.519), Pivot = Vector3.new(-3.05, -1.45, 1.95) },
		Barrels16Left = { Centre = Vector3.new(-3.4, -0.865, -1.993), Size = Vector3.new(0.958, 0.38, 2.536), Pivot = Vector3.new(-3.4, -0.918, -0.752) },
		Barrels16Right = { Centre = Vector3.new(3.4, -0.865, -1.993), Size = Vector3.new(0.958, 0.38, 2.536), Pivot = Vector3.new(3.4, -0.918, -0.752) },
		Harness = { Centre = Vector3.new(-0, -0.961, 0.737), Size = Vector3.new(6.412, 2.722, 2.714), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.95, 0.207), Size = Vector3.new(6.053, 0.761, 1.698), Pivot = Vector3.new(-0, -3.2, 0) },
		Helicopter = { Centre = Vector3.new(-0, -1.155, 2.574), Size = Vector3.new(0.542, 0.579, 1.643), Pivot = Vector3.new(-0, -1.45, 2.32) },
		MainRotor = { Centre = Vector3.new(-0, -0.888, 2.303), Size = Vector3.new(1.549, 0.135, 1.549), Pivot = Vector3.new(-0, -0.865, 2.303) },
		Phalanx = { Centre = Vector3.new(2.238, 1.042, 0.658), Size = Vector3.new(0.705, 1.484, 1.349), Pivot = Vector3.new(2.25, 0.3, 1) },
		PhalanxLeft = { Centre = Vector3.new(-2.262, 1.042, 0.658), Size = Vector3.new(0.705, 1.484, 1.349), Pivot = Vector3.new(-2.25, 0.3, 1) },
		Radar = { Centre = Vector3.new(-0, 1.138, 0.86), Size = Vector3.new(0.75, 0.235, 0.277), Pivot = Vector3.new(-0, 1.06, 0.86) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.28, 1.953), Size = Vector3.new(2.183, 3.681, 2.915), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
		TailRotor = { Centre = Vector3.new(0.047, -0.934, 3.335), Size = Vector3.new(0.052, 0.308, 0.308), Pivot = Vector3.new(0.047, -0.934, 3.335) },
		TorpedoLeft = { Centre = Vector3.new(-1.52, -1.821, -0.392), Size = Vector3.new(0.623, 0.758, 1.591), Pivot = Vector3.new(-1.52, -2.2, -0.4) },
		TorpedoRight = { Centre = Vector3.new(1.52, -1.821, -0.392), Size = Vector3.new(0.623, 0.758, 1.591), Pivot = Vector3.new(1.52, -2.2, -0.4) },
		Turret16Left = { Centre = Vector3.new(-3.4, -0.94, -0.161), Size = Vector3.new(1.72, 0.92, 1.776), Pivot = Vector3.new(-3.4, -1.4, -0.15) },
		Turret16Left_Glow = { Centre = Vector3.new(-3.4, -1.305, -0.15), Size = Vector3.new(1.551, 0.017, 1.591), Pivot = Vector3.new(-3.4, -1.4, -0.15) },
		Turret16Right = { Centre = Vector3.new(3.4, -0.94, -0.161), Size = Vector3.new(1.72, 0.92, 1.776), Pivot = Vector3.new(3.4, -1.4, -0.15) },
		Turret16Right_Glow = { Centre = Vector3.new(3.4, -1.305, -0.15), Size = Vector3.new(1.551, 0.017, 1.591), Pivot = Vector3.new(3.4, -1.4, -0.15) },
		Twin5 = { Centre = Vector3.new(3.1, -0.822, 1.564), Size = Vector3.new(1.043, 0.855, 1.916), Pivot = Vector3.new(3.1, -1.25, 2) },
	},
	Muzzles = {
		Barrels16Left = Vector3.new(-3.4, -0.752, -3.25),
		Barrels16Right = Vector3.new(3.4, -0.752, -3.25),
	},
	Funnel = Vector3.new(-0, 0.62, 1.62),
	SmokeOn = "Stern",
}
