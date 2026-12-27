class_name OmgLoc
extends RefCounted
## Lokalisierung. Je Ordner eine Datei `<sprache>.json` mit flachen Schlüsseln.
##
## Schreibweise in den Texten:
##   {name}                                     Wert einsetzen
##   {n|one=# Baum|other=# Bäume}               Mehrzahl, # ist die Zahl
##   {g|f=ihre|m=seine|other=deren}             Auswahl nach Wert
## Varianten eines Textes: Schlüssel `x.1`, `x.2`, ... über `variants("x")`.

signal language_changed

const FALLBACK := "en"

static var _self: OmgLoc

## sprache -> {schlüssel: text}
var tables: Dictionary = {}
var language := FALLBACK
## Angaben, die überall gelten, etwa die Namen der Dörfer dieser Welt: {own}, {free}, {foe}
var names: Dictionary = {}
## Schlüssel, die zur Laufzeit gefehlt haben.
var missing: Dictionary = {}
var folders: Array[String] = []

var _kernel: Node


func setup(kernel: Node) -> void:
	_kernel = kernel
	_self = self
	kernel.config.define("core/language", system_language())


func add_folder(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	folders.append(path)
	for f in ResourceLoader.list_directory(path) if path.begins_with("res://") else DirAccess.get_files_at(path):
		if not f.ends_with(".json"):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(path.path_join(f)))
		if not data is Dictionary:
			push_error("Sprachdatei fehlerhaft: " + path.path_join(f))
			continue
		var lang := f.get_basename()
		if not tables.has(lang):
			tables[lang] = {}
		tables[lang].merge(data, true)


func system_language() -> String:
	var l := OS.get_locale_language()
	return l if l in ["de", "en"] or tables.has(l) else FALLBACK


func languages() -> Array:
	var l := tables.keys()
	l.sort()
	return l


func set_language(lang: String) -> void:
	language = lang if tables.has(lang) else FALLBACK
	TranslationServer.set_locale(language)
	language_changed.emit()


## Übersetzt `key` und setzt `args` ein. Fehlende Schlüssel fallen auf Englisch
## zurück und erscheinen sonst sichtbar in eckigen Klammern.
static func t(key: String, args: Dictionary = {}) -> String:
	return _self.text(key, args)


func text(key: String, args: Dictionary = {}) -> String:
	var raw = tables.get(language, {}).get(key)
	if raw == null:
		raw = tables.get(FALLBACK, {}).get(key)
		missing[key] = language
	if raw == null:
		return "[%s]" % key
	return fill(str(raw), args.merged(names) if not names.is_empty() else args, language)


func has(key: String) -> bool:
	return tables.get(language, {}).has(key) or tables.get(FALLBACK, {}).has(key)


## Alle durchnummerierten Varianten eines Schlüssels.
func variants(key: String) -> Array[String]:
	var out: Array[String] = []
	var i := 1
	while has("%s.%d" % [key, i]):
		out.append("%s.%d" % [key, i])
		i += 1
	return out


## Bindet eine Texteigenschaft an einen Schlüssel, auch über Sprachwechsel hinweg.
static func bind(node: Object, property: String, key: String, args: Dictionary = {}) -> void:
	node.set_meta("loc_" + property, [key, args])
	node.set(property, t(key, args))
	var fn := func():
		var m: Array = node.get_meta("loc_" + property)
		node.set(property, t(m[0], m[1]))
	if not node.has_meta("loc_bound_" + property):
		node.set_meta("loc_bound_" + property, true)
		_self.language_changed.connect(fn)
		if node is Node:
			node.tree_exiting.connect(func():
				if node.is_queued_for_deletion() and _self.language_changed.is_connected(fn):
					_self.language_changed.disconnect(fn))


static func fill(raw: String, args: Dictionary, lang: String) -> String:
	if not raw.contains("{"):
		return raw
	var out := ""
	var i := 0
	while i < raw.length():
		var c := raw[i]
		if c != "{":
			out += c
			i += 1
			continue
		var end := _close(raw, i)
		if end < 0:
			return out + raw.substr(i)
		out += _slot(raw.substr(i + 1, end - i - 1), args, lang)
		i = end + 1
	return out


static func _close(s: String, start: int) -> int:
	var depth := 0
	for i in range(start, s.length()):
		if s[i] == "{":
			depth += 1
		elif s[i] == "}":
			depth -= 1
			if depth == 0:
				return i
	return -1


static func _slot(body: String, args: Dictionary, lang: String) -> String:
	var parts := _split(body)
	var name := parts[0]
	var value = args.get(name)
	if parts.size() == 1:
		return "{%s}" % name if value == null else _show(value, lang)
	var want := str(value)
	if value is int or value is float:
		want = plural(value, lang)
	var other := ""
	for p in parts.slice(1):
		# "=0=kein Baum" vergleicht mit dem genauen Wert.
		var eq := p.find("=", 1)
		var k := p.substr(0, eq)
		var v := p.substr(eq + 1)
		if k == want or k == "=" + str(value):
			return fill(v.replace("#", _show(value, lang)), args, lang)
		if k == "other":
			other = v
	return fill(other.replace("#", _show(value, lang)), args, lang)


static func _split(s: String) -> PackedStringArray:
	var out := PackedStringArray()
	var depth := 0
	var cur := ""
	for c in s:
		if c == "{":
			depth += 1
		elif c == "}":
			depth -= 1
		if c == "|" and depth == 0:
			out.append(cur)
			cur = ""
		else:
			cur += c
	out.append(cur)
	return out


static func _show(value: Variant, lang: String) -> String:
	if value is float:
		var s := ("%.1f" % value) if absf(value - roundf(value)) > 0.05 else str(int(roundf(value)))
		return s.replace(".", ",") if lang in ["de", "fr", "es", "it"] else s
	return str(value)


## Mehrzahlklasse nach CLDR für die hier absehbaren Sprachen.
static func plural(n: float, lang: String) -> String:
	match lang:
		"fr":
			return "one" if n < 2 else "other"
		"pl", "ru", "uk":
			var i := int(n)
			if i % 10 == 1 and i % 100 != 11:
				return "one" if lang != "pl" or i == 1 else "many"
			return "few" if i % 10 in [2, 3, 4] and not i % 100 in [12, 13, 14] else "many"
		"ja", "zh", "ko":
			return "other"
	return "one" if n == 1 else "other"


## Vollständigkeitsprüfung: fehlende Schlüssel und abweichende Platzhalter je Sprache.
func audit() -> Array[String]:
	var out: Array[String] = []
	var all := {}
	for l in tables:
		for k in tables[l]:
			all[k] = true
	for l in languages():
		for k in all:
			if not tables[l].has(k):
				out.append("%s: %s fehlt" % [l, k])
			elif tables[FALLBACK].has(k) and slots(tables[l][k]) != slots(tables[FALLBACK][k]):
				out.append("%s: %s hat andere Platzhalter als %s" % [l, k, FALLBACK])
	return out


static func slots(s: String) -> Array:
	var out := []
	var i := s.find("{")
	while i >= 0:
		var end := _close(s, i)
		if end < 0:
			return ["?"]
		var p := _split(s.substr(i + 1, end - i - 1))
		if not p[0] in out:
			out.append(p[0])
		for q in p.slice(1):
			for n in slots(q):
				if not n in out:
					out.append(n)
		i = s.find("{", end)
	out.sort()
	return out
