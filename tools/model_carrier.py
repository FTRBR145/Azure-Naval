"""The Carrier rigging, built in Blender from the pieces in naval_parts.py.

    python tools/blender_send.py tools/model_carrier.py        (open Blender with the MCP add-on)

A Nimitz style carrier: the flight deck with island, two fighters and a helicopter carried out on her left,
a small automatic gun, the sea sparrow box launcher, rolling airframe launcher, close-in gun and torpedo tubes.
"""
import importlib
import os
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import naval_parts as parts

importlib.reload(parts)
scene = parts.start("AN_Carrier")


def place(item, at, scale=1.0, turn=0.0):
    item.location = at
    item.scale = (scale, scale, scale)
    item.rotation_euler.z = turn
    return item


place(parts.gun(), (-2.95, -0.25, 2.0), 0.66)
place(parts.box_launcher(), (-2.95, 1.2, 2.3), 0.78)
place(parts.phalanx(), (-2.25, 1.0, 3.5), 0.82)
place(parts.searam(), (2.25, 1.0, 3.5), 0.82)
for side, name in ((-1, "TorpedoRight"), (1, "TorpedoLeft")):
    place(parts.torpedo_triple(name), (side * 1.52, -0.4, 1.0), 0.82)
deck = place(parts.flight_deck(), (3.75, -0.6, 2.1))
for at, turn in (((0.35, -1.75, 0.0), 0.0), ((0.35, -0.55, 0.0), 0.0)):
    plane = parts.f18("Fighter")
    plane.parent = deck
    place(plane, at, 1.0, turn)
heli = parts.helicopter()
heli.parent = deck
place(heli, (0.28, 1.72, 0.0), 0.8)

harness = parts.harness()
for side, tag in ((-1, "Right"), (1, "Left")):
    elbow = (side * 1.85, 0.9, 1.98)
    hand = (-2.95, -0.2, 1.95) if side < 0 else (3.0, -0.6, 1.5)
    parts.arm(tag + "Main", [(side * 0.55, 0.7, 2.6), elbow, hand], harness, 0.19)
    parts.arm(tag + "Rear", [elbow, (-3.0, 1.22, 2.22) if side < 0 else (3.2, 1.3, 1.55)], harness, 0.14)
    parts.arm(tag + "Defence", [(side * 0.55, 0.7, 3.25), (side * 1.6, 1.12, 3.22), (side * 2.25, 1.0, 3.42)], harness, 0.15)
    parts.arm(tag + "Torpedo", [(side * 1.05, 0.05, 2.42), (side * 1.36, -0.2, 1.8), (side * 1.52, -0.4, 0.96)], harness, 0.1)

parts.mannequin()
parts.boot_rudders()
parts.studio({
    "CamBack": ((8.8, 13.4, 9.6), (0.6, 0.2, 2.5)),
    "CamFront": ((-9.4, -12.8, 7.6), (0.6, -0.2, 2.65)),
    "CamTop": ((0.6, 0.3, 30.0), (0.6, 0.301, 0.0), 60, 12.0),
    "CamSide": ((-22.0, 0.3, 2.7), (0.0, 0.3, 2.7), 60, 9.0),
})
scene["catalog"] = ",".join(("Gun", "BoxLauncher", "Phalanx", "SeaRam", "TorpedoLeft", "CarrierDeck"))
scene["smoke"] = "FlightDeck"
scene["funnel"] = (2.82, 0.05, 3.15)
result = parts.report()
