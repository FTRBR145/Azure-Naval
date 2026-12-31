"""Naval equipment for the rigging, modelled on the real hardware. One unit is one stud.

Every builder makes one piece around its own origin (bottom of its mount, muzzles towards -Y) and
returns the empty that holds it, so a class script only has to place the pieces. The girl stands at
the origin facing -Y, the sea is at z = 0, her right is -X.
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

scene = None
M = {}
light = True  # game weight: no bevels and fewer sides; set False for close-up pictures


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


def start(name):
    """An empty scene of this name (only what an earlier run made is removed) with the palette."""
    global scene
    # object names are shared by every scene of a file, so the other class models (saved as their own
    # .blend files) are cleared away first
    for other in [o for o in bpy.data.scenes if o.name.startswith("AN_") and o.name != name]:
        for item in list(other.collection.all_objects):
            bpy.data.objects.remove(item, do_unlink=True)
        bpy.data.scenes.remove(other)
    scene = bpy.data.scenes.get(name)
    if scene:
        for item in list(scene.collection.all_objects):
            data = item.data
            bpy.data.objects.remove(item, do_unlink=True)
            if data is not None and data.users == 0:
                store = {"Mesh": bpy.data.meshes, "Camera": bpy.data.cameras, "SunLight": bpy.data.lights,
                         "TextCurve": bpy.data.curves}.get(type(data).__name__)
                if store:
                    store.remove(data)
    else:
        scene = bpy.data.scenes.new(name)
    for window in bpy.context.window_manager.windows:
        window.scene = scene
    M.update(
        hull=material("Hull", (126, 134, 143), 0.6, 0.25),
        paint=material("Paint", (156, 163, 171), 0.5, 0.25),
        panel=material("Panel", (135, 143, 151), 0.5, 0.25),
        deck=material("Deck", (66, 70, 76), 0.9, 0.05),
        dark=material("Dark", (44, 47, 53), 0.45, 0.6),
        metal=material("Metal", (102, 110, 120), 0.35, 0.75),
        black=material("Black", (19, 20, 22), 0.7, 0.1),
        red=material("AntiFouling", (140, 46, 42), 0.65),
        white=material("White", (212, 215, 218), 0.68, 0.0),
        glass=material("Glass", (30, 58, 84), 0.06, 0.7),
        glow=material("Glow", (57, 227, 180), 0.4, 0.0, 1.6),
        yellow=material("Marking", (212, 168, 54), 0.6),
    )
    return scene


# ---------------------------------------------------------------------------
# Shapes

def link(name, data, parent=None, at=(0, 0, 0), rot=(0, 0, 0)):
    item = bpy.data.objects.new(name, data)
    scene.collection.objects.link(item)
    item.parent = parent
    item.location = at
    item.rotation_euler = rot
    return item


def group(name, at=(0, 0, 0), rot=(0, 0, 0), parent=None, scale=1.0):
    item = link(name, None, parent, at, rot)
    item.scale = (scale, scale, scale)
    return item


def mesh(name, verts, faces, materials, parent=None, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.0,
         face_materials=None, smooth=False):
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
    if smooth:
        for polygon in data.polygons:
            polygon.use_smooth = True
        data.set_sharp_from_angle(angle=math.radians(38 if smooth is True else smooth))
    item = link(name, data, parent, at, rot)
    if bevel and not light:
        modifier = item.modifiers.new("Bevel", "BEVEL")
        modifier.width, modifier.segments, modifier.limit_method = bevel, 1, "ANGLE"
    return item


def loft(name, levels, mat, parent=None, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.015):
    """A solid through outlines: levels of (z, [(x, y), ...]), all with the same point count."""
    n = len(levels[0][1])
    verts = [(x, y, z) for z, outline in levels for x, y in outline]
    faces = [list(range(n - 1, -1, -1)), list(range((len(levels) - 1) * n, len(levels) * n))]
    for level in range(len(levels) - 1):
        for i in range(n):
            a, b = level * n + i, level * n + (i + 1) % n
            faces.append([a, b, b + n, a + n])
    return mesh(name, verts, faces, mat, parent, at, rot, bevel)


def prism(name, bottom, top, z0, z1, mat, parent=None, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.015):
    return loft(name, [(z0, bottom), (z1, top)], mat, parent, at, rot, bevel)


def rect(width, length, y=0.0, x=0.0):
    w, l = width / 2, length / 2
    return [(x - w, y - l), (x + w, y - l), (x + w, y + l), (x - w, y + l)]


def eight(front, side, back, y0, y1, chamfer_front, chamfer_back):
    """An eight sided outline: half widths at front, side and back, from y0 (front) to y1."""
    return [(-front, y0), (front, y0), (side, y0 + chamfer_front), (side, y1 - chamfer_back),
            (back, y1), (-back, y1), (-side, y1 - chamfer_back), (-side, y0 + chamfer_front)]


def box(name, size, mat, parent=None, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.012):
    w, l, h = size
    return loft(name, [(-h / 2, rect(w, l)), (h / 2, rect(w, l))], mat, parent, at, rot, bevel)


# the direction the height of a lathed or round shape runs in: up, sideways, forward (-Y), aft (+Y)
AXIS = {"z": Matrix.Identity(3), "x": Matrix.Rotation(math.pi / 2, 3, "Y"),
        "f": Matrix.Rotation(math.pi / 2, 3, "X"), "y": Matrix.Rotation(-math.pi / 2, 3, "X")}


def lathe(name, profile, mat, parent=None, at=(0, 0, 0), axis="z", segments=16, rot=(0, 0, 0)):
    """Turns a profile of (radius, height) points about an axis."""
    turn = AXIS[axis]
    if light:  # thin rods become square, small parts hexagons, the rest keeps about 60% of its sides
        widest = max(radius for radius, _ in profile)
        segments = 4 if widest < 0.03 else 6 if widest < 0.09 else min(segments, max(8, round(segments * 0.6)))
    verts, rings = [], []
    for radius, height in profile:
        first = len(verts)
        if radius <= 1e-4:
            verts.append(turn @ Vector((0, 0, height)))
            rings.append([first])
        else:
            for i in range(segments):
                a = math.tau * (i + 0.5) / segments
                verts.append(turn @ Vector((math.cos(a) * radius, math.sin(a) * radius, height)))
            rings.append(list(range(first, first + segments)))
    faces = []
    for low, high in zip(rings, rings[1:]):
        for i in range(segments):
            j = (i + 1) % segments
            if len(low) == 1:
                faces.append([low[0], high[j], high[i]])
            elif len(high) == 1:
                faces.append([low[i], low[j], high[0]])
            else:
                faces.append([low[i], low[j], high[j], high[i]])
    if len(rings[0]) > 1:
        faces.append(rings[0][::-1])
    if len(rings[-1]) > 1:
        faces.append(rings[-1])
    return mesh(name, verts, faces, mat, parent, at, rot, smooth=max(38, 360 / segments + 2))


def cylinder(name, radius, length, mat, parent=None, at=(0, 0, 0), axis="z", segments=12, rot=(0, 0, 0)):
    return lathe(name, [(radius, -length / 2), (radius, length / 2)], mat, parent, at, axis, segments, rot)


def beam(name, start_at, end_at, width, height, mat, parent=None, bevel=0.012):
    a, b = Vector(start_at), Vector(end_at)
    way = b - a
    item = box(name, (width, way.length, height), mat, parent, (a + b) / 2, bevel=bevel)
    item.rotation_euler = way.to_track_quat("Y", "Z").to_euler()
    return item


def rod(name, start_at, end_at, radius, mat, parent=None, segments=8):
    a, b = Vector(start_at), Vector(end_at)
    way = b - a
    item = cylinder(name, radius, way.length, mat, parent, (a + b) / 2, "z", segments)
    item.rotation_euler = way.to_track_quat("Z", "Y").to_euler()
    return item


def number(name, text, parent, at, rot, size=0.3, mat=None):
    curve = bpy.data.curves.new(name, "FONT")
    curve.body, curve.size, curve.align_x, curve.align_y, curve.extrude = text, size, "CENTER", "CENTER", 0.006
    curve.resolution_u = 1
    curve.materials.append(mat or M["white"])
    return link(name, curve, parent, at, rot)


def door(name, parent, at, width, height, rot=(0, 0, 0)):
    """An access door lying in the YZ plane (turn it with rot): frame, leaf, hinges and handle."""
    leaf = box(name, (0.022, width, height), M["panel"], parent, at, rot, 0.006)
    for dz in (-height * 0.3, height * 0.3):
        cylinder(f"{name}Hinge{dz:.2f}", 0.016, 0.07, M["dark"], leaf, (0, -width / 2, dz), "z", 6)
    box(f"{name}Handle", (0.03, 0.09, 0.022), M["dark"], leaf, (0, width * 0.28, 0), bevel=0)
    return leaf


# ---------------------------------------------------------------------------
# 127 mm gun in a faceted shield

def gun(name="Gun", text="01", barrel_name="GunBarrel"):
    root = group(name)
    lathe("GunDeckRing", [(0.68, 0.0), (0.68, 0.05), (0.62, 0.05), (0.62, 0.13)], M["dark"], root, segments=24)
    lathe("GunRingLight", [(0.625, 0.08), (0.625, 0.098)], M["glow"], root, segments=24)
    loft("GunSkirt", [(0.13, eight(0.36, 0.52, 0.4, -0.66, 0.62, 0.3, 0.14)),
                      (0.24, eight(0.38, 0.55, 0.42, -0.7, 0.66, 0.32, 0.14))], M["panel"], root)
    loft("GunShield", [(0.24, eight(0.34, 0.57, 0.43, -0.76, 0.72, 0.36, 0.16)),
                       (0.62, eight(0.3, 0.54, 0.41, -0.66, 0.72, 0.34, 0.16)),
                       (1.02, eight(0.19, 0.36, 0.29, -0.28, 0.62, 0.2, 0.12))], M["paint"], root, bevel=0.022)
    for side in (-1, 1):
        door(f"GunDoor{side}", root, (side * 0.552, 0.2, 0.52), 0.34, 0.44, (0, math.radians(-side * 4), 0))
        for i in range(4):
            box(f"GunLouvre{side}{i}", (0.02, 0.2, 0.022), M["dark"], root, (side * 0.558, -0.22, 0.34 + i * 0.05), bevel=0)
    box("GunRearDoor", (0.34, 0.022, 0.46), M["panel"], root, (0, 0.722, 0.52), bevel=0.006)
    box("GunRoofHatch", (0.3, 0.28, 0.035), M["panel"], root, (-0.06, 0.28, 1.035))
    box("GunSight", (0.14, 0.18, 0.1), M["paint"], root, (0.2, 0.06, 1.07), bevel=0.02)
    box("GunSightLens", (0.08, 0.015, 0.05), M["glass"], root, (0.2, -0.035, 1.08), bevel=0)
    rod("GunAntenna", (-0.22, 0.5, 1.02), (-0.22, 0.52, 1.4), 0.012, M["dark"], root, 6)
    # the gun itself: boot, recoil sleeve, long tapering barrel
    barrel = group(barrel_name, (0, -0.52, 0.66), (math.radians(-3), 0, 0), root)
    box("GunSlot", (0.24, 0.05, 0.46), M["black"], barrel, (0, 0.04, 0.04), (math.radians(-22), 0, 0), 0.02)
    lathe("GunBoot", [(0.19, -0.02), (0.17, 0.1), (0.125, 0.2), (0.14, 0.24), (0.11, 0.3)], M["black"], barrel, axis="f")
    lathe("GunSleeve", [(0.105, 0.28), (0.105, 0.66), (0.125, 0.67), (0.125, 0.78), (0.085, 0.8)], M["metal"], barrel, axis="f")
    lathe("GunTube", [(0.078, 0.78), (0.06, 1.9), (0.055, 2.32), (0.074, 2.33), (0.074, 2.45), (0.045, 2.455)],
          M["paint"], barrel, axis="f", segments=14)
    cylinder("GunBore", 0.043, 0.012, M["black"], barrel, (0, -2.458, 0), "f", 12)
    for side in (-1, 1):
        angle = math.atan2(0.18, 0.4)
        number(f"GunNumber{side}", text, root, (side * 0.468, 0.3, 0.8), (math.pi / 2 - angle, 0, side * math.pi / 2), 0.24)
    return root


# ---------------------------------------------------------------------------
# Quad anti-ship missile canisters on an inclined rack

def harpoon(name="Harpoon"):
    root = group(name)
    box("RackBase", (0.82, 1.1, 0.07), M["dark"], root, (0, 0.12, 0.035))
    rack = group("RackTilt", (0, 0.05, 0.62), (math.radians(-28), 0, 0), root)
    for col, x in enumerate((-0.19, 0.19)):
        for row, z in enumerate((0.0, 0.37)):
            tag = f"{col}{row}"
            lathe(f"Canister{tag}", [(0.0, -0.99), (0.11, -0.97), (0.15, -0.93), (0.15, 0.93), (0.11, 0.97), (0.0, 0.99)],
                  M["paint"], rack, (x, 0, z), "f", 14)
            for i, y in enumerate((-0.93, -0.52, 0.02, 0.56, 0.93)):
                cylinder(f"Band{tag}{i}", 0.17, 0.055, M["panel"], rack, (x, -y, z), "f", 14)
            cylinder(f"Lid{tag}", 0.138, 0.03, M["white"], rack, (x, -0.99, z), "f", 14)
            cylinder(f"LidHub{tag}", 0.035, 0.035, M["red"], rack, (x, -1.008, z), "f", 8)
    for i, y in enumerate((-0.58, 0.5)):
        box(f"Saddle{i}", (0.82, 0.09, 0.09), M["metal"], rack, (0, y, -0.19))
        box(f"Strap{i}", (0.82, 0.07, 0.05), M["metal"], rack, (0, y, 0.19))
        for side in (-1, 1):
            box(f"Upright{i}{side}", (0.06, 0.09, 0.56), M["metal"], rack, (side * 0.39, y, 0.09))
    for side in (-1, 1):
        x = side * 0.36
        rod(f"LegFront{side}", (x, -0.34, 0.05), (x, -0.46, 0.66), 0.038, M["metal"], root)
        rod(f"LegRear{side}", (x, 0.56, 0.05), (x, 0.42, 0.3), 0.038, M["metal"], root)
        rod(f"Brace{side}", (x, -0.34, 0.07), (x, 0.42, 0.3), 0.024, M["metal"], root, 6)
    rod("LegCross", (-0.36, -0.46, 0.64), (0.36, -0.46, 0.64), 0.024, M["metal"], root, 6)
    return root


# ---------------------------------------------------------------------------
# Close-in weapon mounts: the gatling and the box-launcher versions share base and radome

def _ciws_base(root):
    lathe("BaseRing", [(0.42, 0.0), (0.42, 0.06), (0.34, 0.06), (0.34, 0.14)], M["dark"], root, segments=20)
    lathe("BaseLight", [(0.345, 0.085), (0.345, 0.102)], M["glow"], root, segments=20)
    loft("BaseBox", [(0.14, rect(0.54, 0.62, 0.06)), (0.4, rect(0.46, 0.5, 0.06))], M["paint"], root, bevel=0.03)
    for side in (-1, 1):
        loft(f"Yoke{side}", [(0.36, rect(0.11, 0.42, 0.1, side * 0.3)), (0.72, rect(0.1, 0.34, 0.06, side * 0.3)),
                             (0.92, rect(0.09, 0.18, 0.02, side * 0.3))], M["paint"], root)
        cylinder(f"Trunnion{side}", 0.085, 0.09, M["dark"], root, (side * 0.37, 0.02, 0.72), "x")
        box(f"YokeHatch{side}", (0.02, 0.2, 0.22), M["panel"], root, (side * 0.356, 0.12, 0.52), bevel=0.004)


def _radome(root, bottom):
    lathe("RadomeCollar", [(0.27, bottom - 0.06), (0.27, bottom + 0.05)], M["dark"], root, (0, 0.1, 0), segments=20)
    dome = [(0.255, bottom), (0.255, bottom + 0.68)]
    dome += [(0.255 * math.cos(a), bottom + 0.68 + 0.25 * math.sin(a)) for a in (0.3, 0.65, 1.0, 1.3)]
    lathe("Radome", dome + [(0.0, bottom + 0.93)], M["white"], root, (0, 0.1, 0), segments=20)
    lathe("RadomeBand", [(0.263, bottom + 0.62), (0.263, bottom + 0.655)], M["panel"], root, (0, 0.1, 0), segments=20)
    box("SensorArm", (0.1, 0.14, 0.05), M["metal"], root, (0.29, 0.06, bottom + 0.22))
    box("SensorHead", (0.15, 0.2, 0.17), M["paint"], root, (0.37, 0.04, bottom + 0.32), bevel=0.03)
    cylinder("SensorLens", 0.048, 0.03, M["glass"], root, (0.37, -0.075, bottom + 0.33), "f", 10)


def phalanx(name="Phalanx"):
    root = group(name)
    _ciws_base(root)
    _radome(root, 0.88)
    box("Cradle", (0.46, 0.42, 0.2), M["panel"], root, (0, 0.05, 0.8), bevel=0.03)
    cylinder("Drum", 0.21, 0.44, M["metal"], root, (0, 0.04, 0.6), "x", 16)
    for side in (-1, 1):
        cylinder(f"DrumCap{side}", 0.13, 0.035, M["dark"], root, (side * 0.232, 0.04, 0.6), "x", 12)
    box("Receiver", (0.17, 0.36, 0.17), M["dark"], root, (0, -0.28, 0.79), bevel=0.04)
    for i in range(6):
        a = math.tau * i / 6
        cylinder(f"Barrel{i}", 0.019, 0.8, M["dark"], root, (math.cos(a) * 0.052, -0.84, 0.79 + math.sin(a) * 0.052), "f", 8)
    for i, y in enumerate((-0.5, -0.96, -1.22)):
        cylinder(f"Clamp{i}", 0.082, 0.038, M["metal"], root, (0, y, 0.79), "f", 14)
    for side in (-1, 1):  # the open frame around the gun
        x = side * 0.125
        points = [(x, -0.08, 0.9), (x, -0.62, 0.84), (x, -0.62, 0.73), (x, -0.08, 0.68)]
        for i in range(4):
            rod(f"Frame{side}{i}", points[i], points[(i + 1) % 4], 0.015, M["metal"], root, 6)
        rod(f"FrameDiagonal{side}", points[0], points[2], 0.011, M["metal"], root, 6)
        rod(f"FrameDiagonalB{side}", points[1], points[3], 0.011, M["metal"], root, 6)
    for i in range(7):  # ammunition belt from the drum to the breech
        a = math.radians(-20 + i * 22)
        box(f"Belt{i}", (0.11, 0.05, 0.035), M["black"], root, (-0.14, -0.1 - math.sin(a) * 0.2, 0.68 + (1 - math.cos(a)) * 0.11),
            (-a * 0.8, 0, 0), 0)
    return root


def searam(name="SeaRam"):
    root = group(name)
    _ciws_base(root)
    _radome(root, 0.9)
    pod = group("Cells", (0, -0.16, 0.66), (math.radians(-6), 0, 0), root)
    box("CellBox", (0.56, 0.6, 0.44), M["paint"], pod, (0, 0, 0), bevel=0.035)
    box("CellFace", (0.5, 0.025, 0.38), M["panel"], pod, (0, -0.31, 0), bevel=0.01)
    for row, (count, z) in enumerate(((4, 0.115), (3, 0.0), (4, -0.115))):
        for i in range(count):
            x = (i - (count - 1) / 2) * 0.115
            cylinder(f"Rim{row}{i}", 0.05, 0.03, M["dark"], pod, (x, -0.322, z), "f", 10)
            cylinder(f"Cap{row}{i}", 0.038, 0.035, M["white"], pod, (x, -0.33, z), "f", 10)
    for side in (-1, 1):
        for i in range(3):
            box(f"CellRib{side}{i}", (0.02, 0.05, 0.46), M["metal"], pod, (side * 0.285, -0.18 + i * 0.18, 0), bevel=0)
    return root


# ---------------------------------------------------------------------------
# Eight-cell box launcher on a turning pedestal

def box_launcher(name="BoxLauncher"):
    root = group(name)
    lathe("Pedestal", [(0.4, 0.0), (0.4, 0.07), (0.32, 0.09), (0.34, 0.2), (0.32, 0.34), (0.24, 0.42)], M["panel"], root, segments=20)
    lathe("PedestalLight", [(0.405, 0.03), (0.405, 0.048)], M["glow"], root, segments=20)
    for side in (-1, 1):
        x = side * 0.45
        cylinder(f"Gear{side}", 0.25, 0.09, M["paint"], root, (x, 0.06, 0.52), "x", 18)
        cylinder(f"GearHub{side}", 0.07, 0.13, M["dark"], root, (x, 0.06, 0.52), "x", 10)
        for i in range(8):
            a = math.tau * i / 8
            rod(f"Spoke{side}{i}", (x + side * 0.05, 0.06, 0.52),
                (x + side * 0.05, 0.06 + math.cos(a) * 0.22, 0.52 + math.sin(a) * 0.22), 0.016, M["metal"], root, 6)
        for i in range(4):
            box(f"Rung{side}{i}", (0.03, 0.15, 0.018), M["dark"], root, (side * 0.335, -0.12, 0.13 + i * 0.07), bevel=0)
    cylinder("Axle", 0.1, 0.9, M["dark"], root, (0, 0.06, 0.52), "x", 10)
    pack = group("Pack", (0, 0.02, 0.84), (math.radians(-10), 0, 0), root)
    box("Cells", (0.98, 1.35, 0.5), M["paint"], pack, (0, 0, 0), bevel=0.02)
    for i in range(5):
        x = -0.49 + i * 0.245
        box(f"SeamTop{i}", (0.022, 1.36, 0.022), M["metal"], pack, (x, 0, 0.252), bevel=0)
    box("SeamSide", (1.0, 1.36, 0.02), M["metal"], pack, (0, 0, 0), bevel=0)
    for col in range(4):
        for row in range(2):
            x, z = -0.3675 + col * 0.245, -0.125 + row * 0.25
            box(f"Cover{col}{row}", (0.2, 0.03, 0.2), M["panel"], pack, (x, -0.686, z), bevel=0.012)
            box(f"CoverLatch{col}{row}", (0.04, 0.02, 0.03), M["dark"], pack, (x, -0.706, z - 0.06), bevel=0)
            box(f"CoverRear{col}{row}", (0.19, 0.02, 0.19), M["panel"], pack, (x, 0.683, z), bevel=0.01)
    for side in (-1, 1):
        for i in range(3):
            box(f"Latch{side}{i}", (0.015, 0.09, 0.06), M["dark"], pack, (side * 0.494, -0.42 + i * 0.42, 0.13), bevel=0)
    return root


# ---------------------------------------------------------------------------
# 25 mm autocannon on a pedestal

def autocannon(name="Autocannon"):
    root = group(name)
    lathe("Foot", [(0.3, 0.0), (0.3, 0.05), (0.17, 0.12), (0.12, 0.4), (0.19, 0.44), (0.19, 0.5)], M["paint"], root, segments=16)
    box("Saddle", (0.3, 0.42, 0.14), M["panel"], root, (0, 0.04, 0.56), bevel=0.02)
    box("AmmoBox", (0.22, 0.42, 0.42), M["paint"], root, (0.27, 0.1, 0.46), bevel=0.02)
    box("AmmoLid", (0.24, 0.44, 0.04), M["panel"], root, (0.27, 0.1, 0.69))
    cylinder("Crank", 0.085, 0.04, M["panel"], root, (0.4, 0.14, 0.48), "x", 12)
    box("SideBox", (0.17, 0.44, 0.24), M["paint"], root, (-0.22, 0.02, 0.7), bevel=0.025)
    lathe("Receiver", [(0.11, -0.34), (0.13, -0.3), (0.13, 0.28), (0.11, 0.32)], M["paint"], root, (0, 0.0, 0.76), "f", 16)
    for i, a in enumerate((math.radians(20), math.radians(90), math.radians(160))):
        box(f"Slot{i}", (0.045, 0.38, 0.016), M["black"], root, (math.cos(a) * 0.13, -0.02, 0.76 + math.sin(a) * 0.13),
            (0, math.pi / 2 - a, 0), 0)
    lathe("Barrel", [(0.05, 0.3), (0.042, 0.5), (0.028, 0.55), (0.024, 1.5), (0.042, 1.51), (0.042, 1.66), (0.02, 1.67)],
          M["dark"], root, (0, 0, 0.76), "f", 10)
    start_at, over, end_at = Vector((0.3, 0.14, 0.7)), Vector((0.34, 0.2, 1.3)), Vector((0.03, 0.2, 0.9))

    def along(t):
        return start_at * (1 - t) ** 2 + over * 2 * (1 - t) * t + end_at * t ** 2

    for i in range(18):  # the ammunition belt, arching from its box into the breech
        t = i / 17
        way = along(t + 0.02) - along(t - 0.02)
        turn = (0, math.atan2(-way.z, way.x), 0)
        box(f"Feed{i}", (0.035, 0.2, 0.045), M["yellow" if i % 2 else "dark"], root, along(t), turn, 0.008)
    for side in (-1, 1):
        rod(f"Grip{side}", (side * 0.1, 0.34, 0.8), (side * 0.19, 0.52, 0.84), 0.022, M["dark"], root, 6)
        cylinder(f"Handle{side}", 0.033, 0.12, M["black"], root, (side * 0.19, 0.52, 0.84), "z", 8)
    box("Sight", (0.09, 0.14, 0.08), M["dark"], root, (-0.02, 0.1, 0.94), bevel=0.012)
    box("SightLens", (0.05, 0.012, 0.04), M["glow"], root, (-0.02, 0.026, 0.945), bevel=0)
    return root


# ---------------------------------------------------------------------------
# Triple lightweight torpedo tubes on a turntable

def torpedo_triple(name="Torpedo"):
    root = group(name)
    lathe("Turntable", [(0.26, 0.0), (0.26, 0.05), (0.18, 0.06), (0.18, 0.16), (0.22, 0.18), (0.22, 0.21)], M["panel"], root, segments=18)
    box("Bed", (0.62, 0.5, 0.08), M["metal"], root, (0, 0, 0.24))
    places = ((-0.175, 0.42), (0.175, 0.42), (0.0, 0.72))
    for n, (x, z) in enumerate(places):
        lathe(f"Tube{n}", [(0.168, -0.94), (0.168, -0.86), (0.15, -0.85), (0.15, 0.8)], M["paint"], root, (x, 0, z), "f", 16)
        lathe(f"Breech{n}", [(0.168, 0.0), (0.168, 0.06), (0.14, 0.09), (0.09, 0.14), (0.0, 0.16)], M["white"], root,
              (x, 0.78, z), "y", 16)
        cylinder(f"BreechKnob{n}", 0.035, 0.06, M["dark"], root, (x, 0.95, z), "y", 8)
        for i, y in enumerate((-0.62, -0.2, 0.22, 0.62)):
            cylinder(f"Band{n}{i}", 0.161, 0.03, M["panel"], root, (x, y, z), "f", 16)
        cylinder(f"Mouth{n}", 0.13, 0.014, M["panel"], root, (x, -0.945, z), "f", 14)
        cylinder(f"MouthHole{n}", 0.085, 0.02, M["black"], root, (x, -0.95, z), "f", 14)
        for k in range(4):
            a = math.tau * k / 4 + 0.6
            box(f"BreechLatch{n}{k}", (0.05, 0.07, 0.05), M["dark"], root, (x + math.cos(a) * 0.15, 0.82, z + math.sin(a) * 0.15), bevel=0.008)
    for n, (x, z, side) in enumerate(((-0.175, 0.42, -1), (0.175, 0.42, 1), (0.0, 0.72, 0))):
        for i in range(3):
            y = -0.05 + i * 0.16
            if side:
                box(f"Control{n}{i}", (0.07, 0.11, 0.1), M["paint"], root, (x + side * 0.17, y, z + 0.03), bevel=0.012)
            else:
                box(f"Control{n}{i}", (0.1, 0.11, 0.07), M["paint"], root, (x, y, z + 0.17), bevel=0.012)
    for i, y in enumerate((-0.4, 0.4)):
        box(f"Cradle{i}", (0.5, 0.08, 0.07), M["metal"], root, (0, y, 0.3))
        box(f"Spine{i}", (0.07, 0.08, 0.34), M["metal"], root, (0, y, 0.44))
    return root


# ---------------------------------------------------------------------------
# Decoy / grenade launcher

def decoy(name="Decoy"):
    root = group(name)
    box("Plate", (0.46, 0.34, 0.05), M["dark"], root, (0, 0, 0.025))
    for row in range(2):
        for col in range(3):
            x = -0.14 + col * 0.14
            y = 0.06 - row * 0.14
            low = Vector((x, y + 0.05, 0.06))
            way = Vector((0, -math.cos(math.radians(45)), math.sin(math.radians(45))))
            rod(f"Mortar{row}{col}", low, low + way * 0.42, 0.06, M["paint"], root, 10)
            rod(f"Muzzle{row}{col}", low + way * 0.41, low + way * 0.44, 0.064, M["dark"], root, 10)
            rod(f"Cap{row}{col}", low + way * 0.435, low + way * 0.455, 0.042, M["red"], root, 8)
    for side in (-1, 1):
        rod(f"Stay{side}", (side * 0.2, 0.14, 0.05), (side * 0.2, -0.16, 0.28), 0.018, M["metal"], root, 6)
    return root


# ---------------------------------------------------------------------------
# Embarked helicopter

def helicopter(name="Helicopter"):
    """Origin on the deck under the cabin, nose towards -Y."""
    root = group(name)

    def section(y, half, low, high):
        inner = half * 0.6
        return (y, [(-inner, low), (inner, low), (half, low + (high - low) * 0.3), (half, high - (high - low) * 0.3),
                    (inner, high), (-inner, high), (-half, high - (high - low) * 0.3), (-half, low + (high - low) * 0.3)])

    sections = [section(-0.66, 0.04, 0.2, 0.26), section(-0.56, 0.12, 0.15, 0.32), section(-0.38, 0.17, 0.13, 0.46),
                section(0.2, 0.18, 0.13, 0.48), section(0.46, 0.08, 0.22, 0.4), section(1.12, 0.03, 0.3, 0.37)]
    n = 8
    verts = [(x, y, z) for y, outline in sections for x, z in outline]
    faces = [list(range(n)), list(range((len(sections) - 1) * n, len(sections) * n))[::-1]]
    for s in range(len(sections) - 1):
        for i in range(n):
            a, b = s * n + i, s * n + (i + 1) % n
            faces.append([a, b, b + n, a + n])
    mesh("Fuselage", verts, faces, M["hull"], root, bevel=0.012)
    for side in (-1, 1):
        box(f"Windscreen{side}", (0.11, 0.1, 0.09), M["glass"], root, (side * 0.07, -0.47, 0.37), (math.radians(34), 0, math.radians(side * 14)), 0.008)
        box(f"Window{side}", (0.012, 0.13, 0.09), M["glass"], root, (side * 0.178, -0.24, 0.34), bevel=0)
        box(f"CabinDoor{side}", (0.012, 0.22, 0.22), M["panel"], root, (side * 0.182, 0.04, 0.29), bevel=0.004)
        loft(f"Engine{side}", [(0.46, rect(0.13, 0.42, 0.02, side * 0.085)), (0.58, rect(0.09, 0.3, 0.03, side * 0.085))],
             M["paint"], root, bevel=0.03)
        cylinder(f"Exhaust{side}", 0.035, 0.05, M["black"], root, (side * 0.085, 0.25, 0.52), "y", 8)
        rod(f"Strut{side}", (side * 0.14, -0.2, 0.2), (side * 0.27, -0.2, 0.08), 0.022, M["metal"], root, 6)
        cylinder(f"Wheel{side}", 0.075, 0.05, M["black"], root, (side * 0.29, -0.2, 0.075), "x", 12)
    rod("TailStrut", (0, 0.72, 0.3), (0, 0.76, 0.09), 0.018, M["metal"], root, 6)
    cylinder("TailWheel", 0.05, 0.04, M["black"], root, (0, 0.76, 0.05), "x", 10)
    prism("TailFin", rect(0.04, 0.2, 1.08), rect(0.03, 0.1, 1.2), 0.34, 0.68, M["hull"], root)
    box("Stabiliser", (0.46, 0.11, 0.025), M["hull"], root, (0, 1.02, 0.34))
    hub = group("TailRotor", (-0.055, 1.18, 0.6), parent=root)
    for i in range(4):
        box(f"TailBlade{i}", (0.012, 0.36, 0.04), M["dark"], hub, (0, 0, 0), (math.radians(45 * i + 15), 0, 0), 0)
    cylinder("TailHub", 0.04, 0.06, M["metal"], hub, (0, 0, 0), "x", 8)
    rotor = group("MainRotor", (0, -0.02, 0.68), parent=root)
    cylinder("Mast", 0.035, 0.13, M["dark"], rotor, (0, 0, -0.04), "z", 8)
    cylinder("Hub", 0.085, 0.045, M["metal"], rotor, (0, 0, 0.03), "z", 10)
    for i in range(4):
        a = math.radians(28 + 90 * i)
        way = Vector((math.cos(a), math.sin(a), 0))
        beam(f"Blade{i}", way * 0.1 + Vector((0, 0, 0.035)), way * 1.0 + Vector((0, 0, 0.012)), 0.075, 0.012, M["dark"], rotor, 0)
        beam(f"Tip{i}", way * 0.9 + Vector((0, 0, 0.022)), way * 1.0 + Vector((0, 0, 0.02)), 0.079, 0.012, M["yellow"], rotor, 0)
    return root


# ---------------------------------------------------------------------------
# The stern: hull end, hangar, flight deck, and the aft superstructure with funnel and mast

def _hull(name, stations, parent):
    """Cross sections along +Y: (y, half deck width, half keel width, keel z). The deck is z = 0."""
    boot = -0.32
    rings = []
    for y, w, keel, bottom in stations:
        high = max(boot, bottom + 0.09)
        low = max(boot - 0.08, bottom + 0.05)
        side = [(keel, bottom), (w * 0.86, low), (w * 0.9, high), (w * 0.99, max(-0.18, high + 0.01)), (w, 0.0)]
        rings.append([(x, y, z) for x, z in [(-x, z) for x, z in side] + side[::-1]])
    count = len(rings[0])
    bands = [1, 2, 0, 0, 3, 0, 0, 2, 1, 1]
    verts = [v for ring in rings for v in ring]
    faces, which = [], []
    for s in range(len(rings) - 1):
        for i in range(count):
            a, b = s * count + i, s * count + (i + 1) % count
            faces.append([a, b, b + count, a + count])
            which.append(bands[i])
    faces.append(list(range(count)))
    which.append(0)
    faces.append(list(range((len(rings) - 1) * count, len(rings) * count))[::-1])
    which.append(0)
    return mesh(name, verts, faces, [M["hull"], M["red"], M["black"], M["deck"]], parent, bevel=0.015, face_materials=which)


def funnel(parent, at, scale=1.0):
    root = group("Funnel", at, parent=parent, scale=scale)
    loft("Casing", [(0.0, eight(0.27, 0.36, 0.27, -0.3, 0.3, 0.14, 0.14)),
                    (0.72, eight(0.21, 0.29, 0.21, -0.2, 0.32, 0.11, 0.11))], M["paint"], root, bevel=0.025)
    loft("Cap", [(0.72, eight(0.215, 0.295, 0.215, -0.205, 0.325, 0.11, 0.11)),
                 (0.86, eight(0.18, 0.25, 0.18, -0.14, 0.32, 0.1, 0.1))], M["black"], root)
    for side in (-1, 1):
        lathe(f"Uptake{side}", [(0.085, 0.0), (0.085, 0.14), (0.098, 0.15), (0.098, 0.2), (0.07, 0.2)], M["dark"], root,
              (side * 0.1, 0.08, 0.86), segments=12)
        for i in range(5):
            box(f"Intake{side}{i}", (0.02, 0.34, 0.032), M["dark"], root, (side * (0.352 - i * 0.006), 0.02, 0.14 + i * 0.075), bevel=0)


def mast(parent, at):
    """A raked lattice mast with its yards, radars and antennas."""
    root = group("Mast", at, parent=parent)
    top = Vector((0, 0.16, 1.5))
    feet = (Vector((-0.24, -0.1, 0)), Vector((0.24, -0.1, 0)), Vector((0, 0.34, 0)))
    tops = [Vector((foot.x * 0.22, top.y + (foot.y - top.y) * 0.22, top.z)) for foot in feet]
    for i, (foot, head) in enumerate(zip(feet, tops)):
        rod(f"Leg{i}", foot, head, 0.022, M["metal"], root, 6)
    for level in (0.33, 0.66):
        points = [foot.lerp(head, level) for foot, head in zip(feet, tops)]
        for i in range(3):
            rod(f"Ring{level}{i}", points[i], points[(i + 1) % 3], 0.012, M["metal"], root, 5)
    box("Platform", (0.34, 0.3, 0.035), M["panel"], root, (0, 0.13, 1.0))
    for i, (z, span) in enumerate(((1.18, 1.1), (1.45, 0.7))):
        rod(f"Yard{i}", (-span / 2, top.y - 0.03, z), (span / 2, top.y - 0.03, z), 0.018, M["metal"], root, 6)
        for side in (-1, 1):
            cylinder(f"Whip{i}{side}", 0.012, 0.2, M["dark"], root, (side * span / 2, top.y - 0.03, z + 0.09), segments=5)
    for side in (-1, 1):
        lathe(f"Dome{side}", [(0.055, 0.0), (0.075, 0.05), (0.06, 0.13), (0.0, 0.17)], M["white"], root,
              (side * 0.3, top.y - 0.03, 1.19), segments=10)
    radar = group("Radar", (0, top.y, 1.62), (0, 0, math.radians(16)), root)
    cylinder("Pivot", 0.045, 0.14, M["dark"], radar, (0, 0, -0.06), segments=8)
    box("Antenna", (0.72, 0.07, 0.17), M["paint"], radar, (0, 0, 0.07), bevel=0.02)
    box("AntennaBack", (0.66, 0.03, 0.11), M["dark"], radar, (0, 0.048, 0.07), bevel=0)


def stern(name="Stern", text="01", variant="destroyer"):
    """Origin at the deck's front end; the hangar sits there and the transom is 2.6 further aft."""
    root = group(name)
    _hull("SternHull", [(0.0, 0.8, 0.32, -0.6), (0.8, 0.9, 0.36, -0.64), (1.8, 0.88, 0.34, -0.54), (2.62, 0.78, 0.3, -0.34)], root)
    # flight deck with its markings
    box("FlightDeck", (1.56, 1.8, 0.025), M["deck"], root, (0, 1.66, 0.012), bevel=0)
    spots = [(math.cos(math.tau * i / 20), math.sin(math.tau * i / 20)) for i in range(20)]
    ring = [(x * radius, 1.68 + y * radius, 0.03) for radius in (0.5, 0.54) for x, y in spots]
    mesh("Circle", ring, [[i, (i + 1) % 20, (i + 1) % 20 + 20, i + 20] for i in range(20)], M["white"], root)
    box("LineCentre", (0.03, 1.72, 0.006), M["white"], root, (0, 1.66, 0.029), bevel=0)
    box("LineAcross", (1.06, 0.03, 0.006), M["yellow"], root, (0, 1.68, 0.031), bevel=0)
    for side in (-1, 1):
        box(f"LineSide{side}", (0.03, 1.72, 0.006), M["white"], root, (side * 0.72, 1.66, 0.029), bevel=0)
        for i in range(5):  # folded-down safety nets
            y = 0.82 + i * 0.38
            x = side * (0.9 if i < 3 else 0.86)
            beam(f"Net{side}{i}", (x, y, -0.01), (x, y + 0.34, -0.01), 0.02, 0.02, M["metal"], root, 0)
            for k in (0.0, 0.34):
                rod(f"NetArm{side}{i}{k}", (x - side * 0.02, y + k, -0.02), (x + side * 0.14, y + k, 0.02), 0.011, M["metal"], root, 5)
            rod(f"NetOuter{side}{i}", (x + side * 0.14, y, 0.02), (x + side * 0.14, y + 0.34, 0.02), 0.011, M["metal"], root, 5)
    for i in range(4):
        x = -0.66 + i * 0.44
        rod(f"Jack{i}", (x, 2.6, 0.0), (x, 2.62, 0.2), 0.012, M["metal"], root, 5)
    rod("JackRail", (-0.66, 2.62, 0.2), (0.66, 2.62, 0.2), 0.012, M["metal"], root, 5)
    number("SternNumber", text, root, (0, 2.632, -0.16), (math.pi / 2, 0, math.pi), 0.26)
    for side in (-1, 1):
        cylinder(f"Jet{side}", 0.11, 0.1, M["dark"], root, (side * 0.3, 2.64, -0.27), "y", 12)
        cylinder(f"JetGlow{side}", 0.08, 0.02, M["glow"], root, (side * 0.3, 2.69, -0.27), "y", 12)
    # hangar, with its roller door facing the flight deck
    loft("Hangar", [(0.0, rect(1.5, 0.74, 0.37)), (0.8, rect(1.36, 0.72, 0.37))], M["paint"], root, bevel=0.03)
    box("HangarFrame", (0.96, 0.04, 0.68), M["panel"], root, (0, 0.745, 0.36))
    for i in range(8):
        box(f"DoorSlat{i}", (0.84, 0.014, 0.062), M["deck"], root, (0, 0.768, 0.085 + i * 0.075), bevel=0)
    for side in (-1, 1):
        box(f"DoorLamp{side}", (0.05, 0.03, 0.05), M["glow"], root, (side * 0.56, 0.75, 0.66), bevel=0)
        door(f"HangarDoor{side}", root, (side * 0.718, 0.3, 0.34), 0.28, 0.54, (0, math.radians(-side * 5), 0))
    box("HangarRoof", (1.4, 0.76, 0.04), M["deck"], root, (0, 0.37, 0.82))
    for side in (-1, 1):
        box(f"DecoyShelf{side}", (0.34, 0.4, 0.035), M["panel"], root, (side * 0.82, 0.3, 0.82))
        rod(f"DecoyGusset{side}", (side * 0.71, 0.3, 0.56), (side * 0.92, 0.3, 0.81), 0.022, M["metal"], root, 6)
    # deckhouse with flat radar faces, then mast and funnel
    loft("Deckhouse", [(0.84, eight(0.3, 0.55, 0.36, 0.02, 0.62, 0.18, 0.14)),
                       (1.34, eight(0.22, 0.4, 0.26, 0.06, 0.5, 0.14, 0.1))], M["paint"], root, bevel=0.025)
    for side in (-1, 1) if variant != "battleship" else ():
        for n, (at, normal) in enumerate((((side * 0.475, 0.32, 1.09), Vector((side, 0.0, 0.3))),
                                          ((side * 0.4, 0.51, 1.09), Vector((side * 0.62, 0.75, 0.3))))):
            face = cylinder(f"Array{side}{n}", 0.17 - n * 0.02, 0.035, M["dark"], root, at, segments=8)
            face.rotation_euler = normal.normalized().to_track_quat("Z", "Y").to_euler()
            cylinder(f"ArrayFace{side}{n}", 0.135 - n * 0.02, 0.012, M["panel"], face, (0, 0, 0.022), segments=8)
    if variant == "battleship":
        tower(root, (0, 0.12, 1.34))
    else:
        mast(root, (0, 0.12, 1.34))
    if variant == "destroyer":
        funnel(root, (0, 0.56, 1.02))
    else:  # two stacks, one behind the other
        funnel(root, (0, 0.34, 1.02), 0.64)
        funnel(root, (0, 0.62, 1.02), 0.64)
    return root



