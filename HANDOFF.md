# Azure Naval handoff

Last updated 2026-12-27. Phases 1-7, two feedback passes and the multiplayer pass are built. The owner published the game: **public since 2026-12-27 11:45** (universe 10795434644, place 74764564262389). The owner published the multiplayer pass the same day (place version 8). Phones are held in landscape since then (`StarterGui.ScreenOrientation` in the cloud place, plus a line in the client script); that change waits to be published. Only the owner publishes; the steps are in `RELEASE.md`, section 6.

- Source: `D:\games\AzureNavalPhase1` (not a git repository)
- Place: `D:\games\Place1.rbxl`
- Backups: `D:\games\AzureNaval_backups`

## Destroyer rigging (2026-12-27, in the local place only, not published)

The Destroyer wears a Blender-made set of equipment: one 127 mm gun, missile canisters, box launcher, two point
defence mounts, autocannon, torpedo tubes, and a stern with hangar, flight deck and helicopter. `Rigging.lua`
hangs it from `DestroyerRig.lua`; the other three classes still use the old hulls. Both shells leave the one gun.
Tested in Studio with one player: port screen, battle, gun traverse and firing, the other weapons, console.
Not tested: phones, several players. Median frame time differed by about 1 ms with the three fitted rigs hidden,
inside the noise (about 24-32 ms on this PC while Blender and the Roblox app were also open).
The place file before this change is in `D:\games\AzureNaval_backups\2026-12-27_before_destroyer_rig`.

## Cruiser, Battleship, Carrier rigging and publish (2026-12-31)

Same pipeline as the Destroyer (`tools/README.md`): Blender models, `<Class>Rig.lua`, templates in `ReplicatedStorage.AzureNavalModels.<Class>`
(meshes: models 81359556984116 Cruiser, 103892188945616 Battleship, 80431833887084 Carrier; palettes 127273847230757, 99508754012005, 100519136914584).
`Rigging.lua` now describes all four fitted classes in `FITTED`. Tested in Studio: all classes build, no script errors in a bot battle; the
multi-turret firing was not played through. Published to the live place on 2026-12-31 (File > Publish As > overwrite). Backup before: `D:\games\AzureNaval_backups\2026-12-31_before_three_rigs`.
Next: carrier air wing (3 strike aircraft, 3 fighters, own models and flight animation), see `assets/models/aircraft.blend`.

## Carrier air wing (2026-12-31)

The Carrier's "Helicopter" slot (key 4 / R, label AIR WING) is now a sortie: 3 strike aircraft (Kind "Strike", code 4) that make two bombing
passes each (3 bombs, 5500 each, hit whichever hull is under them) and 3 fighters (Kind "Fighter", code 5) that patrol over the carrier and
only hunt enemy aircraft and helicopters. Settings: `ShipConfig.Strike`, `ShipConfig.Fighter`, `Carrier.Helicopter` (`Wing = true`).
Code: `Weapons.lua` (`launchWing`, `stepStrike`, `stepFighter`, `steer`, `dropBomb`), client `Effects.lua` (bank, contrail, `Gun` tracer), `Hud.lua` (AIR STRIKE warning).
Snapshot packing changed: kind 3 bits, team 1 bit, hunted ship 4 bits (`Ships.lua` / `ShipView.lua`).
Models: `tools/model_aircraft.py` then `blender -b assets/models/aircraft.blend -P tools/pack_aircraft.py -- assets/models/export`.
Uploaded: Fighter 97393402807704, Attacker 114150170228810, palette 122078780175556. Templates `AzureNavalModels.Fighter/Attacker` (mesh nose is +Z; `AIR_TURN` in Effects turns it).
Backup before: `D:\games\AzureNaval_backups\2026-12-31_before_air_wing`. Tested in Studio (Carrier, bot battle, two sorties, no errors); NOT yet published.
Not tested: fighters against enemy helicopters/aircraft kills, phones, many carriers at once. Other classes keep their helicopter.

