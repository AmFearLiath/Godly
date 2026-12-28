class_name OmgContent
extends RefCounted
## Gemeinsame Inhaltsschicht nach Vertrag V-02.
##
## Findet alle Kataloge über `content.json` in `res://framework` und den Modulordnern
## aus `OmgModules.folders`, unabhängig davon, welche Module gerade geladen sind.
## Beim `setup` werden nur die Beschreibungen gelesen, Daten und Texte erst bei Zugriff.

signal changed(id: String)

const MAX_LINE := 160

## Lesefehler aus `content.json`, Katalog- oder Sprachdateien.
var problems: Array[Dictionary] = []
## Nur für Prüfungen: überschreibt `@modul.vokabel` aus V-04 ohne geladenes Modul.
var vocab_override: Dictionary = {}

var _kernel: Node
var _mod_dirs: Dictionary = {}          ## modul -> Ordnerpfad
var _entries: Dictionary = {}           ## id -> {id, module, name, dir, file, schema}
var _base: Dictionary = {}              ## id -> Inhalt aus Datei
var _disk_digest: Dictionary = {}       ## id -> SHA-256 der gelesenen Datei
var _load_faults: Dictionary = {}       ## id -> broken_json-Mangel
var _packages: Dictionary = {}          ## id -> Paketüberlagerung (für V-07)
var _drafts: Dictionary = {}            ## id -> Entwurf im Studio
var _texts_loaded := false
var _text_base: Dictionary = {}         ## modul -> {sprache -> {schlüssel -> text}}
var _text_key_mod: Dictionary = {}      ## schlüssel -> modul
var _text_drafts: Dictionary = {}       ## modul -> {sprache -> {schlüssel -> text}}
var _digest_cache := ""


## Scannt die Beschreibungen (`content.json`). `roots` überschreibt die Suchordner für Tests.
func setup(kernel: Node, roots: Array = []) -> void:
	_kernel = kernel
	problems.clear()
	_mod_dirs.clear()
	_entries.clear()
	_base.clear()
	_disk_digest.clear()
	_load_faults.clear()
	_packages.clear()
	_drafts.clear()
	_texts_loaded = false
	_text_base.clear()
	_text_key_mod.clear()
	_text_drafts.clear()
	_digest_cache = ""
	if roots.is_empty():
		register_folder("framework", "res://framework")
		var args: Dictionary = kernel.args if kernel != null else {}
		for folder in OmgModules.folders(args):
			_scan_parent(str(folder))
	else:
		for r in roots:
			if r is Array and r.size() >= 2:
				register_folder(str(r[0]), str(r[1]))
			else:
				_scan_parent(str(r))


