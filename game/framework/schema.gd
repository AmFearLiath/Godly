class_name OmgSchema
extends RefCounted
## Beschreibung und Prüfung von Inhaltskatalogen nach Vertrag V-03.
##
## Prüft Daten gegen die zugehörige `content.json`: Aufbau (`map`, `list`, `parts`),
## Feldtypen, Wertebereiche, Vokabeln, Verweise, Dateien und zugehörige Texte.

const HEX_CHARS := "0123456789abcdefABCDEF"


## Erzeugt einen einheitlichen Mangel nach Vertrag V-03.
static func fault(level: String, code: String, id: String, path: Array, args: Dictionary = {}) -> Dictionary:
	return {"level": level, "code": code, "id": id, "path": path.duplicate(), "args": args}


## Prüft `data` gegen die Beschreibung von `id`. Liefert alle Mängel in fester Reihenfolge.
static func check(content: OmgContent, id: String, data: Variant) -> Array[Dictionary]:
	var schema := content.about(id)
	var faults: Array[Dictionary] = []
	if schema.is_empty():
		faults.append(fault("hint", "not_described", id, [], {}))
		return faults
	var ctx := {
		"content": content,
		"id": id,
		"module": str(id.split("/")[0]),
		"root": data,
		"faults": faults,
		"ref_cache": {},
		"langs": _langs(content),
		"used_texts": {},
	}
	_check_section(ctx, schema, data, [])
	return faults


static func _langs(content: OmgContent) -> Array[String]:
	var l := content.languages()
	if l.is_empty():
		return ["de", "en"]
	return l


static func _check_section(ctx: Dictionary, spec: Dictionary, data: Variant, path: Array) -> void:
	var shape := str(spec.get("shape", "map"))
	match shape:
		"map":
			if not data is Dictionary:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "map", "got": _type_name(data)}))
				return
			var key_spec: Variant = spec.get("key")
			var entry_spec: Variant = spec.get("entry")
			var unique_fields: Dictionary = {}
			if entry_spec is Dictionary and not entry_spec.has("type"):
				for fn in entry_spec:
					if entry_spec[fn] is Dictionary and entry_spec[fn].get("unique", false) and not str(entry_spec[fn].get("type", "")) in ["list", "picks", "refs"]:
						unique_fields[fn] = {}
			for k in data:
				var ks := str(k)
				var kp := path + [ks]
				if key_spec is Dictionary:
					_check_value(ctx, key_spec, ks, kp)
				var val: Variant = data[k]
				if entry_spec == null:
					ctx.faults.append(fault("hint", "not_described", ctx.id, kp, {}))
				elif entry_spec is Dictionary and entry_spec.has("type"):
					_check_value(ctx, entry_spec, val, kp)
				elif entry_spec is Dictionary:
					_check_row(ctx, entry_spec, val, kp)
					if val is Dictionary:
						for fn in unique_fields:
							if val.has(fn):
								var uk: Variant = _norm_key(val[fn])
								if unique_fields[fn].has(uk):
									ctx.faults.append(fault("error", "duplicate", ctx.id, kp + [fn], {"value": val[fn], "other": unique_fields[fn][uk]}))
								else:
									unique_fields[fn][uk] = ks
			if spec.has("texts"):
				_check_texts_map(ctx, spec.texts, data, path)
		"list":
			if not data is Array:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "list", "got": _type_name(data)}))
				return
			_check_size(ctx, spec, data.size(), path)
			var entry_spec: Variant = spec.get("entry")
			var seen := {}
			var unique_by := str(spec.get("unique_by", ""))
			var unique := bool(spec.get("unique", false))
			for i in data.size():
				var ip := path + [i]
				var el: Variant = data[i]
				if entry_spec == null:
					ctx.faults.append(fault("hint", "not_described", ctx.id, ip, {}))
				elif entry_spec is Dictionary and entry_spec.has("type"):
					_check_value(ctx, entry_spec, el, ip)
				elif entry_spec is Dictionary:
					_check_row(ctx, entry_spec, el, ip)
				if unique:
					var uk: Variant = _norm_key(el)
					if seen.has(uk):
						ctx.faults.append(fault("error", "duplicate", ctx.id, ip, {"value": el, "other": seen[uk]}))
					else:
						seen[uk] = i
				elif unique_by != "" and el is Dictionary and el.has(unique_by):
					var uk: Variant = _norm_key(el[unique_by])
					if seen.has(uk):
						ctx.faults.append(fault("error", "duplicate", ctx.id, ip + [unique_by], {"value": el[unique_by], "other": seen[uk]}))
					else:
						seen[uk] = i
			if spec.has("texts"):
				_check_texts_list(ctx, spec.texts, data, path)
		"parts":
			if not data is Dictionary:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "parts", "got": _type_name(data)}))
				return
			var parts: Dictionary = spec.get("parts", {})
			if parts.is_empty():
				ctx.faults.append(fault("hint", "not_described", ctx.id, path, {}))
				return
			for pname in parts:
				var pspec: Dictionary = parts[pname]
				var pp := path + [pname]
				if not data.has(pname):
					if pspec.get("must", true):
						ctx.faults.append(fault("error", "missing", ctx.id, pp, {"field": pname}))
					continue
				if pspec.has("shape"):
					_check_section(ctx, pspec, data[pname], pp)
				elif pspec.has("type"):
					_check_value(ctx, pspec, data[pname], pp)
				else:
					ctx.faults.append(fault("hint", "not_described", ctx.id, pp, {}))
			for k in data:
				if not parts.has(k):
					ctx.faults.append(fault("hint", "unknown_field", ctx.id, path + [str(k)], {"field": str(k)}))
			if spec.has("texts"):
				_check_texts_entry(ctx, spec.texts, data, {}, path)
		_:
			ctx.faults.append(fault("hint", "not_described", ctx.id, path, {}))