## Walkable harbor lobby (2027-01-02, synced to the test copy `F:\roblox fatir\tempat tes\copy av.rbxl` only; not published)

Players now spawn as their own avatar on a plaza at `MapData.Lobby` (0,0,1560), just behind the port camera. The server module `LobbyWorld.lua` builds about 80 parts: deck, pier with a teal guide stripe, SET SAIL pad and arch, kiosks (Store amber, Wardrobe pink, Squad teal), a lighthouse, a crane and sheds. It sets `CharacterAutoLoads = false`, spawns characters while `InBattle` is false, removes them in battle and respawns fallers. The pad prompt (hold E) calls `Match.Action` Deploy, or Cancel if already queued. The client module `LobbyControl.lua` does the walking (WASD/stick through the new `Controls.Walk`, Space to jump, touch stick), the follow camera (right drag or touch drag orbits, wheel zooms), the status bar and MENU button, and a golden-afternoon mood (Lighting, Atmosphere, Bloom and grade) that is put back when leaving. Kiosk prompts open the port screen (`Menu.OpenFrom`); the new "< LOBBY" button goes back. References: see `Kosmetik, Showroom & Lobby` in Obsidian.
Tested in Studio through data, because Studio drew no 3D picture (grey viewport in Edit too). Results: spawn, W walks about 16 studs/s, pad queues, battle removes the body and shows the ship, Leave brings the body back, the Store kiosk opens the menu and "< LOBBY" returns. No console errors. Not seen on screen yet: the look of the lobby, the touch controls, and several players together.
Added the same day:
- The wins board on the right side of the plaza. The server module `Leaderboards.lua` writes each captain's Wins to the OrderedDataStore `AzureNavalWins` (key `User_<UserId>`, userIds given for RTBF) through UpdateAsync. It only raises the stored value, and only for profiles with `PlayerData.CanSave`. It reads the top 10 every 60 s. When the store is unavailable or empty, the board shows "CAPTAINS IN THIS HARBOR".
- The "LAST BATTLE MVP" podium in front of the board, fed by the new `Match.OnFinish(rows, winner)` hook. It shows the top 3 by damage, with a headshot for real players.
- The fleet muster: 4 tiles before the squad kiosk. Each is grey when empty and teal when someone stands on it. They turn amber when 2 or more of one squad stand there, and the sign then reads "SQUAD OF N READY".
Tested on the copy with no errors: the board fell back to the here-list, the tiles change grey to teal and back, and the podium filled from a real bot battle. Not tested: the global store (needs a published game with API access), headshots, and the amber two-player state. Registering the store as the Roblox player-list leaderboard in Creator Hub is optional and is the user's step.

## Editing workflow

1. Edit files in `src`.
2. MCP: stop Play, `save_place`, `close_place`.
3. `python tools/sync_place.py` from the project root. It patches the scripts inside the place file and prints their hashes. New scripts must first exist as empty objects in the place.
4. `list_roblox_studios` (the id changes after every close), then `open_place`.

Automatic tests, also with several players: `tools/playtest/README.md`. Remove the test scripts before the place is published.

The models live only in the place: `ReplicatedStorage.AzureNavalModels`. `PlayerModule` and `PlayerScriptsLoader` in StarterPlayerScripts are deliberate stubs that switch off Roblox's default controls.

## How it works

