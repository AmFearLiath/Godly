extends OmgTest
## Erzeugte Welten: wiederholbar, bewohnbar, erreichbar; Einstellungen und Regeln wirken.

var w: OmgModule


func _pick(o := {}) -> Dictionary:
	w = Omg.mod("worlds")
	return w.params({"map": "random", "seed": "77"}.merged(o, true), {"hour": 9.0})


func test_same_seed_same_world() -> void:
	var a: Dictionary = _pick()
	var one: Dictionary = w._make(a.gen)
	var two: Dictionary = w._make(a.gen)
	eq(hash([one.height, one.splat, one.cover, one.plants]), hash([two.height, two.splat, two.cover, two.plants]), "Startwert 77 ist wiederholbar")
	# Feste Prüfsumme: Ändert sich der Generator, braucht er eine neue Fassungsnummer, sonst passen alte Spielstände nicht mehr.
	eq([int(a.gen.v), "%x" % hash(one.height.to_byte_array())], [3, "461574e"], "Fassung 3 liefert dieselbe Landschaft wie bisher")
	# Spielstände früherer Fassungen bekommen genau ihre alte Landschaft samt Pflanzen zurück.
	for old: Array in [[1, "4a593d4c"], [2, "34d4318d"]]:
		var first: Dictionary = w._make(a.gen.merged({"v": old[0]}, true))
		eq("%x" % hash(first.height.to_byte_array()), old[1], "Fassung %d bleibt, wie sie war" % old[0])
	var other: Dictionary = w._make(_pick({"seed": "78"}).gen)
	ok(hash(other.height) != hash(one.height), "ein anderer Startwert gibt eine andere Welt")
	eq(w.seed_of("Schnabeltier"), w.seed_of("  schnabeltier "), "Text als Startwert")
	eq(w.seed_of("4711"), 4711, "Zahl als Startwert")


func test_choices_are_cleaned_and_shared() -> void:
	w = Omg.mod("worlds")
	var c: Dictionary = w.clean({"map": "random", "seed": "abc", "shape": 99, "land": -4.0, "points": 1000, "towns": 3.4, "rival": 0, "quatsch": 1, "relief": "hoch", "people": NAN})
	eq([c.shape, c.land, c.points, c.towns, c.rival, c.relief, c.people, c.has("quatsch")], [3, 0.0, 1025, 3, false, 0.5, 24, false], "Unsinn wird berichtigt")
	var code: String = w.to_code(c)
	eq(w.from_code(code), c, "geteilter Text ergibt dieselbe Wahl")
	eq(w.from_code("OMG1-Kauderwelsch!"), {}, "falscher Text wird abgelehnt")
	eq(w.from_code("hallo"), {}, "beliebiger Text auch")
	for k in w.presets:
		var p: Dictionary = w.clean(w.presets[k])
		for q in w.presets[k]:
			ok(is_equal_approx(float(p[q]), float(w.presets[k][q])), "Vorgabe %s: %s im erlaubten Bereich" % [k, q])


func test_small_start_lives() -> void:
	Omg.begin_world(_pick())
	var town := Omg.mod("settlement")
	eq(town.towns.size(), 3, "drei Dörfer")
	var t: Dictionary = town.towns[0]
	eq(int(town.people.summary(0)[0]), 24, "24 Bewohner")
	eq(t.homes.size(), 6, "sechs Hütten")
	ok(t.store != 0 and t.temple != 0 and town.fields.filter(func(f: Dictionary) -> bool: return f.town == 0).size() >= 2, "Lager, Tempel und Felder")
	near(Omg.mod("miracles").power, 100.0, 0.5, "100 Kraft")
	eq(int(town.people.summary(0)[6]), 0, "niemand ohne Dach")
	var ground := Omg.mod("terrain")
	for o in town.towns:
		ok(not ground.is_wet(o.center.x, o.center.z) and town.people.passable(o.center.x, o.center.z) > 0, "%s liegt trocken" % o.name)
	ok(t.name != town.towns[1].name, "eigene Namen")
	ok(town.quarry_ok(0), "Steinbruch gefunden") if town.has_method("quarry_ok") else ok(t.quarry.distance_to(t.center) < 160.0, "Steinbruch in der Nähe")
	var was: float = town.people.stock(0)[1]
	simulate(90.0)
	ok(int(town.people.summary(0)[0]) >= 24, "alle leben nach einer Weile noch")
	ok(town.people.summary(0)[2] < 0.7, "niemand hungert, im Mittel %.2f" % town.people.summary(0)[2])
	ok(Omg.mod("life").list.size() == 1, "die Kreatur ist da")
	note("Holz %.0f -> %.0f" % [was, town.people.stock(0)[1]])
	Omg.end_world()