# ---------------------------------------------------------------------------
# Heavier hardware: vertical launch module, armoured box launcher, twin 5 inch, triple 16 inch

def vls_module(name="Vls"):
    """Eight-cell vertical launch module, tilted up on its frame so the hatches show."""
    root = group(name)
    box("Frame", (1.04, 1.5, 0.14), M["dark"], root, (0, 0, 0.07))
    pack = group("Pack", (0, 0.0, 0.2), (math.radians(-16), 0, 0), root)
    box("Body", (1.0, 1.46, 0.2), M["paint"], pack, (0, 0, 0.1), bevel=0.02)
    for col in range(2):
        for row in range(4):
            x, y = -0.23 + col * 0.46, -0.55 + row * 0.37
            box(f"Hatch{col}{row}", (0.4, 0.31, 0.03), M["panel"], pack, (x, y, 0.215), bevel=0.01)
            box(f"HatchRim{col}{row}", (0.43, 0.34, 0.02), M["dark"], pack, (x, y, 0.205), bevel=0)
            cylinder(f"HatchDot{col}{row}", 0.04, 0.012, M["red"], pack, (x, y, 0.236), segments=6)
    box("Plenum", (0.9, 0.2, 0.3), M["dark"], root, (0, 0.78, 0.26), (math.radians(20), 0, 0), 0.02)
    for side in (-1, 1):
        rod(f"Leg{side}", (side * 0.46, -0.6, 0.12), (side * 0.46, -0.64, 0.04), 0.03, M["metal"], root, 6)
        rod(f"Stay{side}", (side * 0.5, 0.5, 0.2), (side * 0.5, 0.82, 0.04), 0.03, M["metal"], root, 6)
    return root


