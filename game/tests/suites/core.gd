extends OmgTest
## Framework: Ereignisse, Module, Einstellungen, Zufall, Spielstände, Texte.


func test_event_schema() -> void:
	var e := OmgEvents.new()
	e.define("a", {"n": TYPE_INT, "x": TYPE_FLOAT})
	var got := []
	var fn := func(d): got.append(d.n)
	e.on("a", fn)
	ok(e.send("a", {"n": 3, "x": 1}), "gültiges Ereignis wird verschickt")
	eq(got, [3], "Empfänger bekommt die Daten")
	eq(e.check("a", {"n": 1}), "Feld x fehlt", "fehlendes Feld")
	ok(e.check("a", {"n": "1", "x": 0.0}) != "", "falscher Typ")
	ok(e.check("b", {}) != "", "unbekanntes Ereignis")
	e.off("a", fn)
	e.send("a", {"n": 4, "x": 1.0})
	eq(got.size(), 1, "abgemeldeter Empfänger")
	eq(e.history.size(), 2, "Verlauf")


func _m(id: String, version := "0.1.0", requires := {}, optional := {}) -> Dictionary:
	return {"id": id, "version": version, "script": "x.gd", "folder": "", "requires": requires, "optional": optional}


func _ids(list: Array[Dictionary]) -> Array:
	return list.map(func(m): return m.id)


func test_module_order() -> void:
	var r := OmgModules.new()
	eq(_ids(r.resolve([_m("a", "0.1.0", {"b": "^0.1"}), _m("b", "0.1.0", {"c": "*"}), _m("c")])), ["c", "b", "a"], "Reihenfolge")
	eq(_ids(r.resolve([_m("a", "0.1.0", {}, {"z": "*"}), _m("z")])), ["z", "a"], "wahlweise Abhängigkeit zuerst")
	eq(_ids(r.resolve([_m("a", "0.1.0", {}, {"fehlt": "*"})])), ["a"], "fehlende wahlweise Abhängigkeit")
	eq(_ids(r.resolve([_m("a", "0.1.0", {"x": "*"}), _m("b", "0.1.0", {"a": "*"}), _m("c")])), ["c"], "fehlende Pflicht zieht Abhängige mit")
	eq(r.problems.size(), 2, "beide Ausfälle gemeldet")
	eq(_ids(r.resolve([_m("a", "0.1.0", {"b": "*"}), _m("b", "0.1.0", {"a": "*"}), _m("c")])), ["c"], "Kreis wird abgewiesen")
	eq(r.problems[0].code, "cycle", "Kreis wird benannt")
	eq(_ids(r.resolve([_m("a", "0.1.0", {}, {"b": "*"}), _m("b", "0.1.0", {}, {"a": "*"})])).size(), 2, "wahlweiser Kreis schadet nicht")


func test_versions() -> void:
	for c in [["1.4.2", "^1.2", true], ["2.0.0", "^1.2", false], ["0.2.0", "^0.1", false], ["0.1.9", "^0.1.3", true], ["0.1.2", "^0.1.3", false], ["1.10.0", ">=1.9", true], ["1.2.3", "1.2.3", true], ["1.2.4", "1.2.3", false], ["3.0.0", "*", true]]:
		eq(OmgModules.fits(c[0], c[1]), c[2], "%s gegen %s" % [c[0], c[1]])


## Die Studio-Werkzeuge gehören nicht ins laufende Spiel: ohne Startparameter lädt keines davon.
func test_atelier_stays_out() -> void:
	eq(OmgModules.folders({}), ["res://modules"], "nur das Spiel")
	eq(OmgModules.folders({"atelier": "1"}), ["res://modules", "res://atelier"], "Spiel und Studio")
	var there := Omg.modules.ordered().filter(func(m: OmgModule) -> bool: return str(m.manifest.folder).begins_with(OmgModules.ATELIER))
	ok(Omg.args.has("atelier") or there.is_empty(), "kein Studio-Modul im Spiel")


func test_config_limits() -> void:
	var c := OmgConfig.new()
	c.setup(Omg.data_dir().path_join("test_config_%d" % Time.get_ticks_usec()))
	c.define("t/zahl", 5, {"min": 0, "max": 10})
	c.define("t/wahl", "a", {"options": ["a", "b"]})
	c.set_value("t/zahl", 99)
	eq(c.get_value("t/zahl"), 10, "Obergrenze")
	c.set_value("t/wahl", "z")
	eq(c.get_value("t/wahl"), "a", "ungültige Auswahl fällt zurück")
	eq(c.get_value("t/nix", 7), 7, "Rückfallwert")


