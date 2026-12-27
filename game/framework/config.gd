class_name OmgConfig
extends RefCounted
## Einstellungen mit angemeldeten Vorgaben und Grenzen. Schlüssel: "modul/name".

signal changed(key: String, value: Variant)

## Schlüssel -> {default, min, max, step, options, label, group}
var entries: Dictionary = {}

var _values: Dictionary = {}
var _path := ""


func setup(dir: String) -> void:
	_path = dir.path_join("settings.json")
	if FileAccess.file_exists(_path):
		var d = JSON.parse_string(FileAccess.get_file_as_string(_path))
		if d is Dictionary:
			_values = d


## Meldet eine Einstellung an. Mit `label` erscheint sie im Einstellungsmenü;
## `label` ist ein Textschlüssel.
func define(key: String, default: Variant, info: Dictionary = {}) -> void:
	var e := info.duplicate()
	e.default = default
	entries[key] = e


func get_value(key: String, fallback: Variant = null) -> Variant:
	if _values.has(key):
		var v = _values[key]
		if entries.has(key):
			return _clean(key, v)
		return v
	return entries[key].default if entries.has(key) else fallback


func set_value(key: String, value: Variant) -> void:
	var v = _clean(key, value) if entries.has(key) else value
	if _values.get(key) == v:
		return
	_values[key] = v
	changed.emit(key, v)
	var f := FileAccess.open(_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_values, "\t"))


func _clean(key: String, value: Variant) -> Variant:
	var e: Dictionary = entries[key]
	if e.has("options"):
		# JSON kennt nur Kommazahlen, deshalb über den Zahlenwert vergleichen.
		for o in e.options:
			if o == value:
				return o
		return e.default
	match typeof(e.default):
		TYPE_INT:
			return clampi(int(value), e.get("min", -2147483648), e.get("max", 2147483647))
		TYPE_FLOAT:
			return clampf(float(value), e.get("min", -INF), e.get("max", INF))
		TYPE_BOOL:
			return bool(value)
	return value
