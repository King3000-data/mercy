extends RefCounted
## Material-authored pigment rather than a global blur. Original models remain untouched.
const PAINT = preload("res://shaders/style/painted_world.gdshader")
static func material(label: String) -> ShaderMaterial:
 var m:=ShaderMaterial.new()
 m.shader=PAINT
 m.set_meta("style_painted",true)
 m.resource_name="painted_"+label
 var family:=0
 var col:=Color("a58b63")
 if "street" in label or "earth_road" in label:
  family=7;col=Color("837a6e")
 elif "piazza" in label or "cobble_road" in label:
  family=8;col=Color("9a8a72")
 elif "city_wall" in label or "travertine_dressed" in label:
  family=9;col=Color("9e8f76")
 elif "plaster" in label or "lime" in label or "fresco" in label or "intonaco" in label:
  family=1;col=Color("c9b391")
 elif "wood" in label or "oak" in label or "chestnut" in label or "bark" in label:
  family=2;col=Color("6b5340")
 elif "roof" in label or "coppi" in label or "terracotta" in label or "cotto" in label or "brick" in label:
  family=3;col=Color("a85a3e")
 elif "ground" in label or "earth" in label or "grass" in label or "field" in label or "terrain" in label or "meadow" in label:
  family=4;col=Color("6c665b")
 elif "leaf" in label or "foliage" in label:
  family=5;col=Color("586b40")
 elif "iron" in label or "metal" in label:
  family=6;col=Color("3e4048")
 m.set_shader_parameter("family",family)
 m.set_shader_parameter("pigment",col)
 _drawn(m,family,label)
 return m

## Drawn world (bible §6): bind the scripted, hand-painted tileable texture for this family. The look is
## switched by the global `mercy_drawn_world` (default on since v0.3; launch arg `world=painted` turns it
## off), so both looks share one material. Call again after overriding `family` (style_dressing._mat).
const DRAWN_DIR:="res://assets/environment/drawn/"
const GROUND_DIR:="res://assets/env/ground/"
const DRAWN_SKIP:=["linen","madder","woad","bark","lip","hole","leaf","foliage","wicker","iron","metal","glow","flame","cloth","banner","sil_"]
static var _tex_cache:={}
static func _drawn(m: ShaderMaterial, family: int, label: String) -> void:
 m.set_shader_parameter("drawn_on",0.0)
 for k in DRAWN_SKIP:
  if k in label:return
 var tex:=""
 var tile:=3.0
 var dirt:=1.0
 match family:
  0: tex="drawn_wall_pietra.png"
  9: tex="drawn_wall_town.png";tile=3.6
  4, 7: tex="drawn_ground_earth.png";tile=4.0;dirt=0.0
  8: tex="drawn_ground_cobble.png";tile=2.0;dirt=0.0
  1: tex="drawn_plaster.png";tile=3.0
  2: tex="drawn_wood.png";tile=1.6;dirt=0.0
  3: tex="drawn_roof_coppi.png";tile=2.0;dirt=0.0
 if tex=="":return
 # env-assets pass (Jared: proper roads/grass): Codex-painted ground tileables in assets/env/ground/
 # replace the scripted ground paint when present (cobble lanes, ash-strewn earth, dry grass).
 # TOWN-V06 (Jared: lane "red-brown and streaky like planks"): streets use ground_lane_town.png, the
 # ash earth greyed and its ruts calmed, with worn cobble patches (built by scratch make_lane.py).
 var groundtex:={4:"ground_grass_dry.png",7:"ground_lane_town.png",8:"ground_cobble.png"}
 if family==7 and not ResourceLoader.exists(GROUND_DIR+"ground_lane_town.png"):
  groundtex[7]="ground_earth_ash.png"
 if groundtex.has(family) and ResourceLoader.exists(GROUND_DIR+groundtex[family]):
  tex=GROUND_DIR+groundtex[family]
  tile={4:3.5,7:3.2,8:2.4}[family]
 if not _tex_cache.has(tex):
  var tp:=tex if tex.begins_with("res://") else DRAWN_DIR+tex
  _tex_cache[tex]=load(tp) if ResourceLoader.exists(tp) else null
 if _tex_cache[tex]==null:return
 m.set_shader_parameter("drawn_paint",_tex_cache[tex])
 m.set_shader_parameter("drawn_on",1.0)
 m.set_shader_parameter("drawn_tile",tile)
 m.set_shader_parameter("drawn_base_dirt",dirt)

