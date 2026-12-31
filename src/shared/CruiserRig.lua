-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		GunBarrel = { Centre = Vector3.new(2.95, -0.427, -1.92), Size = Vector3.new(0.361, 0.448, 2.625), Pivot = Vector3.new(2.95, -0.46, -0.77) },
		GunBarrelLeft = { Centre = Vector3.new(-2.95, -0.427, -1.92), Size = Vector3.new(0.361, 0.448, 2.625), Pivot = Vector3.new(-2.95, -0.46, -0.77) },
		GunTurret = { Centre = Vector3.new(2.95, -0.56, -0.27), Size = Vector3.new(1.326, 1.12, 1.48), Pivot = Vector3.new(2.95, -1.12, -0.25) },
		GunTurretLeft = { Centre = Vector3.new(-2.95, -0.56, -0.27), Size = Vector3.new(1.326, 1.12, 1.48), Pivot = Vector3.new(-2.95, -1.12, -0.25) },
		Harness = { Centre = Vector3.new(-0, -0.961, 0.587), Size = Vector3.new(6.188, 2.722, 2.414), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.91, 0.207), Size = Vector3.new(5.953, 0.681, 1.698), Pivot = Vector3.new(-0, -3.2, 0) },
		Harpoon = { Centre = Vector3.new(-2.85, -0.791, 1.801), Size = Vector3.new(0.689, 1.259, 1.673), Pivot = Vector3.new(-2.85, -1.42, 1.7) },
		Helicopter = { Centre = Vector3.new(-0, -1.155, 2.574), Size = Vector3.new(0.542, 0.579, 1.643), Pivot = Vector3.new(-0, -1.45, 2.32) },
		MainRotor = { Centre = Vector3.new(-0, -0.888, 2.303), Size = Vector3.new(1.549, 0.135, 1.549), Pivot = Vector3.new(-0, -0.865, 2.303) },
		Phalanx = { Centre = Vector3.new(2.238, 1.042, 0.658), Size = Vector3.new(0.705, 1.484, 1.349), Pivot = Vector3.new(2.25, 0.3, 1) },
		PhalanxLeft = { Centre = Vector3.new(-2.262, 1.042, 0.658), Size = Vector3.new(0.705, 1.484, 1.349), Pivot = Vector3.new(-2.25, 0.3, 1) },
		Radar = { Centre = Vector3.new(-0, 1.493, 1.009), Size = Vector3.new(0.711, 0.285, 0.284), Pivot = Vector3.new(-0, 1.48, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.043), Size = Vector3.new(2.183, 3.483, 2.734), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
		TailRotor = { Centre = Vector3.new(0.047, -0.934, 3.335), Size = Vector3.new(0.052, 0.308, 0.308), Pivot = Vector3.new(0.047, -0.934, 3.335) },
		TorpedoLeft = { Centre = Vector3.new(-1.52, -1.821, -0.392), Size = Vector3.new(0.623, 0.758, 1.591), Pivot = Vector3.new(-1.52, -2.2, -0.4) },
		TorpedoRight = { Centre = Vector3.new(1.52, -1.821, -0.392), Size = Vector3.new(0.623, 0.758, 1.591), Pivot = Vector3.new(1.52, -2.2, -0.4) },
		Vls = { Centre = Vector3.new(2.95, -0.736, 1.425), Size = Vector3.new(0.905, 0.53, 1.441), Pivot = Vector3.new(2.95, -1, 1.35) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(2.95, -0.335, -3.222),
		GunBarrelLeft = Vector3.new(-2.95, -0.335, -3.222),
	},
	Funnel = Vector3.new(-0, 0.62, 1.62),
	SmokeOn = "Stern",
}