def abl(name="Abl"):
    """Armoured box launcher: four sealed cruise missile boxes on an inclined cradle."""
    root = group(name)
    box("Base", (0.96, 1.2, 0.07), M["dark"], root, (0, 0.1, 0.035))
    rack = group("Rack", (0, 0.05, 0.62), (math.radians(-34), 0, 0), root)
    for col, x in enumerate((-0.23, 0.23)):
        for row, z in enumerate((-0.17, 0.17)):
            tag = f"{col}{row}"
            box(f"Box{tag}", (0.4, 1.56, 0.31), M["paint"], rack, (x, 0, z), bevel=0.03)
            box(f"Lid{tag}", (0.36, 0.05, 0.27), M["panel"], rack, (x, -0.8, z), bevel=0.01)
            box(f"Vent{tag}", (0.34, 0.04, 0.24), M["dark"], rack, (x, 0.79, z), bevel=0)
            for i in (-0.5, 0.0, 0.5):
                box(f"Rib{tag}{i}", (0.42, 0.04, 0.33), M["metal"], rack, (x, i, z), bevel=0)
    box("Spine", (0.08, 1.4, 0.7), M["dark"], rack, (0, 0, 0))
    for side in (-1, 1):
        rod(f"LegFront{side}", (side * 0.44, -0.3, 0.06), (side * 0.44, -0.42, 0.7), 0.04, M["metal"], root, 6)
        rod(f"LegRear{side}", (side * 0.44, 0.7, 0.06), (side * 0.44, 0.52, 0.34), 0.04, M["metal"], root, 6)
    return root