static func apply(root: Node) -> void:
 var cache: Dictionary={}
 for n in root.find_children("*","GeometryInstance3D",true,false):
  if not (n is MeshInstance3D or n is MultiMeshInstance3D):continue
  var mesh: Mesh=n.mesh if n is MeshInstance3D else n.multimesh.mesh
  if mesh==null:continue
  # Keep DEM vista, alpha foliage and holy furnishings as authored.
  var path:=str(n.get_path()).to_lower()
  if "backdrop" in path or "sacred" in path:continue
  if n is MultiMeshInstance3D:
   n.multimesh=_copy_multimesh(n.multimesh)
   n.multimesh.mesh=mesh.duplicate()
   mesh=n.multimesh.mesh
  if n is MeshInstance3D and n.material_override!=null:
   var src: Material=n.material_override
   if src is BaseMaterial3D and src.transparency==0:
    var label: String=(src.resource_path+src.resource_name+path).to_lower()
    if not cache.has(label):cache[label]=material(label)
    # Surface overrides must remain available to the occluder fader.
    n.material_override=null
    for i in mesh.get_surface_count():n.set_surface_override_material(i,cache[label])
   continue
  for i in mesh.get_surface_count():
   var src: Material=n.get_active_material(i) if n is MeshInstance3D else mesh.surface_get_material(i)
   if not src is BaseMaterial3D or src.transparency!=0:continue
   var key: String=(src.resource_path+src.resource_name).to_lower()
   if not cache.has(key):cache[key]=material(key)
   if n is MeshInstance3D:n.set_surface_override_material(i,cache[key])
   else:mesh.surface_set_material(i,cache[key])

## TOWN-V06: Resource.duplicate() on a MultiMesh copied `buffer` before `instance_count` /
## `use_colors`, so set_buffer saw a different size ("Cannot set a buffer on a Multimesh ... different
## size", 1.1k errors per test run) and the copy came out empty. Copy the layout first, then the data.
static func _copy_multimesh(src: MultiMesh) -> MultiMesh:
 var mm:=MultiMesh.new()
 mm.transform_format=src.transform_format
 mm.use_colors=src.use_colors
 mm.use_custom_data=src.use_custom_data
 mm.instance_count=src.instance_count
 if src.instance_count>0:
  var buf:=src.buffer
  var stride:=(12 if src.transform_format==MultiMesh.TRANSFORM_3D else 8)+(4 if src.use_colors else 0)+(4 if src.use_custom_data else 0)
  if buf.size()==src.instance_count*stride:
   mm.buffer=buf
  else:
   for i in src.instance_count:
    if src.transform_format==MultiMesh.TRANSFORM_3D:mm.set_instance_transform(i,src.get_instance_transform(i))
    else:mm.set_instance_transform_2d(i,src.get_instance_transform_2d(i))
    if src.use_colors:mm.set_instance_color(i,src.get_instance_color(i))
    if src.use_custom_data:mm.set_instance_custom_data(i,src.get_instance_custom_data(i))
 mm.visible_instance_count=src.visible_instance_count
 mm.custom_aabb=src.custom_aabb
 mm.mesh=src.mesh
 return mm

static func ink_camera(cam: Camera3D) -> void:
 var quad:=MeshInstance3D.new()
 quad.name="DepthNormalInk"
 var mesh:=QuadMesh.new()
 mesh.size=Vector2(2,2)
 quad.mesh=mesh
 quad.extra_cull_margin=16384.0
 quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var m:=ShaderMaterial.new()
 m.shader=preload("res://shaders/style/depth_ink.gdshader")
 m.render_priority=120
 quad.material_override=m
 # TOWN-V06 perf: swaps to the depth-only lite ink on shader tiers 0/1 (Low/Medium)
 quad.set_script(preload("res://scripts/world/ink_quad.gd"))
 cam.add_child(quad)
