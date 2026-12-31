do -- TESTHOOK: fast bot battles, started by an attribute set before Play
	local total = shared:GetAttribute("TSim")
	if total then
		Weapons.Init({ FireAllClients = function() end })
		local MapData = require(shared:WaitForChild("MapData"))
		local ShipConfig = require(shared:WaitForChild("ShipConfig"))
		local Avatars = require(script:WaitForChild("Avatars"))
		local clock = os.clock()
		Ships.Now = function() return clock end
		local random = Random.new()
		local sums, info = {}, { Time = 0, Timeouts = 0, Contact = 0, Wins = { 0, 0, 0 } }
		for _, class in ShipConfig.ClassOrder do sums[class] = { N = 0, Damage = 0, Kills = 0, Alive = 0, Wins = 0 } end
		local crew = 0
		for battle = 1, total do
			local index = (battle - 1) % #MapData.Maps + 1
			World.Load(index)
			for team = 1, 2 do
				for slot = 1, 4 do
					crew += 1
					local side = if team == 1 then 1 else -1
					Ships.Create({ Model = Avatars.Crew(crew), Class = ShipConfig.ClassOrder[random:NextInteger(1, 4)], Team = team, Name = "x",
						Bot = Bots.New(shared:GetAttribute("TSkill") or "Regular"),
						Position = Vector3.new((slot - 2.5) * MapData.SpawnGap * side, 0, MapData.SpawnZ * side), Yaw = if team == 1 then 0 else math.pi })
				end
			end
			local list = {}
			for _, ship in Ships.List do table.insert(list, ship) end
			Weapons.Active, Ships.Frozen = true, true -- frozen keeps the live loop's bots still
			local elapsed, contact, alive = 0, nil, nil
			local slice = os.clock()
			while elapsed < 300 do
				Ships.Frozen = false
				local dt = 1 / 30
				clock += dt
				elapsed += dt
				Ships.Step(dt)
				Weapons.Step(dt)
				Bots.Step()
				alive = { 0, 0 }
				for _, ship in list do if ship.Health > 0 then alive[ship.Team] += 1 end end
				if not contact and (next(Ships.Seen[1]) or next(Ships.Seen[2])) then contact = elapsed end
				if alive[1] == 0 or alive[2] == 0 then break end
				if os.clock() - slice > 0.25 then
					Ships.Frozen, Weapons.Active = true, false
					task.wait()
					Weapons.Active = true
					slice = os.clock()
				end
			end
			Weapons.Active, Ships.Frozen = false, true
			local health = { 0, 0 }
			for _, ship in list do
				local sum = sums[ship.Class]
				sum.N += 1
				sum.Damage += ship.Stats.Damage
				sum.Kills += ship.Stats.Kills
				if ship.Health > 0 then sum.Alive += 1 end
				health[ship.Team] += ship.Health / ship.MaxHealth
			end
			for _, ship in list do
				if health[ship.Team] > health[3 - ship.Team] then sums[ship.Class].Wins += 1 end
			end
			info.Time += elapsed
			info.Contact += contact or 300
			if alive[1] > 0 and alive[2] > 0 then info.Timeouts += 1 end
			info.Wins[if health[1] > health[2] then 1 else 2] += 1
			Weapons.Clear()
			Ships.Clear()
			table.clear(Ships.Seen[1]) table.clear(Ships.Seen[2])
			local text = { string.format("n %d time %.0f contact %.1f timeouts %d wins %d/%d", battle, info.Time / battle, info.Contact / battle, info.Timeouts, info.Wins[1], info.Wins[2]) }
			for _, class in ShipConfig.ClassOrder do
				local s = sums[class]
				table.insert(text, string.format("%s win %.0f%% dmg %.0fk kills %.2f alive %.0f%%", class, 100 * s.Wins / math.max(s.N, 1), s.Damage / s.N / 1000, s.Kills / s.N, 100 * s.Alive / s.N))
			end
			shared:SetAttribute("TReport", table.concat(text, "\n"))
			task.wait()
		end
		shared:SetAttribute("TDone", true)
		Ships.Now = os.clock
	end
end