def twin5(name="Twin5"):
    """Twin 5 inch dual purpose mount in its enclosed shield."""
    root = group(name)
    lathe("Ring", [(0.6, 0.0), (0.6, 0.05), (0.54, 0.05), (0.54, 0.12)], M["dark"], root, segments=20)
    loft("Skirt", [(0.1, eight(0.36, 0.5, 0.44, -0.55, 0.52, 0.3, 0.14)),
                   (0.34, eight(0.38, 0.52, 0.45, -0.6, 0.55, 0.32, 0.14))], M["panel"], root)
    loft("Shield", [(0.34, eight(0.38, 0.52, 0.45, -0.6, 0.55, 0.32, 0.14)),
                    (0.7, eight(0.33, 0.47, 0.4, -0.5, 0.5, 0.28, 0.12)),
                    (0.84, eight(0.24, 0.34, 0.3, -0.34, 0.44, 0.2, 0.1))], M["paint"], root, bevel=0.02)
    box("Hood", (0.24, 0.3, 0.1), M["paint"], root, (0.16, -0.05, 0.9), bevel=0.02)
    box("HoodLens", (0.16, 0.015, 0.05), M["glass"], root, (0.16, -0.21, 0.9), bevel=0)
    for side in (-1, 1):
        door(f"Door{side}", root, (side * 0.505, 0.1, 0.52), 0.3, 0.34, (0, math.radians(-side * 4), 0))
        barrel = group(f"Gun{side}", (side * 0.17, -0.58, 0.5), (math.radians(-14), 0, 0), root)
        lathe(f"Bag{side}", [(0.12, -0.03), (0.1, 0.1), (0.07, 0.2)], M["black"], barrel, axis="f", segments=10)
        lathe(f"Tube{side}", [(0.056, 0.15), (0.046, 0.9), (0.06, 0.91), (0.06, 0.98), (0.036, 0.99)], M["paint"], barrel, axis="f", segments=10)
    return root


