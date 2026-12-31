"""The air wing of the carrier, built in Blender: interceptor, strike aircraft, attack helicopter.

    python tools/blender_send.py tools/model_aircraft.py
"""
import importlib
import os
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import naval_parts as parts

importlib.reload(parts)
scene = parts.start("AN_Aircraft")
fighter = parts.fighter()
fighter.location = (-3.0, 0, 1.0)
attacker = parts.attacker()
attacker.location = (0.0, 0, 1.0)
heli = parts.helicopter()
heli.location = (3.0, 0, 1.0)
heli.scale = (1.6, 1.6, 1.6)
parts.studio({
    "CamBack": ((9.0, 7.0, 6.5), (0.0, 0.0, 1.3)),
    "CamFront": ((-8.0, -9.0, 5.0), (0.0, 0.0, 1.3)),
    "CamTop": ((0.0, 0.0, 12.0), (0.0, 0.001, 0.0), 60, 9.0),
})
scene["catalog"] = "Fighter,Attacker,Helicopter"
result = parts.report()