static func _check_row(ctx: Dictionary, fields: Dictionary, data: Variant, path: Array) -> void:
	if not data is Dictionary:
		ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "row", "got": _type_name(data)}))
		return
	for fn in fields:
		var fspec: Dictionary = fields[fn]
		var fp := path + [fn]
		if not data.has(fn):
			if fspec.get("must", false):
				ctx.faults.append(fault("error", "missing", ctx.id, fp, {"field": fn}))
			continue
		_check_value(ctx, fspec, data[fn], fp)
	for k in data:
		if not fields.has(k):
			ctx.faults.append(fault("hint", "unknown_field", ctx.id, path + [str(k)], {"field": str(k)}))


static func _check_value(ctx: Dictionary, spec: Dictionary, val: Variant, path: Array) -> void:
	var t := str(spec.get("type", "any"))
	match t:
		"int":
			if not _is_int(val):
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "int", "got": _type_name(val)}))
				return
			_check_range(ctx, spec, float(val), path)
		"float":
			if not _is_num(val):
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "float", "got": _type_name(val)}))
				return
			_check_range(ctx, spec, float(val), path)
		"bool":
			if not val is bool:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "bool", "got": _type_name(val)}))
		"text":
			if not val is String:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "text", "got": _type_name(val)}))
				return
			var s: String = val
			if spec.get("non_empty", false) and s.strip_edges() == "":
				ctx.faults.append(fault("error", "missing", ctx.id, path, {"field": str(path[-1]) if not path.is_empty() else ""}))
			if spec.has("max_len") and s.length() > int(spec.max_len):
				ctx.faults.append(fault("warn", "too_long", ctx.id, path, {"len": s.length(), "max": int(spec.max_len)}))
		"color":
			if not val is String or not _is_hex_color(val):
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "color", "got": str(val)}))
		"point":
			if not val is Array:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "point", "got": _type_name(val)}))
				return
			var dims := int(spec.get("dims", 0))
			if (dims > 0 and val.size() != dims) or (dims == 0 and not val.size() in [2, 3]):
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "point", "got": "array(%d)" % val.size()}))
				return
			for i in val.size():
				if not _is_num(val[i]):
					ctx.faults.append(fault("error", "type", ctx.id, path + [i], {"want": "float", "got": _type_name(val[i])}))
				else:
					_check_range(ctx, spec, float(val[i]), path + [i])
		"pick":
			if val is Dictionary or val is Array or val == null:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "pick", "got": _type_name(val)}))
				return
			var allowed: Variant = _vocab(ctx, spec.get("of", []), spec)
			if allowed is Array and not _in_list(val, allowed):
				ctx.faults.append(fault("error", "not_in_list", ctx.id, path, {"value": val, "of": allowed}))
		"picks":
			if not val is Array:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "picks", "got": _type_name(val)}))
				return
			_check_size(ctx, spec, val.size(), path)
			var allowed: Variant = _vocab(ctx, spec.get("of", []), spec)
			var seen := {}
			var unique := bool(spec.get("unique", false))
			for i in val.size():
				var el: Variant = val[i]
				if el is Dictionary or el is Array or el == null:
					ctx.faults.append(fault("error", "type", ctx.id, path + [i], {"want": "pick", "got": _type_name(el)}))
					continue
				if allowed is Array and not _in_list(el, allowed):
					ctx.faults.append(fault("error", "not_in_list", ctx.id, path + [i], {"value": el, "of": allowed}))
				if unique:
					var uk: Variant = _norm_key(el)
					if seen.has(uk):
						ctx.faults.append(fault("error", "duplicate", ctx.id, path + [i], {"value": el, "other": seen[uk]}))
					else:
						seen[uk] = i
		"ref":
			if not (val is String or _is_int(val)):
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "ref", "got": _type_name(val)}))
				return
			_check_ref(ctx, spec.get("to", ""), val, path)
		"refs":
			if not val is Array:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "refs", "got": _type_name(val)}))
				return
			_check_size(ctx, spec, val.size(), path)
			var seen := {}
			var unique := bool(spec.get("unique", false))
			for i in val.size():
				var el: Variant = val[i]
				if not (el is String or _is_int(el)):
					ctx.faults.append(fault("error", "type", ctx.id, path + [i], {"want": "ref", "got": _type_name(el)}))
					continue
				_check_ref(ctx, spec.get("to", ""), el, path + [i])
				if unique:
					var uk: Variant = _norm_key(el)
					if seen.has(uk):
						ctx.faults.append(fault("error", "duplicate", ctx.id, path + [i], {"value": el, "other": seen[uk]}))
					else:
						seen[uk] = i
		"file":
			if not val is String:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "file", "got": _type_name(val)}))
				return
			_check_file(ctx, spec, val, path)
		"list":
			if not val is Array:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "list", "got": _type_name(val)}))
				return
			_check_size(ctx, spec, val.size(), path)
			var of_spec: Variant = spec.get("of")
			var seen := {}
			var unique := bool(spec.get("unique", false))
			var unique_by := str(spec.get("unique_by", ""))
			var unique_flat := bool(spec.get("unique_flat", false))
			var flat_seen := {}
			for i in val.size():
				var ip := path + [i]
				var el: Variant = val[i]
				if of_spec is Dictionary:
					_check_value(ctx, of_spec, el, ip)
				if unique:
					var uk: Variant = _norm_key(el)
					if seen.has(uk):
						ctx.faults.append(fault("error", "duplicate", ctx.id, ip, {"value": el, "other": seen[uk]}))
					else:
						seen[uk] = i
				elif unique_by != "":
					var key_val: Variant = el[unique_by] if (el is Dictionary and el.has(unique_by)) else (el if el is String else null)
					if key_val != null:
						var uk: Variant = _norm_key(key_val)
						if seen.has(uk):
							ctx.faults.append(fault("error", "duplicate", ctx.id, ip, {"value": key_val, "other": seen[uk]}))
						else:
							seen[uk] = i
				if unique_flat and el is Array:
					for j in el.size():
						var uk: Variant = _norm_key(el[j])
						if flat_seen.has(uk):
							ctx.faults.append(fault("error", "duplicate", ctx.id, ip + [j], {"value": el[j], "other": flat_seen[uk]}))
						else:
							flat_seen[uk] = [i, j]
		"map":
			if not val is Dictionary:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "map", "got": _type_name(val)}))
				return
			_check_size(ctx, spec, val.size(), path)
			var key_spec: Variant = spec.get("key")
			var of_spec: Variant = spec.get("of")
			for k in val:
				var ks := str(k)
				var kp := path + [ks]
				if key_spec is Dictionary:
					_check_value(ctx, key_spec, ks, kp)
				if of_spec is Dictionary:
					_check_value(ctx, of_spec, val[k], kp)
			if spec.has("texts"):
				_check_texts_map(ctx, spec.texts, val, path)
		"row":
			_check_row(ctx, spec.get("fields", {}), val, path)
		"tuple":
			if not val is Array:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "tuple", "got": _type_name(val)}))
				return
			var parts: Array = spec.get("of", [])
			var min_sz := int(spec.get("min_size", parts.size()))
			if val.size() < min_sz or val.size() > parts.size():
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "tuple(%d)" % parts.size(), "got": "array(%d)" % val.size()}))
				return
			for i in val.size():
				_check_value(ctx, parts[i], val[i], path + [i])
		"call":
			if not val is Array or val.is_empty():
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "call", "got": _type_name(val)}))
				return
			if not val[0] is String:
				ctx.faults.append(fault("error", "type", ctx.id, path + [0], {"want": "text", "got": _type_name(val[0])}))
				return
			var head: String = val[0]
			var of: Variant = _vocab(ctx, spec.get("of", {}), spec)
			if of is Dictionary:
				if not of.has(head):
					ctx.faults.append(fault("error", "not_in_list", ctx.id, path + [0], {"value": head, "of": of.keys()}))
					return
				var arg_specs: Array = of[head]
				if val.size() - 1 != arg_specs.size():
					ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "%s(%d)" % [head, arg_specs.size()], "got": val.size() - 1}))
					return
				for i in arg_specs.size():
					_check_value(ctx, arg_specs[i], val[i + 1], path + [i + 1])
			elif of is Array:
				if not _in_list(head, of):
					ctx.faults.append(fault("error", "not_in_list", ctx.id, path + [0], {"value": head, "of": of}))
		"tag":
			if not val is String:
				ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "tag", "got": _type_name(val)}))
				return
			var segs := str(val).split(":", true, 1)
			var allowed: Variant = _vocab(ctx, spec.get("of", []), spec)
			if allowed is Array and not _in_list(segs[0], allowed):
				ctx.faults.append(fault("error", "not_in_list", ctx.id, path, {"value": segs[0], "of": allowed}))
			if segs.size() > 1 and spec.has("tail"):
				var tail_spec: Dictionary = spec.tail
				var tail_val: Variant = segs[1]
				if str(tail_spec.get("type", "")) == "int":
					if segs[1].is_valid_int():
						tail_val = int(segs[1])
					else:
						ctx.faults.append(fault("error", "type", ctx.id, path, {"want": "int", "got": segs[1]}))
						return
				_check_value(ctx, tail_spec, tail_val, path)
		"either":
			_check_either(ctx, spec.get("of", []), val, path)
		"any":
			ctx.faults.append(fault("hint", "not_described", ctx.id, path, {}))
		_:
			ctx.faults.append(fault("hint", "not_described", ctx.id, path, {}))


