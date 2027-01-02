"""Turns a rigging .blend into the game version: fine details dropped, one mesh per moving piece,
all colours on one small palette picture.

    blender -b assets/models/destroyer.blend -P tools/pack_rigging.py -- <game.blend> <palette.png>
"""
import re
import os
import sys

import bpy
from mathutils import Matrix, Vector

game_file, palette_file = sys.argv[sys.argv.index("--") + 1:]
scene = bpy.data.scenes.get(os.environ.get("AN_SCENE", "")) or next(s for s in bpy.data.scenes if s.name.startswith("AN_"))
scene.view_layers[0].update()
depsgraph = bpy.context.evaluated_depsgraph_get()

# groups that become one mesh each, with the mesh they ride on in the game
PIECES = {"Gun": ("GunTurret", None), "GunBarrel": ("GunBarrel", "GunTurret"), "Harpoon": ("Harpoon", None),
          "Phalanx": ("Phalanx", None), "SeaRam": ("SeaRam", None), "BoxLauncher": ("BoxLauncher", None),
          "Autocannon": ("Autocannon", None), "TorpedoRight": ("TorpedoRight", None), "TorpedoLeft": ("TorpedoLeft", None),
          "Stern": ("Stern", None), "Radar": ("Radar", "Stern"), "Helicopter": ("Helicopter", "Stern"),
          "MainRotor": ("MainRotor", "Helicopter"), "TailRotor": ("TailRotor", "Helicopter"),
          "Harness": ("Harness", None), "RudderRight": ("RudderRight", None), "RudderLeft": ("RudderLeft", None),
          # the cruiser, battleship and carrier
          "GunL": ("GunTurretLeft", None), "GunBarrelL": ("GunBarrelLeft", "GunTurretLeft"), "PhalanxL": ("PhalanxLeft", None),
          "Vls": ("Vls", None), "Abl": ("Abl", None), "Twin5": ("Twin5", None),
          "Turret16R": ("Turret16Right", None), "Barrels16R": ("Barrels16Right", "Turret16Right"),
          "Turret16L": ("Turret16Left", None), "Barrels16L": ("Barrels16Left", "Turret16Left"),
          "AutocannonL": ("AutocannonLeft", None), "VlsL": ("VlsLeft", None),
          "Guard": ("Guard", None), "GuardL": ("GuardLeft", None),
          "Rack2": ("Rack2", None), "Rack3": ("Rack3", None),
          "Decoy": ("Decoy", None), "BoxLauncherL": ("BoxLauncherLeft", None),
          "Helipad": ("Helipad", None), "HelipadL": ("HelipadLeft", None),
          "HelicopterL": ("HelicopterLeft", "HelipadLeft"),
          "MainRotorL": ("MainRotorLeft", "HelicopterLeft"), "TailRotorL": ("TailRotorLeft", "HelicopterLeft"),
          "Battery": ("Battery", None), "BatteryL": ("BatteryLeft", None),
          "BatteryRear": ("BatteryRear", None),
          "CarrierDeck": ("FlightDeck", None)}

# details too small to see in play (whole names, without Blender's .001 endings)
DROP = [r".*Hinge.*", r".*Handle(-?\d)?", r"GunLouvre.*", r"GunAntenna", r"GunSightLens", r"GunRearDoor", r"YokeHatch.*",
        r"SensorLens", r"FrameDiagonal.*", r"Belt\d", r"DrumCap.*", r"CellRib.*", r"Rim\d\d", r"Rung.*", r"Latch.*",
        r"CoverLatch.*", r"CoverRear.*", r"Spoke-?1[1357]", r"BreechLatch.*", r"Control\d[12]", r"Band\d[13]",
        r"Band\d\d[13]", r"Exhaust.*", r"Tip\d", r"DecoyGusset.*", r"Whip.*", r"Muzzle\d\d", r"NetArm.*\.34",
        r"Jack[12]", r"Crank", r".*Pin\d", r".*Cylinder\d", r".*(Defence|Rear|Torpedo)Led\d",
        r"GunRingLight", r"BaseLight", r"PedestalLight", r"SightLens"]
drop = re.compile("|".join(f"(?:{p})" for p in DROP))


def owner(item):
    while item:
        name = re.sub(r"\.\d{3}$", "", item.name)
        if name in PIECES:
            return item
        item = item.parent


colours, parts_of, dropped = [], {}, 0
for item in [o for o in scene.collection.all_objects if o.type in ("MESH", "FONT")]:
    root = owner(item)
    if not root:
        continue  # the sea and the mannequin
    if drop.fullmatch(re.sub(r"\.\d{3}$", "", item.name)):
        dropped += 1
        continue
    parts_of.setdefault(root.name, []).append(item)


def swatch(material):
    if material.name not in colours:
        colours.append(material.name)
    return colours.index(material.name)


