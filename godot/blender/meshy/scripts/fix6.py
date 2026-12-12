import bpy, mathutils, colorsys
M=bpy.data.objects['elias16_meshy']; me=M.data
G={g.name:g for g in M.vertex_groups}; names={g.index:g.name for g in M.vertex_groups}
def wmap(v): return {names[g.group]:g.weight for g in v.groups if g.weight>0}
img=[n.image for mat in me.materials for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image][0]
W_,H_=img.size; px=img.pixels[:]
uv=me.uv_layers.active.data; vuv={}
for p in me.polygons:
    for li,vi in zip(p.loop_indices,p.vertices): vuv.setdefault(vi,uv[li].uv.copy())
def hsv(vi):
    u,v=vuv[vi]; x=min(W_-1,int((u%1)*W_)); y=min(H_-1,int((v%1)*H_)); i=(y*W_+x)*4
    return colorsys.rgb_to_hsv(*px[i:i+3])
cl=[n for n in G if n.startswith(('cloak_','hood_'))]
def isblue(vi):
    h,s,v=hsv(vi); return 0.5<h<0.75 and s>0.2
good=[v for v in me.vertices if not any(n in cl for n in wmap(v))]
kd=mathutils.kdtree.KDTree(len(good))
for i,v in enumerate(good): kd.insert(v.co,i)
kd.balance()
fix=[v for v in me.vertices if any(n in cl for n in wmap(v)) and not isblue(v.index)]
for v in fix:
    src=wmap(good[kd.find(v.co)[1]])
    for n in list(wmap(v)): G[n].remove([v.index])
    for n,w in src.items(): G[n].add([v.index],w,'REPLACE')
nb=sum(1 for v in me.vertices if isblue(v.index))
print('CLOAKFIX',len(fix),'blue',nb)
bpy.ops.object.select_all(action='DESELECT'); M.select_set(True); bpy.context.view_layer.objects.active=M
bpy.ops.object.mode_set(mode='WEIGHT_PAINT'); bpy.ops.object.vertex_group_normalize_all(lock_active=False); bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.wm.save_mainfile()