static func _check_either(ctx: Dictionary, options: Array, val: Variant, path: Array) -> void:
	if options.is_empty():
		ctx.faults.append(fault("hint", "not_described", ctx.id, path, {}))
		return
	var best_ok: Variant = null
	var best_ok_total := 1 << 30
	var best_err: Array[Dictionary] = []
	var best_err_score := 1 << 30
	for opt in options:
		var trial_faults: Array[Dictionary] = []
		var sub := ctx.duplicate(false)
		sub.faults = trial_faults
		_check_value(sub, opt, val, path)
		var errs := 0
		var top_type_err := false
		for f in trial_faults:
			if f.level == "error":
				errs += 1
				if f.code == "type" and f.path == path:
					top_type_err = true
		if errs == 0:
			if trial_faults.size() < best_ok_total:
				best_ok_total = trial_faults.size()
				best_ok = trial_faults
		else:
			var score := errs + (1000 if top_type_err else 0)
			if score < best_err_score:
				best_err_score = score
				best_err = trial_faults
	if best_ok != null:
		ctx.faults.append_array(best_ok)
	else:
		ctx.faults.append_array(best_err)


static func _check_range(ctx: Dictionary, spec: Dictionary, num: float, path: Array) -> void:
	var lo: Variant = spec.get("min")
	var hi: Variant = spec.get("max")
	if (lo != null and num < float(lo)) or (hi != null and num > float(hi)):
		var a := {"value": num}
		if lo != null:
			a["min"] = lo
		if hi != null:
			a["max"] = hi
		ctx.faults.append(fault("warn", "range", ctx.id, path, a))


