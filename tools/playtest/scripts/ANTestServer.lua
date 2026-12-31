-- Temporary test script; never part of the game.
local STS = game:GetService("StudioTestService")
local M = game.ServerScriptService:WaitForChild("AzureNavalServer")
local function mod(n) return require(M:WaitForChild(n)) end
local Ships, Weapons, Bots, Avatars, Match, Squads = mod("Ships"), mod("Weapons"), mod("Bots"), mod("Avatars"), mod("Match"), mod("Squads")
local S = game.ReplicatedStorage:WaitForChild("AzureNaval")
local ok, args = pcall(function() return STS:GetTestArgs() end)
S:SetAttribute("TCase", if ok and type(args) == "table" and args.Case then args.Case else S:GetAttribute("TCase") or "solo")
local step = Bots.Step
local cmd = {}
local lines = {}
local function enemyOf(ship)
	local best, bd = nil, math.huge
	for _, o in Ships.List do if o.Team ~= ship.Team and o.Health > 0 then local d = (o.State.Position - ship.State.Position).Magnitude if d < bd then best, bd = o, d end end end
	return best
end
function cmd.burn(_, n)
	for _ = 1, n do Ships.Destroy(Ships.Create({ Model = Avatars.Crew(1), Class = "Destroyer", Team = 1, Name = "x", Position = Vector3.zero, Yaw = 0 })) end
end
function cmd.sink(p) local s = Ships.Of(p) if s then s.Health = 0 s.Model:SetAttribute("NavalHealth", 0) end end
function cmd.heal(p) local s = Ships.Of(p) if s then s.Health = s.MaxHealth s.Model:SetAttribute("NavalHealth", s.Health) end end
-- another human captain, so the round goes on when the only real one leaves
function cmd.company() for _, s in Ships.List do if s.Bot and s.Team == 2 then s.Player = { UserId = 1, Name = "Company", Parent = game } s.MaxHealth, s.Health = 1e9, 1e9 return s.Id end end end
function cmd.finish() S:SetAttribute("EndsAt", workspace:GetServerTimeNow()) end
function cmd.still(_, on) Bots.Step = if on then function() for _, s in Ships.List do if s.Bot or s.Auto then s.Move = Vector2.zero end end end else step end
function cmd.idle(_, t) Bots.IdleTime = t end
function cmd.times(_, key, v) Match.Times[key] = v end
function cmd.hunt(p, weapon, range)
	local own = Ships.Of(p) if not own then return false end
	local e = enemyOf(own) if not e then return false end
	local yaw = own.TargetYaw
	e.State.Position = own.State.Position + CFrame.Angles(0, yaw, 0).LookVector * (range or 230)
	e.State.Yaw, e.TargetYaw = yaw + math.pi, yaw + math.pi
	e.LockId, e.LockedId, e.LockProgress = own.Id, own.Id, 1
	e.ReadyAt[weapon] = nil
	return Weapons.Fire(e, weapon, own.State.Position), e.Id, own.Id
end
function cmd.info()
	local out, now = {}, Ships.Now()
	for id, s in Ships.List do
		local b = s.Bot or s.Auto
		table.insert(out, { Id = id, Team = s.Team, Name = s.Name, Player = s.Player and s.Player.Name or nil, Bot = s.Bot ~= nil, Auto = s.Auto ~= nil, Health = s.Health, Position = s.State.Position,
			Focus = b and b.Focus and now < b.FocusUntil and b.Focus.Id or nil, Escort = b and b.Escort and now < b.EscortUntil and b.Escort.Id or nil })
	end
	return out
end
-- both fleets close together, so a short test sees a fight
function cmd.gather() for _, s in Ships.List do s.State.Position *= Vector3.new(1, 0, 0.3) end end
function cmd.invite(p) S.Remotes.Squad:FireClient(p, "Invite", 1, "Captain Longname", 45) end
function cmd.log(p, text) table.insert(lines, p.Name .. "  " .. text) S:SetAttribute("TLines", table.concat(lines, "\n")) end
local arrived = {}
function cmd.arrive(p, name)
	arrived[name] = arrived[name] or {}
	arrived[name][p] = true
	local n = 0 for _ in arrived[name] do n += 1 end
	S:SetAttribute("G_" .. name, n)
end
function cmd.set(_, key, v) S:SetAttribute(key, v) end
function cmd.over() STS:EndTest(table.concat(lines, "\n")) end
-- fake players for the split of squads into sides
function cmd.divide(_, sizes)
	local groups = Squads.Groups
	local list, given = {}, {}
	for g, size in sizes do local group = {} for i = 1, size do local f = { Name = g .. "." .. i } table.insert(group, f) table.insert(list, f) end table.insert(given, group) end
	Squads.Groups = function() return table.clone(given) end
	local PD = mod("PlayerData")
	local get = PD.Get
	PD.Get = function(p) return if type(p) == "table" then { Xp = 0 } else get(p) end
	local good, seats = pcall(Match.Divide, list)
	Squads.Groups, PD.Get = groups, get
	if not good then return "ERROR " .. seats end
	local text = {}
	for t = 1, 2 do local names = {} for _, p in seats[t] do table.insert(names, p.Name) end table.sort(names) table.insert(text, table.concat(names, " ")) end
	return table.concat(text, "  |  ")
end
local f = Instance.new("RemoteFunction") f.Name = "ANTest"
f.OnServerInvoke = function(p, name, ...) return cmd[name](p, ...) end
f.Parent = game.ReplicatedStorage
