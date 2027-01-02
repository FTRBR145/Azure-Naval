import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

f.begin('Broadside','15',(174,49,69),'battleship')
for s,t in ((-1,''),(1,'L')):
    for upper in (False,True):
        gun=p.gun('Gun'+t,'15','GunBarrel'+t) if upper else p.gun('Battery'+t,'15','LowerTube'+t)
        mount(gun,s*(2.67 if upper else 3.14),.51 if upper else -.56,3.65 if upper else 1.65,.83)
        gun.rotation_euler.z=s*1.18
        p.cylinder('TrimRing',.7,.096,f.stripe,gun,(0,0,.09))
rear=p.twin5('BatteryRear')
rear.parent=bpy.data.objects['Stern']
rear.location=(0,1.78,.05)
rear.rotation_euler.z=1.57
rear.scale=(1.28,)*3
f.finish()