def turret16(name="Turret16", barrel_name="Barrels16", text="01"):
    """Triple 16 inch turret: sloped face, flat roof, rangefinder hoods, three guns that slide in their cradles."""
    root = group(name)
    lathe("Ring", [(1.0, 0.0), (1.0, 0.06), (0.92, 0.06), (0.92, 0.16)], M["dark"], root, segments=24)
    lathe("RingLight", [(0.925, 0.1), (0.925, 0.12)], M["glow"], root, segments=24)
    loft("Skirt", [(0.14, eight(0.6, 0.9, 0.8, -1.0, 1.0, 0.4, 0.3)),
                   (0.42, eight(0.62, 0.94, 0.82, -1.04, 1.02, 0.42, 0.3))], M["panel"], root)
    loft("Body", [(0.42, eight(0.62, 0.94, 0.82, -1.04, 1.02, 0.42, 0.3)),
                  (0.84, eight(0.54, 0.88, 0.74, -0.76, 0.94, 0.36, 0.26)),
                  (0.92, eight(0.5, 0.82, 0.7, -0.7, 0.9, 0.34, 0.24))], M["paint"], root, bevel=0.03)
    for i, x in enumerate((-0.36, 0.0, 0.36)):
        box(f"Port{i}", (0.3, 0.05, 0.3), M["black"], root, (x, -0.97, 0.56), (math.radians(-20), 0, 0), 0)
    for side in (-1, 1):  # rangefinder hoods at the rear corners
        loft(f"Hood{side}", [(0.62, rect(0.28, 0.5, 0.45, side * 0.86)), (0.84, rect(0.24, 0.44, 0.45, side * 0.86))], M["paint"], root, bevel=0.02)
        cylinder(f"HoodLens{side}", 0.07, 0.03, M["glass"], root, (side * 0.86, 0.2, 0.74), "f", 8)
        door(f"Door{side}", root, (side * 0.935, -0.1, 0.62), 0.4, 0.5, (0, math.radians(-side * 4), 0))
    for i in range(2):
        box(f"Hatch{i}", (0.34, 0.34, 0.035), M["panel"], root, (-0.3 + i * 0.6, 0.38, 0.93))
    box("Sight", (0.22, 0.3, 0.14), M["paint"], root, (0.0, 0.0, 1.0), bevel=0.03)
    cradle = group(barrel_name, (0, -0.7, 0.56), (math.radians(-4), 0, 0), root)
    for i, x in enumerate((-0.4, 0.0, 0.4)):
        lathe(f"Boot{i}", [(0.17, -0.02), (0.15, 0.12), (0.12, 0.26)], M["black"], cradle, (x, 0, 0), "f", 10)
        lathe(f"Sleeve{i}", [(0.12, 0.24), (0.12, 0.64), (0.15, 0.66), (0.15, 0.8), (0.1, 0.82)], M["metal"], cradle, (x, 0, 0), "f", 10)
        lathe(f"Tube{i}", [(0.1, 0.8), (0.085, 2.0), (0.074, 2.8), (0.088, 2.81), (0.088, 2.9), (0.05, 2.91)], M["paint"], cradle, (x, 0, 0), "f", 12)
        cylinder(f"Bore{i}", 0.05, 0.012, M["black"], cradle, (x, -2.915, 0), "f", 8)
    return root


