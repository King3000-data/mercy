import bpy, bmesh, math
from mathutils import Vector
H=1.763
bpy.ops.import_scene.gltf(filepath=r"C:/Projects/Personal/Games/mercy/godot/blender/meshy/elias16_meshy_t25.glb")
new=[o for o in bpy.context.selected_objects]
m=[o for o in new if o.type=='MESH'][0]
for o in new:
    if o!=m and o.type!='MESH': pass
m.parent=None
bpy.ops.object.select_all(action='DESELECT'); m.select_set(True); bpy.context.view_layer.objects.active=m
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
for o in new:
    if o!=m: bpy.data.objects.remove(o)
vs=[v.co.copy() for v in m.data.vertices]
zmin=min(v.z for v in vs); zmax=max(v.z for v in vs); s=H/(zmax-zmin)
xs=[v.x for v in vs]; cx=(max(xs)+min(xs))/2
for v in m.data.vertices:
    v.co=Vector(((v.co.x-cx)*s,v.co.y*s,(v.co.z-zmin)*s))
body=bpy.data.objects['elias_bc_body']
by=sum((body.matrix_world@v.co).y for v in body.data.vertices)/len(body.data.vertices)
my=sum(v.co.y for v in m.data.vertices)/len(m.data.vertices)
for v in m.data.vertices: v.co.y+=by-my
m.name='elias16_meshy'; m.data.update()
vs=[v.co for v in m.data.vertices]
print('SCALE',round(s,4),'DIM',tuple(round(x,3) for x in m.dimensions))
# landmark stats: per z-slice width, and arm line
for z in [0.1,0.5,0.9,1.1,1.2,1.3,1.35,1.4,1.45,1.5,1.55,1.6,1.7]:
    sl=[v for v in vs if abs(v.z-z)<0.01]
    if sl: print('SLICE',z,'xmin',round(min(v.x for v in sl),3),'xmax',round(max(v.x for v in sl),3),'ymin',round(min(v.y for v in sl),3),'ymax',round(max(v.y for v in sl),3))
far=[v for v in vs if v.x>max(v2.x for v2 in vs)-0.03]
print('LTIP x',round(max(v.x for v in vs),3),'z',round(sum(v.z for v in far)/len(far),3))
for x in [0.15,0.2,0.25,0.3,0.4,0.5,0.6,0.7,0.8]:
    sl=[v for v in vs if abs(v.x-x)<0.01 and v.z>1.0]
    if sl: print('ARMX',x,'zmin',round(min(v.z for v in sl),3),'zmax',round(max(v.z for v in sl),3),'ymin',round(min(v.y for v in sl),3),'ymax',round(max(v.y for v in sl),3))
for o in ('elias_bc_body','elias_bc_cape','elias_bc_hair'): bpy.data.objects[o].hide_set(True); bpy.data.objects[o].hide_render=True
bpy.ops.wm.save_as_mainfile(filepath=r"C:/Projects/Personal/Games/mercy/godot/blender/meshy/elias16_meshy_bind.blend",copy=False)
