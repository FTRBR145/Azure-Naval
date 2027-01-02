import os, sys
sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M

f.begin('Bulwark','14',(245,170,35),'cruiser')
for s,t in ((-1,''),(1,'L')):
    f.mount(p.phalanx('Phalanx'+t),s*2.48,.65,3.62,.83)
    f.mount(p.phalanx('Guard'+t),s*3.12,-.28,1.84,.91)
r=bpy.data.objects['Radar']
r.location.z+=.47
p.cylinder('Riser',.075,.56,M['metal'],r,(0,0,-.29))
p.box('ArrayFrame',(2.35,.17,.54),M['dark'],r,(0,0,.18))
for i in range(-5,6):
    p.box('Receiver',(.175,.2,.41),M['panel'] if abs(i)<5 else f.stripe,r,(i*.21,0,.18),bevel=0)
p.box('Signal',(2.1,.025,.036),M['glow'],r,(0,-.11,.18),bevel=0)
r.rotation_euler.z=0
r.keyframe_insert(data_path='rotation_euler',frame=1)
r.rotation_euler.z=6.283185
r.keyframe_insert(data_path='rotation_euler',frame=121)
f.scene.frame_end=120
f.scene.frame_set(1)
f.finish()