# ---------------------------------------------------------------------------
# Battleship tower, and the carrier: flight deck, island and fighters

def tower(parent, at):
    """The heavy armoured tower of a battleship: stacked bridge levels, a director on top, mast and radar."""
    root = group("Tower", at, parent=parent)
    loft("Base", [(0.0, eight(0.3, 0.42, 0.34, -0.3, 0.38, 0.14, 0.12)), (0.4, eight(0.28, 0.38, 0.3, -0.27, 0.34, 0.12, 0.1))],
         M["paint"], root, bevel=0.02)
    loft("Bridge", [(0.4, eight(0.34, 0.42, 0.34, -0.34, 0.34, 0.12, 0.1)), (0.62, eight(0.34, 0.42, 0.34, -0.34, 0.34, 0.12, 0.1))],
         M["panel"], root, bevel=0.02)
    box("Windows", (0.86, 0.69, 0.07), M["glass"], root, (0, 0, 0.52), bevel=0)
    loft("Upper", [(0.62, eight(0.26, 0.32, 0.26, -0.24, 0.26, 0.1, 0.1)), (0.92, eight(0.22, 0.27, 0.22, -0.2, 0.22, 0.09, 0.09))],
         M["paint"], root, bevel=0.02)
    box("Director", (0.34, 0.4, 0.26), M["dark"], root, (0, -0.02, 1.05), bevel=0.04)
    box("DirectorLens", (0.2, 0.02, 0.07), M["glass"], root, (0, -0.225, 1.08), bevel=0)
    rod("RangeBar", (-0.5, -0.02, 1.05), (0.5, -0.02, 1.05), 0.03, M["metal"], root, 6)
    for side in (-1, 1):
        cylinder(f"RangeEnd{side}", 0.06, 0.1, M["white"], root, (side * 0.5, -0.02, 1.05), "x", 8)
        box(f"Wing{side}", (0.26, 0.5, 0.05), M["panel"], root, (side * 0.44, 0.0, 0.5))
    rod("Pole", (0, 0.02, 1.18), (0, 0.04, 1.7), 0.02, M["metal"], root, 6)
    rod("Yard", (-0.36, 0.04, 1.45), (0.36, 0.04, 1.45), 0.016, M["metal"], root, 5)
    radar = group("Radar", (0, 0.02, 1.2), (0, 0, math.radians(16)), root)
    cylinder("Pivot", 0.04, 0.12, M["dark"], radar, (0, 0, 0.02), segments=8)
    box("Antenna", (0.76, 0.07, 0.15), M["paint"], radar, (0, 0, 0.12), bevel=0.02)
    return root


def f18(name="Fighter"):
    """Twin tailed carrier fighter on its wheels. Origin under the middle, nose towards -Y."""
    root = group(name)

    def section(y, half, low, high):
        return (y, [(-half * 0.6, low), (half * 0.6, low), (half, low + (high - low) * 0.35), (half, high - (high - low) * 0.2),
                    (half * 0.6, high), (-half * 0.6, high), (-half, high - (high - low) * 0.2), (-half, low + (high - low) * 0.35)])

    sections = [section(-0.62, 0.012, 0.2, 0.25), section(-0.4, 0.06, 0.17, 0.3), section(-0.18, 0.1, 0.14, 0.34),
                section(0.22, 0.12, 0.12, 0.33), section(0.58, 0.1, 0.13, 0.3)]
    n = 8
    verts = [(x, y, z) for y, outline in sections for x, z in outline]
    faces = [list(range(n)), list(range((len(sections) - 1) * n, len(sections) * n))[::-1]]
    for s_ in range(len(sections) - 1):
        for i in range(n):
            a, b = s_ * n + i, s_ * n + (i + 1) % n
            faces.append([a, b, b + n, a + n])
    mesh("Fuselage", verts, faces, M["paint"], root, bevel=0.01)
    box("Canopy", (0.1, 0.24, 0.07), M["glass"], root, (0, -0.2, 0.37), (math.radians(-6), 0, 0), 0.02)
    for side in (-1, 1):
        prism(f"Wing{side}", [(side * 0.1, -0.12), (side * 0.52, 0.22), (side * 0.52, 0.34), (side * 0.1, 0.4)][::side],
              [(side * 0.1, -0.12), (side * 0.52, 0.22), (side * 0.52, 0.34), (side * 0.1, 0.4)][::side], 0.22, 0.24, M["paint"], root)
        box(f"Intake{side}", (0.07, 0.3, 0.1), M["dark"], root, (side * 0.13, -0.12, 0.22), bevel=0.01)
        box(f"Tail{side}", (0.012, 0.22, 0.3), M["paint"], root, (side * 0.1, 0.46, 0.44), (0, 0, math.radians(side * -18)), 0)
        box(f"Stab{side}", (0.2, 0.16, 0.015), M["panel"], root, (side * 0.2, 0.56, 0.24), bevel=0)
        cylinder(f"Nozzle{side}", 0.045, 0.06, M["black"], root, (side * 0.06, 0.61, 0.23), "y", 8)
        rod(f"Gear{side}", (side * 0.1, -0.02, 0.17), (side * 0.15, -0.02, 0.07), 0.015, M["metal"], root, 5)
        cylinder(f"Wheel{side}", 0.04, 0.03, M["black"], root, (side * 0.15, -0.02, 0.05), "x", 8)
        cylinder(f"Missile{side}", 0.022, 0.4, M["white"], root, (side * 0.52, 0.2, 0.19), "y", 6)
    cylinder("NoseWheel", 0.03, 0.025, M["black"], root, (0, -0.44, 0.04), "x", 8)
    rod("NoseGear", (0, -0.44, 0.17), (0, -0.44, 0.05), 0.012, M["metal"], root, 5)
    return root


