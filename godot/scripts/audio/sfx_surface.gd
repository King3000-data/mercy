class_name SfxSurface
extends RefCounted
## Material vocabulary for sound + how to read a material off the world.
##
## Tag geometry in any of these ways (first match wins):
##   1. metadata  `sfx_material = "cobbles"` on the collider (or any parent up to 3 levels)
##   2. group     `sfx_cobbles` on the collider / parent
##   3. PhysicsMaterial whose resource_name is a material name (e.g. "wood")
##   4. node name containing a material word ("Floor_Stone", "WoodBeam")
## Characters/targets: metadata `sfx_armour` ("flesh", "mail", "gambeson", "plate", "demon") on the hurtbox
## or its owner; shields: metadata `sfx_material = "shield"`.

## Ground materials used by footsteps / landings / rolls / body falls.
const GROUND := ["cobbles", "earth", "grass", "wood", "stone", "ash", "mud", "water"]
## Things a weapon can strike.
const TARGET := ["flesh", "mail", "gambeson", "plate", "shield", "wood", "stone", "demon"]
## Armour worn by a character (drives movement jingle and hit response).
const ARMOUR := ["none", "cloth", "gambeson", "mail", "plate"]

## If no event exists for a material, try these in order.
const FALLBACK := {
	"cobbles": ["stone"],
	"stone": ["cobbles"],
	"church": ["stone"],
	"marble": ["stone"],
	"tile": ["stone"],
	"earth": ["grass", "mud"],
	"dirt": ["earth"],
	"road": ["earth"],
	"grass": ["earth"],
	"leaves": ["grass", "earth"],
	"ash": ["earth"],
	"mud": ["earth"],
	"water": ["mud"],
	"wood": ["shield"],
	"plank": ["wood"],
	"shield": ["wood"],
	"mail": ["plate"],
	"plate": ["mail"],
	"gambeson": ["flesh"],
	"cloth": ["gambeson", "flesh"],
	"leather": ["gambeson", "flesh"],
	"demon": ["flesh"],
	"bone": ["demon", "wood"],
}

const _WORDS := {
	"cobble": "cobbles", "pav": "cobbles", "street": "cobbles", "church": "stone", "stone": "stone",
	"marble": "stone", "tile": "stone", "floor": "stone", "wood": "wood", "plank": "wood", "beam": "wood",
	"door": "wood", "stair": "wood", "grass": "grass", "meadow": "grass", "earth": "earth", "dirt": "earth",
	"road": "earth", "path": "earth", "ash": "ash", "char": "ash", "mud": "mud", "water": "water",
	"puddle": "water", "stream": "water",
}


## Walks up to 3 parents for metadata/groups. Returns "" when nothing is known.
static func material_of(node: Object, key := "sfx_material") -> String:
	var n := node as Node
	var depth := 0
	while n != null and depth < 4:
		if n.has_meta(key):
			return str(n.get_meta(key))
		for g in n.get_groups():
			var gs := str(g)
			if gs.begins_with("sfx_") and key == "sfx_material":
				return gs.substr(4)
		if n is StaticBody3D or n is RigidBody3D or n is CharacterBody3D:
			var pm: PhysicsMaterial = n.physics_material_override if "physics_material_override" in n else null
			if pm != null and pm.resource_name != "":
				return pm.resource_name.to_lower()
		n = n.get_parent()
		depth += 1
	if node is Node and key == "sfx_material":
		var nm := str((node as Node).name).to_lower()
		for w in _WORDS:
			if nm.contains(w):
				return _WORDS[w]
	return ""


static func armour_of(node: Object) -> String:
	var m := material_of(node, "sfx_armour")
	return m if m != "" else "flesh"


## Ground under a point: ray straight down (2 m). `exclude` = RIDs (e.g. the character itself).
static func ground_at(world: World3D, from: Vector3, exclude: Array[RID] = [], mask := 1, default := "earth") -> String:
	if world == null:
		return default
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.3, from + Vector3.DOWN * 2.0, mask, exclude)
	var hit := world.direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return default
	var m := material_of(hit.collider)
	return m if m != "" else default


## Candidate ids for an event + options, most specific first (deduplicated).
static func candidates(base: String, material: String, intensity: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var mats: Array = []
	if material != "":
		mats.append(material)
		var seen := {material: true}
		var queue: Array = FALLBACK.get(material, []).duplicate()
		while not queue.is_empty() and mats.size() < 6:
			var m: String = queue.pop_front()
			if seen.has(m):
				continue
			seen[m] = true
			mats.append(m)
			queue.append_array(FALLBACK.get(m, []))
	for m in mats:
		if intensity != "":
			_add(out, "%s.%s.%s" % [base, m, intensity])
		_add(out, "%s.%s" % [base, m])
	if intensity != "":
		_add(out, "%s.%s" % [base, intensity])
	_add(out, base)
	return out


static func _add(arr: PackedStringArray, s: String) -> void:
	if not arr.has(s):
		arr.append(s)
