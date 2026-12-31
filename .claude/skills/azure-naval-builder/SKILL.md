---
name: azure-naval-builder
description: Build, fix, extend, test or publish Azure Naval, the Roblox shipgirl naval combat game in this folder, through Roblox Studio's MCP server in small playable passes. Use for any request about this game's weapons, ships, bots, matches, HUD, sound, assets, bugs or release, or when the user says "lanjut", "pass" or "phase".
---

# Azure Naval builder

Adapted from the user's `roblox-game-builder` skill. The working method is kept. The collector-simulator content (plots, eggs, merging, rebirth, luck) does not apply here.

You write every script and place every part; the user does not touch code. Reply in Indonesian. The game must be playable after every pass.

## Start of a session

1. Read `HANDOFF.md` (current state) and `PLAN.md` (goals, phase order, numbers, open decisions). They override this file on facts.
2. Find the Studio instance that has `D:\games\Place1.rbxl` open. Never place test objects to check the connection; read something instead.
3. Compare Studio scripts with `src` before editing.

## Passes

A phase in `PLAN.md` is split into passes. One pass is one thing the user can try in about a minute, such as "ships collide" or "missile can be locked and fired".

1. Say in one line what the pass adds.
2. Build it. Edit the script that already has that job; add a module only for a new job.
3. Playtest it like a player, with real input, and read the console.
4. Sync with `tools/sync_place.py` (steps in `HANDOFF.md`), update `HANDOFF.md` and the status table in `PLAN.md`.
5. Report what to try and what was not tested, then stop. The user plays before the next pass.

If a phase decision is still marked as a proposal in `PLAN.md`, ask before building the pass that depends on it.

## Script ownership

The full table is in `README.md`. The files that matter most:

| Job | Only place |
|---|---|
| Movement math | `src/shared/ShipMotion.lua` |
| Ship state, input checks, spotting, lock-on | `src/server/Ships.lua` |
| Target choice, aim lead, camera, gun sight | `src/client/Controls.lua` |
| Rig parts and joints; their animation | `src/shared/Rigging.lua`; `src/client/RigPose.lua` |
| Weapons, hits, damage | `src/server/Weapons.lua` |
| Rounds and teams | `src/server/Match.lua` |
| Squads; fleet signals | `src/server/Squads.lua`, `src/client/Social.lua`; `src/server/Signals.lua`, `src/client/Comms.lua` |
| Fleet lists and scoreboard | `src/client/Roster.lua` |
| Saving and shop | `src/server/PlayerData.lua` |
| Battle screen, port screen | `src/client/Hud.lua`, `src/client/Menu.lua` |
| Every balance number | `src/shared/ShipConfig.lua` |

The server decides movement, hits, damage and rewards. The client only asks. Never leave two copies of a script running.

## Bug reports

Check `references/fixes.md` first. For a screenshot plus one sentence: reproduce it in a playtest, fix the cause, then play it again.

## Release and money

- `references/monetization.md` holds the proposed shop. Nothing sold may change combat strength.
- The game is public. Saving, publishing or changing the live place needs the user's permission each time; updating it is described in `RELEASE.md`. ForgeGUI use and uploads are approved for the assets listed in `PLAN.md`.
- The release checklist is `RELEASE.md`.
- Before a release: test with a new player and a saved one, check name, description, icon (1:1) and thumbnail (16:9), and match server size to match size plus spectators. Account age, age verification and the content questionnaire are the user's steps.