def _fuselage(name, sections, mat, root):
    """A closed body lofted through (y, half width, low, high) sections, nose towards -Y."""
    outlines = []
    for y, half, low, high in sections:
        rise = high - low
        outlines.append((y, [(-half * 0.6, low), (half * 0.6, low), (half, low + rise * 0.35), (half, high - rise * 0.2),
                             (half * 0.6, high), (-half * 0.6, high), (-half, high - rise * 0.2), (-half, low + rise * 0.35)]))
    n = 8
    verts = [(x, y, z) for y, outline in outlines for x, z in outline]
    faces = [list(range(n)), list(range((len(outlines) - 1) * n, len(outlines) * n))[::-1]]
    for k in range(len(outlines) - 1):
        for i in range(n):
            a, b = k * n + i, k * n + (i + 1) % n
            faces.append([a, b, b + n, a + n])
    return mesh(name, verts, faces, mat, root, bevel=0.01)


def _wings(root, outline, z, mat, thick=0.025):
    for side in (-1, 1):
        points = [(side * x, y) for x, y in outline]
        prism(f"Wing{side}", points[::side], points[::side], z, z + thick, mat, root)


def _missile(name, root, at, length, radius=0.03):
    cylinder(name, radius, length, M["white"], root, at, "y", 6)
    cylinder(name + "Tip", radius * 0.8, length * 0.14, M["red"], root, (at[0], at[1] - length * 0.55, at[2]), "y", 6)


def fighter(name="Fighter"):
    """Interceptor in flight: long nose, swept wings, twin canted tails, air-to-air missiles. About 2 long."""
    root = group(name)
    _fuselage("Body", [(-1.0, 0.01, 0.2, 0.24), (-0.8, 0.06, 0.17, 0.3), (-0.5, 0.11, 0.13, 0.36), (0.0, 0.14, 0.12, 0.38),
                       (0.6, 0.12, 0.14, 0.34), (1.0, 0.1, 0.16, 0.3)], M["paint"], root)
    box("Canopy", (0.11, 0.44, 0.08), M["glass"], root, (0, -0.42, 0.4), (math.radians(-5), 0, 0), 0.02)
    _wings(root, [(0.12, -0.15), (0.9, 0.38), (0.9, 0.55), (0.12, 0.6)], 0.25, M["paint"])
    for side in (-1, 1):
        box(f"Intake{side}", (0.1, 0.5, 0.15), M["dark"], root, (side * 0.19, -0.2, 0.22), bevel=0.02)
        box(f"Tail{side}", (0.018, 0.34, 0.46), M["paint"], root, (side * 0.14, 0.78, 0.5), (0, 0, math.radians(-side * 14)), 0)
        box(f"Stab{side}", (0.32, 0.2, 0.02), M["panel"], root, (side * 0.3, 0.93, 0.25), bevel=0)
        cylinder(f"Nozzle{side}", 0.07, 0.1, M["black"], root, (side * 0.08, 1.02, 0.24), "y", 8)
        _missile(f"Rail{side}", root, (side * 0.9, 0.46, 0.24), 0.36, 0.025)
        _missile(f"MissileA{side}", root, (side * 0.15, -0.1, 0.11), 0.6)
        _missile(f"MissileB{side}", root, (side * 0.15, 0.25, 0.11), 0.6)
    return root


def attacker(name="Attacker"):
    """Strike aircraft in flight: blunt nose, broad straight wings, one tall tail, bombs under the wings. About 1.8 long."""
    root = group(name)
    _fuselage("Body", [(-0.85, 0.03, 0.2, 0.3), (-0.65, 0.13, 0.15, 0.42), (-0.2, 0.17, 0.12, 0.44), (0.4, 0.15, 0.14, 0.4),
                       (0.9, 0.08, 0.18, 0.34)], M["paint"], root)
    box("Canopy", (0.2, 0.42, 0.09), M["glass"], root, (0, -0.35, 0.47), (math.radians(-4), 0, 0), 0.025)
    lathe("Probe", [(0.012, -0.05), (0.012, 0.18)], M["dark"], root, (0, -0.84, 0.26), "f", 6)
    _wings(root, [(0.15, -0.12), (1.05, 0.12), (1.05, 0.34), (0.15, 0.42)], 0.3, M["paint"], 0.035)
    box("Fin", (0.025, 0.36, 0.52), M["paint"], root, (0, 0.74, 0.58), (math.radians(-10), 0, 0), 0)
    for side in (-1, 1):
        box(f"Intake{side}", (0.1, 0.34, 0.16), M["dark"], root, (side * 0.19, -0.3, 0.3), bevel=0.02)
        box(f"Stab{side}", (0.34, 0.2, 0.025), M["panel"], root, (side * 0.26, 0.85, 0.3), bevel=0)
        cylinder(f"Nozzle{side}", 0.06, 0.08, M["black"], root, (side * 0.06, 0.95, 0.25), "y", 8)
        for k, x in enumerate((0.38, 0.66, 0.92)):
            at = (side * x, 0.12, 0.2)
            cylinder(f"Bomb{side}{k}", 0.05, 0.46, M["dark"], root, at, "y", 8)
            cylinder(f"BombTail{side}{k}", 0.058, 0.08, M["yellow"], root, (at[0], 0.34, at[2]), "y", 6)
            rod(f"Pylon{side}{k}", (at[0], 0.12, 0.28), at, 0.014, M["metal"], root, 4)
    return root



def flight_deck(name="CarrierDeck"):
    """Angled flight deck with island, catapult tracks and wires. Origin in the middle of the deck surface;
    the bow is towards -Y and the island rides the right (-X) edge."""
    root = group(name)
    half_w, half_l = 1.25, 2.7
    loft("Deck", [(-0.12, [(-half_w, -half_l + 0.35), (-half_w + 0.3, -half_l), (half_w - 0.3, -half_l), (half_w, -half_l + 0.35),
                          (half_w, half_l), (-half_w, half_l)]),
                  (0.0, [(-half_w, -half_l + 0.35), (-half_w + 0.3, -half_l), (half_w - 0.3, -half_l), (half_w, -half_l + 0.35),
                         (half_w, half_l), (-half_w, half_l)])], M["deck"], root, bevel=0.012)
    loft("Under", [(-0.5, [(-0.9, -half_l + 0.5), (-0.5, -half_l + 0.1), (0.5, -half_l + 0.1), (0.9, -half_l + 0.5), (0.95, half_l - 0.3), (-0.95, half_l - 0.3)]),
                   (-0.12, [(-1.1, -half_l + 0.4), (-0.8, -half_l), (0.8, -half_l), (1.1, -half_l + 0.4), (half_w, half_l), (-half_w, half_l)])],
         M["hull"], root, bevel=0.02)
    box("Belt", (2.0, 5.0, 0.07), M["red"], root, (0, 0, -0.48), bevel=0)
    # markings: centre line, angled landing area, catapult tracks, wires, elevator outlines
    box("LineCentre", (0.045, 4.3, 0.008), M["white"], root, (0.2, -0.2, 0.004), bevel=0)
    for k, x in enumerate((-0.74, 0.74)):
        box(f"LineEdge{k}", (0.04, 4.6, 0.008), M["yellow"], root, (x, 0.05, 0.004), (0, 0, 0), 0)
    for k, (x, y, turn) in enumerate(((0.5, 1.0, 0.16), (0.78, 1.0, 0.16))):
        box(f"Angled{k}", (0.04, 3.2, 0.008), M["white"], root, (x - 0.28 - k * 0.0, y, 0.004), (0, 0, turn), 0)
    for k, x in enumerate((-0.28, 0.28)):
        box(f"Track{k}", (0.05, 2.2, 0.012), M["dark"], root, (x, -1.55, 0.007), bevel=0)
        box(f"Shuttle{k}", (0.1, 0.14, 0.02), M["metal"], root, (x, -2.0, 0.012), bevel=0)
    for k in range(4):
        box(f"Wire{k}", (2.3, 0.025, 0.012), M["black"], root, (0, 1.65 - k * 0.2, 0.007), bevel=0)
    for k, (y, w) in enumerate(((-0.3, 1.0), (1.55, 0.9))):
        for side in (-1, 1):
            box(f"Lift{k}{side}", (0.03, 0.9, 0.008), M["yellow"], root, (0.45 + side * w / 2, y, 0.004), bevel=0)
    box("Blast", (0.86, 0.06, 0.34), M["panel"], root, (0.3, -1.1, 0.14), (math.radians(-35), 0, 0), 0.01)
    # the island on the right edge: base, bridge, upper levels, stack and the masts
    isle = group("Island", (-0.93, 0.2, 0.0), parent=root)
    loft("IslandBase", [(0.0, rect(0.58, 1.46)), (0.55, rect(0.5, 1.3, 0.02))], M["paint"], isle, bevel=0.02)
    loft("IslandBridge", [(0.55, rect(0.62, 1.1, -0.1)), (0.82, rect(0.5, 0.86, -0.1))], M["panel"], isle, bevel=0.02)
    box("IslandGlass", (0.64, 0.9, 0.06), M["glass"], isle, (0, -0.1, 0.68), bevel=0)
    loft("IslandTop", [(0.82, rect(0.42, 0.56, -0.05)), (1.05, rect(0.34, 0.42, -0.05))], M["paint"], isle, bevel=0.02)
    loft("Stack", [(0.55, rect(0.34, 0.34, 0.45)), (1.0, rect(0.28, 0.3, 0.45))], M["paint"], isle, bevel=0.02)
    box("StackCap", (0.3, 0.32, 0.05), M["black"], isle, (0, 0.45, 1.02), bevel=0)
    box("Panel48", (0.46, 0.07, 0.46), M["panel"], isle, (0, -0.28, 1.34), bevel=0.01)  # fixed flat radar
    box("Panel48Back", (0.4, 0.04, 0.4), M["dark"], isle, (0, -0.22, 1.34), bevel=0)
    rod("Mast", (0, 0.0, 1.05), (0, 0.04, 1.85), 0.025, M["metal"], isle, 6)
    rod("Yard", (-0.36, 0.04, 1.62), (0.36, 0.04, 1.62), 0.016, M["metal"], isle, 5)
    lathe("Dome", [(0.09, 0.0), (0.11, 0.06), (0.09, 0.16), (0.0, 0.22)], M["white"], isle, (0.22, 0.02, 1.05), segments=10)
    radar = group("Radar", (0, 0.04, 1.72), (0, 0, math.radians(18)), isle)
    cylinder("Pivot", 0.04, 0.12, M["dark"], radar, (0, 0, 0.0), segments=8)
    box("Antenna", (0.74, 0.06, 0.2), M["paint"], radar, (0, 0, 0.12), bevel=0.02)
    box("AntennaBack", (0.68, 0.03, 0.14), M["dark"], radar, (0, 0.045, 0.12), bevel=0)
    number("IslandNumber", "03", isle, (-0.26, 0.0, 0.3), (math.pi / 2, 0, -math.pi / 2), 0.3)
    return root

