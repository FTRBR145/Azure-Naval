# Playtest kit

Scripts that play the game by themselves. They live here, never in `src`, and must never be published.

## Set up

1. In Edit, create two empty scripts in the place: `ANTestServer` (Script in ServerScriptService) and `ANTestClient` (LocalScript in StarterPlayerScripts). Save and close the place.
2. `python tools/playtest/sync_test.py`, then open the place again.

## Cases

| Case | Start | What it does |
|---|---|---|
| `multi` | In Edit: `StudioTestService:ExecuteMultiplayerTestAsync(3, { Case = "multi" })` | Three players: squad invites, watching, late join, signals, leaving and returning, results, second round. About 130 s. Returns the log |
| `lag` | Same call with `Case = "lag"`, after setting `settings().Network` | Prediction error for three players on a slow connection. **Set the delays back to 0 afterwards**; they stay on the PC |
| `solo` | Attribute `TCase = "solo"` on `ReplicatedStorage.AzureNaval`, then Play | Bugs fixed on 2026-12-27, signals, autopilot, returning to a ship, team split |
| `look` | `TCase = "look"`, then Play | Stops at every screen for a picture. Use it with the device simulator |
| `none` | `TCase = "none"` | Plain Play with the hooks in place |

`solo` and `look` stop at stages: the player attribute `TStage` holds the name, and setting `TGo` to the same name continues. The log is in the player attribute `TLog`.

**Balance:** `TCase = "none"` and `TSim = 220`, then Play. The report is in the attribute `TReport`; about 1.3 battles a second.

**Pictures of all windows:** `capture.ps1 -Seconds 150 -Every 2`. Studio's own `screen_capture` leaves out Roblox's chat and BillboardGuis.

## Clean up

Delete both test scripts, clear `TCase` and `TSim`, save and close the place, run `python tools/sync_place.py`.
