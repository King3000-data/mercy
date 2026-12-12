import bpy, mathutils, colorsys
M=bpy.data.objects['elias16_meshy']; me=M.data
G={g.name:g for g in M.vertex_groups}; names={g.index:g.name for g in M.vertex_groups}
def wmap(v): return {names[g.group]:g.weight for g in v.groups if g.weight>0}
# 1) Root -> nearest non-root vertex weights
good=[v for v in me.vertices if 'Root' not in wmap(v)]
kd=mathutils.kdtree.KDTree(len(good))
for i,v in enumerate(good): kd.insert(v.co,i)
kd.balance()
bad=[v for v in me.vertices if 'Root' in wmap(v)]
for v in bad:
    src=wmap(good[kd.find(v.co)[1]])
    for n in list(wmap(v)): G[n].remove([v.index])
    for n,w in src.items(): G[n].add([v.index],w,'REPLACE')
print('ROOTFIX',len(bad))
# 2) hair bones only on hair-coloured verts (sample base colour via UV)
img=None
for mat in M.data.materials:
    for n in mat.node_tree.nodes:
        if n.type=='TEX_IMAGE' and n.image: img=n.image; break
W_,H_=img.size; px=list(img.pixels)
uv=me.uv_layers.active.data
vuv={}
for p in me.polygons:
    for li,vi in zip(p.loop_indices,p.vertices): vuv.setdefault(vi,uv[li].uv.copy())
def col(vi):
    u,v=vuv[vi]; x=min(W_-1,max(0,int((u%1)*W_))); y=min(H_-1,max(0,int((v%1)*H_)))
    i=(y*W_+x)*4; return px[i:i+3]
hair=[n for n in G if n.startswith('hair_')]
moved=kept=0; samples=[]
for v in me.vertices:
    wm=wmap(v); hw=sum(w for n,w in wm.items() if n in hair)
    if hw<=0: continue
    r,g,b=col(v.index); h,s,val=colorsys.rgb_to_hsv(r,g,b)
    if len(samples)<0: samples.append((round(v.co.z,2),round(r,2),round(g,2),round(b,2)))
    skin = val>0.45 and s<0.6 and r>g>b
    if skin:
        for n in hair:
            if n in wm: G[n].remove([v.index])
        G['head'].add([v.index], wm.get('head',0)+hw,'REPLACE'); moved+=1
    else: kept+=1
print('HAIR moved_to_head',moved,'kept',kept,'img',img.name,W_,H_)
bpy.ops.object.select_all(action='DESELECT'); M.select_set(True); bpy.context.view_layer.objects.active=M
bpy.ops.object.mode_set(mode='WEIGHT_PAINT'); bpy.ops.object.vertex_group_normalize_all(lock_active=False); bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.wm.save_mainfile()