# ---------------------------------------------------------------------------
# Harness, arms, and the plain mannequin that shows size and fit

def harness():
    root = group("Harness")
    box("BeltFront", (2.12, 0.1, 0.2), M["dark"], root, (0, -0.52, 2.5))
    box("BeltBack", (2.12, 0.18, 0.28), M["dark"], root, (0, 0.55, 2.52))
    for side in (-1, 1):
        box(f"BeltSide{side}", (0.12, 1.14, 0.22), M["dark"], root, (side * 1.05, 0, 2.5))
        box(f"Pouch{side}", (0.14, 0.3, 0.24), M["panel"], root, (side * 1.11, -0.22, 2.48), bevel=0.03)
    box("Buckle", (0.32, 0.06, 0.28), M["metal"], root, (0, -0.59, 2.5))
    box("BuckleLight", (0.12, 0.025, 0.12), M["glow"], root, (0, -0.63, 2.5), (0, math.pi / 4, 0))
    box("BackPlate", (1.1, 0.16, 1.2), M["dark"], root, (0, 0.6, 3.0), bevel=0.05)
    return root


def arm(name, points, parent, thick=0.16):
    """A jointed hydraulic arm through the given points."""
    points = [Vector(p) for p in points]
    for i, point in enumerate(points):
        cylinder(f"{name}Joint{i}", thick * 0.82, thick * 1.35, M["dark"], parent, point, "f", 12)
        cylinder(f"{name}Pin{i}", thick * 0.32, thick * 1.6, M["metal"], parent, point, "f", 8)
        cylinder(f"{name}Led{i}", thick * 0.16, thick * 1.64, M["glow"], parent, point, "f", 8)
    for i in range(len(points) - 1):
        a, b = points[i], points[i + 1]
        beam(f"{name}Beam{i}", a, b, thick * 0.75, thick, M["panel"], parent, 0.025)
        way = (b - a).normalized()
        off = way.cross(Vector((0, 1, 0)))
        off = (off if off.length > 0.1 else Vector((1, 0, 0))).normalized() * thick * 0.95
        start_at, end_at = a + way * 0.12 + off, b - way * 0.12 + off
        middle = start_at.lerp(end_at, 0.55)
        rod(f"{name}Cylinder{i}", start_at, middle, thick * 0.24, M["dark"], parent, 8)
        rod(f"{name}Piston{i}", middle, end_at, thick * 0.13, M["white"], parent, 8)


def mannequin():
    global light
    was, light = light, False
    skin = material("Skin", (232, 196, 172), 0.7, 0)
    cloth = material("Cloth", (236, 238, 242), 0.8, 0)
    navy = material("Navy", (34, 48, 86), 0.8, 0)
    hair = material("Hair", (196, 204, 222), 0.6, 0)
    girl = group("Mannequin")
    # the R15 parts the game builds every captain from: arms out to 2 studs, legs out to 1
    for side in (-1, 1):
        box(f"Leg{side}", (0.98, 0.96, 1.6), skin, girl, (side * 0.5, 0, 1.2), bevel=0.14)
        box(f"Boot{side}", (1.02, 1.04, 0.92), navy, girl, (side * 0.5, -0.02, 0.46), bevel=0.14)
        box(f"Arm{side}", (0.98, 0.98, 1.85), cloth, girl, (side * 1.5, 0, 3.02), bevel=0.18)
        box(f"Hand{side}", (0.96, 0.96, 0.3), skin, girl, (side * 1.5, 0, 1.95), bevel=0.1)
        box(f"Eye{side}", (0.17, 0.02, 0.22), navy, girl, (side * 0.26, -0.61, 4.62), bevel=0.06)
    prism("Skirt", rect(2.12, 1.14), rect(2.0, 1.02), 1.95, 2.42, navy, girl, bevel=0.1)
    box("Torso", (1.98, 0.98, 1.6), cloth, girl, (0, 0, 3.2), bevel=0.14)
    box("Head", (1.2, 1.2, 1.2), skin, girl, (0, 0, 4.6), bevel=0.2)
    box("HairTop", (1.34, 1.3, 0.5), hair, girl, (0, 0.04, 5.07), bevel=0.22)
    box("HairBack", (1.3, 0.3, 1.2), hair, girl, (0, 0.6, 4.45), bevel=0.14)
    light = was
    return girl


def boot_rudders():
    for side, tag in ((-1, "Right"), (1, "Left")):
        root = group("Rudder" + tag)
        outline = [(0.1, 0.78), (0.62, 1.02), (0.55, 0.62), (0.4, 0.14), (0.14, 0.14)]
        n = len(outline)
        x = side * 1.08  # just outside the boot
        verts = [(x - 0.03, y, z) for y, z in outline] + [(x + 0.03, y, z) for y, z in outline]
        faces = [list(range(n - 1, -1, -1)), list(range(n, 2 * n))]
        faces += [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
        mesh(f"Rudder{side}", verts, faces, M["red"], root, bevel=0.012)
        box(f"RudderRoot{side}", (0.13, 0.3, 0.46), M["dark"], root, (side * 1.06, 0.22, 0.46), bevel=0.035)


# ---------------------------------------------------------------------------
# Sea, light and cameras for the pictures

def camera(name, position, target, lens=60, ortho=None):
    data = bpy.data.cameras.new(name)
    data.lens = lens
    if ortho:
        data.type, data.ortho_scale = "ORTHO", ortho
    way = Vector(target) - Vector(position)
    return link(name, data, at=position, rot=way.to_track_quat("-Z", "Y").to_euler())


def studio(cameras):
    sea = material("Sea", (46, 112, 158), 0.55, 0.0)
    mesh("Sea", [(-60, -60, 0), (60, -60, 0), (60, 60, 0), (-60, 60, 0)], [[0, 1, 2, 3]], sea)
    world = bpy.data.worlds.get("AN_Sky") or bpy.data.worlds.new("AN_Sky")
    world.use_nodes = True
    background = world.node_tree.nodes.get("Background")
    background.inputs["Color"].default_value = (linear(196), linear(212), linear(228), 1)
    background.inputs["Strength"].default_value = 0.72
    scene.world = world
    for name, energy, x, z, colour in (("SunKey", 3.0, 48, -35, (1, 0.98, 0.95)), ("SunFill", 1.1, 62, 140, (0.82, 0.9, 1.0))):
        light = bpy.data.lights.new(name, "SUN")
        light.energy, light.color, light.angle = energy, colour, math.radians(3)
        link(name, light, rot=(math.radians(x), 0, math.radians(z)))
    made = [camera(name, *args) for name, args in cameras.items()]
    scene.camera = made[0]
    scene.render.resolution_x, scene.render.resolution_y = 1280, 960
    scene.view_settings.view_transform = "Standard"


def report():
    """Object and triangle count of everything but the sea and the mannequin."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    skip = {"Sea"}
    for item in scene.collection.all_objects:
        if item.name.startswith("Mannequin"):
            skip.update(child.name for child in item.children_recursive)
    triangles = 0
    for item in scene.collection.all_objects:
        if item.type == "MESH" and item.name not in skip:
            evaluated = item.evaluated_get(depsgraph)
            data = evaluated.to_mesh()
            data.calc_loop_triangles()
            triangles += len(data.loop_triangles)
            evaluated.to_mesh_clear()
    return {"objects": len(scene.collection.all_objects), "triangles": triangles}
