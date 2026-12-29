extends OmgTest
## Inhaltsschicht (V-02) und Beschreibung/Prüfung (V-03):
## alle Kataloge, Format-Beweis, jeder Mangel-Code, Entwurf, Schreiben, Sicherung und Startzeit.

const EXPECTED_CATALOGUES := [
	"advisors/lines",
	"alignment/deeds",
	"ascent/ascent",
	"campaign/chapters",
	"chronicle/chronicle",
	"faith/faith",
	"finds/finds",
	"flora/kinds",
	"framework/appearance",
	"land/land",
	"life/acts",
	"life/genes",
	"life/species",
	"mending/prices",
	"miracles/blocks",
	"miracles/miracles",
	"miracles/pairs",
	"mishaps/mishaps",
	"plans/plans",
	"quests/quests",
	"settlement/folks",
	"settlement/names",
	"settlement/towns",
	"structures/buildings",
	"tales/tales",
	"works/stages",
	"works/works",
	"worlds/names",
	"worlds/presets",
	"worlds/settings",
]

var _sandbox_dirs: Array[String] = []
var _kernels: Array[Node] = []


class StubLog extends RefCounted:
	var messages: Array[String] = []

	func error(_source: String, msg: String) -> void:
		messages.append(msg)


class FakeKernel extends Node:
	var args: Dictionary = {}
	var loc: OmgLoc
	var log := StubLog.new()
	var _dir := ""

	func data_dir() -> String:
		DirAccess.make_dir_recursive_absolute(_dir)
		return _dir

	func mod(_id: String) -> OmgModule:
		return null


func after() -> void:
	for k in _kernels:
		if is_instance_valid(k):
			k.free()
	_kernels.clear()
	for d in _sandbox_dirs:
		_rm_tree(d)
	_sandbox_dirs.clear()


func _make_sandbox(studio := true) -> Dictionary:
	var root := Omg.data_dir().path_join("content_test_%d_%d" % [Time.get_ticks_usec(), _sandbox_dirs.size()])
	var data_home := root.path_join("data")
	var mods_dir := root.path_join("modules")
	DirAccess.make_dir_recursive_absolute(data_home)
	DirAccess.make_dir_recursive_absolute(mods_dir)
	_sandbox_dirs.append(root)
	var k := FakeKernel.new()
	_kernels.append(k)
	k._dir = data_home
	if studio:
		k.args["atelier"] = "1"
	k.loc = OmgLoc.new()
	k.loc.tables = {"de": {}, "en": {}}
	k.loc.language = "de"
	return {"root": root, "data": data_home, "mods": mods_dir, "kernel": k}


