import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

stern=f.begin('Mirage','16',(54,100,202))
stern.scale=(.78,.94,.87)
bpy.data.objects['Funnel'].scale=(.56,)*3
for s,t in ((-1,''),(1,'L')):
    pod=mount(p.box_launcher('BoxLauncher'+t),s*2.56,.21,2.44,.86,.12)
    pod.rotation_euler.z=s*.21
    p.loft('StealthSkirt',[(0,p.rect(.64,1.42)),(.27,p.rect(1.02,1.79)),(.42,p.rect(.79,1.47))],M['deck'],pod)
    p.box('Flash',(.81,.032,.07),f.stripe,pod,(0,-.89,.26),bevel=0)
f.finish()
