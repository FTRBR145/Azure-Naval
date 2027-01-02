import os, sys
sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M

f.begin('Longspear','08',(175,45,57),'battleship')
bpy.data.objects['Tower'].scale=(1.27,1.25,1.52)
for s,t in ((-1,''),(1,'L')):
    base=f.mount(p.group('Gun'+t),s*3,.14,2.24,1.15)
    p.loft('Armour',[(.04,p.rect(1.48,1.85)),(.37,p.rect(1.54,1.93)),(1.05,p.rect(.94,1.32))],M['paint'],base)
    p.box('Rangefinder',(1.33,.24,.19),M['dark'],base,(0,.17,1.1))
    for edge in (-1,1):
        p.box('Lens',(.18,.035,.1),M['glow'],base,(edge*.54,.04,1.1),bevel=0)
    tube=p.group('GunBarrel'+t,(0,-.72,.6),(-.17,0,0),base)
    p.lathe('Rifle',[(.34,0),(.32,.48),(.21,.6),(.17,2.2),(.127,4.34),(.17,4.36),(.17,4.72),(.104,4.72)],M['metal'],tube,axis='f')
    for y in (.57,2.2,4.45):
        p.cylinder('Collar',.27 if y<1 else .19,.095,f.stripe,tube,(0,-y,0),'f')
    p.cylinder('Bore',.102,.012,M['black'],tube,(0,-4.724,0),'f')
f.finish()
