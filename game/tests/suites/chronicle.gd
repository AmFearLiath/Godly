extends OmgTest
## Lebende Chronik: Ereignisse aufschreiben, Sagen, Denkmäler, Jahrestage, Lebensläufe, Speichern.

var _c: OmgChronicle
var _town: OmgModule
var _sky: OmgModule
var _seen: Array = []


func before() -> void:
	_seen = []
	for e in ["holiday", "saga"]:
		Omg.events.on(e, _hear)


func after() -> void:
	for e in ["holiday", "saga"]:
		Omg.events.off(e, _hear)
	if not Omg.world.is_empty():
		Omg.end_world()


func _hear(e: Dictionary) -> void:
	_seen.append(e)


func _open(o := {}) -> void:
	var p := {"seed": 5, "people": 90, "hour": 9.0, "rival": false, "others": false, "story": false, "year": 4, "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false, "finds": false}}
	p.rules.merge(o.get("rules", {}), true)
	o.erase("rules")
	p.merge(o, true)
	Omg.begin_world(p)
	_c = Omg.mod("chronicle")
	_town = Omg.mod("settlement")
	_sky = Omg.mod("sky")


## Stellt die Uhr vor, ohne jede Stunde zu rechnen.
func _to(day: int, hour: float) -> void:
	_sky.day = day
	_sky.hour = hour
	simulate(6.0)


func _kinds() -> Array:
	return _c.list.map(func(e: Dictionary) -> String: return e.kind)


## Ein falscher Feldname in einer Regel bleibt sonst stumm: Das Ereignis wird nie aufgeschrieben.
func test_every_rule_reads_known_fields() -> void:
	_open()
	for k in _c.rules:
		var r: Dictionary = _c.rules[k]
		if not r.has("on"):
			continue
		var knows: Dictionary = Omg.events.schemas[r.on].fields
		var used: Array = r.get("if", {}).keys()
		for f: String in ["town", "building", "person", "pet", "take"]:
			if str(r.get(f, "")) != "" and not (f == "town" and r.town == "pos"):
				used.append(r[f])
		for a in r.get("args", {}):
			var spec: String = r.args[a]
			if spec.find(":") > 0:
				used.append(spec.get_slice(":", 1))
			for m in RegEx.create_from_string("\\{(\\w+)\\}").search_all(spec):
				used.append(m.get_string(1))
		for f: String in used:
			ok(knows.has(f), "%s: Ereignis %s kennt das Feld %s" % [k, r.on, f])


func test_a_raid_reaches_the_book() -> void:
	_open()
	Omg.events.send("raid_over", {"town": 0, "hits": 0, "beaten": true})
	Omg.events.send("raid_over", {"town": 0, "hits": 5, "beaten": false})
	simulate(0.5)
	ok("raid_won" in _kinds(), "ein abgewehrter Überfall steht im Buch")
	ok("raid_lost" in _kinds(), "ein verlorener auch")


func test_every_rule_has_words_in_both_languages() -> void:
	_open()
	var signs := FileAccess.get_file_as_string("res://modules/hud/glyph.gd")
	for k in _c.rules:
		var r: Dictionary = _c.rules[k]
		ok(signs.contains("\"%s\"" % r.sign), "%s: Zeichen %s gibt es" % [k, r.sign])
		ok(not r.has("on") or Omg.events.schemas.has(r.on), "%s hört auf ein bekanntes Ereignis" % k)
		ok(not r.has("theme") or Omg.mod("works").info.has(OmgChronicle.STONES[r.theme]), "%s: Denkmal gibt es" % k)
		var need := ["title"] if r.has("text") else ["title", "true"]
		if int(r.weight) >= OmgChronicle.LEGEND or r.has("theme") and r.on == "deed":
			need.append_array(["told.1", "told.2", "told.3", "day"])
		for l in ["de", "en"]:
			var texts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/chronicle/locale/%s.json" % l))
			for n in need:
				ok(texts.has("chronicle.%s.%s" % [k, n]), "%s %s.%s" % [l, k, n])
	# Kein Text darf eine Lücke zeigen.
	for k in _c.rules:
		_c._command([k])
	for e: Dictionary in _c.list:
		for level in 4:
			e.told = level
			for w in [_c.title(e), _c.truth(e), _c.told(e), _c.day_name(e)]:
				ok(not "{" in w and not "chronicle." in w and not "@" in w, "%s: „%s“" % [e.kind, w])


func test_a_rescue_becomes_a_feast_years_later() -> void:
	_open()
	var t: Dictionary = _town.towns[0]
	eq(_kinds(), ["founded"], "das Buch beginnt mit der Gründung")
	Omg.mod("year").famine[0] = 5
	for i in 3:
		Omg.events.send("gift", {"what": "food", "amount": 40.0, "pos": t.center})
	eq(_kinds().count("rescue_hunger"), 1, "drei Körbe sind eine Rettung")
	Omg.mod("year").famine.clear()
	var e: Dictionary = _c.list[-1]
	eq(e.count, 3, "gezählt wird trotzdem")
	var plain := _c.truth(e)
	eq(_c.told(e), "", "am selben Tag gibt es noch keine Sage")
	_to(2, 9.0)
	eq(e.told, 1, "eine Nacht später erzählt man davon")
	ok(_c.told(e) != "" and _c.told(e) != plain, "das Buch kennt beide Fassungen")
	var tales := [_c.told(e)]
	_town.people.add_stock(0, 0, 4000.0)
	for year in range(1, 4):
		# Die Uhr springt hier ein Jahr weiter; das alte Fest ist dann längst vorbei.
		if _c.parties.has(e.n):
			_c.parties[e.n] = Omg.tick
		_to(1 + year * 4, 14.0)
		eq(e.fest, year - 1, "vor dem Nachmittag feiert niemand")
		_to(1 + year * 4, 15.5)
		eq(e.fest, year, "Jahr %d: das Dorf feiert" % year)
		ok(_c.parties.has(e.n) and Omg.mod("works").cheer.has(0), "mit Festplatz und guter Laune")
		eq(_c.alerts().size(), 1, "ein Zeichen weist den Weg")
		simulate(3.0)
		eq(e.fest, year, "aber nur einmal am Tag")
		if not _c.told(e) in tales:
			tales.append(_c.told(e))
	eq(tales.size(), 3, "die Geschichte wächst mit jedem Fest")
	eq(_c.truth(e), plain, "die Wahrheit bleibt, wie sie war")
	eq(_seen.filter(func(x: Dictionary) -> bool: return x.has("years")).map(func(x: Dictionary) -> int: return x.years), [1, 2, 3], "Jahre richtig gezählt")
	simulate(OmgChronicle.PARTY / 10.0 + 6.0)
	ok(_c.parties.is_empty(), "das Fest endet")


func test_people_gather_at_the_feast() -> void:
	_open({"hour": 15.0})
	_town.people.add_stock(0, 0, 4000.0)
	var n := _c.note("wonder", {"town": "Morgenthal", "folk": 90}, _town.towns[0].center, 0)
	_c._command(["saga"])
	var e := _c.entry(n)
	var at: Vector3 = _town.towns[0].center
	var near_ := func() -> int:
		var here := 0
		for id: int in _town.people.ids():
			var f: PackedFloat32Array = _town.people.info_f(id)
			here += int(Vector2(f[0] - at.x, f[2] - at.z).length() < 14.0)
		return here
	simulate(5.0)
	var was: int = near_.call()
	_c.celebrate(e)
	var most := 0
	for i in 24:
		simulate(5.0)
		most = maxi(most, near_.call())
	note("Am Festplatz: vorher %d, höchstens %d" % [was, most])
	ok(most >= was + 5, "das Dorf versammelt sich: %d statt %d" % [most, was])


func test_villages_build_monuments_and_replace_them() -> void:
	_open({"rules": {"self_build": true}, "people": 160})
	var build := Omg.mod("structures")
	_town.people.add_stock(0, 2, -_town.people.stock(0)[2])
	var n := _c.note("raid_won", {"town": "Morgenthal", "folk": 160}, _town.towns[0].center, 0)
	_c._command(["saga"])
	simulate(6.0)
	var e := _c.entry(n)
	eq(e.mark, 0, "ohne Stein kein Denkmal")
	eq(_c.hindrance(e), "chronicle.mark.poor", "das Buch sagt, woran es liegt")
	_town.people.add_stock(0, 2, 300.0)
	eq(_c.hindrance(e), "", "jetzt ginge es")
	Omg.actions.request("chronicle_mark", {"id": n})
	simulate(1.0)
	ok(e.mark > 0 and build.list[e.mark].kind == "memorial", "auf Wunsch wird gebaut")
	var took := 0
	while took < 300 and not build.list[e.mark].done:
		simulate(5.0)
		took += 5
	ok(build.list[e.mark].done, "Bewohner stellen es in %d s auf" % took)
	var more := _c.note("rival_beaten", {"town": "Morgenthal", "folk": 160}, _town.towns[0].center, 0)
	_c._command(["saga"])
	_town.people.add_stock(0, 2, 300.0)
	simulate(11.0)
	eq(_c.entry(more).mark, 0, "das zweite Denkmal wartet ein Jahr")
	_sky.day += 5
	simulate(11.0)
	ok(_c.entry(more).mark > 0, "dann kommt es von selbst")
	eq(Omg.mod("works").about(e.mark)[0], _c.title(e), "die Karte am Denkmal erzählt davon")
	build.remove(e.mark)
	simulate(6.0)
	eq(e.mark, 0, "verschwindet es, merkt das Buch es")
	ok(not Omg.mod("works").order.has("memorial") and (Omg.mod("plans") == null or not Omg.mod("plans").info.has("memorial")), "einzeln bauen lässt es sich nicht")


func test_dark_days_are_remembered_too() -> void:
	_open({"hour": 15.0})
	_town.people.add_stock(0, 0, 3000.0)
	var food: float = _town.people.stock(0)[0]
	_town.deed("wrath", _town.towns[0].center, 120.0, -0.7, 0.8, 0.5)
	var e: Dictionary = _c.list[-1]
	eq(e.kind, "wrath", "Zorn mit Zeugen steht im Buch")
	eq(e.tone, -1, "als dunkler Tag")
	_c._saga(e)
	_c.celebrate(e)
	near(_town.people.stock(0)[0], food, 5.0, "zum Gedenken wird nicht geschlemmt")
	ok(not Omg.mod("works").cheer.has(0), "und niemand ist vergnügt")
	eq(_c.list[-1].n, e.n, "der Gedenktag schreibt sich nicht selbst ins Buch")


func test_creatures_have_their_own_pages() -> void:
	_open()
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.values()[0]
	life.soul.recall(c, "treasure", {"what": "shell"})
	life.soul.recall(c, "wolves")
	life.soul.recall(c, "friend", {"who": "Berta"})
	life.soul.recall(c, "friend", {"who": "Berta"})
	var own := _c.book(c.id)
	ok(own.size() >= 3, "der Lebenslauf füllt sich: %d" % own.size())
	ok(own.any(func(e: Dictionary) -> bool: return e.count == 2), "Wiederholtes wird gezählt")
	ok(own.any(func(e: Dictionary) -> bool: return "Berta" in _c.truth(e)), "mit Namen")
	ok(_c.book().any(func(e: Dictionary) -> bool: return e.kind == "beast_guard"), "die Wolfsnacht steht auch in der Weltchronik")
	ok(_c.book().all(func(e: Dictionary) -> bool: return not _c.rules[e.kind].get("private", false)), "der Rest bleibt privat")
	for i in 100:
		_c.note("memory", {"what": "peace", "who": str(i)}, c.pos, 0, c.id) if i % 2 else _c.note("mischief", {"what": "@life.act.tease", "i": i}, c.pos, 0, c.id)
		_sky.day += 3
	ok(_c.book(c.id).size() <= OmgChronicle.MOST_PET + 1, "höchstens %d Einträge je Tier" % OmgChronicle.MOST_PET)


func test_big_things_outlive_small_ones() -> void:
	_open()
	var n := _c.note("rival_beaten", {"town": "A", "folk": 9}, Vector3.ZERO, 0)
	_c._command(["saga"])
	for i in 400:
		_sky.day += 1
		_c.note("moved", {"town": "A", "from": "B", "n": i, "folk": i}, Vector3.ZERO, i % 3)
	ok(_c.list.size() <= OmgChronicle.MOST + 1, "das Buch bleibt handlich: %d" % _c.list.size())
	ok(not _c.entry(n).is_empty(), "die Sage steht noch da")
	eq(_c.date(1), [1, 1], "erster Tag")
	eq(_c.date(5), [2, 1], "nach vier Tagen beginnt Jahr zwei")


func test_chronicle_survives_saving_and_old_saves() -> void:
	_open({"hour": 15.0})
	_town.people.add_stock(0, 0, 3000.0)
	_c.note("won_over", {"town": "Morgenthal", "folk": 90}, _town.towns[0].center, 0)
	_c._command(["saga"])
	_c.celebrate(_c.list[-1])
	simulate(3.0)
	var state := hash(_c.save_state())
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.begin_world({"seed": 9, "people": 30})
	Omg.saves.restore(snap)
	eq(hash(_c.save_state()), state, "gleicher Zustand")
	simulate(3.0)
	snap.modules.erase("chronicle")
	Omg.saves.restore(snap)
	simulate(6.0)
	ok(_c.list.size() <= 1, "ein alter Stand beginnt ein neues Buch")
