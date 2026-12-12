import bpy, math, sys
from mathutils import Vector, Euler
out=sys.argv[-1]
A=bpy.data.objects['Elias']; M=bpy.data.objects['elias16_meshy']
sc=bpy.context.scene
for o in sc.objects:
    if o.type=='MESH' and o!=M: o.hide_render=True
    if o.type in('CAMERA','LIGHT'): o.hide_render=True
eng=[e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
sc.render.engine='BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in eng else 'BLENDER_EEVEE'
sc.render.resolution_x=520; sc.render.resolution_y=700; sc.render.film_transparent=False
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.75,0.75,0.75,1)
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=2.0
L=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); L.data.energy=3; sc.collection.objects.link(L); L.rotation_euler=(0.7,0,0.5)
P=A.pose.bones
def R(n,x=0,y=0,z=0):
    pb=P[n]; pb.rotation_mode='XYZ'; pb.rotation_euler=Euler((math.radians(x),math.radians(y),math.radians(z)))
poses={
 'rest':{},
 'stride':{'thigh_l':(-40,0,0),'calf_l':(55,0,0),'thigh_r':(25,0,0),'calf_r':(15,0,0),'upperarm_l':(30,0,0),'upperarm_r':(-35,0,0),'lowerarm_r':(0,0,0),'spine_01':(0,12,0),'head':(0,-10,0)},
 'strike':{'upperarm_r':(70,0,-30),'lowerarm_r':(40,0,0),'upperarm_l':(50,0,20),'lowerarm_l':(50,0,0),'spine_03':(10,-15,0),'thigh_l':(-25,0,0),'calf_l':(30,0,0),'thigh_r':(10,0,0),'calf_r':(25,0,0),'pelvis':(0,0,0)},
}
hw={b.name:(30,0,20) for b in P if b.name.startswith('hair_')}; hw.update({b.name:(25,0,0) for b in P if b.name.startswith('cloak_')}); poses['sway']=hw
c=Vector((0,0,0.88))
for pn,pd in poses.items():
    for pb in P: pb.rotation_mode='XYZ'; pb.rotation_euler=(0,0,0); pb.location=(0,0,0)
    for n,r in pd.items(): R(n,*r)
    bpy.context.view_layer.update()
    for vn,a in (('front',0),('q',40),('side',90)):
        r=math.radians(a); cam.location=c+Vector((math.sin(r),-math.cos(r),0))*10; cam.rotation_euler=(math.pi/2,0,r)
        sc.render.filepath=f'{out}_{pn}_{vn}.png'; bpy.ops.render.render(write_still=True)
