-- Temporary test script; never part of the game.
local Players = game:GetService("Players")
local P, RS = Players.LocalPlayer, game:GetService("ReplicatedStorage")
local A = P.PlayerScripts:WaitForChild("AzureNavalClient")
local function mod(n) return require(A:WaitForChild(n)) end
local V, K, Menu, Hud, Roster, Social = mod("ShipView"), mod("Controls"), mod("Menu"), mod("Hud"), mod("Roster"), mod("Social")
local S = RS:WaitForChild("AzureNaval")
local T = RS:WaitForChild("ANTest")
repeat task.wait(0.05) until S:GetAttribute("TCase")
local case = S:GetAttribute("TCase")
if case == "none" then return end
local out = {}
local function log(...)
	local text = string.format(...)
	table.insert(out, text) P:SetAttribute("TLog", table.concat(out, "\n"))
	T:InvokeServer("log", text)
end
local function stage(name, limit, again, every)
	P:SetAttribute("TStage", name)
	local t, l = os.clock(), os.clock()
	repeat
		task.wait(0.05)
		if again and os.clock() - l > every then l = os.clock() again() end
	until P:GetAttribute("TGo") == name or os.clock() - t > (limit or 60)
end
local function phase() return S:GetAttribute("Phase") end
local function untilTrue(f, limit) local t = os.clock() repeat task.wait(0.05) until f() or os.clock() - t > (limit or 30) return f() end
K.Active = function() return K.Enabled end
local drive = Vector2.zero
K.Move = function() return drive end
local function last() local s = V.Own and V.Own.Snaps local l = s and s[#s] return l and l.Position or Vector3.zero end
local function sail(t) local from = last() drive = Vector2.new(0, 1) task.wait(t) local d = (last() - from).Magnitude drive = Vector2.zero return d end

local K_Fire = K.FireDown
-- Steers and shoots like a player, and notes how far the predicted ship was from the server's.
local function fight(seconds)
	local errors, shotsAt, finish = {}, 0, os.clock() + seconds
	local held = false
	K.FireDown = function() return held end
	while os.clock() < finish and phase() == "Battle" do
		local own = V.Own
		if own and own.Health > 0 then
			local best, bd = nil, 1e9
			for _, s in V.Ships do if s.Team ~= own.Team and s.Visible and s.Health > 0 then local d = (s.Position - own.Position).Magnitude if d < bd then best, bd = s, d end end end
			if best then
				local o = best.Position - own.Position
				K.Yaw, K.Pitch = math.atan2(-o.X, -o.Z), math.rad(4)
				drive = Vector2.new(math.sin(os.clock() * 1.3), if bd > 260 then 0.7 else 0.1)
				held = true
				if os.clock() - shotsAt > 2 then shotsAt = os.clock() K.OnWeapon(({ "Missile", "Torpedo", "Helicopter", "Defense" })[math.random(4)]) end
			else
				held = false
				local o = -own.Position K.Yaw = math.atan2(-o.X, -o.Z) drive = Vector2.new(0, 1)
			end
			if drive.Magnitude > 1 then drive = drive.Unit end
			table.insert(errors, V.Error)
		end
		task.wait(0.1)
	end
	K.FireDown, drive = K_Fire, Vector2.zero
	table.sort(errors)
	local own = V.Own
	return string.format("prediction error median %.2f, 95%% %.2f, worst %.2f; damage %s, health %s, view delay %.2f, ping %.0f ms", errors[#errors // 2 + 1] or -1, errors[math.floor(#errors * 0.95) + 1] or -1, errors[#errors] or -1,
		tostring(own and own.Model:GetAttribute("NavalDamage")), tostring(own and own.Health), V.Delay, P:GetNetworkPing() * 1000)
end
-- Leaves the ship, takes it back, and lists the prediction error every quarter second after that.
local function comeBack()
	local id = V.Own.Id
	Hud.OnLeave() task.wait(1.2)
	local berth = P:GetAttribute("Berth")
	Menu.Request("Deploy") untilTrue(function() return P:GetAttribute("InBattle") and V.Own end, 6)
	local trace = {}
	drive = Vector2.new(0, 1)
	for _ = 1, 10 do task.wait(0.25) table.insert(trace, string.format("%.1f", V.Error)) end
	drive = Vector2.zero
	return string.format("Berth %s, ship %s (before %d), error after returning: %s", tostring(berth), tostring(V.Own and V.Own.Id), id, table.concat(trace, " "))
end

local cases = {}
function cases.solo()
	T:InvokeServer("times", "Countdown", 14)
	for _ = 1, 40000 do V.NextInput() end
	T:InvokeServer("burn", 16)
	Menu.Request("Deploy")
	untilTrue(function() return phase() == "Countdown" and P:GetAttribute("InBattle") end)
	task.wait(1.5)
	stage("intro", 8)
	untilTrue(function() return phase() == "Battle" and V.Own end)
	T:InvokeServer("company")
	task.wait(0.5)
	log("BUG B: after 40000 inputs the server moved the ship %.1f studs in 4 s", sail(4))
	T:InvokeServer("still", true)
	local fired, enemy, mine = T:InvokeServer("hunt", "Missile")
	task.wait(0.6)
	local shots, marked = 0, 0
	for _, s in V.Projectiles do shots += 1 if s.TargetId == V.Own.Id then marked += 1 end end
	log("BUG C: ids me %s enemy %s fired %s, missiles %d, marked as hunting me %d", tostring(mine), tostring(enemy), tostring(fired), shots, marked)
	stage("missile", 40, function() T:InvokeServer("heal") T:InvokeServer("hunt", "Missile", 380) end, 1.2)
	stage("torpedo", 40, function() T:InvokeServer("heal") T:InvokeServer("hunt", "Torpedo", 150) end, 2)
	T:InvokeServer("heal")
	local got = {}
	S.Remotes.Signal.OnClientEvent:Connect(function(kind, id, target) table.insert(got, kind .. ":" .. id .. ">" .. target) end)
	local function orders(field)
		local n, total = 0, 0
		for _, s in T:InvokeServer("info") do if s.Team == V.Own.Team and s.Bot and s.Health > 0 then total += 1 if s[field] then n += 1 end end end
		return n .. " of " .. total
	end
	task.wait(2)
	K.OnSignal("Help") task.wait(1.4) log("HELP: bots escorting %s; events %s", orders("Escort"), table.concat(got, " ")) table.clear(got)
	T:InvokeServer("hunt", "Cannon", 230)
	untilTrue(function() return K.Target end, 3)
	K.OnSignal("Attack") task.wait(1.4) log("ATTACK: target %s, bots focusing %s; events %s", tostring(K.Target and K.Target.Id), orders("Focus"), table.concat(got, " "))
	stage("signals", 30)
	table.clear(got)
	for _ = 1, 40 do S.Remotes.Signal:FireServer("Nice") task.wait(0.05) end
	task.wait(1) log("SPAM: 40 signals in 2 s gave %d", #got)
	T:InvokeServer("still", false)
	T:InvokeServer("idle", 3)
	drive = Vector2.zero
	untilTrue(function() return V.Own.Model:GetAttribute("NavalAuto") end, 12)
	local from = last() task.wait(3)
	log("AUTOPILOT: on %s, the bot moved the ship %.1f studs in 3 s", tostring(V.Own.Model:GetAttribute("NavalAuto")), (last() - from).Magnitude)
	drive = Vector2.new(0, 1) task.wait(0.6)
	log("HELM BACK: autopilot %s, prediction error %.2f", tostring(V.Own.Model:GetAttribute("NavalAuto")), V.Error)
	T:InvokeServer("idle", 30) T:InvokeServer("heal")
	log("LEFT AND RETURNED: %s", comeBack())
	Hud.OnLeave() task.wait(1.2)
	stage("berth", 30)
	Menu.Request("Deploy")
	untilTrue(function() return P:GetAttribute("InBattle") and V.Own end, 6)
	task.wait(0.6)
	T:InvokeServer("sink") task.wait(1)
	stage("sunk", 30)
	Hud.OnLeave() task.wait(1)
	log("SUNK AND LEFT: InBattle %s Berth %s", tostring(P:GetAttribute("InBattle")), tostring(P:GetAttribute("Berth")))
	Menu.OnWatch() task.wait(2)
	log("WATCH: watching %s InBattle %s", tostring(Hud.Watching), tostring(P:GetAttribute("InBattle")))
	stage("watch", 30)
	Hud.OnLeave() task.wait(0.6)
	Menu.Request("Deploy") task.wait(1)
	log("QUEUED AGAIN: Queued %s InBattle %s phase %s", tostring(P:GetAttribute("Queued")), tostring(P:GetAttribute("InBattle")), tostring(phase()))
	stage("waiting", 30)
	T:InvokeServer("finish")
	untilTrue(function() return phase() ~= "Battle" end) task.wait(0.8)
	log("BUG A: results open in port %s", tostring(Menu.ResultsOpen()))
	stage("report", 5)
	untilTrue(function() return phase() == "Battle" and P:GetAttribute("InBattle") end, 60)
	task.wait(1)
	log("BUG A: next battle, results open %s, controls enabled %s", tostring(Menu.ResultsOpen()), tostring(K.Enabled))
	task.wait(6)
	Roster.Open = true task.wait(0.6)
	stage("board", 30)
	Roster.Open = false
	T:InvokeServer("finish")
	untilTrue(function() return Menu.ResultsOpen() end, 6) task.wait(0.5)
	log("RESULTS after a battle: open %s", tostring(Menu.ResultsOpen()))
	stage("results", 12)
	Menu.Request("Leave") task.wait(1)
	log("END: InBattle %s results open %s", tostring(P:GetAttribute("InBattle")), tostring(Menu.ResultsOpen()))
	for _, sizes in { { 3, 3, 2 }, { 4, 4 }, { 4, 3, 1 }, { 2, 2, 2, 2 }, { 3, 2 }, { 2, 1 }, { 4 }, { 1, 1, 1, 1, 1 } } do
		log("DIVIDE %s: %s", table.concat(sizes, "+"), tostring(T:InvokeServer("divide", sizes)))
	end
end


-- Every screen once, to look at.
function cases.look()
	T:InvokeServer("times", "Queue", 3) T:InvokeServer("times", "Countdown", 9)
	local chat = game:GetService("TextChatService").ChatWindowConfiguration
	local okay, active = pcall(function() return game:GetService("StarterGui"):GetCore("ChatActive") end)
	log("chat: enabled %s active %s %s at %s size %s", tostring(chat.Enabled), tostring(okay), tostring(active), tostring(chat.AbsolutePosition), tostring(chat.AbsoluteSize))
	stage("port", 30)
	Social.Open(true) task.wait(0.5) stage("captains", 30) Social.Open(false)
	T:InvokeServer("invite") task.wait(0.5) stage("toast", 30) Social.Answer(false) task.wait(0.3)
	Menu.Request("Deploy")
	untilTrue(function() return phase() == "Countdown" and P:GetAttribute("InBattle") end) task.wait(1.2)
	stage("intro", 5)
	untilTrue(function() return phase() == "Battle" and V.Own end)
	T:InvokeServer("company") T:InvokeServer("still", true)
	T:InvokeServer("hunt", "Cannon", 230) task.wait(1.5)
	K.OnSignal("Attack") task.wait(1.4) K.OnSignal("Help") T:InvokeServer("invite") task.wait(1)
	P.PlayerGui.AzureNavalBattle.Signals.Visible = true
	T:InvokeServer("hunt", "Torpedo", 200) task.wait(0.4)
	stage("battle", 30, function() T:InvokeServer("heal") T:InvokeServer("hunt", "Missile", 330) P.PlayerGui.AzureNavalBattle.Signals.Visible = true end, 1.6)
	Social.Answer(false)
	Roster.Open = true task.wait(0.5) stage("board", 30) Roster.Open = false
	T:InvokeServer("sink") task.wait(4.6) stage("sunk", 30)
	Hud.OnLeave() task.wait(1) stage("portbattle", 30)
	Menu.OnWatch() task.wait(1.2) stage("watch", 30) Hud.OnLeave() task.wait(0.4)
	Menu.Request("Deploy") task.wait(0.3)
	T:InvokeServer("finish") untilTrue(function() return phase() ~= "Battle" end) task.wait(0.5) stage("report", 6)
	untilTrue(function() return phase() == "Battle" and P:GetAttribute("InBattle") end, 40) task.wait(0.5)
	T:InvokeServer("finish") untilTrue(function() return Menu.ResultsOpen() end, 6) task.wait(0.4) stage("results", 12)
end

function cases.lag()
	untilTrue(function() return #Players:GetPlayers() >= 3 end, 90)
	local function gate(name) T:InvokeServer("arrive", name) untilTrue(function() return (S:GetAttribute("G_" .. name) or 0) >= 3 end, 90) end
	gate("start")
	T:InvokeServer("times", "Queue", 3) T:InvokeServer("times", "Countdown", 4)
	Menu.Request("Deploy")
	untilTrue(function() return phase() == "Battle" and V.Own end, 40)
	gate("battle")
	if P.UserId == -1 then T:InvokeServer("gather") end
	task.wait(1)
	log("fight 1: %s", fight(12))
	if P.UserId == -2 and V.Own and V.Own.Health > 0 then log("%s", comeBack()) end
	log("fight 2: %s", fight(8))
	gate("end") task.wait(0.5)
	if P.UserId == -1 then T:InvokeServer("over") end
end

-- Three players: A (1) and B (2) form a squad, C (3) stays on their own.
function cases.multi()
	local N = 3
	untilTrue(function() return #Players:GetPlayers() >= N end, 90)
	local list = Players:GetPlayers()
	table.sort(list, function(a, b) return a.UserId > b.UserId end)
	local me, B, C = table.find(list, P), list[2], list[3]
	local letter = ({ "A", "B", "C" })[me]
	local function say(text, ...) log(letter .. " " .. os.date("%H:%M:%S") .. "  " .. text, ...) end
	local function gate(name) T:InvokeServer("arrive", name) untilTrue(function() return (S:GetAttribute("G_" .. name) or 0) >= N end, 90) end
	local function teamOf(who) for _, s in V.Ships do if s.Model:GetAttribute("NavalUserId") == who.UserId then return s.Team end end return nil end
	local function teams() return string.format("A %s B %s C %s", tostring(teamOf(list[1])), tostring(teamOf(B)), tostring(teamOf(C))) end
	local got = {}
	S.Remotes.Signal.OnClientEvent:Connect(function(kind, id) table.insert(got, kind .. ":" .. (V.Ships[id] and V.Ships[id].Name or "?")) end)
	say("playing as %s, id %d", P.Name, P.UserId)
	gate("start")
	if me == 1 then T:InvokeServer("times", "Queue", 4) T:InvokeServer("times", "Countdown", 6) end
	if me == 1 then
		local r1, w1 = Menu.Request("SquadInvite", B.UserId) task.wait(0.3)
		local r2, w2 = Menu.Request("SquadInvite", C.UserId)
		say("invites B: %s %s; invites C: %s %s", tostring(r1), tostring(w1), tostring(r2), tostring(w2))
	end
	gate("asked")
	say("STAGE invite") task.wait(3)
	if me == 2 then Social.Answer(true) elseif me == 3 then Social.Answer(false) end
	task.wait(0.6) gate("answered")
	say("squad %s", tostring(P:GetAttribute("Squad")))
	if me == 1 then local r, w = Menu.Request("SquadInvite", C.UserId) say("asks C again: %s %s", tostring(r), tostring(w)) end
	if me == 3 then local r, w = Menu.Request("SquadInvite", B.UserId) say("asks B: %s %s", tostring(r), tostring(w)) end
	gate("squad")
	Social.Open(true) task.wait(0.6) say("STAGE captains") task.wait(3.5) Social.Open(false) gate("seen")
	-- round 1: A and C sail, B looks on and comes in late
	if me ~= 2 then Menu.Request("Deploy") end
	task.wait(1) say("STAGE queue")
	untilTrue(function() return phase() == "Countdown" end, 40) task.wait(1)
	say("STAGE intro") task.wait(2)
	untilTrue(function() return phase() == "Battle" end, 30)
	task.wait(1) gate("battle")
	if me == 2 then
		say("STAGE port during battle") task.wait(2)
		Menu.OnWatch() task.wait(2)
		say("STAGE watch; watching %s, view of team %d; %s", tostring(Hud.Watching), V.Team, teams()) task.wait(3)
		Hud.OnLeave() task.wait(0.6)
		Menu.Request("Deploy")
		say("came in late: %s", tostring(untilTrue(function() return P:GetAttribute("InBattle") and V.Own end, 8)))
		task.wait(1)
	else sail(6) end
	gate("late")
	say("round 1: %s", teams())
	table.clear(got)
	if me == 1 then K.OnSignal("Rally") end
	task.wait(2)
	say("signals heard: %s", table.concat(got, " "))
	gate("signal")
	say("STAGE mates") if me == 1 then K.Yaw += math.rad(150) end task.wait(3)
	if me == 2 then
		local id = V.Own.Id
		Hud.OnLeave() task.wait(1.5)
		say("went to port: Berth %s", tostring(P:GetAttribute("Berth")))
		Menu.Request("Deploy") untilTrue(function() return P:GetAttribute("InBattle") and V.Own end, 6) task.wait(1)
		say("back on ship %s (before %d), sails %.1f studs in 2 s, prediction error %.2f", tostring(V.Own and V.Own.Id), id, sail(2), V.Error)
	else task.wait(4) end
	gate("back")
	if me == 1 then T:InvokeServer("gather") end
	say("fight: %s", fight(22))
	Roster.Open = true say("STAGE board") task.wait(2.5) Roster.Open = false
	gate("fought")
	if me == 1 then T:InvokeServer("finish") end
	say("results shown: %s", tostring(untilTrue(function() return Menu.ResultsOpen() end, 10)))
	say("STAGE results") task.wait(2.5)
	Menu.Request("Leave") task.wait(1) gate("port")
	-- round 2: everyone at once
	Menu.Request("Deploy")
	untilTrue(function() return phase() == "Battle" and P:GetAttribute("InBattle") and V.Own end, 60) task.wait(1)
	say("round 2: %s; results open %s", teams(), tostring(Menu.ResultsOpen()))
	gate("two")
	if me == 1 then say("leaves the squad: %s", tostring(Menu.Request("SquadLeave"))) end
	task.wait(1) gate("alone")
	say("squad %s", tostring(P:GetAttribute("Squad")))
	gate("end") task.wait(1)
	if me == 1 then T:InvokeServer("over") end
end

local ok, err = xpcall(function()
	untilTrue(function() return Menu.Data end)
	task.wait(1)
	Menu.Request("Tutorial", 6) task.wait(0.2)
	cases[case]()
end, debug.traceback)
if not ok then log("TEST ERROR %s", err) end
P:SetAttribute("TStage", "done")
