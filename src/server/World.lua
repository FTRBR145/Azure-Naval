-- Ocean, port and the islands of the current map.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapData = require(ReplicatedStorage:WaitForChild("AzureNaval"):WaitForChild("MapData"))

local World = {}
local terrain = workspace.Terrain
local models = ReplicatedStorage:WaitForChild("AzureNavalModels")
local OCEAN = 5000
local FLOOR = -24
local written = {} -- regions holding islands of the previous map
local scenery = Instance.new("Folder")
scenery.Name = "AzureNavalScenery"
scenery.Parent = workspace
local shotParams = RaycastParams.new()
shotParams.FilterType = Enum.RaycastFilterType.Include
shotParams.FilterDescendantsInstances = { terrain, scenery }
shotParams.IgnoreWater = true

World.Map = nil
World.Islands = {}

local function place(parent, name, length, cframe, solid)
	local template = models:FindFirstChild(name)
	if not template then return end
	local item = template:Clone()
	item.Size = template.Size * (length / math.max(template.Size.X, template.Size.Y, template.Size.Z))
	item.Anchored = true
	item.CanQuery = solid == true
	item.CFrame = cframe
	item.Parent = parent
	return item
end

local function heightAt(island, seed, x, z)
	local offset = Vector3.new(x - island.Position.X, 0, z - island.Position.Z)
	local d = offset.Magnitude / (island.Radius * 0.93)
	local noise = math.noise(x * 0.021 + seed, z * 0.021, seed * 1.7) + 0.5 * math.noise(x * 0.06, z * 0.06 + seed, 3.1)
	local dome = 1 - d * d
	local height = island.Height * dome * (0.8 + noise * 0.75)
	if island.Crater and d < 0.52 then
		local rim = math.clamp((d - 0.25) / 0.27, 0, 1)
		return 15 + rim * (math.max(height, 36) - 15)
	end
	if height > 0 then
		-- A flat beach before the ground climbs.
		return if dome < 0.3 then math.min(height, 1.5 + dome * 8) else math.max(height, 3)
	end
	return math.max(height * 1.6, FLOOR + 1)
end

local function buildIsland(island, seed, biome)
	local r = math.ceil((island.Radius + 12) / 4) * 4
	local cx, cz = math.round(island.Position.X / 4) * 4, math.round(island.Position.Z / 4) * 4
	local top = math.ceil((island.Height * 1.7 + 8) / 4) * 4
	local region = Region3.new(Vector3.new(cx - r, FLOOR, cz - r), Vector3.new(cx + r, top, cz + r))
	local nx, ny = r / 2, (top - FLOOR) / 4
	local material, solid, liquid = {}, {}, {}
	for ix = 1, nx do
		material[ix], solid[ix], liquid[ix] = {}, {}, {}
		for iy = 1, ny do
			material[ix][iy], solid[ix][iy], liquid[ix][iy] = table.create(nx), table.create(nx), table.create(nx)
		end
		local x = cx - r + ix * 4 - 2
		for iz = 1, nx do
			local z = cz - r + iz * 4 - 2
			local height = heightAt(island, seed, x, z)
			local slope = math.max(math.abs(heightAt(island, seed, x + 4, z) - height), math.abs(heightAt(island, seed, x, z + 4) - height))
			local surface
			if biome == "Polar" then
				surface = if height < 5 then Enum.Material.Ice elseif slope > 5 then Enum.Material.Glacier else Enum.Material.Snow
			elseif biome == "Volcanic" then
				local lava = island.Crater and (x - cx)^2 + (z - cz)^2 < (island.Radius * 0.23)^2
				surface = if lava then Enum.Material.CrackedLava elseif height < 5 then Enum.Material.Slate else Enum.Material.Basalt
			else
				surface = if height < 4.5 then Enum.Material.Sand
				elseif slope > 4.2 then Enum.Material.Rock
				elseif height > 34 then Enum.Material.Rock
				else Enum.Material.Grass
			end
			for iy = 1, ny do
				local bottom = FLOOR + (iy - 1) * 4
				local fill = math.clamp((height - bottom) / 4, 0, 1)
				local under = bottom < 0
				material[ix][iy][iz] = if fill <= 0 then Enum.Material.Air elseif height - bottom > 9 then Enum.Material.Rock else surface
				solid[ix][iy][iz] = fill
				liquid[ix][iy][iz] = if under and fill < 1 then 1 else 0
			end
		end
	end
	terrain:WriteVoxelChannels(region, 4, { SolidMaterial = material, SolidOccupancy = solid, LiquidOccupancy = liquid })
	table.insert(written, { Center = Vector3.new(cx, 0, cz), Half = r, Top = top })
