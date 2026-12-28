extends OmgTest
## Sprachen: alles in Deutsch und Englisch vorhanden, Platzhalter gleich, kein Schlüssel im Code ohne Text.

const LANGS := ["de", "en"]


func _tables() -> Dictionary:
	var out := {"de": {}, "en": {}}
	var dirs := ["res://framework"]
	for home in ["res://modules", OmgModules.ATELIER]:
		for d in DirAccess.get_directories_at(home):
			dirs.append(home.path_join(d))
	for d in dirs:
		for l in LANGS:
			var f := "%s/locale/%s.json" % [d, l]
			if not FileAccess.file_exists(f):
				ok(not DirAccess.dir_exists_absolute(d + "/locale"), "%s fehlt" % f)
				continue
			var t: Variant = JSON.parse_string(FileAccess.get_file_as_string(f))
			ok(t is Dictionary, "%s ist lesbar" % f)
			for k in t:
				if out[l].has(k):
					ok(false, "%s doppelt vergeben: %s" % [l, k])
				out[l][k] = str(t[k])
	return out


func test_complete() -> void:
	var t := _tables()
	var mark := RegEx.create_from_string("\\{[a-z_0-9]+\\}")
	var bad: Array[String] = []
	for k in t.de:
		if not t.en.has(k):
			bad.append("en fehlt " + k)
			continue
		var m: Array = LANGS.map(func(l: String) -> Array:
			var a: Array = mark.search_all(t[l][k]).map(func(x: RegExMatch) -> String: return x.get_string())
			a.sort()
			return a)
		if m[0] != m[1]:
			bad.append("Platzhalter ungleich " + k)
		if t.de[k].strip_edges() == "" or t.en[k].strip_edges() == "":
			bad.append("leer " + k)
	for k in t.en:
		if not t.de.has(k):
			bad.append("de fehlt " + k)
	ok(bad.is_empty(), "Texte vollständig: %s" % ", ".join(bad))
	note("%d Texte je Sprache" % t.de.size())


## Sucht im Code nach Schlüsseln ohne Text und nach fest eingebauten Texten.
func test_code_strings() -> void:
	var t := _tables()
	var finds := [
		RegEx.create_from_string("(?:OmgLoc\\.t|OmgStyle\\.label|OmgStyle\\.button|loc\\.text|_entry|_row|_net_says|_status|_notice|_go_button)\\((?:v, )?\\s*\"([a-z_0-9]+\\.[a-z_0-9.]*)\""),
		RegEx.create_from_string("OmgLoc\\.bind\\([^,]+,\\s*\"[a-z_]+\",\\s*\"([a-z0-9_.]+)\"")]
	var fixed := RegEx.create_from_string("\\.(?:text|tooltip_text|placeholder_text|title)\\s*=\\s*\"[^\"%]*[A-Za-zÄÖÜäöü]{3,}")
	var count := 0
	for f in _scripts("res://framework") + _scripts("res://modules") + _scripts(OmgModules.ATELIER):
		var src := FileAccess.get_file_as_string(f)
		for re: RegEx in finds:
			for m in re.search_all(src):
				var k := m.get_string(1)
				count += 1
				# Endet der Schlüssel auf einen Punkt, setzt der Code den Rest zur Laufzeit an.
				var there: bool = t.de.has(k) or t.de.has(k + ".1")
				if k.ends_with("."):
					there = t.de.keys().any(func(x: String) -> bool: return x.begins_with(k))
				ok(there, "%s: Schlüssel %s hat keinen Text" % [f.get_file(), k])
		for m in fixed.search_all(src):
			ok(false, "%s: fester Text %s" % [f.get_file(), m.get_string()])
	ok(count > 100, "Schlüssel im Code: %d" % count)
	note("%d Schlüssel im Code geprüft" % count)


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			out.append_array(_scripts(dir.path_join(d)))
	return out


## Berater: zu jeder Zeile gibt es Text in beiden Sprachen und eine echte Geste.
func test_advisor_lines() -> void:
	var t := _tables()
	var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/advisors/lines.json"))
	var bad: Array[String] = []
	var used: Dictionary = {}
	var n := 0
	for topic in lines:
		for i in lines[topic].size():
			n += 1
			var k := "advisors.say.%s.%d" % [topic, i + 1]
			used[k] = true
			for l in LANGS:
				if not t[l].has(k):
					bad.append("%s %s" % [l, k])
				elif t[l][k].length() > 150:
					bad.append("zu lang %s %s" % [l, k])
			if not lines[topic][i][0] in ["good", "bad"] or not OmgAdvisor.GESTURES.has(lines[topic][i][1]):
				bad.append("Sprecher oder Geste %s" % k)
	for k in t.de:
		if k.begins_with("advisors.say.") and not used.has(k):
			bad.append("ungenutzt " + k)
	ok(n > 20 and bad.is_empty(), "Beraterzeilen %d: %s" % [n, ", ".join(bad)])
	note("%d Beraterzeilen" % n)
