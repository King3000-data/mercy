import bpy, bmesh
M=bpy.data.objects['elias16_meshy']; T=bpy.data.objects['Elias_T']
M.parent=None; M.modifiers.clear()
for vg in list(M.vertex_groups): M.vertex_groups.remove(vg)
bm=bmesh.new(); bm.from_mesh(M.data); n0=len(bm.verts)
bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=0.0008)
n1=len(bm.verts)
# islands
seen=set(); isl=[]
bm.verts.ensure_lookup_table()
for v in bm.verts:
    if v.index in seen: continue
    st=[v]; seen.add(v.index); n=0
    while st:
        x=st.pop(); n+=1
        for e in x.link_edges:
            o=e.other_vert(x)
            if o.index not in seen: seen.add(o.index); st.append(o)
    isl.append(n)
bm.to_mesh(M.data); bm.free(); M.data.update()
print('MERGE',n0,'->',n1,'ISLANDS',len(isl),sorted(isl,reverse=True)[:8])
bpy.ops.object.select_all(action='DESELECT'); M.select_set(True); T.select_set(True); bpy.context.view_layer.objects.active=T
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
empty=sum(1 for v in M.data.vertices if sum(g.weight for g in v.groups)<1e-4)
print('UNWEIGHTED',empty,len(M.data.vertices),'TRIS',sum(len(p.vertices)-2 for p in M.data.polygons))
bpy.ops.wm.save_mainfile()
