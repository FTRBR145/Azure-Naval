"""Build the single fleet gallery from the editable ship sources."""
import bpy
from pathlib import Path
from mathutils import Vector
from math import radians

folder=Path(__file__).resolve().parents[1]/'assets/models'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
ships=[
    ('Swiftwind','destroyer','DD'),('Hailstorm','hailstorm','DD'),('Sparkgrass','sparkgrass','DD'),
    ('Undertow','undertow','DD'),('Mirage','mirage','DD'),
    ('Tidewarden','cruiser','CA'),('Lancer','lancer','CA'),('Bulwark','bulwark','CA'),
    ('Harrier','harrier','CA'),('Thunderhead','thunderhead','CA'),
    ('Skyhaven','carrier','CV'),('Wrenlet','wrenlet','CV'),('Stormcaller','stormcaller','CV'),
    ('Sentinel','sentinel','CV'),('Dawnbreaker','dawnbreaker','CV'),
    ('Ironcrown','battleship','BB'),('Longspear','longspear','BB'),('Bastion','bastion','BB'),
    ('Tempest','tempest','BB'),('Broadside','broadside','BB'),
]
columns=5
rows=(len(ships)+columns-1)//columns
scene.name=f'Azure Naval | {len(ships)} ships'
fleet=bpy.data.collections.new(scene.name)
scene.collection.children.link(fleet)

def caption(col, text, x, z, size):
    label=bpy.data.curves.new(text,'FONT')
    label.body=text
    label.align_x='CENTER'
    label.size=size
    label.space_character=1.13
    title=bpy.data.objects.new(text,label)
    col.objects.link(title)
    title.location=(x,-2,z)
    title.rotation_euler.x=radians(71)

for i,(name,source,kind) in enumerate(ships):
    x=(i%columns-2)*11
    z=((rows-1)/2-i//columns)*9
    with bpy.data.libraries.load(str(folder/(source+'.blend'))) as (src,dst):
        dst.objects=[n for n in src.objects if n not in ('Cube','Sea','Plane')]
    col=bpy.data.collections.new(f'{i+1:02} | {name} ({kind})')
    fleet.children.link(col)
    for obj in dst.objects:
        if obj is None or obj.type not in ('MESH','EMPTY','FONT','CURVE'):
            continue
        col.objects.link(obj)
        if not obj.parent:
            obj.location+=Vector((x,0,z))
    print(name,len(col.objects))
    caption(col,f'{i+1:02}   /   {name.upper()}   •   {kind}',x,z-1.08,.49)
caption(scene.collection,f'AZURE NAVAL     /     {len(ships):02} SHIPS',0,(rows-1)*4.5+7.3,.88)
cam=bpy.data.cameras.new('Fleet')
cam.type='ORTHO'
cam.ortho_scale=max(58,12*rows)
scene.camera=bpy.data.objects.new('Fleet',cam)
scene.collection.objects.link(scene.camera)
target=Vector((0,0,2.9))
scene.camera.location=(0,-40,16.65)
scene.camera.rotation_euler=(target-scene.camera.location).to_track_quat('-Z','Y').to_euler()
scene.world=bpy.data.worlds.new('Navy')
scene.world.color=(.018,.04,.075)
scene.render.engine='BLENDER_WORKBENCH'
scene.render.resolution_x=2800
scene.render.resolution_y=2000
scene.view_settings.view_transform='Standard'
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        v=area.spaces.active
        v.overlay.show_overlays=False
        v.region_3d.view_location=target
        v.region_3d.view_rotation=scene.camera.rotation_euler.to_quaternion()
        v.region_3d.view_distance=54
        v.region_3d.view_perspective='ORTHO'
        for sh in (v.shading,scene.display.shading):
            sh.color_type='MATERIAL'
            sh.show_cavity=True
            sh.background_type='WORLD'
scene.render.filepath=str(folder/'Azure_Naval_Fleet.png')
bpy.context.preferences.filepaths.save_version=1
bpy.ops.wm.save_as_mainfile(filepath=str(folder/'Azure_Naval_Fleet.blend'))
bpy.ops.render.render(write_still=True)

