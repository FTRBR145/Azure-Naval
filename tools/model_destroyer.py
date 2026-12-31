"""The Destroyer rigging, built in Blender from the pieces in naval_parts.py.

    python tools/blender_send.py tools/model_destroyer.py        (open Blender with the MCP add-on)

She wears the equipment of one modern destroyer on jointed arms, everything that fires points
forward, and the stern with hangar and flight deck rides behind her.
"""
import importlib
import os
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import naval_parts as parts

importlib.reload(parts)
scene = parts.start("AN_Destroyer")


def place(item, at, scale=1.0, turn=0.0):
    item.location = at
    item.scale = (scale, scale, scale)
    item.rotation_euler.z = turn
    return item


# right side: the one main gun, the box launcher behind it, point defence behind the shoulder
place(parts.gun(), (-2.95, -0.25, 2.08))
place(parts.box_launcher(), (-2.95, 1.2, 2.3), 0.78)
place(parts.phalanx(), (-2.25, 1.0, 3.5), 0.82)
# left side: missile canisters, the autocannon behind them, the second point defence
place(parts.harpoon(), (2.85, -0.45, 1.62))
place(parts.autocannon(), (2.95, 1.3, 2.62), 0.92)
place(parts.searam(), (2.25, 1.0, 3.5), 0.82)
# torpedo tubes beside each thigh, the stern behind her with the helicopter and decoy launchers
for side, name in ((-1, "TorpedoRight"), (1, "TorpedoLeft")):
    place(parts.torpedo_triple(name), (side * 1.52, -0.4, 1.0), 0.82)
stern = place(parts.stern(), (0, 0.72, 1.72))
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
    hand = (-2.95, -0.2, 1.98) if side < 0 else (2.85, -0.2, 1.56)
    parts.arm(tag + "Main", [(side * 0.55, 0.7, 2.6), elbow, hand], harness, 0.19)
    parts.arm(tag + "Rear", [elbow, (side * 3.0, 1.22, 2.22 if side < 0 else 2.55)], harness, 0.14)
    parts.arm(tag + "Defence", [(side * 0.55, 0.7, 3.25), (side * 1.6, 1.12, 3.22), (side * 2.25, 1.0, 3.42)], harness, 0.15)
    parts.arm(tag + "Torpedo", [(side * 1.05, 0.05, 2.42), (side * 1.36, -0.2, 1.8), (side * 1.52, -0.4, 0.96)], harness, 0.1)

parts.mannequin()
parts.boot_rudders()
parts.studio({
    "CamBack": ((7.6, 13.4, 9.6), (0.0, 0.55, 2.5)),
    "CamFront": ((-8.4, -12.8, 7.6), (0.0, 0.1, 2.65)),
    "CamTop": ((0.0, 0.3, 30.0), (0.0, 0.301, 0.0), 60, 8.8),
    "CamSide": ((-22.0, 0.3, 2.7), (0.0, 0.3, 2.7), 60, 9.0),
})
scene["catalog"] = ",".join(("Gun", "Harpoon", "Phalanx", "SeaRam", "BoxLauncher", "Autocannon", "TorpedoLeft", "Stern"))
result = parts.report()
