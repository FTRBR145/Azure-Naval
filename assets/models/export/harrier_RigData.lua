-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.
-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.
return {
	Meshes = {
		GunBarrel = { Centre = Vector3.new(2.84, -1.101, -1.623), Size = Vector3.new(0.26, 0.322, 1.89), Pivot = Vector3.new(2.84, -1.125, -0.794) },
		GunTurret = { Centre = Vector3.new(2.84, -1.233, -0.434), Size = Vector3.new(0.955, 0.878, 1.066), Pivot = Vector3.new(2.84, -1.6, -0.42) },
		Harness = { Centre = Vector3.new(-0, -0.724, 0.317), Size = Vector3.new(6.318, 2.249, 1.875), Pivot = Vector3.new(-0, -3.2, 0) },
		Harness_Glow = { Centre = Vector3.new(-0, -0.7, -0.63), Size = Vector3.new(0.17, 0.17, 0.025), Pivot = Vector3.new(-0, -3.2, 0) },
		Helicopter = { Centre = Vector3.new(2.94, 0.559, 1.214), Size = Vector3.new(0.907, 0.626, 1.686), Pivot = Vector3.new(3.03, 0.24, 0.96) },
		HelicopterLeft = { Centre = Vector3.new(-2.94, 0.559, 1.214), Size = Vector3.new(0.907, 0.626, 1.686), Pivot = Vector3.new(-3.03, 0.24, 0.96) },
		Helipad = { Centre = Vector3.new(3.03, -0.217, 1.125), Size = Vector3.new(2.03, 0.915, 2.43), Pivot = Vector3.new(3.03, 0.18, 1.14) },
		HelipadLeft = { Centre = Vector3.new(-3.03, -0.217, 1.125), Size = Vector3.new(2.03, 0.915, 2.43), Pivot = Vector3.new(-3.03, 0.18, 1.14) },
		MainRotor = { Centre = Vector3.new(3.036, 0.848, 0.943), Size = Vector3.new(1.852, 0.146, 1.852), Pivot = Vector3.new(3.036, 0.872, 0.943) },
		MainRotorLeft = { Centre = Vector3.new(-3.036, 0.848, 0.943), Size = Vector3.new(1.43, 0.146, 1.43), Pivot = Vector3.new(-3.036, 0.872, 0.943) },
		Radar = { Centre = Vector3.new(-0, 1.493, 1.009), Size = Vector3.new(0.711, 0.285, 0.284), Pivot = Vector3.new(-0, 1.48, 1) },
		RudderLeft = { Centre = Vector3.new(-1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		RudderRight = { Centre = Vector3.new(1.06, -2.62, 0.345), Size = Vector3.new(0.13, 0.88, 0.55), Pivot = Vector3.new(-0, -3.2, 0) },
		Stern = { Centre = Vector3.new(-0, -0.379, 2.06), Size = Vector3.new(2.096, 3.483, 2.7), Pivot = Vector3.new(-0, -1.48, 0.72) },
		Stern_Glow = { Centre = Vector3.new(-0, -1.312, 2.438), Size = Vector3.new(1.17, 1.035, 1.965), Pivot = Vector3.new(-0, -1.48, 0.72) },
		TailRotor = { Centre = Vector3.new(2.702, 0.798, 2.008), Size = Vector3.new(0.125, 0.333, 0.317), Pivot = Vector3.new(2.702, 0.798, 2.008) },
		TailRotorLeft = { Centre = Vector3.new(-2.606, 0.798, 1.973), Size = Vector3.new(0.125, 0.333, 0.317), Pivot = Vector3.new(-2.606, 0.798, 1.973) },
	},
	Muzzles = {
		GunBarrel = Vector3.new(2.84, -1.032, -2.56),
	},
	Funnel = Vector3.new(-0, 0.62, 1.36),
	SmokeOn = "Stern",
}
