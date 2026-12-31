"""Packs the aircraft of assets/models/aircraft.blend for Roblox: one mesh and one palette picture each.

    blender -b assets/models/aircraft.blend -P tools/pack_aircraft.py -- <folder>

Each aircraft leaves as <folder>/<name>.glb (nose towards -Z, y up, centred, scaled to SPAN studs long) and
all of them share <folder>/aircraft_palette.png. Prints the triangle count and size of each.
"""
import os
import sys

import bpy
from mathutils import Matrix, Vector

folder = sys.argv[sys.argv.index("--") + 1]
os.makedirs(folder, exist_ok=True)
scene = bpy.data.scenes["AN_Aircraft"]
bpy.context.window.scene = scene
scene.view_layers[0].update()
depsgraph = bpy.context.evaluated_depsgraph_get()
SPAN = 9.0  # studs from nose to tail; the game scales them again anyway
AIRCRAFT = ["Fighter", "Attacker"]
SKIP = ("Gear", "Wheel", "NoseWheel", "NoseGear")  # flying: wheels up

colours = []


def swatch(material):
    if material.name not in colours:
        colours.append(material.name)
    return colours.index(material.name)


def descendants(root):
    return [root] + list(root.children_recursive)


pieces = {}
for name in AIRCRAFT:
    root = scene.objects[name]
    verts, faces, index = [], [], []
    for item in descendants(root):
        if item.type != "MESH" or item.name.startswith(SKIP):
            continue
        evaluated = item.evaluated_get(depsgraph)
        data = evaluated.to_mesh()
        offset = len(verts)
        matrix = root.matrix_world.inverted() @ item.matrix_world
        verts.extend(matrix @ v.co for v in data.vertices)
        for polygon in data.polygons:
            material = data.materials[polygon.material_index] if data.materials else None
            faces.append([offset + i for i in polygon.vertices])
            index.append(swatch(material) if material else 0)
        evaluated.to_mesh_clear()
    pieces[name] = (verts, faces, index)

size, cells = 128, 4
assert len(colours) <= cells * cells
image = bpy.data.images.new("AN_AirPalette", size, size, alpha=True)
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
image.filepath_raw, image.file_format = os.path.abspath(os.path.join(folder, "aircraft_palette.png")), "PNG"
image.save()
image.pack()

palette = bpy.data.materials.new("AN_AirPaletteMaterial")
palette.use_nodes = True
texture = palette.node_tree.nodes.new("ShaderNodeTexImage")
texture.image, texture.interpolation = image, "Closest"
shader = palette.node_tree.nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = 0.5
shader.inputs["Metallic"].default_value = 0.25
palette.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])

half = Matrix.Rotation(3.141592653589793, 4, "Z")  # the same turn the rigging export makes, so Y up lands in Roblox axes
report = []
for name, (verts, faces, index) in pieces.items():
    low = Vector((min(v[i] for v in verts) for i in range(3)))
    high = Vector((max(v[i] for v in verts) for i in range(3)))
    centre, extent = (low + high) / 2, high - low
    scale = SPAN / extent.y  # the nose points along -Y in Blender
    used = sorted({i for face in faces for i in face})
    renumber = {old: new for new, old in enumerate(used)}
    mesh = bpy.data.meshes.new("AN_Air" + name)
    mesh.from_pydata([half @ ((verts[i] - centre) * scale) for i in used], [], [[renumber[i] for i in face] for face in faces])
    mesh.materials.append(palette)
    layer = mesh.uv_layers.new(name="UVMap")
    for polygon, n in zip(mesh.polygons, index):
        polygon.use_smooth = True
        for loop in polygon.loop_indices:
            layer.data[loop].uv = ((n % cells + 0.5) / cells, (n // cells + 0.5) / cells)
    mesh.set_sharp_from_angle(angle=0.7)
    item = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(item)
    bpy.ops.object.select_all(action="DESELECT")
    item.select_set(True)
    bpy.context.view_layer.objects.active = item
    bpy.ops.export_scene.gltf(filepath=os.path.join(folder, name.lower() + ".glb"), export_format="GLB", use_selection=True,
                              export_apply=True, export_animations=False, export_cameras=False, export_lights=False,
                              use_active_scene=True)
    triangles = sum(len(f) - 2 for f in faces)
    report.append(f"{name}: {triangles} triangles, size studs {tuple(round(c * scale, 2) for c in extent)}")
    bpy.data.objects.remove(item)
print("PACKED " + "; ".join(report) + f"; {len(colours)} colours")
