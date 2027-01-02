import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

f.begin('Sparkgrass','05',(43,163,245))
r=bpy.data.objects['Radar']
r.location.z+=.81
p.cylinder('MastExtension',.08,.89,M['metal'],r,(0,0,-.44))
for side in (-1,1):
    p.beam('Brace',(0,0,-.42),(side*1.47,0,.18),.085,.085,M['metal'],r)
    for i in range(1,7):
        h=.29+i*.083
        p.box('Dipole',(.085,.14,h),f.stripe if i%2 else M['white'],r,(side*i*.25,0,.24))
p.box('Scanner',(3.25,.1,.07),M['glow'],r,(0,-.07,.22))
mount(p.gun(text='05'),-2.63,-.36,2.26,.68)
mount(p.decoy(),2.5,.24,2.82,1.2)
f.finish()
