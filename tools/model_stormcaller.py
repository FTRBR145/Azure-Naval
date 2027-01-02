import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

f.begin('Stormcaller','10',(245,155,24))
deck=f.runway(5.8,1,.29)
deck.rotation_euler.z=.23
for i in range(5):
    a=p.attacker('Strike')
    a.parent=deck
    a.location=(-.14,1.96-i*.98,.08)
    a.scale=(.46,)*3
bay=mount(p.group('Battery'),-2.93,-.11,2.32)
p.box('Magazine',(1.47,1.72,1.23),M['deck'],bay,(0,0,.61))
for i in range(8):
    x,z=(i%4-1.5)*.32,.36+(i//4)*.52
    p.lathe('Bomb',[(.14,0),(.14,.39),(.09,.48),(0,.52)],M['panel'],bay,(x,-.58,z),'f')
    p.cylinder('Band',.15,.08,f.stripe,bay,(x,-.93,z),'f')
p.box('Cap',(1.57,1.86,.12),f.stripe,bay,(0,0,1.23))
f.finish()
