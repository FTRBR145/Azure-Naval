-- R15 templates for ships: each player's own avatar, and generic crew for bots.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetIds = require(ReplicatedStorage:WaitForChild("AzureNaval"):WaitForChild("AssetIds"))

local Avatars = {}
local cache = {}
local crew = {}

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local SKIN = { rgb(255, 219, 194), rgb(234, 184, 146), rgb(198, 138, 100), rgb(142, 92, 64) }
local LOOKS = {
	{ Hair = rgb(214, 226, 255), Coat = rgb(238, 242, 248), Trim = rgb(28, 44, 78) },
	{ Hair = rgb(255, 214, 140), Coat = rgb(34, 52, 92), Trim = rgb(236, 240, 246) },
	{ Hair = rgb(150, 100, 80), Coat = rgb(240, 240, 240), Trim = rgb(128, 34, 46) },
	{ Hair = rgb(255, 160, 190), Coat = rgb(46, 62, 84), Trim = rgb(220, 232, 240) },
	{ Hair = rgb(88, 92, 118), Coat = rgb(232, 238, 240), Trim = rgb(22, 96, 98) },
	{ Hair = rgb(120, 230, 225), Coat = rgb(30, 34, 52), Trim = rgb(214, 176, 92) },
	{ Hair = rgb(230, 110, 90), Coat = rgb(238, 234, 226), Trim = rgb(58, 40, 72) },
	{ Hair = rgb(190, 150, 235), Coat = rgb(52, 44, 84), Trim = rgb(232, 232, 246) },
}

-- Same proportions for everyone, so no avatar is a smaller target or sits deeper in the water.
local function normalize(description)
	description.HeightScale, description.WidthScale, description.DepthScale = 1, 1, 1
	description.HeadScale, description.BodyTypeScale, description.ProportionScale = 1, 0, 0
end

local function prepare(model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	humanoid.EvaluateStateMachine = false
	humanoid.AutoRotate = false
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local animate = model:FindFirstChild("Animate")
	if animate then animate:Destroy() end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
		end
	end
	local root = model:WaitForChild("HumanoidRootPart")
	root.Anchored = true
	model.PrimaryPart = root
	model:SetAttribute("NavalSurfaceY", humanoid.HipHeight + root.Size.Y / 2)
	return model
end

local function buildCrew(index)
	local look = LOOKS[index]
	local description = Instance.new("HumanoidDescription")
	normalize(description)
	local model = prepare(Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15))
	model.Name = "Crew" .. index
	local colors = model:FindFirstChildOfClass("BodyColors")
	if colors then colors:Destroy() end
	local skin = SKIN[(index - 1) % #SKIN + 1]
	for _, part in model:GetChildren() do
		if not part:IsA("BasePart") then continue end
		local name = part.Name
		part.Color = if name == "Head" or name:find("Hand") then skin
			elseif name:find("Torso") or name:find("Arm") then look.Coat
			else look.Trim
	end
	model.LowerTorso.Color = look.Trim
	local function weld(part, offset)
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, false, true
		part.CFrame = model.Head.CFrame * offset
		part.Parent = model
		local joint = Instance.new("WeldConstraint")
		joint.Part0, joint.Part1 = model.Head, part
		joint.Parent = part
	end
	-- The engine paints its own face on the avatar head, so a classic head with our face covers it.
	model.Head.Transparency = 1
	local face = Instance.new("Part")
	face.Name = "Face"
	face.Size = Vector3.new(1.9, 0.95, 0.95)
	face.Color = skin
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.one * 1.25
	mesh.Parent = face
	local decal = Instance.new("Decal")
	decal.Texture = "rbxassetid://" .. AssetIds.Images.Faces[(index - 1) % #AssetIds.Images.Faces + 1]
	decal.Face = Enum.NormalId.Front
	decal.Parent = face
	weld(face, CFrame.new())
	local template = ReplicatedStorage.AzureNavalModels:FindFirstChild("Hair")
	if template then
		local hair = template:Clone()
		hair.Size = Vector3.new(1.66, 1.55, 1.66)
		local surface = hair:FindFirstChildOfClass("SurfaceAppearance")
		if surface then surface.Color = look.Hair end
		weld(hair, CFrame.new(0, 0.34, 0.1))
	end
	return model
end

function Avatars.Crew(index)
	index = (index - 1) % #LOOKS + 1
	crew[index] = crew[index] or buildCrew(index)
	return crew[index]:Clone()
end

function Avatars.Ready(player) return cache[player] ~= nil end

-- Yields the first time. Falls back to a crew look when the avatar cannot be loaded.
function Avatars.Load(player)
	if cache[player] then return cache[player] end
	local ok, model = pcall(function()
		local description = Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
		normalize(description)
		return prepare(Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15))
	end)
	if not ok then
		warn("Avatar for " .. player.Name .. " could not be loaded: " .. tostring(model))
		model = Avatars.Crew(player.UserId)
	end
	if not player.Parent then
		model:Destroy()
		return nil
	end
	if cache[player] then
		model:Destroy()
		return cache[player]
	end
	model.Name = "Avatar_" .. player.UserId
	cache[player] = model
	model:SetAttribute("NavalParts", #model:GetDescendants())
	-- The port screen shows the player's ship from this copy.
	model.Parent = ReplicatedStorage:FindFirstChild("AzureNavalAvatars")
	return model
end

function Avatars.Forget(player)
	if cache[player] then cache[player]:Destroy() end
	cache[player] = nil
end

return Avatars