- Ships are plain models, never `Player.Character`. `CharacterAutoLoads` and `StreamingEnabled` are off.
- The server keeps positions as data and sends 20 snapshots a second. Clients place the models. The player's own ship is predicted with the same `ShipMotion.Step` and corrected; others are drawn slightly in the past.
- Clients send only intent. The server decides movement, hits, damage, rewards and purchases.
- Models can arrive in pieces on slow connections. `NavalParts` holds the expected descendant count and `ShipView.Complete` waits for it. Do not build from a model before that.
- Round: Port, Queue (10 s), Loading, Countdown (8 s, with both fleets introduced), Battle (5 min), Results (14 s). When no human is alive, at most 20 s remain. If the only human goes back to port, the round ends at once.
- Late players take over a bot, on the side of their squad if it has room. Leavers hand their ship to a bot and get the same ship back as long as it floats (`returnToBerth`). Whoever is in port when their battle ends gets the reward and a short notice (`"Report"`).
- Teams: `Match.Divide` fills the bigger squads first and splits one only when it cannot fit. Team objects `Fleet A` and `Fleet B` give Roblox's team chat.
- Squads (`Squads.lua`): up to 4, player attribute `Squad`. Made by an invite inside the server, by a Roblox party (`Player.PartyId`), or by joining through a friend's invite (`LaunchData = "squad_<UserId>"`). An invite lasts 45 s; a refused one cannot be repeated for 60 s.
- Signals (`Signals.lua`): Attack, Help, Rally, Nice, heard only by the own fleet, at most 6 per 25 s. Bots answer `Roger` and act on it (`Focus`, `Escort` in `Bots.lua`).
- Autopilot: after 30 s without input (`Bots.IdleTime`) a bot steers the ship until the player moves or looks around. `Controls.Looking()` tells the player's own hand from aim assist.
- Spotting: `Ships.Seen[team]` holds the enemies a team can see. Range = observer's `RadarRange` × target's `Signature` (× 1.4 for 3 s after firing), islands block it beyond 90 studs, and a contact lingers 2.5 s. Each team's snapshot contains only its own ships and the seen enemies, so a modified client cannot reveal the rest. Bots and missiles obey it too.
- Aiming: `Controls.UpdateTarget` picks the enemy nearest the crosshair and keeps it until the player looks away. `Controls.Solution(weapon)` gives the led aim point. The camera follows the target only while zoomed or firing; the mouse always wins. AUTO AIM can be switched off in the menu (H).
- Torpedoes home (`stepTorpedo`): they take the missile lock or the seen enemy nearest the launch heading, turn at `Torpedo.TurnRate`, aim up to `Error` studs beside the hull, and give up once the target is outside `SeekAngle`. A hard turn at close range shakes them off.
- Snapshots carry each guided weapon's side and target in one byte (kind 2 bits, team 2, target 4). Ship ids therefore cycle through 1-15 (`freeId`); a higher id would lose its missile and torpedo warnings.
- HUD threats: `threatens()` in `Hud.lua` decides what counts. Friends' weapons are green diamonds, enemies' red icons, the ones hunting the player pink with name and distance, plus banners, arrows around the crosshair and a red screen edge.
- Sizes: panels scale with the screen up to 1.4 times. Everything drawn over the sea (tags, sight, warnings) uses `UI.Unit()`. The upper left corner belongs to Roblox's chat; on touch the chat closes when a battle starts, because the radar is there.
- UI art: `Images.Panel` is a ForgeGUI frame (9-slice), `Images.Hud` a sheet drawn by `tools/draw_hud_icons.py`; use `UI.Skin` and `UI.Sprite`. Sources are in `assets/images`.
- Gun sight: camera from the bridge, magnification from `ShipConfig.Zoom`, chosen by distance for each new target until the wheel is used.
- Ship girls: `Rigging.lua` builds the parts and joints on the server, `RigPose.lua` animates them on every client (skating, lean, turrets, recoil, pointing, flinch, sinking, radar, rotor). There are no animation assets.
- `Camera.ViewportSize` and `WorldToViewportPoint` use the device safe area. Markers over the world therefore live in `overlay` (DeviceSafeInsets); only full-screen shading lives in `edges`.
- Bot skill follows the players' average battle count: under 3 Recruit, under 15 Regular, then Veteran.
- `Ships.Now` is the clock for reloads and bots. Replacing it in a test script simulates battles faster than real time.
- Data: DataStore `AzureNavalProfiles`, key `User_{UserId}`, session lock. Unpublished places keep data in memory only and show a warning.

