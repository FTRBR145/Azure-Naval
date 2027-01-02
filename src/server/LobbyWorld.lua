-- The walkable harbor lobby: a plaza on the water built from plain parts, a pier whose end is the SET SAIL pad,
-- kiosks that open the port screen, and the captains' own characters while they are not in a battle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapData = require(ReplicatedStorage:WaitForChild("AzureNaval"):WaitForChild("MapData"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local Leaderboards = require(script.Parent:WaitForChild("Leaderboards"))

local LobbyWorld = {}
local ORIGIN = MapData.Lobby
local DECK_TOP = 3 -- studs above the sea
local folder
local spawning = {}
local match -- Match module, for the pad
local board = {} -- wins board labels: Title, Source, Rows[i] = { Rank, Name, Wins }
local podium = {} -- [place] = { Photo, Name, Line }
local tiles = {} -- squad muster tiles
local musterLabel

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local PALETTE = {
	Deck = rgb(196, 204, 210), Plank = rgb(120, 92, 70), Trim = rgb(34, 56, 80), Steel = rgb(78, 94, 110),
	Teal = rgb(57, 227, 180), Amber = rgb(255, 201, 105), Cyan = rgb(96, 232, 255), White = rgb(236, 242, 246),
	Pink = rgb(255, 120, 170), Red = rgb(200, 52, 52), Crane = rgb(230, 160, 30),
}

-- One anchored part. offset is relative to the lobby origin at sea level.
local function block(name, size, offset, color, material, shape)
	local item = Instance.new("Part")
	item.Name = name
	item.Anchored = true
	item.Size = size
	item.CFrame = CFrame.new(ORIGIN) * offset
	item.Color = color
	item.Material = material or Enum.Material.SmoothPlastic
	item.TopSurface, item.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then item.Shape = shape end
	item.CastShadow = false
	item.Parent = folder
	return item
end

local function prompt(parent, action, objectText, actionText, key)
	local item = Instance.new("ProximityPrompt")
	item.Name = "LobbyPrompt"
	item.ActionText, item.ObjectText = actionText, objectText
	item.KeyboardKeyCode = key or Enum.KeyCode.E
	item.MaxActivationDistance = 10
	item.RequiresLineOfSight = false
	item:SetAttribute("LobbyAction", action)
	item.Parent = parent
	return item
end