static func _check_size(ctx: Dictionary, spec: Dictionary, count: int, path: Array) -> void:
	var lo: Variant = spec.get("min")
	var hi: Variant = spec.get("max")
	if (lo != null and count < int(lo)) or (hi != null and count > int(hi)):
		var a := {"value": count}
		if lo != null:
			a["min"] = int(lo)
		if hi != null:
			a["max"] = int(hi)
		ctx.faults.append(fault("warn", "range", ctx.id, path, a))


static func _vocab(ctx: Dictionary, raw: Variant, spec: Dictionary) -> Variant:
	if raw is String and raw.begins_with("@"):
		var content: OmgContent = ctx.content
		var key: String = str(raw).substr(1)
		if content.vocab_override.has(key):
			return content.vocab_override[key]
		var dot: int = key.find(".")
		if dot > 0:
			var mod_id: String = key.substr(0, dot)
			var vname: String = key.substr(dot + 1)
			var m := content.module(mod_id)
			if m != null and m.has_method("vocabulary"):
				return m.call("vocabulary", vname)
		return spec.get("fallback")
	return raw


static func _check_ref(ctx: Dictionary, to: Variant, val: Variant, path: Array) -> void:
	var targets: Array = to if to is Array else [to]
	var norm: Variant = _norm_key(val)
	for t in targets:
		var ts := str(t)
		if ts == "":
			continue
		var pool := _ref_pool(ctx, ts)
		if pool.has(norm):
			return
	ctx.faults.append(fault("error", "dead_ref", ctx.id, path, {"value": val, "to": to}))


