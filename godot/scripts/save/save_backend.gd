class_name SaveBackend
extends RefCounted
## Storage interface for SaveSystem. The default FileSaveBackend writes to user://; console SDKs,
## Steam Cloud (GodotSteam remote storage) or platform save-data APIs implement the same five calls.

func read_bytes(_path: String) -> PackedByteArray:
	return PackedByteArray()

## Must be atomic: a crash mid-write may never leave a half-written file in place of a good one.
func write_bytes(_path: String, _data: PackedByteArray) -> bool:
	return false

func exists(_path: String) -> bool:
	return false

func remove(_path: String) -> void:
	pass

func make_dir(_path: String) -> void:
	pass
