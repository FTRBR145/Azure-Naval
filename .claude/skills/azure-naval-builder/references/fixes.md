# Known problems

| Symptom | Cause | Fix |
|---|---|---|
| Viewport or captures are blank | Studio is minimized | Restore the window |
| Name plates or damage numbers missing in `screen_capture` | The tool omits BillboardGuis | Capture the Studio window with `PrintWindow` |
| A symbol shows as an empty box | The font lacks that glyph | Use a Latin-1 character such as `×`, or draw it with Frames |
| Everything fires or counts twice | Two copies of the same script | List scripts in ServerScriptService and StarterPlayer, keep one |
| Arms raised or falling pose | Default `Animate` still running, or joints edited directly | Disable `Animate`; pose with `AnimationConstraint.Transform`; leave Motor6D C0/C1 alone |
| A ship passes through something | Ships are placed from data, so physics never blocks them | Islands: `ShipMotion.Confine` and `MapData`. Ships: `ShipMotion.Separate` |
| Shells ignore a new object | Shells test only ships in `Ships.List` and the islands in `MapData` | Add it to one of those, or extend `Weapons.lua` |
| Client errors about a nil emitter or joint on slow connections | The model was used before all of it arrived | Wait for `ShipView.Complete(model)` |
| A touch moves the camera instead of a control | A Frame does not claim touches | Put a transparent TextButton over it and use its `InputBegan` |
| Balance looks fine, then fails on another seed | Too few simulated battles | Use at least 180 per setting |
| HUD covered on phones | Offset layout under the top bar or another panel | Anchor to edges, test in the device simulator |
| Markers sit beside their target on phones with a notch | Viewport coordinates start at the safe area, not the screen edge | Put them in a ScreenGui with `DeviceSafeInsets` |
| A cloned ship breaks the player's own ship | The clone carries the `NavalShip` tag and is registered under the same id | Remove its tags before parenting it |
| Simulated mouse movement does not turn the camera | The cursor is locked | Set `Controls.Yaw` from a test hook in a copy of the source, never in `src` |
| A rig part floats beside the hull | Its height was guessed | Measure the deck of the hull mesh and set `Deck` in the `LAYOUT` table |