static func _ref_pool(ctx: Dictionary, target: String) -> Dictionary:
	if ctx.ref_cache.has(target):
		return ctx.ref_cache[target]
	var pool := {}
	var row_field := ""
	var main := target
	var hash_at := main.find("#")
	if hash_at >= 0:
		row_field = main.substr(hash_at + 1)
		main = main.substr(0, hash_at)
	var dot := main.find(".")
	var cat := main if dot < 0 else main.substr(0, dot)
	var sub: PackedStringArray = PackedStringArray() if dot < 0 else main.substr(dot + 1).split(".")
	var content: OmgContent = ctx.content
	var node: Variant = ctx.root if cat == ctx.id else content.read(cat)
	for s in sub:
		if node is Dictionary and node.has(s):
			node = node[s]
		else:
			node = null
			break
	if node is Dictionary:
		for k in node:
			pool[_norm_key(str(k))] = true
	elif node is Array:
		for el in node:
			if row_field != "":
				if el is Dictionary and el.has(row_field):
					pool[_norm_key(el[row_field])] = true
			else:
				pool[_norm_key(el)] = true
	ctx.ref_cache[target] = pool
	return pool


static func _check_file(ctx: Dictionary, spec: Dictionary, val: String, path: Array) -> void:
	if val == "":
		if spec.get("non_empty", false):
			ctx.faults.append(fault("warn", "missing_file", ctx.id, path, {"file": val}))
		return
	var names: Array[String] = []
	if spec.get("variants", false) and val.contains("|"):
		for p in val.split("|"):
			names.append(p)
	else:
		names.append(val)
	var bases: Array = spec.get("base", []) if spec.get("base") is Array else ([str(spec.base)] if spec.has("base") else [])
	var exts: Array = spec.get("ext", []) if spec.get("ext") is Array else ([str(spec.ext)] if spec.has("ext") else [])
	for n in names:
		if spec.get("allow_kit", false) and n.begins_with("@"):
			continue
		if not _file_exists(n, bases, exts):
			ctx.faults.append(fault("warn", "missing_file", ctx.id, path, {"file": n, "kind": str(spec.get("kind", ""))}))


