import os, sys
sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M

f.begin('Hailstorm','09',(32,174,202))
for s,t in ((-1,''),(1,'L')):
    twin=f.mount(p.twin5('Gun'+t),s*2.55,.2,3.75,.89)
    pivot=p.group('GunBarrel'+t,(0,-.58,.5),parent=twin)
    for obj in list(twin.children):
        if obj.name.startswith('Gun-') or obj.name.startswith('Gun1'):
            obj.parent=pivot
            obj.location-=pivot.location
    p.box('Band',(.69,.035,.085),f.stripe,twin,(0,-.586,.36),bevel=0)
    f.mount(p.autocannon('Autocannon'+t),s*2.82,-.45,1.87,.88)
f.finish()
