import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

f.begin('Dawnbreaker','17',(250,185,47))
deck=f.runway(7.4,2,.13)
for i in range(8):
    jet=p.f18('Fighter') if i<4 else p.attacker('Strike')
    jet.parent=deck
    jet.location=(-.12,3.01-i*.86,.06)
    jet.scale=(.55,)*3
mount(p.box_launcher(),-3.1,-.54,1.84,1.2)
mount(p.phalanx(),-2.59,.73,3.47,1.03)
f.finish()