static func _file_exists(name: String, bases: Array, exts: Array) -> bool:
	if name.begins_with("res://") or name.is_absolute_path():
		return FileAccess.file_exists(name) or ResourceLoader.exists(name)
	var b_list: Array = bases if not bases.is_empty() else ["res://assets/"]
	var e_list: Array = exts if not exts.is_empty() else [""]
	for b in b_list:
		var base_s := str(b)
		for e in e_list:
			var full := base_s + name + str(e)
			if FileAccess.file_exists(full) or ResourceLoader.exists(full):
				return true
	return false


# ---------------------------------------------------------------- Textprüfung

static func _check_texts_map(ctx: Dictionary, tspec: Dictionary, data: Dictionary, path: Array) -> void:
	for k in data:
		var ks := str(k)
		var vars := {"id": ks}
		if data[k] is Dictionary and data[k].has("id"):
			vars["entry_id"] = str(_norm_key(data[k].id))
		_check_texts_entry(ctx, tspec, data[k], vars, path + [ks])
	_check_unused_texts(ctx, tspec, path)


static func _check_texts_list(ctx: Dictionary, tspec: Dictionary, data: Array, path: Array) -> void:
	for i in data.size():
		var vars := {"id": str(i + 1), "n": str(i + 1), "index": str(i), "_index": i}
		if data[i] is Dictionary and data[i].has("id"):
			vars["id"] = str(_norm_key(data[i].id))
		_check_texts_entry(ctx, tspec, data[i], vars, path + [i])
	_check_unused_texts(ctx, tspec, path)


static func _check_texts_entry(ctx: Dictionary, tspec: Dictionary, entry: Variant, vars: Dictionary, path: Array) -> void:
	for rule in tspec.get("must", []):
		_eval_text_rule(ctx, rule, entry, vars, path, "error")
	for rule in tspec.get("may", []):
		_eval_text_rule(ctx, rule, entry, vars, path, "warn")


