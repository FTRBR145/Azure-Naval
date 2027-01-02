import os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M, mount

f.begin('Sentinel','13',(239,198,50))
f.runway(3.46,1,.08)
r=bpy.data.objects['Radar']
r.location.z+=.7
p.cylinder('Support',.14,.81,M['metal'],r,(0,0,-.43))
p.lathe('Dome',[(.27,-.28),(.98,-.21),(1.35,-.04),(1.32,.21),(.93,.43),(.38,.55),(0,.56)],M['white'],r,segments=32)
p.cylinder('RadomeBand',1.36,.105,f.stripe,r,(0,0,.03),segments=32)
mount(p.searam(),-2.94,-.15,2.11,1.15)
for s,t in ((-1,''),(1,'L')):
    mount(p.phalanx('Phalanx'+t),s*2.54,.9,3.69,.78)
f.finish()
