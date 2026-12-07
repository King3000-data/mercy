"""Fit the existing complete sleeved garment to Tomas; preserve his face, rig and apron.
Raw GLB attribute transfer by joint NAME, not bone index. Backup first.
"""
import struct,json,pathlib,shutil
root=pathlib.Path(__file__).resolve().parents[2]
def read(p):
 b=p.read_bytes();n=struct.unpack_from('<I',b,12)[0];return json.loads(b[20:20+n]),bytearray(b[28+n:])
s,sb=read(root/'assets/characters/elias/elias_modular.glb')
p=root/'assets/characters/tomas/tomas.glb';d,blob=read(p)
sn=next(n for n in s['nodes'] if n.get('name')=='elias_gambeson')
dn=next(n for n in d['nodes'] if n.get('name')=='tomas_tunic')
sp=s['meshes'][sn['mesh']]['primitives'][0];dp=d['meshes'][dn['mesh']]['primitives'][0]
snames=[s['nodes'][j]['name'] for j in s['skins'][sn['skin']]['joints']]
dnames=[d['nodes'][j]['name'] for j in d['skins'][dn['skin']]['joints']]
formats={5126:'f',5125:'I',5123:'H',5121:'B'};counts={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def copy(ai,role):
 a=s['accessors'][ai];v=s['bufferViews'][a['bufferView']];fmt=formats[a['componentType']]*counts[a['type']];sz=struct.calcsize('<'+fmt)
 vals=[struct.unpack_from('<'+fmt,sb,v.get('byteOffset',0)+a.get('byteOffset',0)+i*v.get('byteStride',sz)) for i in range(a['count'])]
 if role=='POSITION': vals=[(x*1.035,y*1.035+0.025,z*1.045) for x,y,z in vals]
 if role=='JOINTS_0': vals=[tuple(dnames.index(snames[j]) for j in v) for v in vals]
 while len(blob)%4:blob.append(0)
 off=len(blob)
 for val in vals:blob.extend(struct.pack('<'+fmt,*val))
 vi=len(d['bufferViews']);d['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':len(blob)-off})
 ac={'bufferView':vi,'componentType':a['componentType'],'count':len(vals),'type':a['type']}
 if role=='POSITION':ac.update(min=[min(v[i] for v in vals) for i in range(3)],max=[max(v[i] for v in vals) for i in range(3)])
 ai=len(d['accessors']);d['accessors'].append(ac);return ai
dp['attributes']={k:copy(a,k) for k,a in sp['attributes'].items()};dp['indices']=copy(sp['indices'],'indices')
d['buffers'][0]['byteLength']=len(blob)
j=json.dumps(d,separators=(',',':')).encode();j+=b' '*((-len(j))%4);blob+=b'\0'*((-len(blob))%4)
bak=pathlib.Path('C:/Users/Jared King/AppData/Local/hermes/cache/scratch/style-belmont/tomas-before-shirt.glb')
if not bak.exists():shutil.copy2(p,bak)
p.write_bytes(struct.pack('<III',0x46546c67,2,28+len(j)+len(blob))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(blob),0x004e4942)+blob)
print('TOMAS_FIT',len(dnames),'named joints; complete sleeves installed; backup',bak)
