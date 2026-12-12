import bpy, math
from mathutils import Vector, Matrix
A=bpy.data.objects['Elias']; M=bpy.data.objects['elias16_meshy']
# islands
import bmesh
bm=bmesh.new(); bm.from_mesh(M.data); bm.verts.ensure_lookup_table()
seen=set(); isl=[]
for v in bm.verts:
    if v.index in seen: continue
    st=[v]; seen.add(v.index); n=0
    while st:
        x=st.pop(); n+=1
        for e in x.link_edges:
            o=e.other_vert(x)
            if o.index not in seen: seen.add(o.index); st.append(o)
    isl.append(n)
print('ISLANDS',len(isl),sorted(isl,reverse=True)[:10]); bm.free()
# duplicate armature -> Elias_T
T=A.copy(); T.data=A.data.copy(); T.name='Elias_T'; bpy.context.scene.collection.objects.link(T)
T.data.pose_position='POSE'
for pb in T.pose.bones: pb.matrix_basis=Matrix()
bpy.context.view_layer.update()
def aim(pbname, d):
    pb=T.pose.bones[pbname]; bpy.context.view_layer.update()
    cur=(pb.tail-pb.head).normalized()
    q=cur.rotation_difference(d)
    mw=pb.matrix.copy(); loc=mw.translation.copy()
    r=(q.to_matrix().to_4x4()@mw.to_3x3().to_4x4()); r.translation=loc
    pb.matrix=r; bpy.context.view_layer.update()
ARMZ=1.40
for s,sx in (('l',1),('r',-1)):
    c=T.pose.bones['clavicle_'+s]
    tgt=Vector((sx*0.184,-0.019,ARMZ))
    aim('clavicle_'+s,(tgt-c.head).normalized())
    for b in ('upperarm_','lowerarm_','hand_'):
        aim(b+s,Vector((sx,0,0)))
    # fingers straight along x too
    for pb in T.pose.bones:
        if pb.parent and pb.parent.name=='hand_'+s or (pb.name.endswith('_'+s) and any(k in pb.name for k in ('thumb','index','middle','ring','pinky'))):
            pass
bpy.context.view_layer.update()
for s in 'lr':
    print('T',s,[tuple(round(x,3) for x in T.pose.bones[b+s].head) for b in ('upperarm_','lowerarm_','hand_')], tuple(round(x,3) for x in T.pose.bones['hand_'+s].tail))
# apply pose as rest on T
bpy.ops.object.select_all(action='DESELECT'); T.select_set(True); bpy.context.view_layer.objects.active=T
bpy.ops.object.mode_set(mode='POSE'); bpy.ops.pose.select_all(action='SELECT'); bpy.ops.pose.armature_apply(selected=False); bpy.ops.object.mode_set(mode='OBJECT')
# auto weights to T
for vg in list(M.vertex_groups): M.vertex_groups.remove(vg)
M.modifiers.clear()
bpy.ops.object.select_all(action='DESELECT'); M.select_set(True); T.select_set(True); bpy.context.view_layer.objects.active=T
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
mod=[m for m in M.modifiers if m.type=='ARMATURE'][0]
empty=0
for v in M.data.vertices:
    if sum(g.weight for g in v.groups)<1e-4: empty+=1
print('VGROUPS',len(M.vertex_groups),'UNWEIGHTED',empty,len(M.data.vertices))
bpy.ops.wm.save_mainfile()
