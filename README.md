# Azure Naval

4v4 naval battles on Roblox. Each player is an R15 captain wearing a warship. Friends sail as a squad, and bots fill empty places.

- `HANDOFF.md`: current state, architecture, what is and is not tested
- `PLAN.md`: goals, phases and rules (Indonesian)
- `RELEASE.md`: steps for the owner to publish and to update the live game (Indonesian)
- `tools/README.md`: how to copy `src` into the place file

## Source

| File | Job |
|---|---|
| `src/shared/ShipConfig.lua` | Classes, weapons, prices, rewards, cosmetics: every balance number |
| `src/shared/ShipMotion.lua` | Movement, collision and aim math shared by server and client |
| `src/shared/MapData.lua` | Three maps and the port |
| `src/shared/Rigging.lua` | Hulls, jointed turrets, tower and wake attached to an avatar |
| `src/shared/AssetIds.lua` | Image and sound IDs |
| `src/server/init.server.lua` | Remotes and the main loop |
| `src/server/Ships.lua` | Ship state, input checks, spotting, lock-on, snapshots |
| `src/server/Weapons.lua` | Shells, missiles, torpedoes, helicopters, air defense, damage |
| `src/server/Bots.lua` | Bot captains, three skill levels |
| `src/server/Match.lua` | Rounds, fair teams that keep squads whole, late join, returning to a ship, results |
| `src/server/Squads.lua` | Squads: invites inside the server, parties, invited friends |
| `src/server/Signals.lua` | Fleet signals and how bots answer them |
| `src/server/PlayerData.lua` | Saving, shop, analytics |
| `src/server/World.lua`, `Avatars.lua` | Terrain and lighting; captain models |
| `src/client/init.client.lua` | Client loop, tutorial, spectating, watching from port |
| `src/client/ShipView.lua` | Prediction, interpolation, hiding unseen ships |
| `src/client/RigPose.lua` | Animates captains, turrets, radar and rotors |
| `src/client/Controls.lua`, `Hud.lua`, `Menu.lua` | Input, targeting and camera; battle screen; port and results |
| `src/client/Social.lua` | Squad strip and captains list in port, invites on screen |
| `src/client/Comms.lua` | Signal buttons, marks over ships, lines in the feed |
| `src/client/Roster.lua` | Both fleets before the battle, and the scoreboard |
| `src/client/Effects.lua`, `Sounds.lua`, `UI.lua` | Visual effects; audio; shared UI look |

The 3D models exist only in the place, under `ReplicatedStorage.AzureNavalModels`. Building from Rojo alone gives a game without them. `tools/draw_hud_icons.py` draws the HUD icon sheet.

## Controls

| | Keyboard | Touch |
|---|---|---|
| Move | WASD | Left stick |
| Aim | Mouse, hold RMB for the gun sight, wheel for magnification (camera distance outside it) | Drag, ZOOM |
| Cannon | LMB or 1 (hold) | Big button (hold) |
| Missile, torpedo, helicopter, defense | 2/Q, 3/E, 4/R, 5/F | Round buttons |
| Signals: attack, help, rally, nice | Z, X, C, V | Round button beside the radar |
| Scoreboard | Hold TAB | Tap the score |
| Answer a squad invite | Y, N | Buttons |
| Menu | H | MENU |

Gamepad bindings exist but have not been tested.
