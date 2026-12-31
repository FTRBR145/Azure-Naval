# Tools

`sync_place.py` copies every script in `src/` into `D:\games\Place1.rbxl`. Close the place in Studio first
(`save_place`, then `close_place`), run `python tools/sync_place.py`, then open the place again. The script
objects must already exist in the place with the same names. It prints a hash for each script.

`playtest/` holds the automatic tests, including the one with three players. See its README.

## Models (Blender)

- `naval_parts.py` holds the equipment, modelled on the real hardware (gun, missile canisters, two kinds of
  point defence, box launcher, autocannon, torpedo tubes, decoys, helicopter, stern). Every class reuses these.
- `model_destroyer.py` places them into the Destroyer. Run it in Blender, or send it to an open Blender with the
  MCP add-on started: `python tools/blender_send.py tools/model_destroyer.py`. The result is kept in
  `assets/models/destroyer.blend`.
- `model_destroyer_hulls.py` is the first version, with two hull halves. The user asked to keep it as a variant
  (`assets/models/destroyer_hulls.blend`, picture `destroyer_hulls_preview.png`).
- `pack_rigging.py` makes the version for the game: `assets/models/destroyer_game.blend` (one mesh per moving
  piece) and `destroyer_palette.png`, the single picture all its colours come from. Run it after the model changes:
  `blender -b assets/models/destroyer.blend -P tools/pack_rigging.py -- <game.blend> <palette.png>` (full paths).
  `naval_parts.light = False` in the file brings back bevels and round cylinders for close-up pictures.
- `export_rigging.py` writes `assets/models/export/destroyer.glb` and `src/shared/DestroyerRig.lua` (where each mesh
  sits and turns): `blender -b assets/models/destroyer_game.blend -P tools/export_rigging.py -- <folder> <module>`.
  Upload the .glb as a Model (Open Cloud; the export folder is approved under Local file access), then put its
  MeshParts, named as in the module, into `ReplicatedStorage.AzureNavalModels.Destroyer`, each with a
  `SurfaceAppearance` for its colours. Current asset: 83251191058343 (it also holds an unused cube).
- `render_rigging.py` renders pictures of a rigging file in the background; `parts` renders each piece alone.

## Cruiser, Battleship and Carrier rigging (2026-12-31, built in Blender, not yet uploaded or installed)

- `model_cruiser.py`, `model_battleship.py`, `model_carrier.py` build one class each from `naval_parts.py`
  (new parts: vls_module, abl, twin5, turret16, tower, f18, flight_deck). Each script clears the other `AN_` scenes
  of the open file, because object names are shared between scenes; save the result with a copy of the file
  (`assets/models/<class>.blend`), then pack and export with `AN_SCENE=AN_Cruiser blender -b ...` (the three tools pick
  the scene named by that variable).
- Packed sizes: Cruiser 10,704 triangles, Battleship 10,708, Carrier 7,698. `src/shared/<Class>Rig.lua` and
  `assets/models/export/<class>.glb` are written; the upload and the template folders in the place are still to do.
- `Rigging.lua` now describes every fitted class in one `FITTED` table (mounts, what hangs on what), the rig modules list
  `Muzzles` per gun mesh, and ShipConfig muzzles of the three classes were moved to the new guns.
