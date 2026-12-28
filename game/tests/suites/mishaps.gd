extends OmgTest
## Missverständnisse: der Baukasten, die drei Ausgänge, ihre Folgen, alle Texte, Speichern.
## Die Spielstunde ohne Wiederholung prüft `mishaps_hour`.

var _m: OmgMishaps
var _town: OmgModule
var _heard: Array = []


func _open(more := {}) -> void:
	_heard.clear()
	var p := {"seed": 7, "people": 90, "hour": 9.0, "story": false, "weather": "cloudy", "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false, "finds": false, "wolves": false, "fog": false}}
	p.rules.merge(more.get("rules", {}), true)
	more.erase("rules")
	Omg.begin_world(p.merged(more, true))
	_m = Omg.mod("mishaps")
	_town = Omg.mod("settlement")
	Omg.events.on("mishap", _on)
	simulate(15.0)


func _shut() -> void:
	Omg.events.off("mishap", _on)
	Omg.end_world()


func _on(e: Dictionary) -> void:
	_heard.append(e)


func _steps() -> Array:
	return _heard.map(func(e: Dictionary) -> String: return e.step)


func _staged(twist := "", deed := "") -> bool:
	for i in 20:
		if _m.force(twist, deed):
			return true
		simulate(3.0)
	return false


## Jeder Irrtum findet eine Tat, einen Zeugen und ein Ding, und jede Tat findet einen Irrtum.
func test_every_part_can_be_used() -> void:
	var info: Dictionary = Omg.content.read("mishaps/mishaps")
	for w: String in info.twists:
		var v: Dictionary = info.twists[w]
		var fit: Array = info.deeds.keys().filter(func(d: String) -> bool:
			var e: Dictionary = info.deeds[d]
			return OmgMishaps._any(e.trace, v.trace) and not (v.get("human", false) and e.get("cast", {}).has("beast")) and info.things.values().any(func(t: Dictionary) -> bool: return (not e.has("thing") or OmgMishaps._any(t.tags, e.thing)) and (not v.has("thing") or OmgMishaps._any(t.tags, v.thing)) and not OmgMishaps._any(t.tags, v.get("not", []))))
		ok(fit.size() >= 1, "zu „%s“ passt eine Tat" % w)
		if fit.size() < 3:
			note("%s: nur %s" % [w, ", ".join(PackedStringArray(fit))])
	for d: String in info.deeds:
		var n: int = info.twists.values().filter(func(v: Dictionary) -> bool: return OmgMishaps._any(info.deeds[d].trace, v.trace)).size()
		ok(n >= 2, "aus „%s“ kann mehr als ein Irrtum werden: %d" % [d, n])
		if info.deeds[d].has("on"):
			ok(Omg.events.schemas.has(info.deeds[d].on), "„%s“ hört auf ein bekanntes Ereignis" % d)
			for f: String in info.deeds[d].get("cast", {}).values() + info.deeds[d].get("if", {}).keys():
				ok(Omg.events.schemas[info.deeds[d].on].fields.has(f), "„%s“ kennt das Feld %s" % [d, f])


## Alle Sätze aller Bausteine in beiden Sprachen: keine Lücke, keine übrige Klammer.
func test_every_sentence_is_whole() -> void:
	_open()
	var a := {"deed": "drop", "twist": "oracle", "thing": "bucket", "nature": "plain", "end": "true", "taken": "ascent", "name": "Greta Kern", "first": "Greta", "g": "f", "age": 31, "other": "Otto Brunner", "full": "Klara Moos", "sees": "Klara", "s": "f", "sage": 44, "n": 7, "town": "Morgenthal"}
	var bad: Array[String] = []
	var n := 0
	var was: String = Omg.loc.language
	for lang in ["de", "en"]:
		Omg.loc.set_language(lang)
		for sex in ["f", "m"]:
			a.g = sex
			a.s = sex
			for t: String in _m.info.things:
				a.thing = t
				var all: Array[String] = []
				for d: String in _m.info.deeds:
					a.deed = d
					all.append(_m.line(a, "deed"))
				for w: String in _m.info.twists:
					a.twist = w
					for part in ["title", "start", "true", "clear", "lore", "fame"]:
						all.append(_m.line(a, part))
				for k: String in _m.info.taken:
					a.taken = k
					all.append(_m.line(a, "taken"))
				for k: String in _m.info.witnesses:
					a.nature = k
					all.append(_m.line(a, "start"))
				for s in all:
					n += 1
					if s == "" or s.contains("{") or s.contains("[") or s.contains("  ") or s.contains(" ,") or s.contains("<") or s.left(1) != s.left(1).to_upper():
						bad.append(s)
	Omg.loc.set_language(was)
	ok(bad.is_empty(), "%d Sätze sind heil: %s" % [n, " | ".join(bad.slice(0, 5))])
	_shut()


func test_a_crowd_gathers_and_a_sign_makes_it_true() -> void:
	_open()
	ok(_staged("tax", "drop"), "der Vorfall kommt zustande: %s" % _m.describe())
	var now: Dictionary = _m.now
	var at: Vector3 = now.pos
	var thing: OmgThing = Omg.mod("things").by_id(now.id)
	ok(thing != null and thing.kind == "prop" and thing.global_position.distance_to(at) < 1.0, "das Ding steht wirklich da")
	eq(_m.alerts().size(), 1, "ein Zeichen steht darüber")
	Omg.events.send("miracle", {"kind": "heal", "pos": at, "god": 0})
	eq(_m.now.step, "start", "ein Wunder im selben Augenblick zählt noch nicht")
	simulate(55.0)
	var here: int = _town.people.crew(OmgMishaps.PLACE).size()
	ok(here >= 3, "Neugierige stehen dabei: %d von %d" % [here, now.called.size()])
	for id in _town.people.crew(OmgMishaps.PLACE):
		var p: Vector3 = _town.person(id).pos
		ok(Vector2(p.x - at.x, p.z - at.z).length() < 6.0, "wer da ist, steht am Ding")
	var food: float = _town.people.stock(0)[0]
	Omg.events.send("miracle", {"kind": "heal", "pos": at + Vector3(300, 0, 0), "god": 0})
	eq(_m.now.step, "start", "ein fernes Wunder zählt nicht")
	Omg.events.send("miracle", {"kind": "heal", "pos": at + Vector3(20, 0, 0), "god": 1})
	eq(_m.now.step, "start", "das Zeichen eines anderen Gottes auch nicht")
	Omg.events.send("miracle", {"kind": "heal", "pos": at + Vector3(20, 0, 0), "god": 0})
	eq(_m.now.step, "true", "ein Zeichen in der Nähe macht den Irrtum wahr")
	near(_town.people.stock(0)[0], food + 20.0, 0.5, "die Abgabe liegt im Lager")
	eq(_m.lore[0].size(), 1, "das Dorf ist sich jetzt sicher")
	ok(_m.fame.has(now.seer) and _m.nickname(now.seer) != "", "der Zeuge hat einen Beinamen: %s" % _m.nickname(now.seer))
	ok(_m.mood(0) > 0.0, "wer etwas zu erzählen hat, ist besser gelaunt")
	ok(not _m.about(int(_town.town(0).store)).is_empty(), "am Lager redet man davon: %s" % ", ".join(_m.about(int(_town.town(0).store))))
	var book: OmgChronicle = Omg.mod("chronicle")
	var e: Dictionary = book.list[-1]
	eq(e.kind, "mishap", "es steht in der Chronik")
	ok(book.title(e) == _m.line(now.args, "title") and book.truth(e).contains(now.args.sees), "mit Namen: %s" % book.truth(e))
	Omg.events.send("miracle", {"kind": "heal", "pos": at, "god": 0})
	simulate(20.0)
	ok(_m.now.is_empty(), "danach gehen alle nach Hause")
	eq(_town.people.has_site(OmgMishaps.PLACE), 0, "der Schauplatz ist aufgehoben")
	eq(_steps(), ["start", "true"], "gemeldet wurden Anfang und Ausgang")
	ok(Omg.mod("things").by_id(now.id) != null, "das Ding bleibt noch eine Weile stehen")
	_m.left[0][1] = Omg.tick
	simulate(6.0)
	eq(Omg.mod("things").by_id(now.id), null, "dann ist es weggeräumt")
	_shut()


func test_the_god_takes_the_thing() -> void:
	_open()
	ok(_staged(), "irgendein Vorfall: %s" % _m.describe())
	var id: int = _m.now.id
	Omg.events.send("hand_grab", {"who": 0, "type": "thing", "id": id + 999, "pos": _m.now.pos})
	eq(_m.now.step, "start", "ein anderes Ding stört niemanden")
	Omg.events.send("hand_grab", {"who": 0, "type": "thing", "id": id, "pos": _m.now.pos})
	eq(_m.now.step, "taken", "das richtige beendet den Vorfall")
	ok(not _m.lore.has(0), "daraus wird keine Gewissheit")
	eq(Omg.mod("chronicle").list[-1].kind, "mishap", "aber eine Zeile in der Chronik: %s" % Omg.mod("chronicle").truth(Omg.mod("chronicle").list[-1]))
	_shut()


func test_it_clears_up_by_itself() -> void:
	_open()
	ok(_staged("queue"), "eine Schlange: %s" % _m.describe())
	simulate(45.0)
	var now: Dictionary = _m.now
	var steps: Array = Array(_m._present()).map(func(id: int) -> float: return Vector2(_town.person(id).pos.x - now.pos.x, _town.person(id).pos.z - now.pos.z).length())
	steps.sort()
	ok(now.form == "ring" or steps.size() >= 3 and steps[-1] > steps[0] + 1.5, "sie stehen hintereinander an: %s" % str(steps))
	var n: int = Omg.mod("chronicle").list.size()
	simulate(55.0)
	eq(_steps(), ["start", "clear"], "ohne Gott klärt es sich")
	eq(Omg.mod("chronicle").list.filter(func(e: Dictionary) -> bool: return e.kind == "mishap").size(), 0, "und steht nicht im Buch")
	ok(Omg.mod("chronicle").list.size() >= n, "das übrige Buch bleibt")
	simulate(20.0)
	ok(_m.now.is_empty(), "danach ist Schluss")
	_shut()


func test_a_race_runs_in_circles() -> void:
	_open()
	ok(_staged("race"), "ein Rennen: %s" % _m.describe())
	simulate(25.0)
	var id: int = _m.now.called[0]
	var was: Vector3 = _town.person(id).pos
	var way := 0.0
	for i in 8:
		simulate(1.0)
		way += was.distance_to(_town.person(id).pos)
		was = _town.person(id).pos
	ok(way > 4.0, "wer mitläuft, läuft: %.1f m in acht Sekunden" % way)
	_m._finish("true")
	simulate(18.0)
	ok(_m.now.is_empty() and _town.people.info_i(id)[4] != -1, "danach ist es vorbei")
	_shut()


func test_a_proposal_ends_in_marriage() -> void:
	_open()
	ok(_staged("proposal", "drop"), "ein Antrag: %s" % _m.describe())
	var a: int = _m.now.who
	var b: int = _m.now.seer
	ok(_town.person(a).partner == 0 and _town.person(b).partner == 0, "beide sind noch frei")
	simulate(8.0)
	Omg.events.send("gift", {"what": "food", "amount": 5.0, "pos": _m.now.pos})
	eq([_town.person(a).partner, _town.person(b).partner], [b, a], "nach dem Zeichen sind sie verheiratet")
	eq(_town.person(b).job, _town.people.info_i(b)[3], "und behalten ihren Beruf")
	_shut()


## Ereignisse der Welt gehen vor: Aus dem Bau wird Gesprächsstoff.
func test_the_world_gives_the_cue() -> void:
	_open()
	_m._next = Omg.tick
	var p: Dictionary = _m._around(_town.town(0), _town.town(0).center, 80.0)[0]
	Omg.events.send("building_done", {"id": 1, "kind": "hut", "pos": p.pos})
	eq(_m._cues.size(), 1, "der Anlass ist vorgemerkt")
	for i in 12:
		if _m.now.is_empty():
			simulate(5.0)
	ok(not _m.now.is_empty() and _m.now.args.deed == "built", "daraus wird der nächste Vorfall: %s" % _m.describe())
	Omg.events.send("friends", {"a": p.id, "b": _m._around(_town.town(0), _town.town(0).center, 80.0)[-1].id})
	eq(_m._cues.back().deed, "pals", "Freundschaften zählen auch")
	_shut()


func test_a_foreign_village_is_impressed() -> void:
	_open({"rival": true})
	var there: Dictionary = _town.towns.filter(func(t: Dictionary) -> bool: return t.god != 0)[0]
	var done := false
	for i in 20:
		done = done or _m.force("", "", there.id)
		if not done:
			simulate(3.0)
	ok(done, "auch die Nachbarn irren sich: %s" % _m.describe())
	eq(_m.alerts()[0].level, 0, "das meldet sich nur vor Ort")
	var was: float = Omg.mod("faith").grip[there.id][0]
	simulate(8.0)
	Omg.events.send("miracle", {"kind": "heal", "pos": _m.now.pos, "god": 0})
	ok(Omg.mod("faith").grip[there.id][0] > was, "ein Zeichen dort wirbt für dich: %.2f > %.2f" % [Omg.mod("faith").grip[there.id][0], was])
	_shut()


func test_state_survives() -> void:
	_open()
	ok(_staged("statue", "yawn"), "ein Denkmal: %s" % _m.describe())
	simulate(10.0)
	_m._finish("true")
	simulate(20.0)
	ok(_staged("treasure"), "und noch ein Vorfall")
	simulate(5.0)
	var was := _m.save_state()
	var text := _m.describe()
	_m.load_state(was)
	eq(OmgModule.differ(was, _m.save_state()), "", "der Zustand überlebt das Laden")
	eq(_m.describe(), text, "und liest sich gleich")
	# Fehlt nach dem Entfernen einer Mod ein Baustein, bleibt vom Vorfall nichts übrig.
	var broken := was.duplicate(true)
	broken.now.args.twist = "gibtesnicht"
	broken.lore[0][0].thing = "gibtesnicht"
	_m.load_state(broken)
	ok(_m.now.is_empty() and _m.lore[0].is_empty(), "Unbekanntes fällt weg")
	_m.load_state({})
	ok(_m.now.is_empty() and _m.fame.is_empty(), "ältere Spielstände beginnen leer")
	_shut()


func test_the_rule_switches_it_off() -> void:
	_open({"rules": {"mishaps": false}})
	_m._next = Omg.tick
	simulate(150.0)
	eq(_heard.size(), 0, "abgeschaltet versteht niemand etwas falsch")
	_shut()
