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
  family=7;col=Color("8a7053")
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
 return m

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
   n.multimesh=n.multimesh.duplicate()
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
 cam.add_child(quad)