made, counts = {}, {}
for group_name, items in parts_of.items():
    root = scene.objects[group_name]
    where, turn, _ = root.matrix_world.decompose()
    pivot = Matrix.Translation(where) @ turn.to_matrix().to_4x4()
    name = PIECES[group_name][0]
    lists = {False: ([], [], []), True: ([], [], [])}  # solid and glowing faces apart
    for item in items:
        evaluated = item.evaluated_get(depsgraph)
        data = evaluated.to_mesh()
        matrix = pivot.inverted() @ item.matrix_world
        offsets = {}
        for polygon in data.polygons:
            material = data.materials[polygon.material_index] if data.materials else None
            glow = material is not None and material.name == "AN_Glow"
            verts, faces, index = lists[glow]
            if glow not in offsets:
                offsets[glow] = len(verts)
                verts.extend(matrix @ v.co for v in data.vertices)
            faces.append([offsets[glow] + i for i in polygon.vertices])
            index.append(swatch(material) if not glow else 0)
        evaluated.to_mesh_clear()
    for glow, (verts, faces, index) in lists.items():
        if not faces:
            continue
        # only the vertices these faces use
        used = sorted({i for face in faces for i in face})
        renumber = {old: new for new, old in enumerate(used)}
        mesh = bpy.data.meshes.new(name + ("_Glow" if glow else ""))
        mesh.from_pydata([verts[i] for i in used], [], [[renumber[i] for i in face] for face in faces])
        item = bpy.data.objects.new(mesh.name, mesh)
        scene.collection.objects.link(item)
        item.matrix_world = pivot
        item["swatches"] = index
        made[mesh.name] = item
        counts[mesh.name] = sum(len(face) - 2 for face in faces)

# one palette picture for every solid mesh
size, cells = 128, 4
assert len(colours) <= cells * cells
image = bpy.data.images.new("AN_Palette", size, size, alpha=True)
pixels = [0.0] * (size * size * 4)


def encoded(value):
    return value * 12.92 if value <= 0.0031308 else 1.055 * value ** (1 / 2.4) - 0.055


for n, name in enumerate(colours):
    colour = bpy.data.materials[name].diffuse_color
    rgba = [encoded(colour[0]), encoded(colour[1]), encoded(colour[2]), 1.0]
    for y in range(n // cells * size // cells, (n // cells + 1) * size // cells):
        for x in range(n % cells * size // cells, (n % cells + 1) * size // cells):
            pixels[(y * size + x) * 4:(y * size + x) * 4 + 4] = rgba
image.pixels = pixels
image.filepath_raw, image.file_format = palette_file, "PNG"
image.save()
image.pack()

palette = bpy.data.materials.new("AN_PaletteMaterial")
palette.use_nodes = True
texture = palette.node_tree.nodes.new("ShaderNodeTexImage")
texture.image, texture.interpolation = image, "Closest"
shader = palette.node_tree.nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = 0.55
shader.inputs["Metallic"].default_value = 0.2
palette.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])

for name, item in made.items():
    mesh = item.data
    if name.endswith("_Glow"):
        mesh.materials.append(bpy.data.materials["AN_Glow"])
    else:
        mesh.materials.append(palette)
        layer = mesh.uv_layers.new(name="UVMap")
        for polygon, n in zip(mesh.polygons, item["swatches"]):
            for loop in polygon.loop_indices:
                layer.data[loop].uv = ((n % cells + 0.5) / cells, (n // cells + 0.5) / cells)
        for polygon in mesh.polygons:
            polygon.use_smooth = True
        mesh.set_sharp_from_angle(angle=0.82)
    del item["swatches"]

# the sources go (mannequin, sea, cameras and lights stay); then each mesh is hung on the one it rides on
keep = {item.as_pointer() for item in made.values()}
gone = []
for item in scene.collection.all_objects:
    if item.type not in ("MESH", "FONT", "EMPTY") or item.name == "Sea" or item.as_pointer() in keep:
        continue
    chain, step = [], item
    while step:
        chain.append(step.name)
        step = step.parent
    if "Mannequin" not in chain:
        gone.append(item)
bpy.data.batch_remove(gone)
for name, item in made.items():  # names freed by the removal
    item.name = name
    item.data.name = name
scene.view_layers[0].update()
riding = {new: parent for new, parent in PIECES.values() if parent}
if "Helipad" in made:
    riding["Helicopter"] = "Helipad"
if "FlightDeck" in made and "Stern" not in made:  # the carrier has no stern: radar and helicopter ride her flight deck
    riding.update({"Radar": "FlightDeck", "Helicopter": "FlightDeck"})
riding.update({name: name[:-5] for name in made if name.endswith("_Glow")})
for child, parent in riding.items():
    a, b = scene.objects.get(child), scene.objects.get(parent)
    if a and b:
        keep = a.matrix_world.copy()
        a.parent = b
        a.matrix_parent_inverse = b.matrix_world.inverted()
        a.matrix_world = keep
scene["catalog"] = ",".join(n for n in made if not n.endswith("_Glow") and n not in ("Harness", "RudderLeft", "RudderRight"))
bpy.ops.wm.save_as_mainfile(filepath=game_file)
for name in sorted(counts, key=counts.get, reverse=True):
    print(f"PIECE {name} {counts[name]}")
print(f"TOTAL {sum(counts.values())} triangles in {len(counts)} meshes, {len(colours)} colours, {dropped} details dropped")