func _write_raw(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _rm_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_rm_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _has_fault(faults: Array, level: String, code: String) -> bool:
	return faults.any(func(f: Dictionary) -> bool: return f.level == level and f.code == code)


# ---------------------------------------------------------------- Alle Kataloge & Prüfung

func test_all_catalogues_listed_and_readable() -> void:
	eq(Omg.content.problems, [], "keine Lesefehler beim Scannen")
	var items := Omg.content.list()
	var ids: Array = items.map(func(e: Dictionary) -> String: return str(e.id))
	eq(ids.size(), EXPECTED_CATALOGUES.size(), "genau so viele Kataloge wie erwartet")
	eq(ids, EXPECTED_CATALOGUES, "alle erwarteten Kennungen vorhanden")
	for e in items:
		ok(e.has_all(["id", "module", "file", "shape", "version", "count", "digest", "draft"]), "Felder von list() vollständig: " + str(e.id))
		ok(e.count > 0, "%s hat Einträge (%d)" % [e.id, e.count])
		ok(str(e.digest).length() == 64, "%s hat SHA-256-Prüfsumme" % e.id)
		eq(e.draft, false, "%s ohne Entwurf" % e.id)
		var data: Variant = Omg.content.read(e.id)
		var raw_base: Variant = Omg.content.base(e.id)
		ok((data is Dictionary and not data.is_empty()) or (data is Array and not data.is_empty()), "%s lesbar" % e.id)
		eq(data, raw_base, "%s read == base ohne Entwurf" % e.id)
		ok(not Omg.content.about(e.id).is_empty(), "%s hat Beschreibung" % e.id)
	# Unabhängig von geladenen Modulen (auch client-only Module wie shell sind lesbar).
	var isolated := OmgContent.new()
	var stub := FakeKernel.new()
	stub._dir = Omg.data_dir()
	isolated.setup(stub)
	eq(isolated.ids().size(), EXPECTED_CATALOGUES.size(), "unabhängig von geladenen Modulen alle Kataloge")
	ok(isolated.text("shell.choice.brumm", "de") != "", "Text aus nicht geladenem Client-Modul lesbar")
	stub.free()
	note("%d Kataloge geprüft" % items.size())


func test_real_content_has_zero_errors() -> void:
	var errors: Array[String] = []
	var warns: Array[String] = []
	var hints: Array[String] = []
	for id in Omg.content.ids():
		var faults := Omg.content.check(id)
		for f in faults:
			var msg := "%s %s %s %s" % [id, f.code, str(f.path), str(f.args)]
			if f.level == "error":
				errors.append(msg)
			elif f.level == "warn":
				warns.append(msg)
			else:
				hints.append(msg)
	ok(errors.is_empty(), "null Fehler der Stufe error auf echten Inhalten: %s" % ", ".join(errors.slice(0, 12)))
	note("0 Fehler, %d Warnungen, %d Hinweise auf %d echten Katalogen%s" % [warns.size(), hints.size(), EXPECTED_CATALOGUES.size(), (" (" + "; ".join(hints.slice(0, 6)) + ")" if not hints.is_empty() else "")])


# ---------------------------------------------------------------- Format-Beweis aus V-02

func test_format_proof_all_files() -> void:
	var num_float_zero := RegEx.create_from_string(":\\s*-?\\d+\\.0(?:[,\\s}\\]])")
	for e in Omg.content.list():
		var raw := FileAccess.get_file_as_string(str(e.file))
		var p1 := OmgContent.parse_json(raw, str(e.file), str(e.id))
		ok(p1.ok, "%s Ausgangsdatei parsbar" % e.id)
		var f1 := OmgContent.format(p1.data)
		ok(not f1.contains("\r"), "%s nur LF" % e.id)
		ok(f1.ends_with("\n"), "%s endet mit Zeilenumbruch" % e.id)
		ok(num_float_zero.search(f1) == null, "%s keine ganzen Zahlen mit .0" % e.id)
		var p2 := OmgContent.parse_json(f1, str(e.file), str(e.id))
		ok(p2.ok, "%s formatierte Fassung parsbar" % e.id)
		var d := OmgModule.differ(p1.data, p2.data)
		ok(d == "", "%s parse(format(parse)) == parse: %s" % [e.id, d])
		var f2 := OmgContent.format(p2.data)
		eq(f2, f1, "%s format ist idempotent" % e.id)
	# Synthetische Sonderfälle: Schlüsselreihenfolge, ganze/krumme Zahlen, Umlaute, Zeilenumbruch > 160.
	var sample := {"z": 1.0, "a": 0.0, "neg": -0.0, "big": 14000.0, "frac": 0.025, "angle": -22.918, "de": "Morgenthal – „Äpfel“", "empty_m": {}, "empty_l": []}
	var txt := OmgContent.format(sample)
	ok(txt.find("\"z\"") < txt.find("\"a\""), "Schlüsselreihenfolge bleibt erhalten")
	ok(txt.contains("\"z\": 1") and not txt.contains("1.0"), "1.0 wird zu 1")
	ok(txt.contains("\"neg\": 0") and not txt.contains("-0"), "-0.0 wird zu 0")
	ok(txt.contains("\"big\": 14000"), "große ganze Zahl ohne Nachkommastelle")
	ok(txt.contains("0.025") and txt.contains("-22.918"), "Kommazahlen verlustfrei")
	ok(txt.contains("Morgenthal – „Äpfel“"), "UTF-8 direkt erhalten")
	var long_map := {}
	for i in 12:
		long_map["feld_%02d" % i] = "wert_%02d_inhalt" % i
	var wrapped := OmgContent.format({"lang": long_map})
	ok(wrapped.split("\n").size() > 5, "Einträge über 160 Zeichen brechen um")
	eq(OmgContent.format(OmgContent.parse_json(wrapped, "mem").data), wrapped, "umbrochene Datei bleibt idempotent")


# ---------------------------------------------------------------- Kaputte Datei mit Zeile

func test_broken_json_reports_line_without_crash() -> void:
	var sb := _make_sandbox(true)
	var mdir: String = sb.mods.path_join("demo")
	_write_raw(mdir.path_join("content.json"), "{\"items\": {\"file\": \"items.json\", \"version\": 1, \"shape\": \"map\", \"entry\": {\"n\": {\"type\": \"int\"}}}}")
	_write_raw(mdir.path_join("items.json"), "{\n\t\"a\": {\"n\": 1},\n\t\"b\": {\"n\": KAPUTT}\n}\n")
	var c := OmgContent.new()
	c.setup(sb.kernel, [["demo", mdir]])
	var data: Variant = c.read("demo/items")
	eq(data, {}, "kaputte Datei liefert leer statt abzustürzen")
	var lf := c.load_fault("demo/items")
	eq(lf.get("code"), "broken_json", "Mangelcode broken_json")
	eq(lf.get("level"), "error", "Stufe error")
	eq(int(lf.get("args", {}).get("line", 0)), 3, "Zeilennummer 3 gemeldet")
	ok(str(lf.get("args", {}).get("file", "")).ends_with("items.json"), "Dateiname gemeldet")
	ok(sb.kernel.log.messages.any(func(s: String) -> bool: return s.contains("items.json:3")), "Log meldet Datei und Zeile")
	var cf := c.check("demo/items")
	ok(_has_fault(cf, "error", "broken_json"), "check() meldet broken_json")
	sb.kernel.free()


# ---------------------------------------------------------------- Jeder Mangel-Code aus V-03

func test_every_fault_code_from_v03() -> void:
	var sb := _make_sandbox(true)
	var mdir: String = sb.mods.path_join("probe")
	var schema := {
		"targets": {
			"file": "targets.json", "version": 1, "shape": "map",
			"entry": {"label": {"type": "text", "must": true}},
		},
		"items": {
			"file": "items.json", "version": 1, "shape": "map",
			"texts": {
				"must": ["probe.title.{id}"],
				"may": ["probe.note.{id}"],
				"own_prefix": "probe.title.",
			},
			"entry": {
				"req": {"type": "text", "must": true, "max_len": 10},
				"count": {"type": "int", "min": 1, "max": 5},
				"tint": {"type": "color"},
				"kind": {"type": "pick", "of": ["a", "b"]},
				"dyn": {"type": "pick", "of": "@mock.kinds"},
				"tag": {"type": "tag", "of": ["home", "store"], "tail": {"type": "int", "min": 0}},
				"call": {"type": "call", "of": {"ping": [], "take": [{"type": "int"}]}},
				"ref": {"type": "ref", "to": "probe/targets"},
				"uid": {"type": "int", "unique": true},
				"tags": {"type": "list", "unique": true, "of": {"type": "text"}},
				"asset": {"type": "file", "kind": "model", "base": "res://assets/models/decor/", "ext": ".glb"},
				"raw": {"type": "any"},
			},
		},
		"undesc": {"file": "undesc.json", "version": 1, "shape": "map"},
	}
	_write_raw(mdir.path_join("content.json"), OmgContent.format(schema))
	_write_raw(mdir.path_join("targets.json"), OmgContent.format({"ok_target": {"label": "Gut"}}))
	_write_raw(mdir.path_join("items.json"), OmgContent.format({"one": {"req": "Kurz", "count": 2, "tint": "#ffaa00", "kind": "a", "dyn": "x", "tag": "store:0", "call": ["take", 1], "ref": "ok_target", "uid": 1, "tags": ["u"], "asset": "well"}}))
	_write_raw(mdir.path_join("undesc.json"), OmgContent.format({"a": {}}))
	_write_raw(mdir.path_join("locale/de.json"), OmgContent.format({
		"probe.title.one": "Eins {n}",
		"probe.note.one": "Hinweis",
		"probe.title.ghost": "Verwaist",
	}))
	_write_raw(mdir.path_join("locale/en.json"), OmgContent.format({
		"probe.title.one": "One {n}",
		"probe.note.one": "Note",
		"probe.title.ghost": "Orphan",
	}))
	var c := OmgContent.new()
	c.setup(sb.kernel, [["probe", mdir]])
	c.vocab_override["mock.kinds"] = ["x", "y"]

	# 1. Sauberer Ausgangszustand (nur maybe_unused für ghost)
	var clean := c.check("probe/items")
	ok(clean.filter(func(f: Dictionary) -> bool: return f.level != "hint").is_empty(), "sauberer Testkatalog ohne Fehler/Warnung")
	ok(_has_fault(clean, "hint", "maybe_unused"), "Mangel maybe_unused (hint)")

	# 2. missing (error)
	var f_missing := c.check("probe/items", {"one": {"count": 2}})
	ok(_has_fault(f_missing, "error", "missing"), "Mangel missing (error)")

	# 3. type (error): Kommazahl für int, falsche Farbe, falscher Call
	var f_type := c.check("probe/items", {"one": {"req": "ok", "count": 1.5, "tint": "rot", "call": ["take", "text"]}})
	eq(f_type.filter(func(f: Dictionary) -> bool: return f.code == "type").size(), 3, "Mangel type (error) für int, color und call-Arg")

	# 4. not_in_list (error): statisches of, dynamisches @mock.kinds, tag, call
	var f_list := c.check("probe/items", {"one": {"req": "ok", "kind": "z", "dyn": "z", "tag": "bogus:0", "call": ["unknown"]}})
	eq(f_list.filter(func(f: Dictionary) -> bool: return f.code == "not_in_list").size(), 4, "Mangel not_in_list (error) für pick, @vocab, tag, call")

	# 5. dead_ref (error)
	var f_ref := c.check("probe/items", {"one": {"req": "ok", "ref": "fehlt"}})
	ok(_has_fault(f_ref, "error", "dead_ref"), "Mangel dead_ref (error)")

	# 6. duplicate (error): unique Feld im map + unique Liste
	var f_dup := c.check("probe/items", {
		"one": {"req": "ok", "uid": 7, "tags": ["a", "a"]},
		"two": {"req": "ok", "uid": 7},
	})
	eq(f_dup.filter(func(f: Dictionary) -> bool: return f.code == "duplicate").size(), 2, "Mangel duplicate (error) für Feld und Liste")

	# 7. range (warn)
	var f_range := c.check("probe/items", {"one": {"req": "ok", "count": 99}})
	ok(_has_fault(f_range, "warn", "range"), "Mangel range (warn)")

	# 8. missing_file (warn)
	var f_file := c.check("probe/items", {"one": {"req": "ok", "asset": "gibt_es_nicht_xyz"}})
	ok(_has_fault(f_file, "warn", "missing_file"), "Mangel missing_file (warn)")

	# 9. too_long (warn)
	var f_long := c.check("probe/items", {"one": {"req": "viel zu langer Text"}})
	ok(_has_fault(f_long, "warn", "too_long"), "Mangel too_long (warn)")

	# 10. unknown_field (hint)
	var f_unk := c.check("probe/items", {"one": {"req": "ok", "geheim": 42}})
	ok(_has_fault(f_unk, "hint", "unknown_field"), "Mangel unknown_field (hint)")

	# 11. not_described (hint): any-Feld und unbeschriebener Katalog
	var f_any := c.check("probe/items", {"one": {"req": "ok", "raw": {"beliebig": 1}}})
	ok(_has_fault(f_any, "hint", "not_described"), "Mangel not_described (hint) für any")
	ok(_has_fault(c.check("probe/undesc"), "hint", "not_described"), "Mangel not_described (hint) ohne entry")

	# 12. missing_text (error für must, warn für may)
	var f_txt := c.check("probe/items", {"missing_entry": {"req": "ok"}})
	ok(_has_fault(f_txt, "error", "missing_text"), "Mangel missing_text (error) für Pflichttext")
	ok(_has_fault(f_txt, "warn", "missing_text"), "Mangel missing_text (warn) für wahlweisen Text")

	# 13. placeholder (error): ungleiche Platzhalter zwischen de und en
	c.set_text("probe", "probe.title.one", "en", "One {other}")
	var f_ph := c.check("probe/items")
	ok(_has_fault(f_ph, "error", "placeholder"), "Mangel placeholder (error) bei ungleichen Platzhaltern")

	sb.kernel.free()


# ---------------------------------------------------------------- Entwurf, Schreiben, Sicherung, changed_on_disk

func test_draft_write_history_and_changed_on_disk() -> void:
	# Ohne Startparameter atelier sind draft/discard/write gesperrt.
	var sb_off := _make_sandbox(false)
	var mdir_off: String = sb_off.mods.path_join("demo")
	_write_raw(mdir_off.path_join("content.json"), "{\"d\": {\"file\": \"d.json\", \"version\": 1, \"shape\": \"map\", \"entry\": {\"n\": {\"type\": \"int\"}}}}")
	_write_raw(mdir_off.path_join("d.json"), "{\n\t\"a\": {\"n\": 1}\n}\n")
	var c_off := OmgContent.new()
	c_off.setup(sb_off.kernel, [["demo", mdir_off]])
	c_off.draft("demo/d", {"a": {"n": 9}})
	eq(c_off.has_draft("demo/d"), false, "ohne atelier kein Entwurf")
	eq(int(c_off.read("demo/d").a.n), 1, "ohne atelier bleibt Grundlage")
	eq(c_off.write("demo/d", {"a": {"n": 9}}).ok, false, "ohne atelier kein Schreiben")
	sb_off.kernel.free()

	# Mit atelier: Entwurf, Verwerfen, Texte, Schreiben, Sicherung, unbekannte Felder, changed_on_disk.
	var sb := _make_sandbox(true)
	var mdir: String = sb.mods.path_join("demo")
	_write_raw(mdir.path_join("content.json"), OmgContent.format({
		"d": {
			"file": "d.json", "version": 1, "shape": "map",
			"texts": {"must": ["demo.{id}.name"]},
			"entry": {"n": {"type": "int", "must": true, "min": 1, "max": 10}},
		},
	}))
	_write_raw(mdir.path_join("d.json"), OmgContent.format({"a": {"n": 2, "extra": "bleibt"}}))
	_write_raw(mdir.path_join("locale/de.json"), OmgContent.format({"demo.a.name": "Alpha"}))
	_write_raw(mdir.path_join("locale/en.json"), OmgContent.format({"demo.a.name": "Alpha"}))

	var c := OmgContent.new()
	c.setup(sb.kernel, [["demo", mdir]])
	var signals: Array[String] = []
	c.changed.connect(func(id: String) -> void: signals.append(id))
	var d0 := c.digest()

	# Entwurf ändert read(), aber weder base() noch digest().
	c.draft("demo/d", {"a": {"n": 5, "extra": "bleibt"}})
	eq(c.has_draft("demo/d"), true, "Entwurf gesetzt")
	eq(int(c.read("demo/d").a.n), 5, "read liefert Entwurf")
	eq(int(c.base("demo/d").a.n), 2, "base bleibt unverändert")
	eq(c.digest(), d0, "digest ignoriert Entwürfe")
	ok("demo/d" in signals, "Signal changed nach draft")

	c.discard("demo/d")
	eq(c.has_draft("demo/d"), false, "Entwurf verworfen")
	eq(int(c.read("demo/d").a.n), 2, "read liefert wieder Grundlage")

	# Schreiben bei error gesperrt.
	var bad_res := c.write("demo/d", {"a": {"n": "falsch"}})
	eq(bad_res.ok, false, "Schreiben bei Fehler verweigert")
	eq(int(c.base("demo/d").a.n), 2, "Datei blieb unberührt")

	# Schreiben bei warn + unbekanntem Feld erlaubt; Textentwurf wird mitgespeichert.
	c.set_text("demo", "demo.a.name", "de", "Alpha Neu")
	eq(c.text("demo.a.name", "de"), "Alpha Neu", "Textentwurf sofort lesbar")
	eq(sb.kernel.loc.tables.de.get("demo.a.name"), "Alpha Neu", "Omg.loc für Vorschau aktualisiert")
	var ok_res := c.write("demo/d", {"a": {"n": 99, "extra": "bleibt"}}, "Testnotiz")
	eq(ok_res.ok, true, "Schreiben trotz Warnung (range) erlaubt")
	ok(_has_fault(ok_res.faults, "warn", "range"), "Warnung wird zurückgemeldet")
	ok(_has_fault(ok_res.faults, "hint", "unknown_field"), "unbekanntes Feld als Hinweis")
	var saved: Dictionary = OmgContent.parse_json(FileAccess.get_file_as_string(mdir.path_join("d.json")), "d.json").data
	eq(saved.a.extra, "bleibt", "unbekanntes Feld bleibt beim Schreiben erhalten")
	var saved_de: Dictionary = OmgContent.parse_json(FileAccess.get_file_as_string(mdir.path_join("locale/de.json")), "de.json").data
	eq(saved_de.get("demo.a.name"), "Alpha Neu", "zugehöriger Text mitgespeichert")
	ok(c.digest() != d0, "digest ändert sich nach Schreiben")

	# Unverändert erneut speichern: Datei bleibt bytegleich.
	var before_bytes := FileAccess.get_file_as_bytes(mdir.path_join("d.json"))
	var same_res := c.write("demo/d", c.read("demo/d"))
	eq(same_res.ok, true, "unverändertes Speichern gelingt")
	eq(FileAccess.get_file_as_bytes(mdir.path_join("d.json")), before_bytes, "unverändertes Speichern ändert kein Byte")

	var hist_dir: String = sb.data.path_join("atelier/history")
	var hist_log := FileAccess.get_file_as_string(hist_dir.path_join("history.jsonl"))
	ok(hist_log.contains("demo/d") and hist_log.contains("Testnotiz"), "history.jsonl protokolliert Sicherung und Notiz")
	ok(DirAccess.get_files_at(hist_dir).size() >= 3, "Sicherungsdateien angelegt")

	# Externe Änderung auf Platte -> changed_on_disk!
	_write_raw(mdir.path_join("d.json"), OmgContent.format({"a": {"n": 3, "extra": "fremd"}}))
	var conflict := c.write("demo/d", {"a": {"n": 4, "extra": "bleibt"}})
	eq(conflict.ok, false, "Schreiben nach fremder Änderung verweigert")
	ok(_has_fault(conflict.faults, "error", "changed_on_disk"), "Mangel changed_on_disk (error)")

	sb.kernel.free()


# ---------------------------------------------------------------- V-04: Vokabeln gegen Code prüfen

func test_vocabularies_match_code() -> void:
	# Vergleicht vorläufig ausgeschriebene Vokabeln in content.json mit dem echten Code (bis V-04).
	var works_schema := Omg.content.about("works/works")
	var kind_fields: Dictionary = works_schema.parts.kinds.entry
	eq(kind_fields.group.of, OmgWorks.GROUPS, "works.group stimmt mit OmgWorks.GROUPS überein")
	eq(kind_fields.gifts.key.of, OmgWorks.GIFTS, "works.gifts stimmt mit OmgWorks.GIFTS überein")

	var acts_schema := Omg.content.about("life/acts")
	eq(acts_schema.entry.needs.key.of, OmgMind.NEEDS, "life.acts.needs stimmt mit OmgMind.NEEDS überein")
	eq(acts_schema.entry.mood.key.of, OmgMind.MOODS, "life.acts.mood stimmt mit OmgMind.MOODS überein")
	for p in OmgPuppet.POSES:
		ok(p in acts_schema.entry.pose.of, "Pose %s in life/content.json" % p)

	var build_styles: Array = Omg.content.about("structures/buildings").entry.style.of
	var struct_mod := Omg.mod("structures")
	if struct_mod != null:
		for s in struct_mod.STYLES:
			if s != "decor":
				ok(s in build_styles, "Baustil %s in structures/content.json" % s)

	var worlds_mod := Omg.mod("worlds")
	if worlds_mod != null:
		var settings: Dictionary = Omg.content.read("worlds/settings")
		for k in worlds_mod.ORDER:
			ok(settings.has(k) and settings[k].get("gen", false), "Generator-Regel %s in worlds/settings" % k)

	var adv_gestures: Array = Omg.content.about("advisors/lines").entry.of.of[1].of
	for g in OmgAdvisor.GESTURES:
		ok(g in adv_gestures, "Geste %s in advisors/content.json" % g)
	eq(adv_gestures.size(), OmgAdvisor.GESTURES.size(), "Gestenzahl stimmt mit OmgAdvisor.GESTURES überein")


# ---------------------------------------------------------------- Startzeit <= 50 ms

func test_startup_overhead_under_50ms() -> void:
	var best := 999999.0
	var worst := 0.0
	for i in 3:
		var t0 := Time.get_ticks_usec()
		var c := OmgContent.new()
		c.setup(Omg)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		best = minf(best, ms)
		worst = maxf(worst, ms)
		eq(c.ids().size(), EXPECTED_CATALOGUES.size(), "Scan %d findet alle Kataloge" % (i + 1))
	ok(best < 50.0, "Startzeit der Inhaltsschicht unter 50 ms (best %.2f ms, worst %.2f ms)" % [best, worst])
	note("setup() Dauer: %.2f ms (max %.2f ms)" % [best, worst])


# ---------------------------------------------------------------- Module und Entwürfe

func test_drafts_reach_the_modules() -> void:
	Omg.args["atelier"] = "1"
	var faith := Omg.mod("faith")
	var works := Omg.mod("works")
	var was: float = faith.data.rival.power
	var d: Dictionary = Omg.content.copy("faith/faith")
	d.rival.power = was + 7.0
	Omg.content.draft("faith/faith", d)
	eq(faith.data.rival.power, was + 7.0, "der Glaube rechnet sofort mit dem Entwurf")
	Omg.content.discard("faith/faith")
	eq(faith.data.rival.power, was, "und nach dem Verwerfen wieder wie vorher")
	var w: Dictionary = Omg.content.copy("works/works")
	w.kinds.bakery.work = 99.0
	Omg.content.draft("works/works", w)
	eq(Omg.mod("structures").info.bakery.work, 99.0, "ein geänderter Bau kommt auch im Baukasten an")
	ok(works.info.den.has("parts"), "seine Ausbaustufen bleiben")
	Omg.content.discard("works/works")
	Omg.args.erase("atelier")
	for id in Omg.content.ids():
		eq(OmgModule.differ(Omg.content.base(id), OmgContent.parse_json(FileAccess.get_file_as_string(Omg.content.list().filter(func(e: Dictionary) -> bool: return e.id == id)[0].file), id).data), "", "%s: kein Modul verändert die gemeinsame Fassung" % id)
