import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

f.begin('Thunderhead','22',(24,157,136),'cruiser')
for s,t in ((-1,''),(1,'L')):
    turret=mount(p.twin5('Gun'+t),s*3.14,-.38,2.11,1.67)
    pivot=p.group('GunBarrel'+t,(0,-.58,.5),parent=turret)
    for obj in list(turret.children):
        if obj.name in ('Gun-1','Gun1','Gun-1.001','Gun1.001'):
            obj.parent=pivot
            obj.location-=pivot.location
            obj.scale=(1.29,1.93,1.29)
    p.box('Band',(.76,.035,.095),f.stripe,turret,(0,-.589,.36),bevel=0)
    p.box('Director',(.62,.29,.14),M['dark'],turret,(0,.26,.91))
    p.box('Optics',(.47,.024,.064),M['glow'],turret,(0,.11,.91),bevel=0)
f.finish()
