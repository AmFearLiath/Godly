class_name OmgSaves
extends RefCounted
## Spielstände: geprüft, komprimiert, mit Sicherung der letzten Fassung.
##
## Aufbau: "OMGS" | u16 Dateifassung | u32 Rohgröße | 32 Byte SHA-256 | Zstd-Daten.
## Der Inhalt ist ein Dictionary {meta, world, tick, modules: {id: {v, data}}}.

const MAGIC := 0x53474D4F
const FILE_VERSION := 1

var last_error := ""

var _kernel: Node


func setup(kernel: Node) -> void:
	_kernel = kernel


func dir() -> String:
	var d: String = _kernel.data_dir().path_join("saves")
	DirAccess.make_dir_recursive_absolute(d)
	return d


func path(slot: String) -> String:
	return dir().path_join(slot.validate_filename() + ".omg")


## Sammelt den Zustand aller Module ein.
func snapshot() -> Dictionary:
	var mods := {}
	for m: OmgModule in _kernel.modules.ordered():
		var s := m.save_state()
		if not s.is_empty():
			mods[m.id()] = {"v": m.state_version(), "data": s}
	return {
		"meta": {"api": _kernel.API_VERSION, "saved": Time.get_unix_time_from_system()},
		"world": _kernel.world, "tick": _kernel.tick, "modules": mods}


## Spielt einen Zustand in die laufende oder eine neue Welt ein.
func restore(snap: Dictionary) -> void:
	_kernel.begin_world(snap.world)
	_kernel.tick = snap.tick
	for m: OmgModule in _kernel.modules.ordered():
		if snap.modules.has(m.id()):
			var e: Dictionary = snap.modules[m.id()]
			var data: Dictionary = e.data
			if e.v != m.state_version():
				data = m.migrate(data, e.v)
			m.load_state(data)


func save(slot: String) -> bool:
	return write(path(slot), snapshot())


func load_slot(slot: String) -> bool:
	var s := read(path(slot))
	if s.is_empty():
		return false
	restore(s)
	return true


func slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in DirAccess.get_files_at(dir()):
		if f.ends_with(".omg"):
			out.append({"slot": f.get_basename(), "time": FileAccess.get_modified_time(dir().path_join(f))})
	out.sort_custom(func(a, b): return a.time > b.time)
	return out


## Schreibt erst in eine Nebendatei und tauscht dann, damit ein Absturz nie den
## letzten guten Stand zerstört.
func write(file: String, snap: Dictionary) -> bool:
	last_error = ""
	var raw := var_to_bytes(snap)
	var tmp := file + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_error = "open"
		return false
	f.store_32(MAGIC)
	f.store_16(FILE_VERSION)
	f.store_32(raw.size())
	f.store_buffer(_sha(raw))
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_ZSTD))
	f.close()
	if FileAccess.file_exists(file):
		DirAccess.rename_absolute(file, file + ".bak")
	return DirAccess.rename_absolute(tmp, file) == OK


## Liest einen Stand; ist er beschädigt, kommt die Sicherung zum Zug.
func read(file: String) -> Dictionary:
	for candidate in [file, file + ".bak"]:
		var s := _read_one(candidate)
		if not s.is_empty():
			return s
	return {}


func _read_one(file: String) -> Dictionary:
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		last_error = "missing"
		return {}
	if f.get_length() < 42 or f.get_32() != MAGIC or f.get_16() > FILE_VERSION:
		last_error = "format"
		return {}
	var size := f.get_32()
	var sha := f.get_buffer(32)
	if size > 512 << 20:
		last_error = "size"
		return {}
	var raw := f.get_buffer(f.get_length() - f.get_position()).decompress(size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != size or _sha(raw) != sha:
		last_error = "checksum"
		return {}
	var v = bytes_to_var(raw)
	if not v is Dictionary or not v.has_all(["world", "tick", "modules"]):
		last_error = "content"
		return {}
	last_error = ""
	return v


static func _sha(raw: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(raw)
	return h.finish()