static func _eval_text_rule(ctx: Dictionary, rule: Variant, entry: Variant, vars: Dictionary, path: Array, level: String) -> void:
	if rule is String:
		_check_text_pattern(ctx, rule, vars, path, level, 0)
		return
	if not rule is Dictionary:
		return
	if rule.has("min_index") and int(vars.get("_index", 0)) < int(rule.min_index):
		return
	if rule.has("when") and not _matches_when(entry, rule.when):
		return
	var max_len := int(rule.get("max_len", 0))
	var sub_level := str(rule.get("level", level))
	if rule.get("count_self", false) and _is_int(entry) and rule.has("key"):
		var offset := int(rule.get("offset", 1))
		for i in int(entry):
			var pat := _sub_vars(str(rule.key), vars).replace("#", str(i + offset))
			_check_text_key(ctx, pat, path, sub_level, max_len, true)
		return
	if rule.has("from"):
		var target: Variant = _resolve_from(entry, str(rule.from))
		if target == null:
			return
		if target is Array:
			var offset := int(rule.get("offset", 1))
			var as_name := str(rule.get("as", "#"))
			var only_type := str(rule.get("only_type", ""))
			for i in target.size():
				var el: Variant = target[i]
				if only_type == "row" and not el is Dictionary:
					continue
				if only_type == "text" and not el is String:
					continue
				var nv := vars.duplicate()
				if as_name == "#":
					nv["#"] = str(i + offset)
				else:
					nv[as_name] = str(el) if not el is Dictionary else str(el.get("id", i + offset))
				if rule.has("then"):
					for sub in rule.then:
						_eval_text_rule(ctx, sub, el, nv, path, sub_level)
				elif rule.has("key"):
					var pat := _sub_vars(str(rule.key), nv)
					if pat.contains("#") and as_name == "#":
						pat = pat.replace("#", str(i + offset))
					_check_text_pattern(ctx, pat, nv, path, sub_level, max_len)
		elif target is Dictionary:
			var as_name := str(rule.get("as", "k"))
			for k in target:
				var nv := vars.duplicate()
				nv[as_name] = str(k)
				if rule.has("then"):
					for sub in rule.then:
						_eval_text_rule(ctx, sub, target[k], nv, path, sub_level)
				elif rule.has("key"):
					_check_text_pattern(ctx, str(rule.key), nv, path, sub_level, max_len)
		return
	if rule.has("count") and rule.has("key"):
		var offset := int(rule.get("offset", 1))
		for i in int(rule.count):
			var pat := _sub_vars(str(rule.key), vars).replace("#", str(i + offset))
			_check_text_key(ctx, pat, path, sub_level, max_len, true)
		return
	if rule.has("key"):
		_check_text_pattern(ctx, str(rule.key), vars, path, sub_level, max_len)


static func _resolve_from(entry: Variant, field: String) -> Variant:
	if field == ".":
		return entry
	if not entry is Dictionary:
		return null
	var cur: Variant = entry
	for part in field.split("."):
		if cur is Dictionary and cur.has(part):
			cur = cur[part]
		else:
			return null
	return cur


static func _matches_when(entry: Variant, cond: Dictionary) -> bool:
	if not entry is Dictionary:
		return false
	for k in cond:
		var want: Variant = cond[k]
		if k == "has":
			var list: Array = want if want is Array else [want]
			for f in list:
				if not entry.has(f):
					return false
		elif k == "!has":
			var list: Array = want if want is Array else [want]
			for f in list:
				if entry.has(f):
					return false
		elif want is Dictionary:
			if want.has("!="):
				if _same(entry.get(k), want["!="]):
					return false
				continue
			if not entry.has(k) or not _is_num(entry[k]):
				return false
			var v := float(entry[k])
			if want.has(">=") and not (v >= float(want[">="])):
				return false
			if want.has(">") and not (v > float(want[">"])):
				return false
			if want.has("<=") and not (v <= float(want["<="])):
				return false
			if want.has("<") and not (v < float(want["<"])):
				return false
			if want.has("==") and not is_equal_approx(v, float(want["=="])):
				return false
		else:
			var actual: Variant = entry.get(k, false if want is bool else null)
			if not _same(actual, want):
				return false
	return true


static func _sub_vars(pattern: String, vars: Dictionary) -> String:
	var out := pattern
	for k in vars:
		if k != "#":
			out = out.replace("{%s}" % k, str(vars[k]))
	return out


static func _check_text_pattern(ctx: Dictionary, pattern: String, vars: Dictionary, path: Array, level: String, max_len: int) -> void:
	var pat := _sub_vars(pattern, vars)
	if not pat.contains("#"):
		_check_text_key(ctx, pat, path, level, max_len, true)
		return
	var content: OmgContent = ctx.content
	var langs: Array[String] = ctx.langs
	var i := 1
	while true:
		var key := pat.replace("#", str(i))
		var any := false
		for l in langs:
			if content.has_text(key, l):
				any = true
				break
		if not any:
			break
		_check_text_key(ctx, key, path, level, max_len, true)
		i += 1