func test_odd_worlds_start() -> void:
	for o in [{"river": false, "volcano": false, "towns": 1}, {"shape": 2, "towns": 6, "points": 1281, "climate": 2}, {"towns": 2, "points": 769, "climate": 3, "relief": 1.0}]:
		Omg.begin_world(_pick(o))
		var town := Omg.mod("settlement")
		eq(town.towns.size(), int(o.towns), "%s: Dörfer" % str(o))
		ok(town.towns.all(func(t: Dictionary) -> bool: return town.people.summary(t.id)[0] > 10), "alle bewohnt")
		simulate(8.0)
		ok(Omg.mod("life")._shore(town.towns[0].center) != Vector3.INF, "die Kreatur findet Wasser")
		Omg.end_world()


func test_world_survives_saving() -> void:
	Omg.begin_world(_pick({"towns": 2}))
	simulate(5.0)
	var ground := Omg.mod("terrain")
	Omg.mod("land").shape("raise", ground.on(ground.place("village").x + 90, ground.place("village").z), Vector3.ZERO, 9.0, 1.0, true, 1)
	var h: int = ground.sync_hash()
	var people: int = Omg.mod("settlement").people.hash()
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.begin_world({"seed": 3, "people": 40})
	Omg.saves.restore(snap)
	eq(ground.sync_hash(), h, "dieselbe Landschaft samt Änderung")
	eq(Omg.mod("settlement").people.hash(), people, "dieselben Bewohner")
	eq(Omg.mod("settlement").towns.size(), 2, "dieselben Dörfer")
	Omg.end_world()


func test_rules_bite() -> void:
	Omg.begin_world(_pick({"miracle_cost": 0.0, "damage": 0.0, "people": 80}))
	var m := Omg.mod("miracles")
	var town := Omg.mod("settlement")
	var before: float = m.power
	ok(m.cast("heal", town.towns[0].center), "Wunder ohne Kosten")
	near(m.power, before, 0.01, "Kraft bleibt")
	var home: int = town.towns[0].homes[0]
	var build := Omg.mod("structures")
	eq(build.strike(build.list[home].at.origin + Vector3.UP, 500.0, 4.0), 0, "Zerstörung abgeschaltet")
	ok(Omg.actions.run("rule", {"key": "damage", "value": 1.0}, 1), "Regel im Spiel geändert")
	ok(build.strike(build.list[home].at.origin + Vector3.UP, 500.0, 4.0) > 0, "jetzt bricht es")
	var check: Callable = Omg.actions.table.rule.check
	ok(not check.call({"key": "relief", "value": 1.0}, 1), "Landschaft lässt sich im Spiel nicht mehr verstellen")
	ok(check.call({"key": "births", "value": 2.0}, 1), "Regeln schon")
	# Kindersegen: mit hohem Wert wächst das Dorf, mit null nicht.
	Omg.actions.run("rule", {"key": "births", "value": 4.0}, 1)
	var n: int = int(town.people.summary(0)[7])
	simulate(120.0)
	note("Kinder %d -> %d" % [n, int(town.people.summary(0)[7])])
	Omg.end_world()
