import bpy, mathutils
from mathutils import Matrix
M=bpy.data.objects['elias16_meshy']; T=bpy.data.objects['Elias_T']; A=bpy.data.objects['Elias']
# fill unweighted from nearest weighted vertex
wv=[v for v in M.data.vertices if sum(g.weight for g in v.groups)>1e-4]
kd=mathutils.kdtree.KDTree(len(wv))
for i,v in enumerate(wv): kd.insert(v.co,i)
kd.balance()
fill=[(v.index,[(g.group,g.weight) for g in wv[kd.find(v.co)[1]].groups]) for v in M.data.vertices if sum(g.weight for g in v.groups)<=1e-4]
for idx,gs in fill:
    for g,w in gs: M.vertex_groups[g].add([idx],w,'REPLACE')
print('FILLED',len(fill))
# limit to 4 influences + normalize (game skinning)
bpy.ops.object.select_all(action='DESELECT'); M.select_set(True); bpy.context.view_layer.objects.active=M
bpy.ops.object.mode_set(mode='WEIGHT_PAINT')
bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL',limit=4)
bpy.ops.object.vertex_group_normalize_all(lock_active=False)
bpy.ops.object.mode_set(mode='OBJECT')
# pose T to match Elias rest (bone order parent-first)
for pb in T.pose.bones: pb.matrix_basis=Matrix()
def walk(b):
    yield b
    for c in b.children: yield from walk(c)
roots=[b for b in T.pose.bones if b.parent is None]
for r in roots:
    for pb in walk(r):
        pb.matrix=A.data.bones[pb.name].matrix_local.copy(); bpy.context.view_layer.update()
mod=[m for m in M.modifiers if m.type=='ARMATURE'][0]
bpy.ops.object.modifier_apply(modifier=mod.name)
M.parent=None
bpy.data.objects.remove(T)
bpy.ops.object.select_all(action='DESELECT'); M.select_set(True); A.select_set(True); bpy.context.view_layer.objects.active=A
bpy.ops.object.parent_set(type='ARMATURE_NAME') if False else bpy.ops.object.parent_set(type='ARMATURE')
print('MODS',[(m.type,m.object.name if m.object else '') for m in M.modifiers],'VG',len(M.vertex_groups))
for o in ('elias_bc_body',): 
    b=bpy.data.objects[o]; print('OLDBODY dims',tuple(round(x,3) for x in b.dimensions))
print('NEW dims',tuple(round(x,3) for x in M.dimensions))
bpy.ops.wm.save_mainfile()
