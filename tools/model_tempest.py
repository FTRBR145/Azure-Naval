import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

stern=f.begin('Tempest','11',(235,59,48),'battleship')
stern.scale=(.72,1.1,.91)
for s,t in ((-1,''),(1,'L')):
    pod=mount(p.gun('Gun'+t,'11','GunBarrel'+t),s*2.75,-1.22,2.41,1.01)
    pod.rotation_euler.z=s*.14
    p.loft('Bow',[(0,p.rect(.42,1.7)),(.45,p.rect(1.12,2.36))],M['deck'],pod,(0,.22,-.46))
    p.box('Waterline',(1.09,.045,.09),f.stripe,pod,(0,-.94,-.06))
mount(p.torpedo_triple('TorpedoRight'),-2.59,.37,1.03,1.05)
f.finish()
