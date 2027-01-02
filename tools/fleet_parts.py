"""Shared fixtures and preview settings for the first five variants."""
import bpy
import naval_parts as p
from mathutils import Vector
from pathlib import Path

out = Path(__file__).resolve().parents[1] / 'assets/models'
M = p.M


def begin(name, code, color, variant='destroyer'):
    global harness, stripe, scene
    scene = p.start('AN_' + name)
    stripe = p.material('Livery', color)
    harness = p.harness()
    p.mannequin()
    p.boot_rudders()
    stern = p.stern(text=code, variant=variant)
    stern.location = (0, .72, 1.72)
    for s in (-1, 1):
        p.box('BeltStripe', (.78,.015,.09), stripe, harness, (.62*s,-.58,2.5), bevel=0)
    return stern


def mount(obj, x, y, z, scale=1, tilt=0):
    s = 1 if x > 0 else -1
    obj.location = (x,y,z)
    obj.scale = (scale,)*3
    obj.rotation_euler.x = tilt
    elbow = (s*1.72,1.05,z-.12)
    p.arm(obj.name+'Rear', [(s*.48,.7, min(3.45,max(2.45,z))),elbow,(x,y,z)], harness,.17)
    p.cylinder('Bearing',.38,.13,M['dark'],obj,(0,0,-.035))
    p.cylinder('Trim',.39,.04,stripe,obj,(0,0,.018))
    return obj


def finish():
    name = scene.name[3:].lower()
    p.studio({'Front': ((5,-16,8),(0,0,2.7),60,11.3),
              'Rear': ((-7,15,10),(0,.4,2.7),60,11.3)})
    scene['catalog'] = ','.join(o.name for o in scene.objects if not o.parent and o.type=='EMPTY' and o.name!='Mannequin')
    scene.render.engine='BLENDER_WORKBENCH'
    sh=scene.display.shading
    sh.color_type='MATERIAL'
    sh.show_cavity=True
    sh.cavity_type='BOTH'
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            v=area.spaces.active
            v.shading.color_type='MATERIAL'
            v.overlay.show_overlays=False
            v.region_3d.view_location=Vector((0,0,2.7))
            v.region_3d.view_rotation=scene.camera.rotation_euler.to_quaternion()
            v.region_3d.view_distance=11
            v.region_3d.view_perspective='ORTHO'
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+'.blend')))
    for view in ('Front','Rear'):
        scene.camera=scene.objects[view]
        scene.render.filepath=str(out/(name+'_'+view.lower()+'.png'))
        bpy.ops.render.render(write_still=True)


def runway(length, towers, tilt):
    bpy.data.objects['FlightDeck'].data.name='SternLandingPad'
    deck=mount(p.group('CarrierDeck'),3.43,0,2.24,1,tilt)
    p.loft('FlightHull',[(-.58,p.rect(1.12,length-.74)),(-.13,p.rect(2.1,length)),(0,p.rect(2.1,length))],M['deck'],deck)
    for side in (-1,1):
        p.box('SafetyLine',(.052,length-.1,.022),M['white'],deck,(side*.96,0,.014),bevel=0)
        p.box('Band',(.055,length-.08,.13),stripe,deck,(side*1.047,0,-.07),bevel=0)
    for i in range(int(length*2)):
        p.box('Dash',(.053,.29,.015),M['yellow'],deck,(-.23,-length/2+.25+i*.5,.018),bevel=0)
    for i in range(towers):
        island=p.group('Island',(.83,.72-i*2.26,0),parent=deck)
        p.box('Cabin',(.52,1.05,.89),M['paint'],island,(0,0,.445))
        p.box('Glazing',(.65,1.16,.19),M['glass'],island,(0,0,.78))
        p.box('Roof',(.69,1.18,.06),stripe,island,(0,0,.91))
        p.cylinder('MastPole',.045,.77,M['metal'],island,(0,0,1.32))
        p.box('Aerial',(.71,.1,.12),M['white'],island,(0,0,1.71))
    return deck
