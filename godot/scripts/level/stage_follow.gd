extends Node
## Keeps a top_level Node3D (e.g. a torch flame) at a local offset of this node's parent, upright.
var target: Node3D
var local := Vector3.ZERO


func _process(_d: float) -> void:
	var p := get_parent() as Node3D
	if p == null or not is_instance_valid(target):
		return
	target.global_position = p.global_transform * local
	target.global_rotation = Vector3.ZERO
	target.visible = p.is_visible_in_tree()
