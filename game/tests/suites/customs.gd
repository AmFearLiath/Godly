extends OmgTest
## Sitten der Völker: Küche, Zeichen, Feste mit Wunsch, übernommene Bräuche, eigene Bauten, Speichern.

var _c: OmgCustoms
var _town: OmgModule
var _sky: OmgModule
var _heard: Array = []


func _open(more := {}) -> void:
	_heard.clear()
	var p := {"seed": 7, "people": 90, "hour": 9.0, "rival": false, "story": false, "year": 8, "weather": "cloudy", "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false, "finds": false, "wolves": false, "fog": false}}
	p.rules.merge(more.get("rules", {}), true)
	more.erase("rules")
	Omg.begin_world(p.merged(more, true))
	_c = Omg.mod("customs")
	_town = Omg.mod("settlement")
	_sky = Omg.mod("sky")
	Omg.events.on("custom", _on)
	Omg.events.on("omen", _on)


func _shut() -> void:
	Omg.events.off("custom", _on)
	Omg.events.off("omen", _on)
	Omg.end_world()


func _on(e: Dictionary) -> void:
	_heard.append(e)


func _steps(what: String, id := 0) -> Array:
	return _heard.filter(func(e: Dictionary) -> bool: return e.town == id and e.get("what", e.get("sign", "")) == what).map(func(e: Dictionary) -> String: return e.step)


## Hält das Wetter fest, damit die Natur nicht dazwischenfunkt.
func _weather(kind: String) -> void:
	_sky.set_weather(kind, true)
	_sky._left = 9999.0


func test_the_pot_changes_with_the_buildings() -> void:
	_open()
	var k: OmgKitchen = _c.kitchen
	var before := k.menu(0)
	ok("porridge" in before and not "fishpie" in before, "ohne Hafen kein Fisch: %s" % ", ".join(before))
	eq(k.missing(0), ["fishpie", "harbour"], "das Dorf weiß, was ihm dafür fehlt")
	k.cook(_town.town(0))
	Omg.mod("works").place("harbour", _town.town(0))
	ok("fishpie" in k.menu(0), "mit Hafen gibt es Fischpastete")
	ok(not "mistsoup" in k.menu(0) and "mistsoup" in k.menu(1), "jedes Volk kocht seine eigenen Gerichte")
	for d in 5:
		_sky.day = d + 1
		k.cook(_town.town(0))
	ok(k.variety(0) >= mini(k.menu(0).size(), 4), "der Speiseplan wechselt: %s" % ", ".join(k.past[0]))
	ok(k.mood(0) > 0.0, "Abwechslung hebt die Laune")
	k.past[0] = ["porridge", "porridge", "porridge"]
	ok(k.mood(0) < 0.0, "dreimal Haferbrei drückt sie")
	_town.people.add_stock(0, 0, -99999.0)
	k.cook(_town.town(0))
	eq(k.past[0][-1], "", "ohne Vorrat bleibt der Kessel kalt")
	_shut()


func test_noon_brings_lunch() -> void:
	_open({"hour": 11.8})
	simulate(8.0)
	eq(_c.kitchen.past.get(0, []).size(), 1, "mittags wird einmal gekocht")
	simulate(8.0)
	eq(_c.kitchen.past[0].size(), 1, "und nicht zweimal am Tag")
	_shut()


func test_one_cloud_two_meanings() -> void:
	_open()
	for id in [0, 1]:
		for s in _c.ways(id, "signs"):
			_c.omens.faith["%d:%s" % [id, s]] = 1.0
	_c.omens.hear("fog")
	eq(_c.omens.list[0].tone, -1, "das Talvolk fürchtet den Nebel")
	eq(_c.omens.list[1].tone, 1, "das Nebelvolk begrüßt ihn")
	ok(_c.dread(0) > 0.3 and _c.dread(1) == 0.0, "nur im Tal hängen Hufeisen an den Türen")
	ok(_c.mood(0) < _c.mood(1), "die Laune folgt der Deutung")
	eq(_steps("knock"), ["start"], "das Talvolk klopft auf Holz")
	_shut()


func test_a_kindness_calms_and_a_fire_confirms() -> void:
	_open()
	var t: Dictionary = _town.town(0)
	_c.omens.begin(t, "greyday", -1)
	_town.deed("gift", t.center, 120.0, 0.5, 0.5, 0.2)
	ok(not _c.omens.list.has(0) and _c.dread(0) == 0.0, "eine gute Tat nimmt die Angst")
	ok(_c.omens.faith["0:greyday"] < OmgOmens.FIRST, "und der Aberglaube lässt nach")
	_c.omens.begin(t, "rumble", -1)
	var was := _c.dread(0)
	Omg.events.send("fire", {"pos": t.center})
	ok(_c.dread(0) > was, "ein Brand gibt dem bösen Zeichen recht")
	ok(_c.omens.faith["0:rumble"] > OmgOmens.FIRST, "beim nächsten Mal glauben sie fester daran")
	simulate(0.5)
	ok(Omg.mod("chronicle").list.any(func(e: Dictionary) -> bool: return e.kind == "omen"), "das steht in der Chronik")
	_shut()


func test_wish_for_sun() -> void:
	_open()
	var t: Dictionary = _town.town(0)
	_weather("rain")
	_c.begin(t, "maydance")
	simulate(12.0)
	eq(_steps("maydance"), ["start"], "bei Regen bleibt der Wunsch offen")
	Omg.mod("miracles").add_power(500.0)
	ok(Omg.actions.request("weather", {"kind": "clear"}), "der Gott ruft die Sonne")
	simulate(3.0)
	eq(_steps("maydance"), ["start", "granted"], "der Wunsch ist erfüllt")
	ok(_c.glad[0][1] > 0.15, "das Dorf ist lange vergnügt")
	simulate(110.0)
	eq(_steps("maydance"), ["start", "granted", "over"], "nach zwei Minuten ist Schluss")
	ok(Omg.mod("chronicle").list.any(func(e: Dictionary) -> bool: return e.kind == "custom"), "das Fest steht in der Chronik")
	_shut()


func test_fog_wins_a_foreign_village() -> void:
	_open()
	var faith := Omg.mod("faith")
	var was: float = faith.grip[1][0]
	_c.begin(_town.town(1), "lanterns")
	Omg.mod("miracles").add_power(500.0)
	simulate(9.0)
	ok(Omg.actions.request("weather", {"kind": "fog"}), "der Gott schickt Nebel")
	simulate(3.0)
	eq(_steps("lanterns", 1), ["start", "granted"], "die Lichternacht leuchtet")
	ok(faith.grip[1][0] >= was + 0.2, "das fremde Dorf glaubt mehr an dich: %.2f" % faith.grip[1][0])
	_shut()


func test_silence_and_food() -> void:
	_open({"folk": "mist"})
	var t: Dictionary = _town.town(0)
	_weather("cloudy")
	_c.begin(t, "owlmoot")
	simulate(122.0)
	eq(_steps("owlmoot"), ["start", "granted", "over"], "zwei Minuten Stille gefallen der Eule")
	_c.begin(t, "owlmoot")
	simulate(9.0)
	Omg.events.send("miracle", {"kind": "lightning", "pos": t.center, "god": 0})
	eq(_steps("owlmoot").slice(3), ["start", "missed"], "ein Wunder stört sie")
	ok(_c.mood(0) < 0.0, "und das sieht man ihnen an")
	_c.begin(_town.town(1), "harvest")
	Omg.events.send("gift", {"what": "food", "amount": 20.0, "pos": _town.town(1).center})
	eq(_steps("harvest", 1), ["start", "granted"], "eine Gabe auf dem Festtisch erfüllt den Wunsch")
	_shut()


func test_feasts_follow_the_calendar() -> void:
	_open()
	for q: Array in [["maydance", 0, 13.2], ["harvest", 0, 14.2], ["lanterns", 1, 20.7]]:
		Omg.tools.run("season %d" % _sky.SEASONS.find(OmgFolks.info["mist" if q[1] else "vale"].feasts[q[0]].season))
		_sky.hour = q[2]
		_heard.clear()
		simulate(2.0)
		eq(_steps(q[0], q[1]), ["start"], "%s beginnt zur rechten Zeit" % q[0])
		_c._end(_town.town(q[1]))
		_heard.clear()
		simulate(2.0)
		eq(_steps(q[0], q[1]), [], "%s nur einmal im Jahr" % q[0])
	Omg.tools.run("season -")
	_shut()
	_open({"rules": {"customs": false}, "hour": 13.2})
	Omg.tools.run("season 0")
	simulate(3.0)
	ok(_heard.is_empty() and _c.mood(0) == 0.0, "die Weltregel schaltet alles ab")
	Omg.tools.run("season -")
	_shut()


func test_newcomers_bring_their_ways() -> void:
	_open()
	var t: Dictionary = _town.town(0)
	eq(_c.folks(0), ["vale"], "anfangs gibt es nur die eigenen Sitten")
	ok(not Omg.mod("works").missing("owlwatch", 0).is_empty(), "eine Eulenwarte baut hier niemand")
	ok(Omg.mod("works").missing("dancelinden", 0).is_empty(), "eine Tanzlinde schon")
	for i in 24:
		_town.people.add(0, t.center.x + i, t.center.z, 25.0, i % 2, i, OmgFolks.family("mist", i))
	_c._mingle(t)
	eq(_c.folks(0), ["vale", "mist"], "genug Zugezogene, und ihre Sitten gelten für alle")
	ok(_c.ways(0, "feasts").has("lanterns"), "auch die Lichternacht")
	ok(Omg.mod("works").missing("owlwatch", 0).is_empty(), "und die Eule bekommt ihre Warte")
	_shut()


func test_own_buildings_work() -> void:
	for folk: String in ["vale", "mist"]:
		_open({"folk": folk, "hour": 21.0})
		var works := Omg.mod("works")
		var kind: String = OmgFolks.info[folk].own
		var id: int = works.place(kind, _town.town(0))
		ok(id > 0, "%s findet einen Platz" % kind)
		simulate(2.0)
		eq(_c.hall(_town.town(0)).id, id, "dort wird gefeiert")
		var use: String = works.uses(id)[0]
		_town.people.add_stock(0, 0, 500.0)
		ok(Omg.actions.request("work_use", {"id": id, "use": use}), "%s lässt sich benutzen" % kind)
		simulate(0.5)
		if use == "owl":
			ok(_c.omens.list.has(0), "die Eule gibt ein Zeichen")
			ok(_c.about(id).size() >= 2, "die Karte weiß, ob sie wach ist")
		else:
			ok(_c.glad.has(0), "der Tanz macht vergnügt")
		_shut()


func test_saves_and_loads() -> void:
	_open()
	_c.begin(_town.town(0), "maydance")
	_c.omens.begin(_town.town(1), "stare", -1)
	_c.kitchen.cook(_town.town(0))
	_c.learned[0] = ["mist"]
	var s: Dictionary = bytes_to_var(var_to_bytes(_c.save_state()))
	_c.world_begin({"seed": 3})
	ok(_c.feasts.is_empty(), "leer nach dem Weltanfang")
	_c.load_state(s)
	eq(OmgModule.differ(_c.save_state(), s), "", "nach dem Laden wie zuvor")
	_c.world_begin({"seed": 3})
	_c.load_state({})
	eq(_c.mood(0), 0.0, "ein Spielstand ohne Sitten lädt ohne Fehler")
	ok(_c.describe(0) != "", "und lässt sich beschreiben")
	_shut()
