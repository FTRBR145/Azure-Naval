local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("AzureNaval")
local remotes = shared:WaitForChild("Remotes")
local MapData = require(shared:WaitForChild("MapData"))
local UI = require(script:WaitForChild("UI"))
local Sounds = require(script:WaitForChild("Sounds"))
local ShipView = require(script:WaitForChild("ShipView"))
local RigPose = require(script:WaitForChild("RigPose"))
local Controls = require(script:WaitForChild("Controls"))
local Effects = require(script:WaitForChild("Effects"))
local Hud = require(script:WaitForChild("Hud"))
local Comms = require(script:WaitForChild("Comms"))
local Roster = require(script:WaitForChild("Roster"))
local Social = require(script:WaitForChild("Social"))
local Menu = require(script:WaitForChild("Menu"))
local LobbyControl = require(script:WaitForChild("LobbyControl"))

local input, fire = remotes:WaitForChild("Input"), remotes:WaitForChild("Fire")
local playerGui = player:WaitForChild("PlayerGui")
GuiService.TouchControlsEnabled = false
playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor -- also on phones with rotation locked
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
-- Shorter than usual, so the chat ends above the ship list in port.
task.spawn(function()
	local window = TextChatService:WaitForChild("ChatWindowConfiguration", 30)
	if window then window.HeightScale = 0.7 end
end)

local mapNames = {}
for index, map in MapData.Maps do mapNames[index] = map.Name end
Menu.Start(playerGui, remotes:WaitForChild("Action"), remotes:WaitForChild("Profile"), remotes:WaitForChild("Squad"))
LobbyControl.Start(playerGui, Menu)
Menu.OnLobby = LobbyControl.Back
Hud.Start(playerGui, mapNames)
Comms.Start(playerGui, remotes:WaitForChild("Signal"))
Roster.Start(playerGui)
local controlGui = UI.Screen(playerGui, "AzureNavalInput", 0)
Controls.Start(controlGui)
ShipView.Start(remotes:WaitForChild("Snapshot"))
Effects.Start(remotes:WaitForChild("Effects"))
UI.Clicked.Event:Connect(function() Sounds.Play("Click", 0.5) end)

-- First-battle lessons. Each one waits for the player to do the thing it describes.
local Tutorial = { Step = 0 }
do
	local card = UI.Frame(playerGui:WaitForChild("AzureNavalBattle"), "Tutorial", UDim2.fromOffset(420, 58), UDim2.new(0.5, 0, 0, 72), Vector2.new(0.5, 0))
	card.BackgroundTransparency = 0.1
	card.Visible = false
	local cardScale = Instance.new("UIScale", card)
	local title = UI.Label(card, "Title", "", UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 7), 16, UI.Teal)
	local text = UI.Label(card, "Text", "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 31), 13)
	local lessons = {
		{ "GLIDE", "Hold W A S D to move in any direction", "Push the left stick to move" },
		{ "FIND AND FIRE", "Enemies appear inside radar range. Face one and hold LMB", "Enemies appear inside radar range. Face one, hold the big button" },
		{ "GUN SIGHT", "Hold RMB to zoom in on the target. Your guns lead it for you", "Tap ZOOM to look closer. Your guns lead the target for you" },
		{ "LOCK ON", "Keep facing the target until LOCKED, then press 2 for missiles", "Face the target until LOCKED, then tap the missile" },
		{ "TAKE COVER", "Islands block shells and missiles. Press 5 when missiles come", "Islands block missiles. Tap the shield when they come" },
	}
	local since, moved, zoomed = 0, 0, 0
	function Tutorial.Advance(from)
		if Tutorial.Step ~= from then return end
		Tutorial.Step += 1
		since = os.clock()
		task.spawn(Menu.Request, "Tutorial", Tutorial.Step)
		if Tutorial.Step > #lessons then
			card.Visible = false
			return
		end
		Sounds.Play("LockDone", 0.25, 1.4)
		title.Text = Tutorial.Step .. " / " .. #lessons .. "   " .. lessons[Tutorial.Step][1]
		text.Text = lessons[Tutorial.Step][if Controls.IsTouch() then 3 else 2]
	end
	function Tutorial.Update(dt, move)
		cardScale.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.X / 1000, 0.75, 1.4)
		card.Position = UDim2.new(0.5, 0, 0, Hud.TopEdge + 6)
		local wanted = Menu.Data and not Menu.Data.Tutorial and shared:GetAttribute("Phase") == "Battle"
			and ShipView.Own ~= nil and ShipView.Own.Health > 0
		if wanted and Tutorial.Step == 0 then Tutorial.Advance(0) end
		card.Visible = wanted == true and Tutorial.Step >= 1 and Tutorial.Step <= #lessons
		-- Warnings go below the card while it is up.
		Hud.WarnTop = Hud.TopEdge + (if card.Visible then 6 + 58 * cardScale.Scale else 0)
		if not card.Visible then return end
		if Tutorial.Step == 1 then
			moved += move.Magnitude * dt
			if moved > 1.5 then Tutorial.Advance(1) end
		elseif Tutorial.Step == 3 then
			if Controls.Aiming then zoomed += dt end
			if zoomed > 1.5 then Tutorial.Advance(3) end
		elseif Tutorial.Step == 5 and os.clock() - since > 9 then Tutorial.Advance(5)
		elseif Tutorial.Step == 4 and os.clock() - since > 40 then Tutorial.Advance(4) end
	end