local function sign(parent, face, text, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.CanvasSize = Vector2.new(400, 100)
	gui.LightInfluence = 0
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Font = Enum.Font.Oswald
	label.Parent = gui
	return label
end

-- A kiosk: a counter, a glowing roof strip, a sign, and a prompt.
local function kiosk(name, at, action, title, color)
	local base = block(name, Vector3.new(10, 4, 6), CFrame.new(at + Vector3.new(0, DECK_TOP + 2, 0)), PALETTE.Trim, Enum.Material.Metal)
	block(name .. "Top", Vector3.new(11, 0.6, 7), CFrame.new(at + Vector3.new(0, DECK_TOP + 4.3, 0)), PALETTE.Steel, Enum.Material.Metal)
	for _, side in { -1, 1 } do
		block(name .. "Post", Vector3.new(0.6, 6, 0.6), CFrame.new(at + Vector3.new(side * 5, DECK_TOP + 7.3, 2.6)), PALETTE.Steel, Enum.Material.Metal)
	end
	local roof = block(name .. "Roof", Vector3.new(12, 0.6, 8), CFrame.new(at + Vector3.new(0, DECK_TOP + 10.6, 0)), PALETTE.Trim, Enum.Material.Metal)
	local glow = block(name .. "Glow", Vector3.new(12.2, 0.5, 0.5), CFrame.new(at + Vector3.new(0, DECK_TOP + 10.2, 4)), color, Enum.Material.Neon)
	local board = block(name .. "Sign", Vector3.new(9, 2.2, 0.4), CFrame.new(at + Vector3.new(0, DECK_TOP + 12.2, 3.4)), PALETTE.Trim, Enum.Material.Metal)
	sign(board, Enum.NormalId.Back, title, color)
	prompt(base, action, title, "Open")
	return base, roof, glow
end

local function label(parent, text, size, position, color, font, align)
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Size, item.Position = size, position
	item.Text = text
	item.TextColor3 = color
	item.TextScaled = true
	item.Font = font or Enum.Font.Oswald
	item.TextXAlignment = align or Enum.TextXAlignment.Center
	item.Parent = parent
	return item
end

local function surface(part, face, canvas)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.CanvasSize = canvas
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	gui.Parent = part
	return gui
end

-- The wins board on the right side of the plaza, facing the middle (World of Warships / RIVALS style showroom wall).
local function buildBoard()
	local at = Vector3.new(54, 0, 12)
	-- Raised on legs so the podium in front of it never hides the names.
	local back = block("Board", Vector3.new(1, 14, 22), CFrame.new(at + Vector3.new(0, DECK_TOP + 16.5, 0)), PALETTE.Trim, Enum.Material.Metal)
	block("BoardFrame", Vector3.new(0.4, 0.5, 22.4), CFrame.new(at + Vector3.new(-0.6, DECK_TOP + 23.6, 0)), PALETTE.Amber, Enum.Material.Neon)
	block("BoardFrameLow", Vector3.new(0.4, 0.3, 22.4), CFrame.new(at + Vector3.new(-0.6, DECK_TOP + 9.4, 0)), PALETTE.Amber, Enum.Material.Neon)
	for _, side in { -1, 1 } do
		block("BoardLeg", Vector3.new(1.2, 9.5, 1.2), CFrame.new(at + Vector3.new(0, DECK_TOP + 4.75, side * 10)), PALETTE.Steel, Enum.Material.Metal)
	end
	local gui = surface(back, Enum.NormalId.Left, Vector2.new(660, 420))
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = rgb(12, 22, 36)
	frame.BackgroundTransparency = 0.1
	frame.Parent = gui
	board.Title = label(frame, "TOP CAPTAINS  •  WINS", UDim2.new(1, -40, 0, 46), UDim2.fromOffset(20, 10), PALETTE.Amber)
	board.Source = label(frame, "LOADING...", UDim2.new(1, -40, 0, 20), UDim2.fromOffset(20, 56), PALETTE.Cyan, Enum.Font.GothamMedium)
	board.Rows = {}
	for index = 1, 10 do
		local y = 84 + (index - 1) * 33
		local strip = Instance.new("Frame")
		strip.Size, strip.Position = UDim2.new(1, -40, 0, 30), UDim2.fromOffset(20, y)
		strip.BackgroundColor3 = if index <= 3 then rgb(40, 50, 40) else rgb(24, 36, 54)
		strip.BackgroundTransparency = if index % 2 == 0 then 0.5 else 0.2
		strip.BorderSizePixel = 0
		strip.Parent = frame
		local medal = ({ PALETTE.Amber, rgb(200, 210, 220), rgb(205, 127, 70) })[index] or PALETTE.White
		board.Rows[index] = {
			Rank = label(strip, tostring(index), UDim2.new(0, 50, 1, -4), UDim2.fromOffset(6, 2), medal),
			Name = label(strip, "", UDim2.new(1, -200, 1, -6), UDim2.fromOffset(66, 3), PALETTE.White, Enum.Font.GothamMedium, Enum.TextXAlignment.Left),
			Wins = label(strip, "", UDim2.new(0, 110, 1, -6), UDim2.new(1, -120, 0, 3), PALETTE.Teal, Enum.Font.GothamBold, Enum.TextXAlignment.Right),
		}
	end
end

local function showBoard(rows, global)
	if not board.Rows then return end
	board.Source.Text = if global then "ALL OF AZURE NAVAL" else "CAPTAINS IN THIS HARBOR"
	for index, row in board.Rows do
		local entry = rows[index]
		row.Name.Text = if entry then entry.Name else "—"
		row.Wins.Text = if entry then tostring(entry.Wins) else ""
	end
end

-- Three steps in front of the board for the best three of the last battle (most damage), each with a photo panel.
local STEPS = { { Height = 3, Z = 12 }, { Height = 2, Z = 17 }, { Height = 1, Z = 7 } }
local PLACE_NAMES = { "1ST", "2ND", "3RD" }
local function buildPodium()
	for place, step in STEPS do
		local at = Vector3.new(46, 0, step.Z)
		block("Podium" .. place, Vector3.new(5, step.Height, 5), CFrame.new(at + Vector3.new(0, DECK_TOP + step.Height / 2, 0)), PALETTE.White, Enum.Material.Marble)
		block("PodiumEdge" .. place, Vector3.new(5.2, 0.3, 5.2), CFrame.new(at + Vector3.new(0, DECK_TOP + step.Height + 0.05, 0)),
			({ PALETTE.Amber, rgb(200, 210, 220), rgb(205, 127, 70) })[place], Enum.Material.Neon)
		local panel = block("PodiumPanel" .. place, Vector3.new(0.3, 5, 4.4), CFrame.new(at + Vector3.new(0.8, DECK_TOP + step.Height + 3.2, 0)), PALETTE.Trim, Enum.Material.Metal)
		local gui = surface(panel, Enum.NormalId.Left, Vector2.new(220, 250))
		local photo = Instance.new("ImageLabel")
		photo.Size, photo.Position = UDim2.fromOffset(150, 150), UDim2.fromOffset(35, 8)
		photo.BackgroundColor3 = rgb(24, 36, 54)
		photo.Image = ""
		photo.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = photo
		label(gui, PLACE_NAMES[place], UDim2.fromOffset(60, 34), UDim2.fromOffset(0, 0), ({ PALETTE.Amber, rgb(200, 210, 220), rgb(205, 127, 70) })[place])
		podium[place] = {
			Photo = photo,
			Name = label(gui, "NO BATTLE YET", UDim2.new(1, -10, 0, 40), UDim2.fromOffset(5, 162), PALETTE.White, Enum.Font.GothamBold),
			Line = label(gui, "", UDim2.new(1, -10, 0, 34), UDim2.fromOffset(5, 206), PALETTE.Teal, Enum.Font.GothamMedium),
		}
	end
	-- The name plate on the front of the top step.
	local plate = block("PodiumSign", Vector3.new(0.2, 1.4, 4.6), CFrame.new(43.4, DECK_TOP + 1.6, STEPS[1].Z), PALETTE.Trim, Enum.Material.Metal)
	local text = sign(plate, Enum.NormalId.Left, "LAST BATTLE MVP", PALETTE.Amber)
	text.Parent.MaxDistance = 90
end

-- rows: Match results, most damage first ({ Name, UserId, Class, Damage, Kills, Bot }).
local function showPodium(rows)
	for place, parts in podium do
		local row = rows[place]
		parts.Name.Text = if row then row.Name else "—"
		parts.Line.Text = if row then string.format("%s  •  %d DMG  •  %d KO", string.upper(row.Class or ""), math.floor(row.Damage or 0), row.Kills or 0) else ""
		parts.Photo.Image = if row and (row.UserId or 0) > 0 then string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", row.UserId) else ""
	end
end

-- Fleet muster: four tiles in front of the squad kiosk. A tile glows teal under a captain, amber when two or
-- more of one squad stand on the tiles together (ready to set sail as one).
local TILE = 5
local function buildMuster()
	local center = Vector3.new(34, 0, -23)
	for row = 0, 1 do
		for column = 0, 1 do
			local at = center + Vector3.new((column - 0.5) * 6, DECK_TOP + 0.1, (row - 0.5) * 6)
			local tile = block("MusterTile", Vector3.new(TILE, 0.2, TILE), CFrame.new(at), rgb(90, 100, 112), Enum.Material.Neon)
			tile.CanCollide = false
			table.insert(tiles, tile)
		end
	end
	block("MusterBench", Vector3.new(2, 1.6, 8), CFrame.new(center + Vector3.new(8, DECK_TOP + 0.8, 0)), PALETTE.Plank, Enum.Material.WoodPlanks)
	local plate = block("MusterSign", Vector3.new(12, 2, 0.3), CFrame.new(center + Vector3.new(0, DECK_TOP + 0.9, 6.5)), PALETTE.Trim, Enum.Material.Metal)
	musterLabel = sign(plate, Enum.NormalId.Back, "FLEET MUSTER  •  STAND HERE WITH YOUR SQUAD", PALETTE.Teal)
end

local EMPTY, TAKEN, TOGETHER = rgb(90, 100, 112), PALETTE.Teal, PALETTE.Amber
local function updateMuster()
	local standing = {} -- [tile] = player
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		for _, tile in tiles do
			local offset = root.Position - tile.Position
			if math.abs(offset.X) <= TILE / 2 and math.abs(offset.Z) <= TILE / 2 and offset.Y > -1 and offset.Y < 6 then
				standing[tile] = player
				break
			end
		end
	end
	local perSquad = {}
	for _, player in standing do
		local squad = player:GetAttribute("Squad")
		if squad then perSquad[squad] = (perSquad[squad] or 0) + 1 end
	end
	local best = 0
	for _, count in perSquad do best = math.max(best, count) end
	for _, tile in tiles do
		local player = standing[tile]
		local squad = player and player:GetAttribute("Squad")
		local color = if not player then EMPTY elseif squad and perSquad[squad] >= 2 then TOGETHER else TAKEN
		if tile.Color ~= color then tile.Color = color end
	end
	local text = if best >= 2 then "SQUAD OF " .. best .. " READY  •  SET SAIL AT THE PIER" else "FLEET MUSTER  •  STAND HERE WITH YOUR SQUAD"
	if musterLabel.Text ~= text then musterLabel.Text = text end
	musterLabel.TextColor3 = if best >= 2 then PALETTE.Amber else PALETTE.Teal
end

local function build()
	folder = Instance.new("Folder")
	folder.Name = "AzureNavalLobby"
	folder.Parent = workspace:WaitForChild("AzureNavalPort")

	-- Plaza deck with a darker trim edge, and stone supports down into the sea.
	block("Deck", Vector3.new(120, 2, 90), CFrame.new(0, DECK_TOP - 1, 0), PALETTE.Deck, Enum.Material.Concrete)
	block("Edge", Vector3.new(122, 1.2, 92), CFrame.new(0, DECK_TOP - 2.4, 0), PALETTE.Trim, Enum.Material.Metal)
	block("Supports", Vector3.new(116, 24, 86), CFrame.new(0, DECK_TOP - 14, 0), PALETTE.Steel, Enum.Material.Slate)
	-- A teal compass ring marks the spawn in the middle.
	block("SpawnRing", Vector3.new(0.3, 18, 18), CFrame.new(0, DECK_TOP + 0.05, 8) * CFrame.Angles(0, 0, math.pi / 2), PALETTE.Teal, Enum.Material.Neon, Enum.PartType.Cylinder)
	block("SpawnDisc", Vector3.new(0.35, 16, 16), CFrame.new(0, DECK_TOP + 0.08, 8) * CFrame.Angles(0, 0, math.pi / 2), PALETTE.Trim, Enum.Material.Metal, Enum.PartType.Cylinder)

	-- Rails round the plaza, open where the pier starts.
	for _, rail in {
		{ Vector3.new(120, 0.5, 0.5), Vector3.new(0, DECK_TOP + 3, 45) },
		{ Vector3.new(0.5, 0.5, 90), Vector3.new(-60, DECK_TOP + 3, 0) },
		{ Vector3.new(0.5, 0.5, 90), Vector3.new(60, DECK_TOP + 3, 0) },
		{ Vector3.new(50, 0.5, 0.5), Vector3.new(-35, DECK_TOP + 3, -45) },
		{ Vector3.new(50, 0.5, 0.5), Vector3.new(35, DECK_TOP + 3, -45) },
	} do
		block("Rail", rail[1], CFrame.new(rail[2]), PALETTE.Steel, Enum.Material.Metal)
		block("RailGlow", rail[1] * Vector3.new(1, 0.4, 1) + Vector3.new(0, 0, 0), CFrame.new(rail[2] - Vector3.new(0, 1.5, 0)), PALETTE.Cyan, Enum.Material.Neon)
	end

	-- The pier: planks out to sea, and the SET SAIL pad at its end.
	block("Pier", Vector3.new(20, 1.6, 34), CFrame.new(0, DECK_TOP - 0.8, -62), PALETTE.Plank, Enum.Material.WoodPlanks)
	-- One teal line from the spawn ring down the pier leads the eye (and the feet) to the pad.
	block("Stripe", Vector3.new(1.6, 0.1, 60), CFrame.new(0, DECK_TOP + 0.05, -34), PALETTE.Teal, Enum.Material.Neon)
	for _, side in { -1, 1 } do
		for _, z in { -50, -70 } do
			block("Piling", Vector3.new(2, 10, 2), CFrame.new(side * 8, DECK_TOP - 6, z), PALETTE.Plank, Enum.Material.Wood)
		end
	end
	for _, side in { -1, 1 } do
		block("PierRail", Vector3.new(0.5, 0.5, 34), CFrame.new(side * 10, DECK_TOP + 3, -62), PALETTE.Steel, Enum.Material.Metal)
		for index = 0, 2 do
			local lamp = block("Lamp", Vector3.new(0.6, 9, 0.6), CFrame.new(side * 10, DECK_TOP + 4.5, -50 - index * 12), PALETTE.Steel, Enum.Material.Metal)
			block("LampHead", Vector3.new(1.4, 1, 1.4), CFrame.new(side * 10, DECK_TOP + 9.4, -50 - index * 12), PALETTE.Amber, Enum.Material.Neon)
		end
	end
	local pad = block("SetSailPad", Vector3.new(0.4, 16, 16), CFrame.new(0, DECK_TOP + 0.1, -74) * CFrame.Angles(0, 0, math.pi / 2), PALETTE.Teal, Enum.Material.Neon, Enum.PartType.Cylinder)
	local arch = block("Arch", Vector3.new(20, 1.2, 1.2), CFrame.new(0, DECK_TOP + 13, -80), PALETTE.Trim, Enum.Material.Metal)
	for _, side in { -1, 1 } do
		block("ArchPost", Vector3.new(1.2, 13, 1.2), CFrame.new(side * 9.4, DECK_TOP + 6.5, -80), PALETTE.Trim, Enum.Material.Metal)
	end
	local banner = block("ArchSign", Vector3.new(16, 3, 0.4), CFrame.new(0, DECK_TOP + 11, -80), PALETTE.Trim, Enum.Material.Metal)
	sign(banner, Enum.NormalId.Back, "SET SAIL", PALETTE.Teal)
	sign(banner, Enum.NormalId.Front, "AZURE NAVAL", PALETTE.Cyan)
	block("ArchGlow", Vector3.new(20.2, 0.4, 0.4), CFrame.new(0, DECK_TOP + 12.2, -79.3), PALETTE.Teal, Enum.Material.Neon)
	local glow = Instance.new("SpotLight")
	glow.Face, glow.Color, glow.Range, glow.Brightness, glow.Angle = Enum.NormalId.Bottom, PALETTE.Teal, 18, 3, 70
	glow.Parent = arch
	local sail = prompt(pad, "SetSail", "4 V 4 FLEET BATTLE", "Set sail", Enum.KeyCode.E)
	sail.MaxActivationDistance = 12
	sail.HoldDuration = 0.4
	sail.Triggered:Connect(function(player)
		if not match then return end
		match.Action(player, if player:GetAttribute("Queued") then "Cancel" else "Deploy")
	end)

	-- Services on the way to the pier, one colour each: store (amber), wardrobe (pink); the squad muster
	-- stands beside the pier base, next to the battle (World of Warships puts Division beside Battle).
	kiosk("Store", Vector3.new(-18, 0, -16), "Store", "STORE", PALETTE.Amber)
	kiosk("Wardrobe", Vector3.new(18, 0, -16), "Wardrobe", "WARDROBE", PALETTE.Pink)
	kiosk("Squad", Vector3.new(34, 0, -34), "Squad", "SQUAD", PALETTE.Teal)

	-- Landmark: a red and white lighthouse on a rock behind the pad, in view from the spawn.
	block("LighthouseRock", Vector3.new(12, 8, 12), CFrame.new(20, DECK_TOP - 3, -88), rgb(70, 74, 82), Enum.Material.Basalt)
	for index = 0, 3 do
		block("Lighthouse", Vector3.new(6, 6, 6), CFrame.new(20, DECK_TOP + 4 + index * 6, -88) * CFrame.Angles(0, 0, math.pi / 2),
			if index % 2 == 0 then PALETTE.White else PALETTE.Red, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	end
	local tower = folder:FindFirstChild("Lighthouse")
	local lamp = block("LighthouseLamp", Vector3.new(4, 3.5, 4), CFrame.new(20, DECK_TOP + 26.8, -88), PALETTE.Amber, Enum.Material.Neon)
	block("LighthouseCap", Vector3.new(6, 1.2, 6), CFrame.new(20, DECK_TOP + 29.2, -88), PALETTE.Trim, Enum.Material.Metal)

	-- The working edge of a harbor: a yellow gantry crane on the left quay and sheds along the back.
	for _, z in { -40, -20 } do
		block("CraneLeg", Vector3.new(2, 26, 2), CFrame.new(-52, DECK_TOP + 13, z), PALETTE.Crane, Enum.Material.Metal)
	end
	block("CraneBeam", Vector3.new(2, 2, 24), CFrame.new(-52, DECK_TOP + 27, -30), PALETTE.Crane, Enum.Material.Metal)
	block("CraneArm", Vector3.new(30, 2, 2), CFrame.new(-62, DECK_TOP + 27, -30), PALETTE.Crane, Enum.Material.Metal)
	block("CraneHook", Vector3.new(2, 3, 2), CFrame.new(-74, DECK_TOP + 20, -30), PALETTE.Steel, Enum.Material.Metal)
	for index, shed in { { -40, rgb(40, 150, 160) }, { -26, rgb(180, 60, 60) }, { 26, rgb(235, 220, 180) } } do
		block("Shed" .. index, Vector3.new(12, 9, 9), CFrame.new(shed[1], DECK_TOP + 4.5, 38), shed[2], Enum.Material.SmoothPlastic)
		block("ShedRoof" .. index, Vector3.new(13, 1, 10), CFrame.new(shed[1], DECK_TOP + 9.5, 38), PALETTE.Trim, Enum.Material.Metal)
	end
	local beam = Instance.new("PointLight")
	beam.Color, beam.Range, beam.Brightness = PALETTE.Amber, 30, 1.5
	beam.Parent = lamp

	buildBoard()
	buildPodium()
	buildMuster()
	return tower
end

-- Where a captain appears: around the compass ring, facing the pier.
local function spawnPoint()
	local angle = math.random() * math.pi * 2
	local at = ORIGIN + Vector3.new(math.cos(angle) * 4, DECK_TOP + 3, 8 + math.sin(angle) * 4)
	return CFrame.lookAt(at, at - Vector3.zAxis)
end

local function wantsBody(player) return player.Parent ~= nil and not player:GetAttribute("InBattle") end

local refresh
local function spawnBody(player)
	if spawning[player] then return end
	spawning[player] = true
	local ok, problem = pcall(function() player:LoadCharacter() end)
	spawning[player] = nil
	if not ok then
		warn("Lobby character for " .. player.Name .. " failed: " .. tostring(problem))
		return
	end
	local character = player.Character
	if not character then return end
	if not wantsBody(player) then
		character:Destroy()
		return
	end
	character:PivotTo(spawnPoint())
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Connect(function() task.delay(2, refresh, player) end)
	end
end

-- Gives the player a body in the lobby while out of battle, and takes it away while sailing a ship.
function refresh(player)
	if not player.Parent then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if wantsBody(player) then
		if not humanoid or humanoid.Health <= 0 then task.spawn(spawnBody, player) end
	elseif character then
		player.Character = nil
		character:Destroy()
	end
end

function LobbyWorld.Init(matchModule)
	match = matchModule
	Players.CharacterAutoLoads = false
	build()
	Leaderboards.Init(PlayerData, showBoard)
	match.OnFinish = showPodium
	task.spawn(function()
		while true do
			task.wait(0.25)
			updateMuster()
		end
	end)
	local function join(player)
		player:GetAttributeChangedSignal("InBattle"):Connect(function() refresh(player) end)
		refresh(player)
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(player) spawning[player] = nil end)
	for _, player in Players:GetPlayers() do task.spawn(join, player) end
	-- Anyone who walks off the plaza and falls into the sea comes back to the middle.
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root and (root.Position.Y < -6 or (root.Position - ORIGIN).Magnitude > 160) then
					player.Character:PivotTo(spawnPoint())
				end
			end
		end
	end)
end

return LobbyWorld
