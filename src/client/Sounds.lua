-- Sound through the modular audio objects: 2D for the player, emitters for the world, one music track.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local AssetIds = require(ReplicatedStorage:WaitForChild("AzureNaval"):WaitForChild("AssetIds"))

local Sounds = { MusicOn = true, EffectsOn = true }
local MAX_WORLD = 26
local active = 0

local folder = Instance.new("Folder")
folder.Name = "AzureNavalAudio"
folder.Parent = SoundService
local output = Instance.new("AudioDeviceOutput")
output.Name = "Output"
output.Parent = folder

local function connect(source, target, parent)
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = source, target
	wire.Parent = parent
	return wire
end

local function player(id, volume, parent, speed)
	local item = Instance.new("AudioPlayer")
	item.Asset = "rbxassetid://" .. id
	item.Volume = volume
	item.PlaybackSpeed = speed or 1
	item.Parent = parent
	return item
end

-- Interface and own-ship sounds are kept loaded so they start at once.
local ready = {}
for name, id in AssetIds.Sounds do
	if id ~= 0 then
		ready[name] = player(id, 1, folder)
		connect(ready[name], output, ready[name])
	end
end

function Sounds.Play(name, volume, speed)
	local item = ready[name]
	if not item or not Sounds.EffectsOn then return end
	item.Volume = volume or 0.6
	item.PlaybackSpeed = speed or 1
	item.TimePosition = 0
	item:Play()
end

local function emitter(parent, range)
	local item = Instance.new("AudioEmitter")
	item:SetDistanceAttenuation({ [0] = 1, [range * 0.12] = 0.75, [range * 0.45] = 0.25, [range] = 0 })
	item.Parent = parent
	return item
end

function Sounds.At(name, position, volume, range, life)
	local id = AssetIds.Sounds[name]
	local camera = workspace.CurrentCamera
	range = range or 700
	if not id or id == 0 or not Sounds.EffectsOn or active >= MAX_WORLD then return end
	if (camera.CFrame.Position - position).Magnitude > range then return end
	active += 1
	local mount = Instance.new("Attachment")
	mount.Position = position
	mount.Parent = workspace.Terrain
	local item = player(id, volume or 0.8, mount, 0.92 + math.random() * 0.16)
	connect(item, emitter(mount, range), mount)
	item:Play()
	mount.Destroying:Once(function() active -= 1 end)
	Debris:AddItem(mount, life or 3)
end

-- A looping sound attached to a part. Returns the player so the caller can change its volume.
function Sounds.Loop(name, parent, volume, range)
	local item = player(AssetIds.Sounds[name], volume, parent)
	item.Looping = true
	connect(item, if range then emitter(parent, range) else output, item)
	item:Play()
	return item
end

local music, musicKind
function Sounds.Music(kind)
	if musicKind == kind then return end
	musicKind = kind
	local old = music
	music = nil
	if old then
		task.spawn(function()
			for step = 1, 12 do
				old.Volume = math.max(old.Volume - 0.03, 0)
				task.wait(0.06)
			end
			old:Destroy()
		end)
	end
	local list = kind and AssetIds.Music[kind]
	if not list then return end
	local track = player(list[math.random(#list)], if Sounds.MusicOn then 0.26 else 0, folder)
	track.Looping = kind == "Port" or kind == "Battle"
	connect(track, output, track)
	track:Play()
	music = track
end

function Sounds.SetMusic(on)
	Sounds.MusicOn = on
	if music then music.Volume = if on then 0.26 else 0 end
end

return Sounds
