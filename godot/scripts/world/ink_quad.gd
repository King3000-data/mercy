extends MeshInstance3D
## TOWN-V06 perf: the full-screen ink quad picks its shader from the quality preset's shader tier:
## tier 2+ (High/Ultra) = depth_ink (depth + normal creases, 8 taps); tiers 0/1 = depth_ink_lite
## (depth only, 4 taps). Using the lite shader means no shader samples the normal-roughness buffer,
## so Forward+ skips writing it in the depth prepass. Parameters (strength, width) carry over.

const FULL := preload("res://shaders/style/depth_ink.gdshader")
const LITE := preload("res://shaders/style/depth_ink_lite.gdshader")


func _ready() -> void:
	var s := get_node_or_null("/root/Settings")
	if s:
		s.changed.connect(_pick)
	_pick()


func _pick() -> void:
	var m := material_override as ShaderMaterial
	if m == null:
		return
	var s := get_node_or_null("/root/Settings")
	var tier: int = int(s.shader_tier) if s else 2
	var want: Shader = FULL if tier >= 2 else LITE
	if m.shader != want:
		m.shader = want
