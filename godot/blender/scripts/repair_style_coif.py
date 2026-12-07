"""Replace only the corrupt coif primitive in an existing modular GLB.
The original procedural shrink-wrap produced a 22 m AABB. This authored
bounded hood has a face opening, a neck skirt, and normalized skin weights.
All other mesh buffers, nodes, animations and materials remain byte-preserved.
Run after build_elias_modular.py; retains a scratch backup before first repair.
"""
import json, struct, math, pathlib, shutil
ROOT=pathlib.Path(__file__).resolve().parents[2]
p=ROOT/'assets/characters/elias/elias_modular.glb'
raw=p.read_bytes(); size=struct.unpack_from('<I',raw,12)[0]
d=json.loads(raw[20:20+size]);blob=bytearray(raw[28+size:])
node=next(n for n in d['nodes'] if n.get('name')=='elias_coif')
mesh=d['meshes'][node['mesh']];prim=mesh['primitives'][0]
skin=d['skins'][node['skin']]
names=[d['nodes'][j].get('name','') for j in skin['joints']]
head=names.index('head');neck=names.index('neck_01')
pos=[];norm=[];uv=[];joints=[];weights=[];idx=[]
rows=20;cols=64
for r in range(rows+1):
    t=r/rows;y=1.38+t*0.36
    # Draped collar below jaw; rounded fitted skull above.
    rx=0.135 if y<1.51 else 0.108*math.sqrt(max(0.01,1-((y-1.60)/0.148)**2))
    rz=0.121 if y<1.51 else 0.132*math.sqrt(max(0.01,1-((y-1.60)/0.148)**2))
    for c in range(cols+1):
        a=c/cols*math.tau
        pos.append((math.sin(a)*rx,y,math.cos(a)*rz+0.045))
        norm.append((math.sin(a),0,math.cos(a)));uv.append((c/cols,t))
        w=max(0,min(1,(y-1.40)/0.11));joints.append((head,neck,0,0));weights.append((w,1-w,0,0))
for r in range(rows):
    y=1.38+(r+0.5)/rows*0.36
    for c in range(cols):
        a=(c+0.5)/cols*math.tau
        if 1.445<y<1.65 and abs(math.sin(a))<0.72 and math.cos(a)>0:continue
        k=r*(cols+1)+c
        idx.extend((k,k+1,k+cols+1,k+1,k+cols+2,k+cols+1))
def add(values,fmt,typ,ctype):
    while len(blob)%4:blob.append(0)
    off=len(blob)
    for v in values:blob.extend(struct.pack('<'+fmt,*(v if isinstance(v,tuple) else (v,))))
    vi=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':len(blob)-off})
    ai=len(d['accessors']);acc={'bufferView':vi,'componentType':ctype,'count':len(values),'type':typ}
    if typ=='VEC3':acc.update(min=[min(v[i] for v in values) for i in range(3)],max=[max(v[i] for v in values) for i in range(3)])
    d['accessors'].append(acc);return ai
prim['attributes']={'POSITION':add(pos,'3f','VEC3',5126),'NORMAL':add(norm,'3f','VEC3',5126),'TEXCOORD_0':add(uv,'2f','VEC2',5126),'JOINTS_0':add(joints,'4H','VEC4',5123),'WEIGHTS_0':add(weights,'4f','VEC4',5126)}
prim['indices']=add(idx,'I','SCALAR',5125)
d['buffers'][0]['byteLength']=len(blob)
j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4);blob+=b'\0'*((-len(blob))%4)
backup=pathlib.Path('C:/Users/Jared King/AppData/Local/hermes/cache/scratch/style-belmont/elias-before-coif.glb')
backup.parent.mkdir(parents=True,exist_ok=True)
if not backup.exists():shutil.copy2(p,backup)
p.write_bytes(struct.pack('<III',0x46546c67,2,28+len(j)+len(blob))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(blob),0x004e4942)+blob)
print('COIF_REPAIR',len(pos),'vertices',len(idx)//3,'triangles; backup',backup)
