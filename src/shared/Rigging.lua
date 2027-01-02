-- Warship equipment worn by an R15 ship girl. Whatever moves hangs on a named Motor6D; the client's
-- RigPose turns them. A class with a model of its own (made in Blender, see tools/README.md) is hung
-- from the numbers in its Rig module; the others still have a hull on each side with mounts on deck.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShipConfig = require(script.Parent:WaitForChild("ShipConfig"))
local Rigging = {}

-- Hull: template, length, widening, offset from the torso (X outward).
-- Mounts sit on the deck: Z along the hull (fraction of its length, bow negative), Deck is the
-- deck height there (fraction of the hull's height), Width in studs. Aft mounts rest facing back.
local LAYOUT = {
	Destroyer = {
		Hull = { "HullLight", 5.2, 1.45, Vector3.new(2.2, -0.35, -0.1) },
		Mounts = {
			{ Kind = "Guns", Z = -0.26, Deck = -0.13, Width = 1.05, Barrels = 2, Length = 1.45 },
			{ Kind = "Tubes", Z = 0.29, Deck = -0.09, Width = 0.95, Aft = true },
		},
	},
	Cruiser = {
		Hull = { "HullLight", 6, 1.45, Vector3.new(2.35, -0.3, -0.1) },
		Mounts = {
			{ Kind = "Guns", Z = -0.27, Deck = -0.13, Width = 1.3, Barrels = 2, Length = 1.8 },
			{ Kind = "Launcher", Z = 0.29, Deck = -0.09, Width = 0.95 },
		},
	},
	Carrier = {
		Hull = { "HullCarrier", 6.8, 1.15, Vector3.new(2.75, -0.45, 0.1) },
		Mounts = {
			{ Kind = "Guns", Z = -0.36, Deck = -0.04, Width = 0.95, Barrels = 2, Length = 1.25 },
			{ Kind = "Helicopter", Z = -0.06, Deck = -0.045, Width = 0.75 },
		},
	},
	Battleship = {
		Hull = { "HullHeavy", 6.2, 1.05, Vector3.new(2.6, 0.05, 0.1) },
		Mounts = {
			{ Kind = "Guns", Z = -0.29, Deck = -0.16, Width = 1.75, Barrels = 3, Length = 2.3 },
			{ Kind = "Guns", Z = 0.38, Deck = -0.055, Width = 1.15, Barrels = 3, Length = 1.4, Aft = true },
		},
	},
}

-- Which meshes of a fitted rig turn. Arc: degrees outward from straight ahead. Reach: how far the
-- mount slides forward to clear the body when it swings inward. Barrel names the gun's moving mesh.
local TUBES = {
	TorpedoRight = { Kind = "Tubes", Arc = { -8, 60 } },
	TorpedoLeft = { Kind = "Tubes", Arc = { -8, 60 } },
}
local function mounts(...)
	local all = table.clone(TUBES)
	for _, group in { ... } do
		for name, mount in group do all[name] = mount end
	end
	return all
end
local DEFENSE = { Kind = "Defense", Arc = { -30, 150 } }

-- What hangs on what, after the mounts: { mesh, joint class, joint name, base mesh, new name }. A mesh
-- named X_Glow always rides on X.
local STERN = {
	{ "Stern", "Weld", "Hold", "Pack" },
	{ "Radar", "Motor6D", "Radar", "Stern" },
	{ "Helicopter", "Weld", "Parked", "Stern", "ParkedHelicopter" },
	{ "MainRotor", "Motor6D", "Rotor", "Helicopter" },
	{ "TailRotor", "Motor6D", "TailRotor", "Helicopter" },
}
local DECK = {
	{ "FlightDeck", "Weld", "Hold", "Pack" },
	{ "Radar", "Motor6D", "Radar", "FlightDeck" },
	{ "Helicopter", "Weld", "Parked", "FlightDeck", "ParkedHelicopter" },
	{ "MainRotor", "Motor6D", "Rotor", "Helicopter" },
	{ "TailRotor", "Motor6D", "TailRotor", "Helicopter" },
}

local FITTED = {
	Destroyer = { Rig = "DestroyerRig", Tree = STERN, Mounts = mounts({
		GunTurret = { Kind = "Guns", Barrel = "GunBarrel", Arc = { -100, 150 }, Reach = 0.9 },
		Harpoon = { Kind = "Launcher", Arc = { -8, 25 } },
		BoxLauncher = { Kind = "Launcher", Arc = { -20, 90 } },
		Phalanx = DEFENSE, SeaRam = DEFENSE,
		Autocannon = { Kind = "Defense", Arc = { -30, 120 } },
	}) },
	Cruiser = { Rig = "CruiserRig", Tree = STERN, Mounts = mounts({
		GunTurret = { Kind = "Guns", Barrel = "GunBarrel", Arc = { -100, 150 }, Reach = 0.9 },
		GunTurretLeft = { Kind = "Guns", Barrel = "GunBarrelLeft", Arc = { -100, 150 }, Reach = 0.9 },
		Vls = { Kind = "Launcher", Arc = { -2, 2 } },
		Harpoon = { Kind = "Launcher", Arc = { -8, 25 } },
		Phalanx = DEFENSE, PhalanxLeft = DEFENSE,
	}) },
	Battleship = { Rig = "BattleshipRig", Tree = STERN, Mounts = mounts({
		Turret16Right = { Kind = "Guns", Barrel = "Barrels16Right", Arc = { -75, 150 }, Reach = 1.6, Travel = 0.8 },
		Turret16Left = { Kind = "Guns", Barrel = "Barrels16Left", Arc = { -75, 150 }, Reach = 1.6, Travel = 0.8 },
		Twin5 = DEFENSE,
		Abl = { Kind = "Launcher", Arc = { -8, 30 } },
		Phalanx = DEFENSE, PhalanxLeft = DEFENSE,
	}) },
	Carrier = { Rig = "CarrierRig", Tree = DECK, Mounts = mounts({
		GunTurret = { Kind = "Guns", Barrel = "GunBarrel", Arc = { -100, 150 }, Reach = 0.9 },
		BoxLauncher = { Kind = "Launcher", Arc = { -20, 90 } },
		Phalanx = DEFENSE, SeaRam = DEFENSE,
	}) },
}
for _, spec in FITTED do spec.Data = require(script.Parent:WaitForChild(spec.Rig)) end

-- The uploaded meshes face backwards (Roblox turns a .glb half round on import), so each is turned back.
local TURN = CFrame.Angles(0, math.pi, 0)

local METAL, DARK, GLOW = Color3.fromRGB(62, 78, 96), Color3.fromRGB(36, 44, 56), Color3.fromRGB(57, 227, 180)
local LAY = CFrame.Angles(0, math.pi / 2, 0) -- turns a cylinder's long axis from X to Z
local UP = CFrame.Angles(0, 0, math.pi / 2) -- and from X to Y

local function part(name, shape, size, color, material)
	local item = Instance.new("Part")
	item.Name = name
	item.Shape, item.Size, item.Color = shape, size, color
	item.Material = material or Enum.Material.Metal
	item.TopSurface, item.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return item
end

-- Joins `item` to `base`. `at` is where the joint sits in base space, `place` is where the item
-- sits as seen from that joint, so the item turns about the joint and never about its own center.
local function join(kind, name, base, item, at, place)
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery, item.Massless = false, false, false, false, true
	local joint = Instance.new(kind)
	joint.Name = name
	joint.Part0, joint.Part1 = base, item
	joint.C0, joint.C1 = at, place:Inverse()
	item.CFrame = base.CFrame * at * place
	joint.Parent = item
	return joint
end

local function fromTemplate(name, size, paint)
	local template = ReplicatedStorage:WaitForChild("AzureNavalModels"):WaitForChild(name)
	local item = template:Clone()
	item.Size = if typeof(size) == "Vector3" then size else template.Size * size
	local surface = item:FindFirstChildOfClass("SurfaceAppearance")
	if surface and paint then surface.Color = paint end
	return item
end

local function templateSize(name)
	return (ReplicatedStorage:WaitForChild("AzureNavalModels"):WaitForChild(name) :: any).Size
end

local build = {}

-- Housing turns on the ring, the breech tilts in the housing, each barrel slides in the breech.
function build.Guns(model, hull, ring, mount, paint)
	local scale = mount.Width / templateSize("GunHouse").X
	local house = fromTemplate("GunHouse", scale, paint)
	house.Name = "Turret"
	local yaw = join("Motor6D", "Yaw", hull, house, ring, CFrame.new(0, house.Size.Y / 2 - 0.02, 0.2 * scale))
	house.Parent = model
	local girth = house.Size.Y * 0.5
	local breech = part("Breech", Enum.PartType.Cylinder, Vector3.new(mount.Width * 0.56, girth, girth), DARK)
	join("Motor6D", "Pitch", house, breech, CFrame.new(0, house.Size.Y * 0.06, -house.Size.Z * 0.4), CFrame.new())
	breech.Parent = model
	local bore = mount.Width * (if mount.Barrels == 3 then 0.1 else 0.12)
	for index = 1, mount.Barrels do
		local x = (index - (mount.Barrels + 1) / 2) * mount.Width * (if mount.Barrels == 3 then 0.19 else 0.28)
		local barrel = part("Barrel", Enum.PartType.Cylinder, Vector3.new(mount.Length, bore, bore), METAL)
		join("Motor6D", "Barrel", breech, barrel, CFrame.new(x, 0, 0), CFrame.new(0, 0, -mount.Length / 2) * LAY)
		barrel.Parent = model
		local brake = part("Brake", Enum.PartType.Cylinder, Vector3.new(bore * 1.5, bore * 1.45, bore * 1.45), DARK)
		join("Weld", "Hold", barrel, brake, CFrame.new(mount.Length / 2 - bore * 0.5, 0, 0), CFrame.new())
		brake.Parent = model
		local muzzle = Instance.new("Attachment")
		muzzle.Name = "Muzzle"
		muzzle.Position = Vector3.new(mount.Length / 2 + 0.1, 0, 0)
		muzzle.Parent = barrel
	end
	return yaw
end

function build.Tubes(model, hull, ring, mount, paint)
	local size = templateSize("Tubes")
	local item = fromTemplate("Tubes", mount.Width / size.X, paint)
	item.Name = "TubeMount"
	local yaw = join("Motor6D", "Yaw", hull, item, ring, CFrame.new(0, item.Size.Y / 2 - 0.02, 0))
	item.Parent = model
	return yaw
end

function build.Launcher(model, hull, ring, mount, paint)
	local size = templateSize("Launcher")
	local scale = mount.Width / size.X
	local item = fromTemplate("Launcher", Vector3.new(size.X, size.Y * 0.78, size.Z) * scale, paint)
	item.Name = "MissileMount"
	local yaw = join("Motor6D", "Yaw", hull, item, ring, CFrame.new(0, item.Size.Y / 2 - 0.02, 0))
	item.Parent = model
	return yaw
end

-- Two crossed blades on a joint that spins about Y. Shared with the flying helicopter.
function Rigging.Rotor(body, span, parent)
	local hub = part("RotorHub", Enum.PartType.Cylinder, Vector3.new(0.12, 0.1, 0.1) * span, DARK)
	local spin = join("Motor6D", "Rotor", body, hub, CFrame.new(0, body.Size.Y * 0.47, -body.Size.Z * 0.09), UP)
	hub.Parent = parent
	for index = 0, 1 do
		local blade = part("Blade", Enum.PartType.Block, Vector3.new(span, span * 0.012, span * 0.06), DARK, Enum.Material.SmoothPlastic)
		join("Weld", "Hold", hub, blade, UP:Inverse() * CFrame.new(0, span * 0.05, 0) * CFrame.Angles(0, index * math.pi / 2, 0), CFrame.new())
		blade.Parent = parent
	end
	return spin
end

function build.Helicopter(model, hull, ring, mount)
	local body = fromTemplate("HeliBody", mount.Width / templateSize("HeliBody").X)
	body.Name = "ParkedHelicopter"
	join("Weld", "Parked", hull, body, ring, CFrame.new(0, body.Size.Y / 2 - 0.03, 0))
	body.Parent = model
	Rigging.Rotor(body, mount.Width * 2.5, model)
	return nil
end

local function wakeEmitters(root, wakeColor)
	local function emitter(name, position, rate, size, lifetime, speed, spread)
		local mount = Instance.new("Attachment")
		mount.Name = name .. "Mount"
		mount.Position = position
		mount.Parent = root
		local item = Instance.new("ParticleEmitter")
		item.Name = name
		item.Enabled = false
		item.Texture = "rbxasset://textures/particles/smoke_main.dds"
		item.Rate = rate
		item.Lifetime = NumberRange.new(lifetime * 0.6, lifetime)
		item.Speed = NumberRange.new(speed * 0.4, speed)
		item.SpreadAngle = Vector2.new(spread, spread)
		item.Color = ColorSequence.new(wakeColor)
		item.Transparency = NumberSequence.new(0.45, 1)
		item.Size = NumberSequence.new(size * 0.4, size)
		item.Rotation = NumberRange.new(0, 360)
		item.Parent = mount
	end
	emitter("Wake", Vector3.new(0, -2.75, 1.6), 26, 4.2, 1.5, 3, 50)
	emitter("Spray", Vector3.new(0, -2.6, -0.6), 18, 1.6, 0.5, 9, 40)
	-- A flat ribbon of foam that widens behind each foot.
	for _, side in { -1, 1 } do
		local ends = {}
		for index, x in { 0.25, 0.75 } do
			ends[index] = Instance.new("Attachment")
			ends[index].Name = "FoamEnd"
			ends[index].Position = Vector3.new(x * side, -2.72, 0.6)
			ends[index].Parent = root
		end
		local foam = Instance.new("Trail")
		foam.Name = "Foam"
		foam.Enabled = false
		foam.Attachment0, foam.Attachment1 = ends[1], ends[2]
		foam.Color = ColorSequence.new(wakeColor)
		foam.Transparency = NumberSequence.new(0.62, 1)
		foam.WidthScale = NumberSequence.new(0.7, 6)
		foam.Lifetime = 1.8
		foam.MinLength = 0.6
		foam.LightInfluence = 1
		foam.Parent = root
	end
end

local function stackSmoke(funnel, position)
	local stack = Instance.new("Attachment")
	stack.Name = "Stack"
	stack.Position = position
	stack.Parent = funnel
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "StackSmoke"
	smoke.Enabled = false
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Rate = 9
	smoke.Lifetime = NumberRange.new(0.7, 1.3)
	smoke.Speed = NumberRange.new(1, 2.5)
	smoke.SpreadAngle = Vector2.new(14, 14)
	smoke.Size = NumberSequence.new(0.25, 1.5)
	smoke.Transparency = NumberSequence.new(0.7, 1)
	smoke.Color = ColorSequence.new(Color3.fromRGB(120, 128, 138))
	smoke.Parent = stack
end

-- One class, one model: data holds each mesh's centre, size and pivot, in studs from the torso.
local function buildFitted(model, character, torso, className, spec, paint, s)
	local data = spec.Data
	local templates = ReplicatedStorage:WaitForChild("AzureNavalModels"):WaitForChild(className)
	local made = {}

	local function spot(point) return torso.CFrame * CFrame.new(point * s) end
	-- A point, given from the torso, as a position inside the turned mesh of that name.
	local function within(name, point) return TURN:PointToObjectSpace((point - data.Meshes[name].Centre) * s) end

	local function anchor(name, size)
		local item = part(name, Enum.PartType.Block, Vector3.one * size * s, DARK)
		item.Transparency = 1
		return item
	end

	local function hang(name, kind, jointName, base)
		local info = data.Meshes[name]
		local item = templates:WaitForChild(name):Clone()
		item.Size = info.Size * s
		local surface = item:FindFirstChildOfClass("SurfaceAppearance")
		if surface then surface.Color = paint end
		local joint = join(kind, jointName, base, item, base.CFrame:ToObjectSpace(spot(info.Pivot)), CFrame.new((info.Centre - info.Pivot) * s) * TURN)
		item.Parent = model
		made[name] = item
		if data.Meshes[name .. "_Glow"] and not string.find(name, "_Glow", 1, true) then
			hang(name .. "_Glow", "Weld", "Hold", item)
		end
		return item, joint
	end

	-- The whole rig hangs from one joint at the back, so it can lag behind the body.
	local pack = anchor("Pack", 0.4)
	join("Motor6D", "Core", torso, pack, CFrame.new(0, -0.35 * s, torso.Size.Z / 2), CFrame.new())
	pack.Parent = model
	made.Pack = pack

	hang("Harness", "Weld", "Hold", pack)

	for name, mount in spec.Mounts do
		local item, yaw = hang(name, "Motor6D", "Yaw", pack)
		yaw:SetAttribute("Side", math.sign(data.Meshes[name].Pivot.X))
		yaw:SetAttribute("Kind", mount.Kind)
		yaw:SetAttribute("Min", mount.Arc[1])
		yaw:SetAttribute("Max", mount.Arc[2])
		yaw:SetAttribute("Reach", (mount.Reach or 0) * s)
		if mount.Kind == "Guns" then
			local breech = anchor("Breech", 0.2)
			join("Motor6D", "Pitch", item, breech, item.CFrame:ToObjectSpace(spot(data.Meshes[mount.Barrel].Pivot)), CFrame.new())
			breech.Parent = model
			local barrel, slide = hang(mount.Barrel, "Motor6D", "Barrel", breech)
			slide:SetAttribute("Travel", (mount.Travel or 0.45) * s)
			local muzzle = Instance.new("Attachment")
			muzzle.Name = "Muzzle"
			muzzle.Position = within(mount.Barrel, if data.Muzzles then data.Muzzles[mount.Barrel] else data.Muzzle)
			muzzle.Parent = barrel
		end
	end

	-- The stern with its mast, funnel and helicopter, or the flight deck with its island.
	for _, entry in spec.Tree do
		local item = hang(entry[1], entry[2], entry[3], made[entry[4]])
		if entry[5] then item.Name = entry[5] end
	end
	local smoke = data.SmokeOn or "Stern"
	stackSmoke(made[smoke], within(smoke, data.Funnel))

	for _, side in { "Right", "Left" } do
		local foot = character:FindFirstChild(side .. "Foot")
		if foot then hang("Rudder" .. side, "Weld", "Hold", foot) end
	end
end

function Rigging.Attach(character, className, paint, wakeColor)
	-- A variant ship has no model of its own yet: it wears the rig of its hull class.
	className = ShipConfig.HullOf(className)
	local torso, root = character:FindFirstChild("UpperTorso"), character:FindFirstChild("HumanoidRootPart")
	if not torso or not root then return nil end
	local previous = character:FindFirstChild("AzureNavalRigging")
	if previous then previous:Destroy() end
	local layout = LAYOUT[className]
	local model = Instance.new("Model")
	model.Name = "AzureNavalRigging"
	model.Parent = character
	local s = math.clamp(torso.Size.Y / 1.6, 0.7, 1.4)
	if FITTED[className] then
		buildFitted(model, character, torso, className, FITTED[className], paint, s)
		wakeEmitters(root, wakeColor)
		return model
	end

	-- Machinery pack, bridge tower and radar.
	local pack = part("Pack", Enum.PartType.Block, Vector3.new(1.5, 0.95, 0.75) * s, DARK)
	join("Motor6D", "Core", torso, pack, CFrame.new(0, -0.35 * s, torso.Size.Z / 2), CFrame.new(0, 0, 0.36 * s))
	pack.Parent = model
	local tower = fromTemplate("RigTower", Vector3.new(0.95, 1.95, 0.85) * s, paint)
	join("Weld", "Hold", pack, tower, CFrame.new(0, 0.05 * s, 0.42 * s), CFrame.new(0, 0.975 * s, 0))
	tower.Parent = model
	local radar = part("RadarBar", Enum.PartType.Block, Vector3.new(1, 0.2, 0.1) * s, Color3.fromRGB(226, 234, 240))
	join("Motor6D", "Radar", tower, radar, CFrame.new(0, 1.07 * s, 0), CFrame.new())
	radar.Parent = model
	stackSmoke(tower, Vector3.new(0, 0.6 * s, 0.1 * s))

	for _, side in { -1, 1 } do
		-- The hull swings about a ball joint on the pack; the arm is part of the hull.
		local spec = layout.Hull
		local size = templateSize(spec[1]) * (spec[2] / math.max(templateSize(spec[1]).X, templateSize(spec[1]).Y, templateSize(spec[1]).Z) * s)
		size = Vector3.new(size.X * spec[3], size.Y, size.Z)
		local hull = fromTemplate(spec[1], size, paint)
		hull.Name = "Hull"
		local socket = CFrame.new(0.78 * side * s, -0.1 * s, 0)
		local center = Vector3.new(spec[4].X * side, spec[4].Y, spec[4].Z) * s
		local place = (pack.CFrame * socket):ToObjectSpace(torso.CFrame * CFrame.new(center))
		local swing = join("Motor6D", "Hull", pack, hull, socket, place)
		swing:SetAttribute("Side", side)
		hull.Parent = model
		local ball = part("Socket", Enum.PartType.Ball, Vector3.one * 0.62 * s, METAL)
		join("Weld", "Hold", pack, ball, socket, CFrame.new())
		ball.Parent = model
		local reach = place.Position - Vector3.new(side * size.X * 0.32, size.Y * 0.2, 0)
		local arm = part("Arm", Enum.PartType.Block, Vector3.new(0.4 * s, 0.4 * s, reach.Magnitude), METAL)
		join("Weld", "Hold", hull, arm, place:Inverse() * CFrame.lookAt(Vector3.zero, reach), CFrame.new(0, 0, -reach.Magnitude / 2))
		arm.Parent = model
		local strip = part("ArmLight", Enum.PartType.Block, Vector3.new(0.12 * s, 0.05 * s, reach.Magnitude * 0.6), GLOW, Enum.Material.Neon)
		join("Weld", "Hold", arm, strip, CFrame.new(0, 0.21 * s, 0), CFrame.new())
		strip.Parent = model

		for _, mount in layout.Mounts do
			local scaled = table.clone(mount)
			scaled.Width *= s
			scaled.Length = (mount.Length or 1) * s
			-- The ring is sunk a little into the deck, so no gap can ever show under a gun.
			local height = 0.2 * s
			local deck = CFrame.new(0, mount.Deck * size.Y, mount.Z * size.Z)
			local ring = part("Ring", Enum.PartType.Cylinder, Vector3.new(height, scaled.Width * 0.92, scaled.Width * 0.92), DARK)
			join("Weld", "Hold", hull, ring, deck * CFrame.new(0, height * 0.1, 0), UP)
			ring.Parent = model
			local yaw = build[mount.Kind](model, hull, deck * CFrame.new(0, height * 0.6, 0), scaled, paint)
			if yaw then
				yaw:SetAttribute("Side", side)
				yaw:SetAttribute("Kind", mount.Kind)
				yaw:SetAttribute("Aft", mount.Aft == true)
			end
		end
	end
	wakeEmitters(root, wakeColor)
	return model
end

return Rigging
