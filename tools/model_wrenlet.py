import os, sys
sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy
import fleet_parts as f
from fleet_parts import p, M

f.begin('Wrenlet','06',(45,132,203))
bpy.data.objects['FlightDeck'].data.name='SternLandingPad'
deck=f.mount(p.group('CarrierDeck'),3.22,-.08,2.25)
p.loft('ShortDeck',[(-.39,p.rect(1.32,3.38)),(-.08,p.rect(1.91,3.96)),(0,p.rect(1.91,3.96))],M['deck'],deck)
for s in (-1,1):
    p.box('Edge',(.06,3.84,.012),M['white'],deck,(s*.86,0,.01),bevel=0)
    p.box('HullBand',(.05,3.86,.08),f.stripe,deck,(s*.95,0,-.05),bevel=0)
for i in range(9):
    p.box('Centerline',(.04,.24,.012),M['yellow'],deck,(-.18,i*.42-1.68,.01),bevel=0)
p.number('DeckID','06',deck,(-.16,-1.51,.018),(0,0,0),.54)
p.box('Island',(.41,1.1,.64),M['paint'],deck,(.65,.8,.32))
p.box('Bridge',(.47,1.16,.13),M['glass'],deck,(.65,.8,.52))
for s,count in ((-1,3),(1,2)):
    rack=f.mount(p.group('Rack'+str(count)),s*2.72,.51,3.94)
    p.box('LaunchTrack',(1.08,count*.96,.12),M['deck'],rack,(0,0,.06))
    for edge in (-1,1):
        p.box('Stripe',(.065,count*.96,.025),f.stripe,rack,(edge*.49,0,.13),bevel=0)
    for i in range(count):
        plane=p.f18('Fighter')
        plane.parent=rack
        plane.location=(0,(i-(count-1)/2)*.96,.13)
        plane.scale=(.72,)*3
f.mount(p.searam(),-2.75,-.5,2.04,.8)
f.finish()