func _scan_parent(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	var dirs := DirAccess.get_directories_at(folder)
	dirs.sort()
	for d in dirs:
		if d.begins_with("."):
			continue
		var path := folder.path_join(d)
		if FileAccess.file_exists(path.path_join("module.json")) or FileAccess.file_exists(path.path_join("content.json")) or DirAccess.dir_exists_absolute(path.path_join("locale")):
			register_folder(d, path)


## Nimmt einen einzelnen Modulordner auf und liest dort nur `content.json`.
func register_folder(module_id: String, dir: String) -> void:
	_mod_dirs[module_id] = dir
	var schema_path := dir.path_join("content.json")
	if not FileAccess.file_exists(schema_path):
		return
	var raw := FileAccess.get_file_as_string(schema_path)
	var parsed := parse_json(raw, schema_path, module_id + "/content")
	if not parsed.ok or not parsed.data is Dictionary:
		var f: Dictionary = parsed.fault if not parsed.ok else OmgSchema.fault("error", "broken_json", module_id + "/content", [], {"file": schema_path, "line": 1, "error": "root"})
		problems.append(f)
		_log_error("%s:%d: %s" % [schema_path, int(f.args.get("line", 0)), str(f.args.get("error", ""))])
		return
	for name in parsed.data:
		var desc: Variant = parsed.data[name]
		if not desc is Dictionary or not desc.has("file"):
			continue
		var id := "%s/%s" % [module_id, str(name)]
		_entries[id] = {
			"id": id,
			"module": module_id,
			"name": str(name),
			"dir": dir,
			"file": dir.path_join(str(desc.file)),
			"schema": desc,
		}


func is_atelier() -> bool:
	return _kernel != null and _kernel.args.has("atelier")


func module(id: String) -> OmgModule:
	return _kernel.mod(id) if _kernel != null and _kernel.has_method("mod") else null


func has(id: String) -> bool:
	return _entries.has(id)


func ids() -> Array[String]:
	var out: Array[String] = []
	for k in _entries:
		out.append(str(k))
	out.sort()
	return out


func modules() -> Array[String]:
	var out: Array[String] = []
	for k in _mod_dirs:
		out.append(str(k))
	out.sort()
	return out


func module_dir(mod_id: String) -> String:
	return str(_mod_dirs.get(mod_id, ""))


func has_draft(id: String) -> bool:
	return _drafts.has(id)


func load_fault(id: String) -> Dictionary:
	return _load_faults.get(id, {})


# ---------------------------------------------------------------- Lesen

## Gültiger Inhalt: Grundlage, darüber Pakete, darüber Entwurf. Aufrufer dürfen ihn nicht ändern.
func read(id: String) -> Variant:
	if _drafts.has(id):
		return _drafts[id]
	if _packages.has(id):
		return _packages[id]
	return base(id)


## Wie `read`, aber als eigene Kopie, die der Aufrufer verändern darf.
func copy(id: String) -> Variant:
	return read(id).duplicate(true)


## Nur die Datei auf der Platte; liest erst beim ersten Zugriff.
func base(id: String) -> Variant:
	if not _entries.has(id):
		return {}
	if not _base.has(id):
		_load_base(id)
	return _base[id]


## Verwirft den zwischengespeicherten Dateistand, sodass beim nächsten Lesen neu geladen wird.
func reload_base(id: String) -> void:
	_base.erase(id)
	_disk_digest.erase(id)
	_load_faults.erase(id)
	_digest_cache = ""


func _load_base(id: String) -> void:
	var e: Dictionary = _entries[id]
	var path: String = e.file
	if not FileAccess.file_exists(path):
		var f := OmgSchema.fault("error", "broken_json", id, [], {"file": path, "line": 0, "error": "missing"})
		_load_faults[id] = f
		problems.append(f)
		_log_error("%s:0: Datei fehlt" % path)
		_base[id] = _empty_for(e.schema)
		return
	var bytes := FileAccess.get_file_as_bytes(path)
	_disk_digest[id] = _sha256_bytes(bytes)
	var parsed := parse_json(bytes.get_string_from_utf8(), path, id)
	if not parsed.ok:
		_load_faults[id] = parsed.fault
		problems.append(parsed.fault)
		_log_error("%s:%d: %s" % [path, int(parsed.fault.args.get("line", 0)), str(parsed.fault.args.get("error", ""))])
		_base[id] = _empty_for(e.schema)
		return
	_load_faults.erase(id)
	_base[id] = parsed.data


static func _empty_for(schema: Dictionary) -> Variant:
	return [] if str(schema.get("shape", "map")) == "list" else {}


## Alle Kataloge mit Kennung, Modul, Datei, Form, Fassung, Einträgen, Prüfsumme und Entwurfsstand.
func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in ids():
		var e: Dictionary = _entries[id]
		var s: Dictionary = e.schema
		var data: Variant = read(id)
		out.append({
			"id": id,
			"module": e.module,
			"file": e.file,
			"shape": str(s.get("shape", "map")),
			"version": int(s.get("version", 1)),
			"count": _count_of(s, data),
			"digest": _sha256_text(format(data)),
			"draft": _drafts.has(id),
		})
	return out


static func _count_of(schema: Dictionary, data: Variant) -> int:
	var shape := str(schema.get("shape", "map"))
	if shape == "map" and data is Dictionary:
		return data.size()
	if shape == "list" and data is Array:
		return data.size()
	if shape == "parts" and data is Dictionary:
		var main := str(schema.get("main", ""))
		if main != "" and data.has(main):
			var v: Variant = data[main]
			return v.size() if (v is Dictionary or v is Array) else 1
		var total := 0
		for k in schema.get("parts", {}):
			if data.has(k):
				var v: Variant = data[k]
				total += v.size() if (v is Dictionary or v is Array) else 1
		return total
	return 0


## Beschreibung aus V-03 für diesen Katalog.
func about(id: String) -> Dictionary:
	return _entries[id].schema if _entries.has(id) else {}


## Prüft `data` gegen V-03; ohne Angabe wird der aktuelle Stand von `id` geprüft.
func check(id: String, data: Variant = null) -> Array[Dictionary]:
	if not _entries.has(id):
		return [OmgSchema.fault("hint", "not_described", id, [], {})]
	var target: Variant = data
	if target == null:
		target = read(id)
	if not _drafts.has(id) and _load_faults.has(id) and (data == null or data == _base.get(id)):
		return [_load_faults[id]]
	return OmgSchema.check(self, id, target)


# ---------------------------------------------------------------- Entwurf und Schreiben

## Setzt einen Entwurf; nur im Studio (`atelier`) erlaubt.
func draft(id: String, data: Variant) -> void:
	if not is_atelier():
		_log_error("Entwurf nur im Studio erlaubt: " + id)
		return
	if not _entries.has(id):
		_log_error("Unbekannter Katalog: " + id)
		return
	_drafts[id] = data.duplicate(true) if (data is Dictionary or data is Array) else data
	changed.emit(id)


## Verwirft einen Entwurf; nur im Studio (`atelier`) erlaubt.
func discard(id: String) -> void:
	if not is_atelier():
		_log_error("Verwerfen nur im Studio erlaubt: " + id)
		return
	if _drafts.has(id):
		_drafts.erase(id)
		changed.emit(id)


## Prüft, sichert die alte Fassung in `<Datenordner>/atelier/history/` und schreibt atomar.
func write(id: String, data: Variant, note := "") -> Dictionary:
	if not is_atelier():
		var f := OmgSchema.fault("error", "not_allowed", id, [], {})
		_log_error("Schreiben nur im Studio erlaubt: " + id)
		return {"ok": false, "faults": [f], "path": ""}
	if not _entries.has(id):
		return {"ok": false, "faults": [OmgSchema.fault("error", "missing", id, [], {"field": id})], "path": ""}
	var e: Dictionary = _entries[id]
	var raw_path: String = e.file
	if OS.has_feature("template") and raw_path.begins_with("res://"):
		var f := OmgSchema.fault("error", "read_only", id, [], {"file": raw_path})
		return {"ok": false, "faults": [f], "path": raw_path}
	var target := ProjectSettings.globalize_path(raw_path) if raw_path.begins_with("res://") else raw_path
	# Erst laden, falls noch nicht geschehen, damit die Prüfsumme der Platte bekannt ist.
	var old_data: Variant = base(id)
	if FileAccess.file_exists(target) and _disk_digest.has(id):
		var now_digest := _sha256_bytes(FileAccess.get_file_as_bytes(target))
		if now_digest != _disk_digest[id]:
			var f := OmgSchema.fault("error", "changed_on_disk", id, [], {"file": raw_path})
			return {"ok": false, "faults": [f], "path": target}
	var faults := check(id, data)
	for f in faults:
		if f.level == "error":
			return {"ok": false, "faults": faults, "path": target}
	var paths := _diff_paths(old_data, data)
	_backup_file(target, e.module, e.name, id, paths, note)
	var text_out := format(data)
	if not _atomic_write(target, text_out):
		var f := OmgSchema.fault("error", "write_failed", id, [], {"file": target})
		return {"ok": false, "faults": [f], "path": target}
	_write_related_texts(e.module, id, note)
	_base[id] = data.duplicate(true) if (data is Dictionary or data is Array) else data
	_disk_digest[id] = _sha256_bytes(text_out.to_utf8_buffer())
	_load_faults.erase(id)
	_drafts.erase(id)
	_digest_cache = ""
	changed.emit(id)
	return {"ok": true, "faults": faults, "path": target}


func _write_related_texts(primary_module: String, id: String, note: String) -> void:
	if _text_drafts.is_empty():
		return
	var mods_to_save := {}
	if _text_drafts.has(primary_module):
		mods_to_save[primary_module] = true
	# Auch Texte in Partnermodulen mitnehmen, die im Katalog-Schema vorkommen (z. B. structures.kind.*).
	var prefixes := _schema_text_prefixes(about(id))
	for m in _text_drafts:
		if mods_to_save.has(m):
			continue
		for l in _text_drafts[m]:
			for k in _text_drafts[m][l]:
				for p in prefixes:
					if str(k).begins_with(p):
						mods_to_save[m] = true
						break
	for m in mods_to_save:
		_commit_module_texts(str(m), id, note)


func _commit_module_texts(mod_id: String, id: String, note: String) -> void:
	if not _text_drafts.has(mod_id) or not _mod_dirs.has(mod_id):
		return
	var dir: String = _mod_dirs[mod_id]
	if OS.has_feature("template") and dir.begins_with("res://"):
		return
	var loc_dir := (ProjectSettings.globalize_path(dir) if dir.begins_with("res://") else dir).path_join("locale")
	DirAccess.make_dir_recursive_absolute(loc_dir)
	for lang in _text_drafts[mod_id].keys():
		var merged := module_texts(mod_id, str(lang))
		var target := loc_dir.path_join(str(lang) + ".json")
		var old_map: Dictionary = _text_base.get(mod_id, {}).get(lang, {})
		var paths := _diff_paths(old_map, merged)
		_backup_file(target, mod_id, "locale_" + str(lang), "%s/locale/%s" % [mod_id, lang], paths, note if note != "" else id)
		if _atomic_write(target, format(merged)):
			if not _text_base.has(mod_id):
				_text_base[mod_id] = {}
			_text_base[mod_id][lang] = merged
	_text_drafts.erase(mod_id)


static func _schema_text_prefixes(schema: Dictionary) -> Array[String]:
	var out: Array[String] = []
	_collect_text_prefixes(schema, out)
	return out


static func _collect_text_prefixes(node: Variant, out: Array[String]) -> void:
	if not node is Dictionary:
		return
	if node.has("texts") and node.texts is Dictionary:
		for group in ["must", "may"]:
			for rule in node.texts.get(group, []):
				var pat := str(rule) if rule is String else str(rule.get("key", ""))
				var cut := pat.find("{")
				var hash_at := pat.find("#")
				if hash_at >= 0 and (cut < 0 or hash_at < cut):
					cut = hash_at
				var pre := pat.substr(0, cut) if cut > 0 else pat
				if pre != "" and not pre in out:
					out.append(pre)
	for k in ["parts", "then"]:
		if node.has(k):
			var sub: Variant = node[k]
			if sub is Dictionary:
				for p in sub:
					_collect_text_prefixes(sub[p], out)
			elif sub is Array:
				for el in sub:
					_collect_text_prefixes(el, out)


func _backup_file(target: String, mod_id: String, name: String, id: String, paths: Array, note: String) -> void:
	if _kernel == null or not _kernel.has_method("data_dir"):
		return
	var hist_dir: String = _kernel.data_dir().path_join("atelier/history")
	DirAccess.make_dir_recursive_absolute(hist_dir)
	var iso := Time.get_datetime_string_from_system(true)
	var stamp := "%s-%06d" % [iso.replace(":", "").replace("-", "").replace("T", "_"), Time.get_ticks_usec() % 1000000]
	var backup_name := "%s-%s-%s.json" % [stamp, mod_id.validate_filename(), name.validate_filename()]
	var backup_path := hist_dir.path_join(backup_name)
	if FileAccess.file_exists(target):
		var raw := FileAccess.get_file_as_bytes(target)
		var bf := FileAccess.open(backup_path, FileAccess.WRITE)
		if bf != null:
			bf.store_buffer(raw)
			bf.close()
	var log_path := hist_dir.path_join("history.jsonl")
	var line := _fmt_inline({"time": iso, "id": id, "backup": backup_name, "paths": paths, "note": note}) + "\n"
	var lf: FileAccess
	if FileAccess.file_exists(log_path):
		lf = FileAccess.open(log_path, FileAccess.READ_WRITE)
		if lf != null:
			lf.seek_end()
	else:
		lf = FileAccess.open(log_path, FileAccess.WRITE)
	if lf != null:
		lf.store_string(line)
		lf.close()


## Atomares Schreiben wie in `framework/saves.gd`: erst `.tmp`, dann tauschen, ohne `.bak` liegen zu lassen.
static func _atomic_write(target: String, content_text: String) -> bool:
	var dir := target.get_base_dir()
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	var tmp := target + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(content_text)
	f.close()
	var bak := target + ".bak"
	var had := FileAccess.file_exists(target)
	if had:
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		if DirAccess.rename_absolute(target, bak) != OK:
			DirAccess.remove_absolute(tmp)
			return false
	if DirAccess.rename_absolute(tmp, target) != OK:
		if had and FileAccess.file_exists(bak):
			DirAccess.rename_absolute(bak, target)
		DirAccess.remove_absolute(tmp)
		return false
	if had and FileAccess.file_exists(bak):
		DirAccess.remove_absolute(bak)
	return true


static func _diff_paths(a: Variant, b: Variant, prefix := "") -> Array:
	var out: Array = []
	if typeof(a) != typeof(b):
		return [prefix if prefix != "" else "$"]
	if a is Dictionary:
		var seen := {}
		for k in a:
			seen[k] = true
			var p := "%s.%s" % [prefix, k] if prefix != "" else str(k)
			if not b.has(k):
				out.append(p)
			elif a[k] != b[k]:
				out.append_array(_diff_paths(a[k], b[k], p))
		for k in b:
			if not seen.has(k):
				out.append("%s.%s" % [prefix, k] if prefix != "" else str(k))
		return out
	if a is Array:
		if a != b:
			return [prefix if prefix != "" else "$"]
		return []
	return [] if a == b else [prefix if prefix != "" else "$"]


# ---------------------------------------------------------------- Texte

func _ensure_texts() -> void:
	if _texts_loaded:
		return
	_texts_loaded = true
	for mod_id in modules():
		var loc_dir: String = _mod_dirs[mod_id].path_join("locale")
		if not DirAccess.dir_exists_absolute(loc_dir):
			continue
		var files := ResourceLoader.list_directory(loc_dir) if loc_dir.begins_with("res://") else DirAccess.get_files_at(loc_dir)
		for f in files:
			if not f.ends_with(".json"):
				continue
			var lang := f.get_basename()
			var full := loc_dir.path_join(f)
			var parsed := parse_json(FileAccess.get_file_as_string(full), full, "%s/locale/%s" % [mod_id, lang])
			if not parsed.ok or not parsed.data is Dictionary:
				if not parsed.ok:
					problems.append(parsed.fault)
					_log_error("%s:%d: %s" % [full, int(parsed.fault.args.get("line", 0)), str(parsed.fault.args.get("error", ""))])
				continue
			if not _text_base.has(mod_id):
				_text_base[mod_id] = {}
			_text_base[mod_id][lang] = parsed.data
			for k in parsed.data:
				_text_key_mod[str(k)] = mod_id


func languages() -> Array[String]:
	_ensure_texts()
	var set := {}
	for m in _text_base:
		for l in _text_base[m]:
			set[str(l)] = true
	for m in _text_drafts:
		for l in _text_drafts[m]:
			set[str(l)] = true
	var out: Array[String] = []
	for l in set:
		out.append(str(l))
	out.sort()
	return out


func text_raw(key: String, lang: String) -> Variant:
	_ensure_texts()
	for m in _text_drafts:
		var lm: Dictionary = _text_drafts[m].get(lang, {})
		if lm.has(key):
			return str(lm[key])
	var owner := str(_text_key_mod.get(key, ""))
	if owner != "":
		var lm: Dictionary = _text_base.get(owner, {}).get(lang, {})
		if lm.has(key):
			return str(lm[key])
	for m in _text_base:
		var lm: Dictionary = _text_base[m].get(lang, {})
		if lm.has(key):
			return str(lm[key])
	return null


func has_text(key: String, lang := "") -> bool:
	var l: String = lang if lang != "" else (str(_kernel.loc.language) if _kernel != null and _kernel.loc != null else OmgLoc.FALLBACK)
	return text_raw(key, l) != null


## Liest den unverarbeiteten Text für `key` und `lang` (Entwurf vor Datei).
func text(key: String, lang := "") -> String:
	if lang != "":
		var raw: Variant = text_raw(key, lang)
		return "" if raw == null else str(raw)
	var cur: String = str(_kernel.loc.language) if _kernel != null and _kernel.loc != null else OmgLoc.FALLBACK
	var raw: Variant = text_raw(key, cur)
	if raw == null and cur != OmgLoc.FALLBACK:
		raw = text_raw(key, OmgLoc.FALLBACK)
	return "" if raw == null else str(raw)


## Setzt einen Text als Entwurf und aktualisiert `Omg.loc` für die Vorschau.
func set_text(mod_id: String, key: String, lang: String, value: String) -> void:
	if not is_atelier():
		_log_error("Textänderung nur im Studio erlaubt: " + key)
		return
	_ensure_texts()
	if not _text_drafts.has(mod_id):
		_text_drafts[mod_id] = {}
	if not _text_drafts[mod_id].has(lang):
		_text_drafts[mod_id][lang] = {}
	_text_drafts[mod_id][lang][key] = value
	_text_key_mod[key] = mod_id
	if _kernel != null and _kernel.loc != null:
		if not _kernel.loc.tables.has(lang):
			_kernel.loc.tables[lang] = {}
		_kernel.loc.tables[lang][key] = value
		if lang == _kernel.loc.language or lang == OmgLoc.FALLBACK:
			_kernel.loc.language_changed.emit()
	changed.emit("%s/locale" % mod_id)


func module_texts(mod_id: String, lang: String) -> Dictionary:
	_ensure_texts()
	var out: Dictionary = _text_base.get(mod_id, {}).get(lang, {}).duplicate()
	var d: Dictionary = _text_drafts.get(mod_id, {}).get(lang, {})
	for k in d:
		out[k] = d[k]
	return out


func text_module(key: String) -> String:
	_ensure_texts()
	return str(_text_key_mod.get(key, ""))


# ---------------------------------------------------------------- Prüfsumme

## Prüfsumme aller gültigen Inhalte ohne Entwürfe, für Netz, Labor und Fehlerberichte.
func digest() -> String:
	if _digest_cache != "":
		return _digest_cache
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	for id in ids():
		var data: Variant = _packages[id] if _packages.has(id) else base(id)
		h.update(("%s\n%s\n" % [id, format(data)]).to_utf8_buffer())
	_digest_cache = h.finish().hex_encode()
	return _digest_cache


# ---------------------------------------------------------------- JSON lesen und formatieren

## Parst JSON und meldet Fehler mit Datei und Zeile, ohne abzustürzen.
static func parse_json(raw: String, file: String, id := "") -> Dictionary:
	var j := JSON.new()
	var err := j.parse(raw)
	if err != OK:
		return {
			"ok": false,
			"data": null,
			"fault": OmgSchema.fault("error", "broken_json", id, [], {
				"file": file,
				"line": j.get_error_line() + 1,
				"error": j.get_error_message(),
			}),
		}
	return {"ok": true, "data": j.data, "fault": {}}


## Gemeinsamer Schreiber nach Vertrag V-02: LF, Tabulator, ganze Zahlen ohne `.0`,
## oberste Ebene je Zeile, Umbruch über 160 Zeichen, Schlüsselreihenfolge erhalten.
static func format(data: Variant) -> String:
	return _fmt_root(data) + "\n"


static func _fmt_root(v: Variant) -> String:
	if v is Dictionary:
		if v.is_empty():
			return "{}"
		var lines := PackedStringArray()
		var keys: Array = v.keys()
		for i in keys.size():
			var k := str(keys[i])
			var comma := "," if i < keys.size() - 1 else ""
			lines.append(_fmt_entry(1, JSON.stringify(k) + ": ", v[keys[i]], comma))
		return "{\n" + "\n".join(lines) + "\n}"
	if v is Array:
		if v.is_empty():
			return "[]"
		var lines := PackedStringArray()
		for i in v.size():
			var comma := "," if i < v.size() - 1 else ""
			lines.append(_fmt_entry(1, "", v[i], comma))
		return "[\n" + "\n".join(lines) + "\n]"
	return _fmt_inline(v)


static func _fmt_entry(depth: int, prefix: String, v: Variant, comma: String) -> String:
	var indent := "\t".repeat(depth)
	var is_box: bool = (v is Dictionary and not v.is_empty()) or (v is Array and not v.is_empty())
	var budget := MAX_LINE - indent.length() - prefix.length()
	if not is_box:
		return indent + prefix + _fmt_inline(v) + comma
	var one := _fmt_inline_capped(v, budget)
	if one != "":
		return indent + prefix + one + comma
	if v is Dictionary:
		var lines := PackedStringArray()
		var keys: Array = v.keys()
		for i in keys.size():
			var k := str(keys[i])
			var c := "," if i < keys.size() - 1 else ""
			lines.append(_fmt_entry(depth + 1, JSON.stringify(k) + ": ", v[keys[i]], c))
		return indent + prefix + "{\n" + "\n".join(lines) + "\n" + indent + "}" + comma
	var lines := PackedStringArray()
	for i in v.size():
		var c := "," if i < v.size() - 1 else ""
		lines.append(_fmt_entry(depth + 1, "", v[i], c))
	return indent + prefix + "[\n" + "\n".join(lines) + "\n" + indent + "]" + comma


## Liefert die einzeilige Form oder leer, sobald `limit` überschritten wird.
static func _fmt_inline_capped(v: Variant, limit: int) -> String:
	if limit < 2:
		return ""
	if v is Dictionary:
		if v.is_empty():
			return "{}"
		var out := "{"
		var first := true
		for k in v:
			var sep := "" if first else ", "
			first = false
			var piece := sep + JSON.stringify(str(k)) + ": "
			if out.length() + piece.length() >= limit:
				return ""
			var val_s := _fmt_inline_capped(v[k], limit - out.length() - piece.length() - 1)
			if val_s == "":
				return ""
			out += piece + val_s
		out += "}"
		return out if out.length() <= limit else ""
	if v is Array:
		if v.is_empty():
			return "[]"
		var out := "["
		for i in v.size():
			var sep := "" if i == 0 else ", "
			if out.length() + sep.length() >= limit:
				return ""
			var val_s := _fmt_inline_capped(v[i], limit - out.length() - sep.length() - 1)
			if val_s == "":
				return ""
			out += sep + val_s
		out += "]"
		return out if out.length() <= limit else ""
	var s := _fmt_inline(v)
	return s if s.length() <= limit else ""


static func _fmt_inline(v: Variant) -> String:
	match typeof(v):
		TYPE_NIL: return "null"
		TYPE_BOOL: return "true" if v else "false"
		TYPE_INT: return str(v)
		TYPE_FLOAT: return _fmt_float(v)
		TYPE_STRING, TYPE_STRING_NAME: return JSON.stringify(str(v))
		TYPE_ARRAY:
			if v.is_empty():
				return "[]"
			var parts := PackedStringArray()
			for el in v:
				parts.append(_fmt_inline(el))
			return "[" + ", ".join(parts) + "]"
		TYPE_DICTIONARY:
			if v.is_empty():
				return "{}"
			var parts := PackedStringArray()
			for k in v:
				parts.append(JSON.stringify(str(k)) + ": " + _fmt_inline(v[k]))
			return "{" + ", ".join(parts) + "}"
	return JSON.stringify(v)


static func _fmt_float(v: float) -> String:
	if not is_finite(v):
		return "0"
	if absf(v) < 9007199254740992.0 and v == floor(v):
		return str(int(v))
	var s := JSON.stringify(v)
	if s.ends_with(".0") and not s.contains("e") and not s.contains("E"):
		return s.substr(0, s.length() - 2)
	return s


static func _sha256_bytes(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish().hex_encode()


static func _sha256_text(text_in: String) -> String:
	return _sha256_bytes(text_in.to_utf8_buffer())


func _log_error(msg: String) -> void:
	if _kernel != null and _kernel.get("log") != null:
		_kernel.log.error("content", msg)
	else:
		push_error("[content] " + msg)
