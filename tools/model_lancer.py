import os, sys
sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M

f.begin('Lancer','11',(231,98,46),'cruiser')
for s,t in ((-1,''),(1,'L')):
    pod=f.mount(p.vls_module('Vls'+t),s*2.72,1.22,3.42,1.54,1.23)
    pod.rotation_euler.y=s*.24
    for edge in (-1,1):
        p.box('Rail',(.06,1.48,.09),f.stripe,pod,(edge*.52,0,.14),bevel=0)
f.mount(p.gun(text='11'),-2.96,-.46,1.94,.92)
f.finish()
