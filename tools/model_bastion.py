import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

f.begin('Bastion','05',(192,53,52),'battleship')
bpy.data.objects['Tower'].scale.z=.71
for s,t in ((-1,''),(1,'L')):
    plate=mount(p.group('Battery'+t),s*3.18,-.36,1.02)
    for i in range(3):
        p.loft('Plate',[(0,p.rect(1.52,1.12)),(.23,p.rect(1.98,1.53)),(.83,p.rect(1.85,1.38))],M['panel'] if i%2 else M['deck'],plate,(0,0,i*.81))
        p.box('Belt',(1.78,.065,.11),f.stripe,plate,(0,-.736,i*.81+.41))
        for edge in (-1,1):
            p.cylinder('Bolt',.065,.12,M['metal'],plate,(edge*.73,-.73,i*.81+.41),'f',8)
    turret=p.twin5('Gun'+t)
    turret.parent=plate
    turret.location=(0,0,2.46)
    turret.scale=(1.27,)*3
f.finish()