end

Effects.OnHit = function(sunk, damage)
	Hud.HitMarker(sunk, damage)
end
Effects.OnDamaged = Hud.Damaged
ShipView.Spotted = Hud.Spotted
Effects.OnNote = Hud.Note
Effects.OnSunk = function(victim, killer, weapon) Hud.Feed(killer, victim, weapon) end

local function weaponReady(own, weapon)
	return workspace:GetServerTimeNow() >= (own.Model:GetAttribute("NavalReady" .. weapon) or 0)
end
Controls.OnWeapon = function(weapon)
	local own = ShipView.Own
	if not own or own.Health <= 0 or not Controls.AimPoint or shared:GetAttribute("Phase") ~= "Battle" then return end
	if not weaponReady(own, weapon) then return end
	if weapon == "Missile" and ShipView.LockProgress < 1 then
		Sounds.Play("LockTick", 0.3, 0.7)
		return
	end
	fire:FireServer(weapon, (Controls.Solution(weapon)))
	if weapon ~= "Defense" then RigPose.Point(own.Rig) end
	if weapon == "Missile" then Tutorial.Advance(4) end
end
local watching = false -- looking on from port, without a ship
Menu.OnWatch = function() watching = true end
Controls.OnHelp = function() Hud.ToggleHelp() end
Hud.OnLeave = function()
	watching = false
	if player:GetAttribute("InBattle") then Menu.Request("Leave") end
end
Controls.OnBoard = function(open) Roster.Open = open end
Hud.OnBoard = function() Roster.Open = not Roster.Open end
Controls.OnAnswer = function(yes) Social.Answer(yes) end

local watchId
local function teammates()
	local list, team = {}, if ShipView.Own then ShipView.Own.Team else ShipView.Team
	for id, ship in ShipView.Ships do
		if ship.Health > 0 and ship.Team == team then table.insert(list, id) end
	end
	table.sort(list)
	return list
