"""Writes a packed rigging for Roblox: one .glb with every mesh, and the numbers Rigging.lua needs.

    blender -b assets/models/destroyer_game.blend -P tools/export_rigging.py -- <folder> <RigData module.lua>

The meshes leave here in Roblox axes (x right, y up, z back), measured from the middle of the upper torso.
"""
import os
import sys

import bpy
from mathutils import Matrix, Vector

folder, module = sys.argv[sys.argv.index("--") + 1:]
scene = bpy.data.scenes.get(os.environ.get("AN_SCENE", "")) or next(s for s in bpy.data.scenes if s.name.startswith("AN_"))
bpy.context.window.scene = scene
scene.view_layers[0].update()
TORSO = 3.2  # height of the middle of the upper torso above the sea


def game(v):
    return Vector((-v.x, v.z - TORSO, v.y))


def number(value):
    return f"{value:.3f}".rstrip("0").rstrip(".").replace("-0,", "0,")


def lua(v):
    return "Vector3.new(" + ", ".join(number(c) for c in v) + ")"


skip = {"Sea"}
for item in scene.collection.all_objects:
    if item.name.startswith("Mannequin"):
        skip.update(child.name for child in item.children_recursive)
meshes = sorted((o for o in scene.collection.all_objects if o.type == "MESH" and o.name not in skip), key=lambda o: o.name)

entries, turned = [], []
half = Matrix.Rotation(3.141592653589793, 4, "Z")  # so that the exporter's Y up lands in Roblox axes
for item in meshes:
    world = [item.matrix_world @ v.co for v in item.data.vertices]
    low = Vector((min(v[i] for v in world) for i in range(3)))
    high = Vector((max(v[i] for v in world) for i in range(3)))
    centre = (low + high) / 2
    size = high - low
    entries.append((item.name, game(centre), Vector((size.x, size.z, size.y)), game(item.matrix_world.translation)))
    turned.append((item, [half @ (v - centre) for v in world], half @ centre))

# points the game needs: where shells leave each gun, where the funnel smokes
muzzles = {}
for barrel in scene.collection.all_objects:
    if barrel.type == "MESH" and (barrel.name.startswith("GunBarrel") or barrel.name.startswith("Barrels16")):
        tips = [barrel.matrix_world @ v.co for v in barrel.data.vertices]
        front = min(v.y for v in tips)
        ring = [v for v in tips if v.y < front + 0.02]
        muzzles[barrel.name] = sum(ring, Vector()) / len(ring)
funnel = Vector(scene["funnel"]) if "funnel" in scene else Vector((0, 1.36, 3.82))
smoke = scene.get("smoke", "Stern")

for item, _, _ in turned:
    keep = item.matrix_world.copy()
    item.parent = None
    item.matrix_world = keep
for item, verts, centre in turned:
    item.matrix_world = Matrix.Translation(centre)
    for vertex, co in zip(item.data.vertices, verts):
        vertex.co = co
    item.data.update()
bpy.ops.object.select_all(action="DESELECT")
for item, _, _ in turned:
    item.select_set(True)
bpy.ops.export_scene.gltf(filepath=f"{folder}/{scene.name[3:].lower()}.glb", export_format="GLB", use_selection=True, export_apply=True,
                          export_animations=False, export_cameras=False, export_lights=False,
                          use_active_scene=True)

lines = ["-- Made by tools/export_rigging.py from the Blender model. Do not edit by hand.",
         "-- Studs from the middle of the upper torso: Centre and Size of each mesh, Pivot where it turns.",
         "return {", "\tMeshes = {"]
for name, centre, size, pivot in entries:
    lines.append(f"\t\t{name} = {{ Centre = {lua(centre)}, Size = {lua(size)}, Pivot = {lua(pivot)} }},")
lines += ["\t},", "\tMuzzles = {"]
for name, point in sorted(muzzles.items()):
    lines.append(f"\t\t{name} = {lua(game(point))},")
lines += ["\t},", f"\tFunnel = {lua(game(funnel))},", f'\tSmokeOn = "{smoke}",', "}", ""]
open(module, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
print(f"EXPORTED {len(entries)} meshes, muzzles " + ", ".join(f"{k} {lua(game(v))}" for k, v in muzzles.items()))
