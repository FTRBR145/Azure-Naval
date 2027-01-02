import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

f.begin('Undertow','12',(32,121,222))
for s,t in ((-1,'Right'),(1,'Left')):
    pod=mount(p.torpedo_triple('Torpedo'+t),s*2.99,-.31,1.66,1.95,.12)
    pod.rotation_euler.z=s*.19
    for x,z in ((-.175,.42),(.175,.42),(0,.72)):
        p.cylinder('Band',.177,.095,f.stripe,pod,(x,-.79,z),'f')
    p.box('TubeShield',(.84,1.5,.08),M['dark'],pod,(0,0,.945))
    p.box('Stripe',(.66,.16,.018),f.stripe,pod,(0,-.56,.994),bevel=0)
mount(p.autocannon(),-2.48,.55,3.78,.75)
f.finish()
