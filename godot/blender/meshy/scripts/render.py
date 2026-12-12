import bpy, math, sys
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[-2])
ms=[o for o in bpy.context.scene.objects if o.type=='MESH']
pts=[o.matrix_world@Vector(c) for o in ms for c in o.bound_box]
mn=Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts)));mx=Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
print('BBOX',tuple(round(v,3) for v in mn),tuple(round(v,3) for v in mx))
c=(mn+mx)/2; h=(mx-mn).z; w=max((mx-mn).x,(mx-mn).y)
sc=bpy.context.scene; sc.render.engine='BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
sc.render.resolution_x=640; sc.render.resolution_y=800
w_=bpy.data.worlds.new('w'); sc.world=w_; w_.use_nodes=True; w_.node_tree.nodes['Background'].inputs[1].default_value=1.0; w_.node_tree.nodes['Background'].inputs[0].default_value=(0.8,0.8,0.8,1)
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=max(h,w*0.8)*1.08
L=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); L.data.energy=2.5; sc.collection.objects.link(L); L.rotation_euler=(0.8,0,0.6)
out=sys.argv[-1]
for i,a in enumerate([0,45,90,180]):
    r=math.radians(a); d=Vector((math.sin(r),-math.cos(r),0))*10
    cam.location=c+d; cam.rotation_euler=(math.pi/2,0,r)
    sc.render.filepath=f'{out}_{i}.png'; bpy.ops.render.render(write_still=True)