## Tested on 2026-12-27 (Studio)

- Full rounds in a row on all three maps, sinking, spectating, results, coins, console clean.
- Simulated latency up to 3G (about 400 ms ping): median prediction error 0.6 studs, 62-67% of an autopilot's shells hit.
- Three clients: team split, late join, leaving mid-battle, malformed remote calls, shop abuse. Broken saved data is repaired.
- Shop: buying and selecting ships, one upgrade, and refusal without enough coins.
- Balance with homing torpedoes at 20,000 damage, 220 simulated bot battles: win rate per class 49% Destroyer, 55% Cruiser, 46% Carrier, 50% Battleship. Average battle 133 s, first contact after 8 s. (With so many battles each figure can still be off by several points.)
- Device simulator: iPhone 7 (port, battle, results, stick, weapon buttons) and iPad battle screen.
- Frame time with 8 ships in Studio: median 18.7 ms, 99th percentile 31 ms, on a PC also running the server.

## First feedback pass (2026-12-27)

The owner played and asked for: lock-on aim and a clearer zoom, enemies hidden until spotted, name plates that do not overlap, guns that belong to the rig, more animation. Sound was left alone on request.

- Checked in Studio on PC and on a simulated iPhone 13: spotting, automatic lock, gun sight, tags, sinking, spectating, results, return to port, console clean, 59 fps with 8 ships.
- New models from Studio's generator: `GunHouse`, `RigTower`, `Tubes`, `HeliBody`. `TurretTwin`, `TurretHeavy` and `Helicopter` were removed from the place (they remain in the backups).
- The owner's Azur Lane Crosswave folder is a look reference only. Its files are not ours to use.
- Blender is not needed for the current rig. It would be for one skinned custom character model.

## Multiplayer pass (2026-12-27)

Before this pass everyone in a server already shared one battle. New: squads and invites, a captains list, fleet signals, a scoreboard, both fleets introduced before the battle, watching from port, returning to one's ship, autopilot, fair teams, team chat.

**Three bugs of the version before, fixed here:**

1. The results panel stayed open over the next battle and blocked the controls.
2. The engine died after about 18 minutes of sailing in one session (input number above 32,767).
3. From about the third battle on a server, warnings for missiles and torpedoes were gone (ship id above 15).

**Checked:**

- Three real clients: inviting, declining, watching, joining late on the squad's side, signals staying inside the fleet, leaving and returning, results, a second round, leaving the squad.
- The same three with 210 ms ping, 25 ms jitter and 0.5% loss: median prediction error 0.44-0.74 studs, worst 3.95.
- 40 signals sent in 2 s: 2 got through. Wrong argument types on the new remotes are refused without errors.
- Every screen at 1920x1080, 1366x768, iPad, iPhone 13 and iPhone 7 (simulator).
- Clean copy with real mouse and keyboard: captains list, sailing, signals, scoreboard. Console clean.

## Not tested

- Parties and Roblox friend invites: they need real servers and accounts.
- Saving on live servers (the owner's round in Studio was saved to the real DataStore and its lock released on 2026-12-27), analytics delivery, game pass purchases.
- Real phones, frame rate on phones, gamepad.
- More than three human players.
- Nobody has listened to the sounds. They are licensed Creator Store audio; all of them loaded.
- Human balance. Bots do not use speed or torpedoes as well as people do.

## Assets

- ForgeGUI: icon, logo, weapon icons, HUD panel frame. Credits ran out; they refill on 2027-01-19. Its audio and 3D need a paid plan.
- Models came from Studio's mesh generator, sounds from the Creator Store.
- Bot faces are drawn by `tools/draw_faces.py`. Thumbnails are in-game screenshots with the logo.
- MCP `screen_capture` misses BillboardGuis and is blank while Studio is minimized.
