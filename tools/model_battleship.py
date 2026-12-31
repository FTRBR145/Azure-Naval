"""The Battleship rigging, built in Blender from the pieces in naval_parts.py.

    python tools/blender_send.py tools/model_battleship.py        (open Blender with the MCP add-on)

An Iowa style battleship: a triple 16 inch turret on each side, a twin 5 inch mount, the armoured box
launcher, two close-in guns, torpedo tubes, and a stern with the heavy tower, two stacks and the helicopter.
"""
import importlib
import os
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import naval_parts as parts

importlib.reload(parts)
scene = parts.start("AN_Battleship")


def place(item, at, scale=1.0, turn=0.0):
    item.location = at
    item.scale = (scale, scale, scale)
    item.rotation_euler.z = turn
    return item


place(parts.turret16("Turret16R", "Barrels16R", "01"), (-3.4, -0.15, 1.8), 0.86)
place(parts.twin5(), (-3.1, 2.0, 1.95), 0.9)
place(parts.phalanx(), (-2.25, 1.0, 3.5), 0.82)
place(parts.turret16("Turret16L", "Barrels16L", "02"), (3.4, -0.15, 1.8), 0.86)
place(parts.abl(), (3.05, 1.95, 1.75), 0.9)
place(parts.phalanx("PhalanxL"), (2.25, 1.0, 3.5), 0.82)
for side, name in ((-1, "TorpedoRight"), (1, "TorpedoLeft")):
    place(parts.torpedo_triple(name), (side * 1.52, -0.4, 1.0), 0.82)
stern = place(parts.stern(variant="battleship"), (0, 0.72, 1.72))
heli = parts.helicopter()
heli.parent = stern
place(heli, (0, 1.6, 0.03), 0.86)
for side, name in ((-1, "DecoyRight"), (1, "DecoyLeft")):
    pod = parts.decoy(name)
    pod.parent = stern
    place(pod, (side * 0.86, 0.3, 0.84), 0.85, side * 0.25)

harness = parts.harness()
for side, tag in ((-1, "Right"), (1, "Left")):
    elbow = (side * 1.85, 0.9, 1.98)
    parts.arm(tag + "Main", [(side * 0.55, 0.7, 2.6), elbow, (side * 3.0, -0.1, 1.9)], harness, 0.19)
    parts.arm(tag + "Rear", [elbow, (side * 3.1, 2.0 if side < 0 else 1.95, 2.05 if side < 0 else 1.85)], harness, 0.14)
    parts.arm(tag + "Defence", [(side * 0.55, 0.7, 3.25), (side * 1.6, 1.12, 3.22), (side * 2.25, 1.0, 3.42)], harness, 0.15)
    parts.arm(tag + "Torpedo", [(side * 1.05, 0.05, 2.42), (side * 1.36, -0.2, 1.8), (side * 1.52, -0.4, 0.96)], harness, 0.1)

parts.mannequin()
parts.boot_rudders()
parts.studio({
    "CamBack": ((8.2, 13.4, 9.6), (0.0, 0.55, 2.5)),
    "CamFront": ((-9.4, -12.8, 7.6), (0.0, 0.1, 2.65)),
    "CamTop": ((0.0, 0.3, 30.0), (0.0, 0.301, 0.0), 60, 10.4),
    "CamSide": ((-22.0, 0.3, 2.7), (0.0, 0.3, 2.7), 60, 9.0),
})
scene["catalog"] = ",".join(("Turret16R", "Twin5", "Abl", "Phalanx", "TorpedoLeft", "Stern"))
scene["funnel"] = (0, 1.62, 3.82)
result = parts.report()
