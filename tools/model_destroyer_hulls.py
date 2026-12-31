"""Variant kept for later: the Destroyer rigging, built in Blender (run inside Blender, or send it over the MCP socket).

One unit is one stud. The girl stands at the origin facing -Y, the sea is at z = 0, her right is -X.
One warship is split around her: bow half on the right, stern half on the left, superstructure on
her back. It carries only what the class fires: 2 guns, 4 torpedo tubes, one missile cell block,
one point-defence gun and one helicopter.
"""
import math

import bpy
import bmesh
from mathutils import Matrix, Vector

SCENE = "AN_Destroyer"

old = bpy.data.scenes.get(SCENE)
if old:  # only what an earlier run of this script made
    for item in list(old.collection.all_objects):
        data = item.data
        bpy.data.objects.remove(item, do_unlink=True)
        if data is not None and data.users == 0:
            store = {"Mesh": bpy.data.meshes, "Camera": bpy.data.cameras, "SunLight": bpy.data.lights,
                     "TextCurve": bpy.data.curves}.get(type(data).__name__)
            if store:
                store.remove(data)
    scene = old
else:
    scene = bpy.data.scenes.new(SCENE)
for window in bpy.context.window_manager.windows:
    window.scene = scene


def linear(value):
    value /= 255
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def material(name, rgb, rough=0.55, metal=0.15, glow=0.0):
    item = bpy.data.materials.get("AN_" + name) or bpy.data.materials.new("AN_" + name)
    item.use_nodes = True
    shader = item.node_tree.nodes.get("Principled BSDF")
    colour = (*[linear(c) for c in rgb], 1)
    shader.inputs["Base Color"].default_value = colour
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Emission Color"].default_value = colour
    shader.inputs["Emission Strength"].default_value = glow
    item.diffuse_color = colour
    return item


HULL = material("Hull", (137, 148, 160))
SUPER = material("Superstructure", (163, 173, 184))
DECK = material("Deck", (74, 83, 95), 0.8)
DARK = material("Dark", (40, 46, 58), 0.45, 0.5)
METAL = material("Metal", (92, 104, 120), 0.35, 0.7)
RED = material("AntiFouling", (148, 46, 46), 0.6)
BLACK = material("BootTop", (22, 24, 28), 0.6)
GLASS = material("Glass", (28, 66, 100), 0.08, 0.6)
WHITE = material("White", (226, 231, 236), 0.5)
GLOW = material("Glow", (57, 227, 180), 0.4, 0.0, 2.2)


def link(name, data, parent=None, at=(0, 0, 0), rot=(0, 0, 0)):
    item = bpy.data.objects.new(name, data)
    scene.collection.objects.link(item)
    item.parent = parent
    item.location = at
    item.rotation_euler = rot
    return item


