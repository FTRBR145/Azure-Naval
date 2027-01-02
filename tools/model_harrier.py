import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

f.begin('Harrier','18',(32,191,159),'cruiser')
for s,t in ((-1,''),(1,'L')):
    pad=mount(p.group('Helipad'+t),s*3.03,1.14,3.38)
    p.box('Hangar',(1.58,1.88,.81),M['paint'],pad,(0,0,-.45))
    p.box('Shutter',(1.26,.04,.68),M['deck'],pad,(0,-.95,-.45))
    for j in range(4):
        p.box('Slat',(1.21,.04,.025),M['metal'],pad,(0,-.98,-.25-j*.13),bevel=0)
    p.box('Pad',(2.03,2.4,.1),M['deck'],pad)
    p.box('Edge',(2,.06,.09),f.stripe,pad,(0,-1.2,0))
    p.lathe('LandingCircle',[(.77,.06),(.81,.06)],M['white'],pad,segments=24)
    heli=p.helicopter('Helicopter'+t)
    heli.parent=pad
    heli.location=(0,-.18,.06)
    heli.rotation_euler.z=s*.35
    heli.scale=(.93,)*3
    if t:
        for key in ('MainRotor','TailRotor'):
            bpy.data.objects[key+'.001'].name=key+'L'
mount(p.gun(text='18'),-2.84,-.42,1.6,.72)
f.finish()