end
Controls.OnSpectate = function()
	local list = teammates()
	watchId = list[((table.find(list, watchId) or 0) % math.max(#list, 1)) + 1]
end

local glide, ocean
local lastSend, lastMove, lastFire = 0, Vector2.zero, 0
local inBattle = false

local function setBattle(on)
	inBattle = on
	-- On phones and tablets the chat window would cover the radar; its button stays.
	if on and Controls.IsTouch() then pcall(function() StarterGui:SetCore("ChatActive", false) end) end
	watchId = nil
	Hud.SetVisible(on)
	-- Back from a battle the captain walks the lobby again; the port screen shows only without a body there.
	if not on then LobbyControl.Mode = "Lobby" end
	Menu.SetVisible(not on and not LobbyControl.Walking())
	-- Also when a battle starts: results of the last one must never cover it.
	Menu.HideResults()
	Comms.Clear()
	Roster.Open = false
	if on then
		Sounds.Music("Battle")
		Sounds.Play("Horn", 0.35)
	else
		Sounds.Music("Port")
	end
end

local lastOwn
RunService:BindToRenderStep("AzureNaval", Enum.RenderPriority.Camera.Value + 1, function(dt)
	dt = math.min(dt, 0.1)
	local phase = shared:GetAttribute("Phase")
	local seated = player:GetAttribute("InBattle") == true
	if phase ~= "Battle" or seated then watching = false end
	local wanted = seated or watching
	if wanted ~= inBattle or not (Menu.Shown or LobbyControl.Walking()) and not wanted then setBattle(wanted) end
	local own = ShipView.Own
	if own ~= lastOwn then
		lastOwn = own
		if own then Controls.Yaw, Controls.Pitch = own.Yaw, math.rad(8) end
	end
	Hud.Watching = watching
	Controls.Enabled = inBattle and not Hud.HelpOpen() and not Menu.ResultsOpen()
	Controls.Cursor()

	local move = Controls.Move()
	local steering = if phase == "Battle" then move else Vector2.zero
	ShipView.Update(dt, steering, Controls.Yaw)
	local lobby = LobbyControl.Update(dt, not inBattle)

	if inBattle then
		local focus = own
		if not own or (own.SunkAt and os.clock() - own.SunkAt > 4) then
			if not ShipView.Ships[watchId] or ShipView.Ships[watchId].Health <= 0 then Controls.OnSpectate() end
			focus = ShipView.Ships[watchId] or own
		end
		if focus then Controls.UpdateCamera(dt, focus, if focus == own then steering else Vector2.zero) end
		Controls.UpdateTarget()
		ShipView.OwnAim = Controls.Solution("Cannon")
		Hud.Update(dt, focus)
		Comms.Update(focus)
		Roster.Update(Hud.Team)
		Tutorial.Update(dt, steering)
	else
		if not lobby then Menu.Update() end
		Roster.Hide()
	end
	Social.Update(inBattle, Controls.IsTouch(), inBattle and Comms.MenuOpen())

	local now = os.clock()
	if own and own.Health > 0 then
		if now - lastSend >= 1 / 30 or steering ~= lastMove then
			lastSend, lastMove = now, steering
			input:FireServer(ShipView.NextInput(), steering, Controls.Yaw, if Controls.Target then Controls.Target.Id else 0, Controls.Looking())
		end
		if phase == "Battle" and Controls.AimPoint and Controls.FireDown() and weaponReady(own, "Cannon") and now - lastFire > own.Config.Cannon.ReloadTime * 0.85 then
			lastFire = now
			local point = Controls.Solution("Cannon")
			fire:FireServer("Cannon", point)
			Effects.OwnCannon(own, point)
			Tutorial.Advance(2)
		end
	end

	-- Water under the hull, louder with speed, over a quiet sea.
	ocean = ocean or Sounds.Loop("Ocean", controlGui, 0.12)
	glide = glide or Sounds.Loop("Glide", controlGui, 0)
	ocean.Volume = if Sounds.EffectsOn then 0.12 else 0
	glide.Volume = if Sounds.EffectsOn and own and own.Health > 0 then 0.28 * math.min(own.Velocity.Magnitude / 60, 1) else 0
end)

remotes:WaitForChild("Match").OnClientEvent:Connect(function(event, payload)
	if event == "Results" then Menu.ShowResults(payload)
	elseif event == "Report" then Menu.Report(payload) end
end)
Social.OnInfo = function(text, color)
	if inBattle then Hud.Line(UI.Safe(text), color, 6) else Menu.Notice(text, color, 4) end
end
