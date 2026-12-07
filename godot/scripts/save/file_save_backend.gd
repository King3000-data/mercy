class_name FileSaveBackend
extends SaveBackend
## user:// backend: write to <path>.tmp, keep the previous file as <path>.bak, then rename into place.

func read_bytes(path: String) -> PackedByteArray:
	if FileAccess.file_exists(path):
		return FileAccess.get_file_as_bytes(path)
	return PackedByteArray()


func write_bytes(path: String, data: PackedByteArray) -> bool:
	make_dir(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("FileSaveBackend: cannot open %s (%s)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_buffer(data)
	f.flush()
	f.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return false
	var name := path.get_file()
	if dir.file_exists(name):
		if dir.file_exists(name + ".bak"):
			dir.remove(name + ".bak")
		dir.rename(name, name + ".bak")
	return dir.rename(name + ".tmp", name) == OK


func exists(path: String) -> bool:
	return FileAccess.file_exists(path)


func remove(path: String) -> void:
	for p in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func make_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		DirAccess.make_dir_recursive_absolute(path)
