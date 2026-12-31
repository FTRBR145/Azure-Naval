"""Pictures of a rigging .blend, without touching any open Blender window:
    blender -b assets/models/destroyer.blend -P tools/render_rigging.py -- <output folder> [camera ... | parts]

"parts" renders every piece named in the scene's "catalog" property on its own.
"""
import os
import sys

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
folder, wanted = args[0], args[1:] or ["CamBack", "CamFront", "CamTop", "CamSide"]
scene = bpy.data.scenes.get(os.environ.get("AN_SCENE", "")) or next(s for s in bpy.data.scenes if s.name.startswith("AN_"))


def shoot(name):
    scene.render.filepath = f"{folder}/{name}.png"
    bpy.ops.render.render(write_still=True, scene=scene.name)


for name in wanted:
    if name != "parts":
        scene.camera = scene.objects[name]
        shoot(name)
        continue
    scene.view_layers[0].update()
    data = bpy.data.cameras.new("PartCamera")
    data.type = "ORTHO"
    camera = bpy.data.objects.new("PartCamera", data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.resolution_x, scene.render.resolution_y = 800, 600
    way = Vector((-1.0, -1.25, 0.8)).normalized()
    camera.rotation_euler = (-way).to_track_quat("-Z", "Y").to_euler()
    # names, not objects: rendering can leave the collection's object list stale
    everything = [o.name for o in scene.collection.all_objects if o.type in ("MESH", "FONT")]
    for piece in scene["catalog"].split(","):
        root = scene.objects[piece]
        shown = {root, *root.children_recursive}
        names = {o.name for o in shown}
        for name_of in everything:
            scene.objects[name_of].hide_render = name_of not in names
        corners = [item.matrix_world @ Vector(c) for item in shown if item.type in ("MESH", "FONT") for c in item.bound_box]
        middle = Vector((min(c[i] for c in corners) + max(c[i] for c in corners) for i in range(3))) / 2
        camera.location = middle + way * 30
        turn = camera.rotation_euler.to_matrix()
        right, up = turn @ Vector((1, 0, 0)), turn @ Vector((0, 1, 0))
        wide = 2 * max(abs((c - middle).dot(right)) for c in corners)
        tall = 2 * max(abs((c - middle).dot(up)) for c in corners)
        data.ortho_scale = max(wide, tall * 4 / 3) * 1.14
        shoot("part_" + piece)
