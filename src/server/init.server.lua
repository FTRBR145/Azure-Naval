local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local avatars = Instance.new("Folder")
avatars.Name = "AzureNavalAvatars"
avatars.Parent = ReplicatedStorage
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function create(class, name)
	local remote = Instance.new(class)
	remote.Name = name
	remote.Parent = remotes
	return remote
end
local input = create("UnreliableRemoteEvent", "Input")
local snapshot = create("UnreliableRemoteEvent", "Snapshot")
local fire = create("RemoteEvent", "Fire")
local effects = create("RemoteEvent", "Effects")
local matchRemote = create("RemoteEvent", "Match")
local profile = create("RemoteEvent", "Profile")
local signal = create("RemoteEvent", "Signal")
local squad = create("RemoteEvent", "Squad")
local action = create("RemoteFunction", "Action")
remotes.Parent = shared

local World = require(script:WaitForChild("World"))
local Ships = require(script:WaitForChild("Ships"))
local Weapons = require(script:WaitForChild("Weapons"))
local Bots = require(script:WaitForChild("Bots"))
local PlayerData = require(script:WaitForChild("PlayerData"))
local Squads = require(script:WaitForChild("Squads"))
local Signals = require(script:WaitForChild("Signals"))
local Match = require(script:WaitForChild("Match"))
local LobbyWorld = require(script:WaitForChild("LobbyWorld"))

World.Init()
World.Load(1)
Weapons.Init(effects)
PlayerData.Init(profile)
Squads.Init(squad)
Signals.Init(signal)
Match.Init(matchRemote)
LobbyWorld.Init(Match)

input.OnServerEvent:Connect(Ships.Input)
fire.OnServerEvent:Connect(function(player, weapon, aimPoint)
	local ship = Ships.Of(player)
	if not ship or type(weapon) ~= "string" then return end
	Ships.Wake(ship)
	Weapons.Fire(ship, weapon, aimPoint)
end)

local MATCH_ACTIONS = { Deploy = true, Cancel = true, Leave = true }
local lastAction = {}
action.OnServerInvoke = function(player, name, ...)
	local now = os.clock()
	if now - (lastAction[player] or 0) < 0.12 then return false, "Too fast" end
	lastAction[player] = now
	if name == "Hello" then
		-- The client asks for its profile once its own listeners are ready.
		PlayerData.Push(player)
		return true
	end
	if MATCH_ACTIONS[name] then return Match.Action(player, name) end
	if Squads.Actions[name] then return Squads.Actions[name](player, (...)) end
	return PlayerData.Action(player, name, ...)
end
game:GetService("Players").PlayerRemoving:Connect(function(player) lastAction[player] = nil end)

local sinceSnapshot = 0
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	Ships.Step(dt)
	Weapons.Step(dt)
	sinceSnapshot += dt
	if sinceSnapshot >= 0.05 then
		sinceSnapshot %= 0.05
		Ships.Broadcast(snapshot, Weapons.Guided)
	end
	-- Last, so a fault in a bot can never stop ships or shells.
	if not Ships.Frozen then Bots.Step() end
end)

Match.Run()