def mesh(name, verts, faces, materials, parent=None, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.0, face_materials=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([tuple(v) for v in verts], [], faces)
    for item in materials if isinstance(materials, list) else [materials]:
        data.materials.append(item)
    if face_materials:
        for polygon, index in zip(data.polygons, face_materials):
            polygon.material_index = index
    work = bmesh.new()
    work.from_mesh(data)
    bmesh.ops.recalc_face_normals(work, faces=work.faces)
    work.to_mesh(data)
    work.free()
    item = link(name, data, parent, at, rot)
    if bevel:
        modifier = item.modifiers.new("Bevel", "BEVEL")
        modifier.width, modifier.segments, modifier.limit_method = bevel, 1, "ANGLE"
    return item


def prism(name, bottom, top, z0, z1, mat, parent=None, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.02):
    """A solid between two outlines of (x, y) points with the same count."""
    n = len(bottom)
    verts = [(x, y, z0) for x, y in bottom] + [(x, y, z1) for x, y in top]
    faces = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))]
    faces += [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
    return mesh(name, verts, faces, mat, parent, at, rot, bevel)


def rect(width, length, y=0.0, x=0.0):
    w, l = width / 2, length / 2
    return [(x - w, y - l), (x + w, y - l), (x + w, y + l), (x - w, y + l)]


def box(name, size, mat, parent=None, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.02):
    w, l, h = size
    return prism(name, rect(w, l), rect(w, l), -h / 2, h / 2, mat, parent, at, rot, bevel)


AXIS = {"z": Matrix.Identity(3), "x": Matrix.Rotation(math.pi / 2, 3, "Y"), "y": Matrix.Rotation(-math.pi / 2, 3, "X")}


def cylinder(name, radius, length, mat, parent=None, at=(0, 0, 0), axis="z", segments=14, radius2=None, rot=(0, 0, 0), bevel=0.0):
    radius2 = radius if radius2 is None else radius2
    turn = AXIS[axis]
    verts = []
    for z, r in ((-length / 2, radius), (length / 2, radius2)):
        for i in range(segments):
            a = math.tau * (i + 0.5) / segments
            verts.append(turn @ Vector((math.cos(a) * r, math.sin(a) * r, z)))
    n = segments
    faces = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))]
    faces += [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
    return mesh(name, verts, faces, mat, parent, at, rot, bevel)


def beam(name, start, end, width, height, mat, parent=None, bevel=0.03):
    start, end = Vector(start), Vector(end)
    way = end - start
    item = box(name, (width, way.length, height), mat, parent, (start + end) / 2, bevel=bevel)
    item.rotation_euler = way.to_track_quat("Y", "Z").to_euler()
    return item


# ---------------------------------------------------------------------------
# Hull halves: cross sections lofted along Y. Faces are coloured by the band they are in.

def hull(name, stations, at, rot=(0, 0, 0)):
    """stations: (y, half deck width, deck z, half keel width, keel z)"""
    boot = -0.34
    rings = []
    for y, w, top, keel, bottom in stations:
        high = max(boot, bottom + 0.1)
        low = max(boot - 0.09, bottom + 0.06)
        side = [(keel, bottom), (w * 0.84, low), (w * 0.88, high), (w * 0.99, max(top - 0.2, high + 0.01)), (w, top)]
        ring = [(-x, z) for x, z in side] + [(x, z) for x, z in reversed(side)]
        rings.append([(x, y, z) for x, z in ring])
    count = len(rings[0])
    # band of each segment of a ring: keel to low, low to high (boot top), sides, deck, and back
    bands = [1, 2, 0, 0, 3, 0, 0, 2, 1, 1]
    verts = [v for ring in rings for v in ring]
    faces, which = [], []
    for s in range(len(rings) - 1):
        for i in range(count):
            a, b = s * count + i, s * count + (i + 1) % count
            faces.append([a, b, b + count, a + count])
            which.append(bands[i])
    faces.append(list(range(count)))  # the front end: the cut face of the stern half
    which.append(4 if name == "SternHull" else 0)
    faces.append(list(range((len(rings) - 1) * count, len(rings) * count))[::-1])  # the aft end
    which.append(4 if name == "BowHull" else 0)
    return mesh(name, verts, faces, [HULL, RED, BLACK, DECK, DARK], None, at, rot, 0.018, which)


def turret(name, parent, at, facing):
    """An angular gun house on a ring; the barrel is its own object with its origin at the trunnion."""
    cylinder(name + "Ring", 0.43, 0.09, DARK, parent, (at[0], at[1], at[2] + 0.045), segments=20)
    cylinder(name + "Light", 0.445, 0.018, GLOW, parent, (at[0], at[1], at[2] + 0.062), segments=20)
    base = [(-0.2, -0.46), (0.2, -0.46), (0.37, -0.2), (0.37, 0.34), (0.24, 0.44), (-0.24, 0.44), (-0.37, 0.34), (-0.37, -0.2)]
    roof = [(-0.13, -0.2), (0.13, -0.2), (0.25, -0.05), (0.25, 0.3), (0.17, 0.36), (-0.17, 0.36), (-0.25, 0.3), (-0.25, -0.05)]
    house = prism(name, base, roof, 0.0, 0.4, SUPER, parent, (at[0], at[1], at[2] + 0.09), (0, 0, facing), 0.015)
    box(name + "Hatch", (0.2, 0.2, 0.04), DECK, house, (0, 0.14, 0.41))
    box(name + "Stripe", (0.51, 0.06, 0.02), RED, house, (0, 0.24, 0.405), bevel=0)
    barrel = cylinder(name + "Sleeve", 0.095, 0.36, DARK, house, (0, -0.42, 0.2), "y", 12)
    cylinder(name + "Barrel", 0.055, 1.0, METAL, barrel, (0, -0.62, 0), "y", 12)
    cylinder(name + "Muzzle", 0.075, 0.12, DARK, barrel, (0, -1.1, 0), "y", 12)
    return house


def railing(name, points, parent, height=0.16):
    for i, point in enumerate(points):
        cylinder(f"{name}Post{i}", 0.014, height, METAL, parent, (point[0], point[1], point[2] + height / 2), segments=6)
    for i in range(len(points) - 1):
        a, b = Vector(points[i]) + Vector((0, 0, height)), Vector(points[i + 1]) + Vector((0, 0, height))
        beam(f"{name}Rail{i}", a, b, 0.022, 0.022, METAL, parent, 0)


def number(name, text, parent, at, facing, size=0.34):
    curve = bpy.data.curves.new(name, "FONT")
    curve.body, curve.size, curve.align_x, curve.align_y, curve.extrude = text, size, "CENTER", "CENTER", 0.006
    curve.materials.append(WHITE)
    return link(name, curve, parent, at, (math.pi / 2, 0, facing))


# Bow half, her right. The stem is raked and the deck rises towards it.
bow = hull("BowHull", [
    (-3.05, 0.02, 0.4, 0.01, 0.27),
    (-2.45, 0.22, 0.29, 0.04, -0.3),
    (-1.6, 0.46, 0.14, 0.11, -0.58),
    (-0.6, 0.6, 0.04, 0.22, -0.66),
    (0.45, 0.64, 0.0, 0.28, -0.66),
    (1.15, 0.58, 0.0, 0.24, -0.56),
], (-2.3, -0.1, 1.95), (math.radians(-4), math.radians(-9), math.radians(-6)))

turret("TurretA", bow, (0, -1.05, 0.06), 0)
box("CellsBase", (0.84, 0.86, 0.1), SUPER, bow, (0, 0.14, 0.05))
for col in range(2):
    for row in range(4):
        x, y = -0.2 + col * 0.4, -0.16 + row * 0.2
        box(f"Cell{col}{row}", (0.33, 0.165, 0.045), DARK, bow, (x, y, 0.115), bevel=0.01)
        box(f"CellMark{col}{row}", (0.08, 0.04, 0.012), RED, bow, (x, y, 0.14), bevel=0)
box("BowStep", (1.05, 0.34, 0.3), SUPER, bow, (0, 0.82, 0.15))
box("BowStepGlass", (0.8, 0.02, 0.07), GLASS, bow, (0, 0.645, 0.2), bevel=0)
railing("BowRail", [(-0.19, -2.4, 0.28), (-0.43, -1.6, 0.14), (-0.55, -0.6, 0.04), (-0.59, 0.4, 0.0)], bow)
number("BowNumber", "01", bow, (-0.585, -1.05, -0.12), -math.pi / 2 - 0.14)
cylinder("Anchor", 0.075, 0.06, DARK, bow, (-0.38, -2.0, -0.05), "x", 10)

# Stern half, her left: hangar with the point-defence gun on it, flight deck, aft gun.
stern = hull("SternHull", [
    (-1.4, 0.56, 0.0, 0.24, -0.56),
    (-0.6, 0.66, 0.0, 0.3, -0.66),
    (0.8, 0.66, 0.0, 0.3, -0.62),
    (1.9, 0.6, 0.0, 0.27, -0.46),
    (2.75, 0.46, 0.04, 0.2, -0.22),
], (2.3, -0.2, 1.95), (math.radians(3), math.radians(9), math.radians(6)))

prism("Hangar", rect(1.1, 0.8, -0.95), rect(0.94, 0.72, -0.95), 0.0, 0.6, SUPER, stern)
box("HangarDoor", (0.66, 0.03, 0.42), DARK, stern, (0, -0.56, 0.23))
for i in range(3):
    box(f"HangarSlat{i}", (0.62, 0.015, 0.016), METAL, stern, (0, -0.537, 0.13 + i * 0.12), bevel=0)
box("HangarStripe", (0.96, 0.74, 0.03), RED, stern, (0, -0.95, 0.56), bevel=0)
cylinder("CiwsBase", 0.17, 0.12, DARK, stern, (0, -0.95, 0.66), segments=14)
cylinder("CiwsBody", 0.14, 0.22, WHITE, stern, (0, -0.95, 0.83), segments=14)
cylinder("CiwsDome", 0.14, 0.14, WHITE, stern, (0, -0.95, 1.01), segments=14, radius2=0.04)
cylinder("CiwsGun", 0.05, 0.4, DARK, stern, (0, -1.21, 0.76), "y", 8)

box("FlightDeck", (1.12, 1.7, 0.05), DECK, stern, (0, 0.33, 0.025))
for i in range(16):
    a, b = math.tau * i / 16, math.tau * (i + 1) / 16
    beam(f"Circle{i}", (math.cos(a) * 0.42, 0.33 + math.sin(a) * 0.42, 0.055),
         (math.cos(b) * 0.42, 0.33 + math.sin(b) * 0.42, 0.055), 0.045, 0.012, WHITE, stern, 0)

heli = prism("Heli", [(-0.09, -0.34), (0.09, -0.34), (0.16, -0.14), (0.14, 0.2), (-0.14, 0.2), (-0.16, -0.14)],
             [(-0.05, -0.2), (0.05, -0.2), (0.11, -0.08), (0.09, 0.16), (-0.09, 0.16), (-0.11, -0.08)],
             0.0, 0.3, METAL, stern, (0, 0.2, 0.16), bevel=0.05)
box("HeliGlass", (0.2, 0.05, 0.11), GLASS, heli, (0, -0.265, 0.17), (math.radians(-28), 0, 0), 0.015)
beam("HeliTail", (0, 0.18, 0.19), (0, 0.68, 0.25), 0.08, 0.08, METAL, heli)
box("HeliFin", (0.03, 0.12, 0.22), RED, heli, (0, 0.68, 0.32))
for x in (-0.15, 0.15):
    box(f"HeliSkid{x}", (0.035, 0.48, 0.035), DARK, heli, (x, -0.04, -0.09), bevel=0)
    for y in (-0.17, 0.09):
        beam(f"HeliStrut{x}{y}", (x * 0.6, y, 0.03), (x, y, -0.08), 0.025, 0.025, DARK, heli, 0)
rotor = cylinder("HeliRotor", 0.05, 0.08, DARK, heli, (0, -0.02, 0.34), segments=8)
for i in range(2):
    box(f"HeliBlade{i}", (1.25, 0.07, 0.012), DARK, rotor, (0, 0, 0.045), (0, 0, math.radians(35 + i * 90)), 0)

turret("TurretY", stern, (0, 1.75, 0.0), math.pi)
railing("SternRail", [(0.62, -0.45, 0.0), (0.62, 0.45, 0.0), (0.6, 1.2, 0.0), (0.56, 1.9, 0.0), (0.45, 2.68, 0.04)], stern)
number("SternNumber", "01", stern, (0.625, 1.75, -0.11), math.pi / 2 - 0.03, 0.3)


def skirt(parent, side, x, y, name):
    """An armour plate hung outside the hull, with a red edge and a light."""
    plate = prism(name, rect(0.09, 0.56), rect(0.07, 0.66), -0.22, 0.2, HULL, parent, (side * x, y, -0.13), (0, math.radians(-side * 13), 0), 0.025)
    box(name + "Edge", (0.1, 0.66, 0.05), RED, plate, (0, 0, 0.205), bevel=0.01)
    box(name + "Lamp", (0.03, 0.36, 0.04), GLOW, plate, (side * 0.045, 0, -0.04), bevel=0)


for i, y in enumerate((0.05, 0.76)):
    skirt(bow, -1, 0.7, y, f"BowSkirt{i}")
for i, y in enumerate((0.55, 1.28)):
    skirt(stern, 1, 0.72 - i * 0.03, y, f"SternSkirt{i}")


def thrusters(parent, y, z, spread, name):
    """Two drive nozzles with a lit throat: what carries her over the water."""
    for side in (-1, 1):
        cylinder(f"{name}Nozzle{side}", 0.15, 0.26, DARK, parent, (side * spread, y + 0.09, z), "y", 14, radius2=0.18)
        cylinder(f"{name}Throat{side}", 0.12, 0.02, GLOW, parent, (side * spread, y + 0.225, z), "y", 14)
        cylinder(f"{name}Collar{side}", 0.19, 0.06, METAL, parent, (side * spread, y + 0.0, z), "y", 14)


thrusters(bow, 1.15, -0.24, 0.24, "Bow")
thrusters(stern, 2.75, -0.08, 0.2, "Stern")

# Four torpedo tubes, outboard of the stern half.
tubes = box("Tubes", (0.16, 0.5, 0.34), DARK, stern, (0.74, -0.45, -0.1))
for col in range(2):
    for row in range(2):
        x, z = 0.17 + col * 0.23, -0.06 + row * 0.23
        cylinder(f"Tube{col}{row}", 0.105, 1.55, SUPER, tubes, (x, -0.05, z), "y", 14)
        cylinder(f"TubeBand{col}{row}", 0.113, 0.1, RED, tubes, (x, -0.66, z), "y", 14)
        cylinder(f"TubeMouth{col}{row}", 0.08, 0.03, BLACK, tubes, (x, -0.84, z), "y", 12)
box("TubeClamp", (0.5, 0.12, 0.5), DARK, tubes, (0.285, 0.3, 0.055))

# ---------------------------------------------------------------------------
# The girl: a plain mannequin with R15 proportions, only there to judge size and fit.
SKIN = material("Skin", (232, 196, 172), 0.7, 0)
CLOTH = material("Cloth", (236, 238, 242), 0.8, 0)
NAVY = material("Navy", (34, 48, 86), 0.8, 0)
HAIR = material("Hair", (196, 204, 222), 0.6, 0)
girl = link("Mannequin", None)
for side in (-1, 1):
    box(f"Leg{side}", (0.66, 0.74, 1.1), SKIN, girl, (side * 0.43, 0, 1.45), bevel=0.14)
    box(f"Boot{side}", (0.72, 0.86, 0.92), NAVY, girl, (side * 0.44, -0.03, 0.46), bevel=0.14)
    box(f"Arm{side}", (0.56, 0.6, 1.7), CLOTH, girl, (side * 1.12, 0, 3.18), (0, math.radians(-side * 9), 0), 0.16)
    box(f"Hand{side}", (0.44, 0.46, 0.34), SKIN, girl, (side * 1.27, 0, 2.2), bevel=0.14)
prism("Skirt", rect(1.75, 1.15), rect(1.45, 0.9), 1.85, 2.45, NAVY, girl, bevel=0.1)
prism("Torso", rect(1.3, 0.82), rect(1.7, 0.95), 2.4, 4.0, CLOTH, girl, bevel=0.18)
box("Head", (1.16, 1.1, 1.14), SKIN, girl, (0, 0, 4.6), bevel=0.2)
box("HairTop", (1.28, 1.2, 0.5), HAIR, girl, (0, 0.04, 5.05), bevel=0.22)
box("HairBack", (1.26, 0.3, 1.2), HAIR, girl, (0, 0.55, 4.45), bevel=0.14)
for side in (-1, 1):
    box(f"Eye{side}", (0.17, 0.02, 0.22), NAVY, girl, (side * 0.25, -0.555, 4.58), bevel=0.06)

# ---------------------------------------------------------------------------
# Harness, and the superstructure she carries on her back.
core = link("Core", None)
box("BeltFront", (1.62, 0.12, 0.22), DARK, core, (0, -0.52, 2.5))
box("BeltBack", (1.62, 0.2, 0.3), DARK, core, (0, 0.55, 2.52))
for side in (-1, 1):
    box(f"BeltSide{side}", (0.14, 1.16, 0.24), DARK, core, (side * 0.8, 0, 2.5))
box("Buckle", (0.34, 0.07, 0.3), METAL, core, (0, -0.6, 2.5))
box("BuckleLight", (0.14, 0.03, 0.14), GLOW, core, (0, -0.645, 2.5), (0, math.pi / 4, 0))
box("BackPlate", (1.2, 0.2, 1.15), DARK, core, (0, 0.63, 3.05), bevel=0.06)

low = [(-0.46, 0.7), (0.46, 0.7), (0.72, 0.92), (0.72, 1.12), (0.46, 1.4), (-0.46, 1.4), (-0.72, 1.12), (-0.72, 0.92)]
high = [(-0.34, 0.74), (0.34, 0.74), (0.5, 0.9), (0.5, 1.04), (0.34, 1.22), (-0.34, 1.22), (-0.5, 1.04), (-0.5, 0.9)]
prism("Deckhouse", low, high, 2.72, 3.86, SUPER, core, bevel=0.025)
for side in (-1, 1):  # the radar faces, on stalks behind her shoulders
    root, tip = Vector((side * 0.55, 0.78, 3.35)), Vector((side * 1.32, 1.02, 3.86))
    beam(f"ArrayStalk{side}", root, tip, 0.15, 0.13, METAL, core)
    cylinder(f"ArrayPivot{side}", 0.14, 0.24, DARK, core, root, "y", 12, bevel=0.02)
    normal = Vector((side * 0.36, 0.92, 0.12)).normalized()
    shield = cylinder(f"Array{side}", 0.5, 0.1, SUPER, core, tip + normal * 0.08, segments=8, bevel=0.025)
    shield.rotation_euler = normal.to_track_quat("Z", "Y").to_euler()
    cylinder(f"ArrayRim{side}", 0.4, 0.02, RED, shield, (0, 0, 0.057), segments=8)
    cylinder(f"ArrayFace{side}", 0.35, 0.02, DARK, shield, (0, 0, 0.069), segments=8)
    for i in (-2, -1, 0, 1, 2):
        box(f"ArrayRow{side}{i}", (0.56 - abs(i) * 0.08, 0.014, 0.008), METAL, shield, (0, i * 0.11, 0.083), bevel=0)
    cylinder(f"ArrayLamp{side}", 0.05, 0.03, GLOW, shield, (0, 0, 0.09), segments=8)
box("DeckhouseGlass", (1.04, 0.02, 0.09), GLASS, core, (0, 1.265, 3.6), (math.radians(-9), 0, 0), 0)
box("BridgeDeck", (1.16, 0.72, 0.1), SUPER, core, (0, 0.98, 3.9))
box("Bridge", (0.9, 0.52, 0.3), SUPER, core, (0, 0.98, 4.09))
box("BridgeGlass", (0.93, 0.55, 0.11), GLASS, core, (0, 0.98, 4.13), bevel=0)
box("BridgeRoof", (1.0, 0.62, 0.07), DECK, core, (0, 0.98, 4.27))
for side in (-1, 1):
    cylinder(f"Director{side}", 0.09, 0.16, WHITE, core, (side * 0.33, 0.98, 4.39), segments=10)

box("Uptake", (0.44, 0.34, 0.55), DECK, core, (0, 1.36, 3.22), bevel=0.04)
box("UptakeUpper", (0.36, 0.34, 0.3), DECK, core, (0, 1.36, 3.62), bevel=0.04)
funnel = prism("Funnel", rect(0.62, 0.42), rect(0.48, 0.34), 0.0, 1.35, SUPER, core, (0, 1.5, 2.85), (math.radians(-11), 0, 0), 0.07)
box("FunnelBand", (0.555, 0.405, 0.14), RED, funnel, (0, 0, 0.96), bevel=0.05)
box("FunnelCap", (0.52, 0.38, 0.2), BLACK, funnel, (0, 0, 1.4), bevel=0.06)
for side in (-1, 1):
    cylinder(f"Pipe{side}", 0.075, 0.26, DARK, funnel, (side * 0.12, 0.02, 1.57), segments=10)
    for i in range(4):
        box(f"Vent{side}{i}", (0.02, 0.28, 0.05), DARK, funnel, (side * (0.3 - i * 0.008), 0, 0.24 + i * 0.13), bevel=0)

cylinder("Mast", 0.06, 1.1, METAL, core, (0, 0.88, 4.8), segments=8, radius2=0.035)
beam("Yard", (-0.55, 0.88, 4.8), (0.55, 0.88, 4.8), 0.05, 0.05, METAL, core, 0)
for side in (-1, 1):
    beam(f"Stay{side}", (side * 0.3, 0.9, 4.3), (side * 0.04, 0.88, 4.95), 0.035, 0.035, METAL, core, 0)
    cylinder(f"Sensor{side}", 0.07, 0.15, WHITE, core, (side * 0.55, 0.88, 4.89), segments=10, radius2=0.035)
radar = box("Radar", (0.74, 0.09, 0.2), WHITE, core, (0, 0.88, 5.42), (0, 0, math.radians(18)), 0.03)
box("RadarBack", (0.66, 0.03, 0.14), DARK, radar, (0, 0.055, 0), bevel=0)

# Arms from the harness to the two hull halves: a chain of segments with light between them.
def on_hull(item, local):
    return Vector(item.location) + item.rotation_euler.to_matrix() @ Vector(local)


def spine(side, start, bend, end, count=6):
    def at(t):
        return start * (1 - t) ** 2 + bend * 2 * (1 - t) * t + end * t ** 2
    for i in range(count):
        a, b = at(i / count), at((i + 1) / count)
        way = b - a
        thick = 0.36 - i * 0.022
        body = beam(f"Vertebra{side}{i}", a + way * 0.1, b - way * 0.1, thick, thick * 0.92, DARK, core, 0.07)
        box(f"Plate{side}{i}", (thick * 0.72, way.length * 0.62, 0.07), METAL, body, (0, 0, thick * 0.47), bevel=0.02)
        box(f"Fin{side}{i}", (0.045, way.length * 0.42, 0.11), RED, body, (0, -0.02, thick * 0.6), bevel=0.012)
        ring = cylinder(f"Spark{side}{i}", thick * 0.36, way.length * 0.24, GLOW, core, b, segments=10)
        ring.rotation_euler = way.to_track_quat("Z", "Y").to_euler()


for side, half, local in ((-1, bow, (0.52, 0.1, -0.18)), (1, stern, (-0.52, 0.1, -0.18))):
    root = Vector((side * 0.46, 0.76, 2.66))
    end = on_hull(half, local)
    cylinder(f"Shoulder{side}", 0.25, 0.3, DARK, core, root, "y", 14, bevel=0.03)
    cylinder(f"ShoulderCap{side}", 0.12, 0.36, RED, core, root, "y", 12)
    spine(side, root, Vector((side * 1.15, 1.45, 2.35)), end)
    mount = cylinder(f"Clamp{side}", 0.25, 0.22, METAL, core, end, "x", 14, bevel=0.03)
    cylinder(f"ClampLight{side}", 0.13, 0.24, GLOW, core, end, "x", 12)

# Rudder blades on her boots.
for side in (-1, 1):
    outline = [(0.1, 0.78), (0.62, 1.02), (0.55, 0.62), (0.4, 0.14), (0.14, 0.14)]
    n = len(outline)
    x = side * 0.84
    verts = [(x - 0.035, y, z) for y, z in outline] + [(x + 0.035, y, z) for y, z in outline]
    faces = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))] + [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
    mesh(f"Rudder{side}", verts, faces, RED, None, bevel=0.015)
    box(f"RudderRoot{side}", (0.14, 0.3, 0.5), DARK, None, (side * 0.82, 0.22, 0.46), bevel=0.04)

# ---------------------------------------------------------------------------
# Sea, light and cameras for the pictures.
SEA = material("Sea", (46, 112, 158), 0.55, 0.0)
mesh("Sea", [(-60, -60, 0), (60, -60, 0), (60, 60, 0), (-60, 60, 0)], [[0, 1, 2, 3]], SEA)

world = bpy.data.worlds.get("AN_Sky") or bpy.data.worlds.new("AN_Sky")
world.use_nodes = True
background = world.node_tree.nodes.get("Background")
background.inputs["Color"].default_value = (linear(176), linear(208), linear(238), 1)
background.inputs["Strength"].default_value = 0.85
scene.world = world


def sun(name, energy, x, z, colour=(1, 1, 1)):
    light = bpy.data.lights.new(name, "SUN")
    light.energy, light.color, light.angle = energy, colour, math.radians(3)
    link(name, light, rot=(math.radians(x), 0, math.radians(z)))


sun("SunKey", 3.2, 48, -35)
sun("SunFill", 1.1, 62, 140, (0.82, 0.9, 1.0))


def camera(name, position, target, lens=60, ortho=None):
    data = bpy.data.cameras.new(name)
    data.lens = lens
    if ortho:
        data.type, data.ortho_scale = "ORTHO", ortho
    way = Vector(target) - Vector(position)
    return link(name, data, at=position, rot=way.to_track_quat("-Z", "Y").to_euler())


camera("CamFront", (-8.6, -12.6, 7.4), (0.0, 0.0, 2.7))
camera("CamBack", (6.6, 12.8, 8.8), (0.0, 0.2, 2.6))
camera("CamTop", (0.0, 0.0, 30.0), (0.0, 0.001, 0.0), ortho=10.6)
camera("CamSide", (-20.0, 0.0, 2.8), (0.0, 0.0, 2.8), ortho=8.2)
scene.camera = bpy.data.objects["CamFront"]

scene.render.resolution_x, scene.render.resolution_y = 1280, 960
scene.view_settings.view_transform = "Standard"

depsgraph = bpy.context.evaluated_depsgraph_get()
triangles = 0
for item in scene.collection.all_objects:
    if item.type == "MESH" and item.name != "Sea" and (item.parent is None or item.parent.name != "Mannequin"):
        data = item.evaluated_get(depsgraph).to_mesh()
        data.calc_loop_triangles()
        triangles += len(data.loop_triangles)
        item.evaluated_get(depsgraph).to_mesh_clear()
result = {"objects": len(scene.collection.all_objects), "triangles": triangles,
          "scenes": [s.name for s in bpy.data.scenes], "engine": scene.render.engine}