func test_rng() -> void:
	var a := OmgRng.new(42)
	var b := OmgRng.new(42)
	var same := true
	for i in 500:
		same = same and a.u32() == b.u32()
	ok(same, "gleiche Saat, gleiche Folge")
	b.state = a.state
	eq(a.f(), b.f(), "Zustand wiederherstellbar")
	var sum := 0.0
	var sq := 0.0
	var lo := 1.0
	var hi := 0.0
	for i in 20000:
		var x := a.f()
		sum += x
		lo = minf(lo, x)
		hi = maxf(hi, x)
		var n := a.normal()
		sq += n * n
	near(sum / 20000, 0.5, 0.01, "Mittelwert")
	near(sq / 20000, 1.0, 0.05, "Streuung der Normalverteilung")
	ok(lo >= 0.0 and hi < 1.0, "Wertebereich")
	var seen := {}
	for i in 1000:
		seen[a.below(7)] = true
	eq(seen.size(), 7, "below trifft alle Werte")
	ok(OmgRng.new(1).u32() != OmgRng.new(2).u32(), "verschiedene Saat")


func test_save_file() -> void:
	var file: String = Omg.saves.dir().path_join("test_datei.omg")
	var snap := {"world": {"seed": 5}, "tick": 12, "modules": {"x": {"v": 1, "data": {"p": Vector3(1, 2, 3), "b": PackedByteArray([1, 2, 3])}}}}
	ok(Omg.saves.write(file, snap), "schreiben")
	eq(Omg.saves.read(file), snap, "lesen ergibt dasselbe")
	snap.tick = 13
	Omg.saves.write(file, snap)
	# Ein beschädigtes Byte muss auffallen und die Sicherung greifen.
	var f := FileAccess.open(file, FileAccess.READ_WRITE)
	f.seek(f.get_length() - 5)
	f.store_8(77)
	f.close()
	eq(Omg.saves.read(file).get("tick"), 12, "Sicherung nach Beschädigung")
	f = FileAccess.open(file + ".bak", FileAccess.WRITE)
	f.store_string("kaputt")
	f.close()
	eq(Omg.saves.read(file), {}, "beide beschädigt ergibt leeren Stand")
	DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(file + ".bak")


func test_loc_format() -> void:
	var F := func(s, a, l := "de"): return OmgLoc.fill(s, a, l)
	eq(F.call("Hallo {name}!", {"name": "Uta"}), "Hallo Uta!", "Variable")
	eq(F.call("{n|one=# Baum|other=# Bäume}", {"n": 1}), "1 Baum", "Einzahl")
	eq(F.call("{n|one=# Baum|other=# Bäume}", {"n": 0}), "0 Bäume", "Mehrzahl")
	eq(F.call("{n|=0=kein Baum|one=# Baum|other=# Bäume}", {"n": 0}), "kein Baum", "genauer Wert")
	eq(F.call("{g|f=ihre|m=seine|other=deren} Axt", {"g": "f"}), "ihre Axt", "Auswahl")
	eq(F.call("{g|f={name} hebt ihre {n|one=Axt|other=Äxte}|other=-}", {"g": "f", "name": "Ina", "n": 2}), "Ina hebt ihre Äxte", "verschachtelt")
	eq(F.call("{x}", {"x": 2.5}), "2,5", "deutsches Komma")
	eq(F.call("{x}", {"x": 2.5}, "en"), "2.5", "englischer Punkt")
	eq(F.call("{fehlt}", {}), "{fehlt}", "fehlende Variable bleibt sichtbar")
	eq(OmgLoc.plural(22, "pl"), "few", "polnische Mehrzahl")
	eq(OmgLoc.slots("{a} {n|one={b}|other=#}"), ["a", "b", "n"], "Platzhalter")