end

local function decorate(island, map, seed)
	local random = Random.new(seed * 101)
	local function spot(near, far)
		local angle, reach = random:NextNumber(0, 2 * math.pi), island.Radius * random:NextNumber(near, far)
		local x, z = island.Position.X + math.cos(angle) * reach, island.Position.Z + math.sin(angle) * reach
		return Vector3.new(x, heightAt(island, seed, x, z), z)
	end
	local share = island.Radius / 80
	for _ = 1, math.round(map.Cliffs * share) do
		local size = island.Radius * random:NextNumber(0.3, 0.5)
		place(scenery, "Cliff", size, CFrame.new(spot(if island.Crater then 0.48 else 0.15, 0.55) + Vector3.yAxis * size * 0.25)
			* CFrame.Angles(0, random:NextNumber(0, 6), 0), true)
	end
	for _ = 1, math.round(map.Palms * share) do
		local size = random:NextNumber(15, 23)
		place(scenery, "Palm", size, CFrame.new(spot(0.55, 0.8) + Vector3.yAxis * size * 0.44)
			* CFrame.Angles(0, random:NextNumber(0, 6), 0))
	end
end

function World.Light(map)
	for key, value in map.Lighting do Lighting[key] = value end
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	for key, value in map.Atmosphere do atmosphere[key] = value end
	atmosphere.Parent = Lighting
	terrain.WaterColor = map.Water
end

function World.Init()
	terrain:Clear()
	terrain.WaterWaveSize = 0.28
	terrain.WaterWaveSpeed = 14
	terrain.WaterReflectance = 0.75
	terrain.WaterTransparency = 0.35
	terrain:FillBlock(CFrame.new(0, FLOOR / 2, 0), Vector3.new(OCEAN, -FLOOR, OCEAN), Enum.Material.Water)
	terrain:FillBlock(CFrame.new(0, FLOOR - 4, 0), Vector3.new(OCEAN, 8, OCEAN), Enum.Material.Slate)
	Lighting.GlobalShadows = true
	local blur = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if blur then blur.Enabled = false end
	local port = Instance.new("Folder")
	port.Name = "AzureNavalPort"
	port.Parent = workspace
	place(port, "Harbor", 120, CFrame.new(MapData.Port + Vector3.new(-120, 33, -170)) * CFrame.Angles(0, math.rad(25), 0))
end

function World.Load(index)
	local map = MapData.Maps[index]
	for _, region in written do
		local size = Vector3.new(region.Half * 2, -FLOOR, region.Half * 2)
		-- Clear submerged rock too. Filling water alone preserves solid voxels.
		local center = region.Center + Vector3.yAxis * ((region.Top + FLOOR) / 2)
		terrain:FillBlock(CFrame.new(center), Vector3.new(size.X, region.Top - FLOOR, size.Z), Enum.Material.Air)
		terrain:FillBlock(CFrame.new(region.Center + Vector3.yAxis * FLOOR / 2), size, Enum.Material.Water)
	end
	written = {}
	scenery:ClearAllChildren()
	for number, island in map.Islands do
		if island.Height > 0 then
			buildIsland(island, index * 20 + number, map.Biome)
			decorate(island, map, index * 20 + number)
			task.wait()
		end
	end
	if map.Harbor then
		place(scenery, "Harbor", 146, CFrame.new(0, 41, 0), true)
	end
	World.Light(map)
	World.Map, World.Islands = map, map.Islands
	ReplicatedStorage.AzureNaval:SetAttribute("MapIndex", index)
end

-- Solid ground or scenery between two points.
function World.Raycast(from, path)
	return workspace:Raycast(from, path, shotParams)
end

return World
