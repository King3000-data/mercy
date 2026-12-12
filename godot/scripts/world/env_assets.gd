class_name EnvAssets
extends RefCounted
## Placement hook for the shared environment kit in res://assets/env/ (Meshy assets built by the env
## helper; integration notes: docs/agent-briefs/env-assets-integration.md).
##
## Levels never hard-code a prop's geometry: they ask for a KEY ("church_truss", "fx_fire_torch", ...)
## and pass a fallback builder. When the env kit ships that key, the real asset is instanced and the
## fallback is never built; until then the fallback keeps the scene playable. Lookup order:
##   1. res://assets/env/manifest.json  { "<key>": "res://assets/env/.../thing.glb", ... }
##   2. res://assets/env/<key>.tscn | .glb,   res://assets/env/<key>/<key>.tscn | .glb
##   3. res://assets/env/fx/<key>.tscn (fire / smoke VFX scenes)
## Every placed node gets meta env_key and env_source ("kit" | "fallback") so QA can list what is
## still on fallback: EnvAssets.report(root).

const ROOT := "res://assets/env/"
static var _manifest: Dictionary = {}
static var _manifest_loaded := false
static var _cache: Dictionary = {}


static func _load_manifest() -> void:
	if _manifest_loaded:
		return
	_manifest_loaded = true
	var mp := ROOT + "manifest.json"
	if FileAccess.file_exists(mp):
		var d = JSON.parse_string(FileAccess.get_file_as_string(mp))
		if d is Dictionary:
			_manifest = d


## Path of the kit asset for `key`, or "" when the kit has not delivered it yet.
static func path_for(key: String) -> String:
	if _cache.has(key):
		return _cache[key]
	_load_manifest()
	var found := ""
	var m = _manifest.get(key, null)
	if m is String and ResourceLoader.exists(m):
		found = m
	elif m is Dictionary and ResourceLoader.exists(str(m.get("path", ""))):
		found = str(m.get("path"))
	else:
		for c in [ROOT + key + ".tscn", ROOT + key + ".glb", ROOT + key + "/" + key + ".tscn",
				ROOT + key + "/" + key + ".glb", ROOT + "fx/" + key + ".tscn"]:
			if ResourceLoader.exists(c):
				found = c
				break
	_cache[key] = found
	return found


static func has(key: String) -> bool:
	return path_for(key) != ""


## Manifest extras for a key (e.g. {"scale": 1.0, "offset": [0,0,0]}), {} when none.
static func info(key: String) -> Dictionary:
	_load_manifest()
	var m = _manifest.get(key, null)
	return m if m is Dictionary else {}


## Instances the kit asset for `key` under `parent` at `xform`, or calls `fallback.call(holder)` to
## build a stand-in inside an empty holder. Returns the holder either way.
static func place(parent: Node, key: String, xform: Transform3D, fallback: Callable = Callable()) -> Node3D:
	var holder := Node3D.new()
	holder.name = key.to_pascal_case()
	holder.transform = xform
	holder.set_meta("env_key", key)
	parent.add_child(holder)
	var p := path_for(key)
	if p != "":
		var ps = load(p)
		if ps is PackedScene:
			var inst: Node = (ps as PackedScene).instantiate()
			var inf := info(key)
			if inst is Node3D:
				if inf.has("scale"):
					(inst as Node3D).scale = Vector3.ONE * float(inf.scale)
				if inf.has("offset"):
					var o: Array = inf.offset
					(inst as Node3D).position = Vector3(o[0], o[1], o[2])
			holder.add_child(inst)
			holder.set_meta("env_source", "kit")
			return holder
	holder.set_meta("env_source", "fallback")
	if fallback.is_valid():
		fallback.call(holder)
	return holder


## {"kit": [...keys], "fallback": [...keys]} under `root` (QA / status reports).
static func report(root: Node) -> Dictionary:
	var out := {"kit": [], "fallback": []}
	for n in root.find_children("*", "Node3D", true, false):
		if n.has_meta("env_key"):
			var k: String = n.get_meta("env_key")
			var bucket: Array = out[str(n.get_meta("env_source", "fallback"))]
			if k not in bucket:
				bucket.append(k)
	return out