func test_appearance() -> void:
	var L: OmgAppearance = Omg.look
	L.aim(1.0, 0.0, true)
	eq(L.dominant(), "divine", "gut")
	for side: Array in [["divine", 1.0, 0.0], ["mortal", 0.0, 0.0], ["infernal", 0.0, 1.0]]:
		L.aim(side[1], side[2], true)
		eq(L.color("ink").to_html(false), Color(str(L.profiles[side[0]].ink)).to_html(false), "reine Farbe " + side[0])
	var worst := 21.0
	for i in range(-20, 21):
		L.aim(maxf(i / 20.0, 0.0), maxf(-i / 20.0, 0.0), true)
		worst = minf(worst, OmgStyle.contrast(L.color("panel"), OmgStyle.ink()))
	ok(worst >= 6.5, "Schrift auf Tafeln bleibt in jeder Mischung lesbar (%.1f)" % worst)
	L.aim(0.8, 0.8)
	near(L.target.x + L.target.y + L.target.z, 1.0, 1e-5, "Anteile ergeben 1")
	for i in 600:
		L.advance(0.1)
	near(L.weights.x, 0.5, 0.01, "gemischte Gesinnung wird erreicht")
	near(L.value("corner"), 14.5, 0.3, "Zahlenwert gemischt")
	L.aim(0, 0, true)


func test_locale_files() -> void:
	var faults: Array[String] = Omg.loc.audit()
	for x in faults.slice(0, 20):
		ok(false, x)
	ok(Omg.loc.tables.de.size() > 3, "Texte geladen")
	note("%d Texte je Sprache" % Omg.loc.tables.de.size())


func test_modules_loaded() -> void:
	eq(Omg.modules.problems, [], "keine Modulprobleme")
	ok(true, "")


## Beim Angleichen an eine neue Gesinnung darf die Oberfläche nicht in jedem Bild neu entstehen.
func test_look_changes_calmly() -> void:
	OmgStyle.get_theme()
	var calls := [0, 0]
	var on_look := func() -> void: calls[0] += 1
	var on_theme := func() -> void: calls[1] += 1
	Omg.look.changed.connect(on_look)
	OmgStyle.theme.changed.connect(on_theme)
	Omg.look.aim(0.0, 1.0)
	for i in 240:
		Omg.look.advance(1.0 / 60.0)
	ok(calls[0] >= 4 and calls[0] <= 17, "Meldungen in vier Sekunden: %d" % calls[0])
	ok(calls[1] <= calls[0], "je Meldung höchstens ein Neuaufbau: %d" % calls[1])
	ok(Omg.look.weights.z > 0.8, "die Welt gleicht sich trotzdem an: %.2f" % Omg.look.weights.z)
	Omg.look.changed.disconnect(on_look)
	OmgStyle.theme.changed.disconnect(on_theme)
	Omg.look.aim(0.0, 0.0, true)


## Volle Festplatte: Die Nebendatei kommt nur zum Teil oder leer an. Der gute Stand und seine Sicherung bleiben.
func test_a_full_disk_keeps_the_last_save() -> void:
	var file: String = Omg.saves.dir().path_join("test_voll.omg")
	var snap := {"world": {"seed": 5}, "tick": 1, "modules": {}}
	Omg.saves.write(file, snap)
	snap.tick = 2
	Omg.saves.write(file, snap)
	for part in [0, 20, 60]:
		var f := FileAccess.open(file + ".tmp", FileAccess.WRITE)
		f.store_buffer(FileAccess.get_file_as_bytes(file).slice(0, part))
		f.close()
		ok(not Omg.saves._swap(file + ".tmp", file, 5000), "%d Bytes gelten nicht als gespeichert" % part)
		eq(Omg.saves.last_error, "space", "Grund genannt")
		ok(not FileAccess.file_exists(file + ".tmp"), "Rest aufgeräumt")
	eq(Omg.saves.read(file).get("tick"), 2, "letzter Stand unversehrt")
	eq(Omg.saves.read(file + ".bak").get("tick"), 1, "Sicherung unversehrt")
	# Eine schon geleerte Datei darf die gute Sicherung nicht verdrängen.
	FileAccess.open(file, FileAccess.WRITE).close()
	snap.tick = 3
	ok(Omg.saves.write(file, snap), "wieder Platz")
	eq(Omg.saves.read(file + ".bak").get("tick"), 1, "gute Sicherung bleibt")
	FileAccess.open(file, FileAccess.WRITE).close()
	FileAccess.open(file + ".bak", FileAccess.WRITE).close()
	ok(not Omg.saves.slots().any(func(s: Dictionary) -> bool: return s.slot == "test_voll"), "leere Stände stehen nicht in der Liste")
	DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(file + ".bak")