static func _check_text_key(ctx: Dictionary, key: String, path: Array, level: String, max_len: int, require_present: bool) -> void:
	ctx.used_texts[key] = true
	var content: OmgContent = ctx.content
	var langs: Array[String] = ctx.langs
	var present := {}
	for l in langs:
		var raw: Variant = content.text_raw(key, l)
		if raw == null or str(raw).strip_edges() == "":
			if require_present:
				ctx.faults.append(fault(level, "missing_text", ctx.id, path, {"key": key, "lang": l}))
		else:
			present[l] = str(raw)
			if max_len > 0 and str(raw).length() > max_len:
				ctx.faults.append(fault("warn", "too_long", ctx.id, path, {"key": key, "lang": l, "len": str(raw).length(), "max": max_len}))
	if present.is_empty():
		return
	var ref_lang := OmgLoc.FALLBACK if present.has(OmgLoc.FALLBACK) else str(present.keys()[0])
	var ref_slots := OmgLoc.slots(present[ref_lang])
	if ref_slots == ["?"]:
		ctx.faults.append(fault("error", "placeholder", ctx.id, path, {"key": key, "lang": ref_lang, "want": [], "got": ref_slots}))
	for l in present:
		var s := OmgLoc.slots(present[l])
		if s == ["?"] and l != ref_lang:
			ctx.faults.append(fault("error", "placeholder", ctx.id, path, {"key": key, "lang": l, "want": ref_slots, "got": s}))
		elif l != ref_lang and ref_slots != ["?"] and s != ref_slots:
			ctx.faults.append(fault("error", "placeholder", ctx.id, path, {"key": key, "lang": l, "want": ref_slots, "got": s}))


static func _check_unused_texts(ctx: Dictionary, tspec: Dictionary, path: Array) -> void:
	var prefixes: Array = []
	if tspec.has("own_prefix"):
		prefixes = tspec.own_prefix if tspec.own_prefix is Array else [str(tspec.own_prefix)]
	if prefixes.is_empty():
		return
	var content: OmgContent = ctx.content
	var all_keys := {}
	for m in content.modules():
		for l in ctx.langs:
			for k in content.module_texts(m, l):
				all_keys[k] = true
	var sorted := all_keys.keys()
	sorted.sort()
	for k in sorted:
		var ks := str(k)
		if ctx.used_texts.has(ks):
			continue
		for p in prefixes:
			if ks.begins_with(str(p)):
				ctx.faults.append(fault("hint", "maybe_unused", ctx.id, path, {"key": ks}))
				break


# ---------------------------------------------------------------- Hilfsfunktionen

static func _is_int(v: Variant) -> bool:
	if v is int:
		return true
	if v is float:
		return is_finite(v) and v == floor(v)
	return false


static func _is_num(v: Variant) -> bool:
	return v is int or (v is float and is_finite(v))


static func _is_hex_color(s: String) -> bool:
	if not s.begins_with("#") or not s.length() in [7, 9]:
		return false
	for i in range(1, s.length()):
		if not HEX_CHARS.contains(s[i]):
			return false
	return true


static func _norm_key(v: Variant) -> Variant:
	if v is float and is_finite(v) and v == floor(v) and absf(v) < 9007199254740992.0:
		return int(v)
	return v


static func _in_list(val: Variant, list: Array) -> bool:
	var n: Variant = _norm_key(val)
	for o in list:
		if _same(_norm_key(o), n):
			return true
	return false


## Vergleich ohne Skriptfehler: GDScript bricht ab, wenn man etwa Zahl und Text mit `==` vergleicht.
static func _same(a: Variant, b: Variant) -> bool:
	return (typeof(a) == typeof(b) or _is_num(a) and _is_num(b)) and a == b


static func _type_name(v: Variant) -> String:
	match typeof(v):
		TYPE_NIL: return "null"
		TYPE_BOOL: return "bool"
		TYPE_INT: return "int"
		TYPE_FLOAT: return "float"
		TYPE_STRING, TYPE_STRING_NAME: return "text"
		TYPE_ARRAY: return "list"
		TYPE_DICTIONARY: return "map"
	return type_string(typeof(v))
