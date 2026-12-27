extends OmgTest
## Jahreszeiten: Kalender, Ernte, Heizen, Frieren, Hunger, Dank für Hilfe, Speichern.

var _sky: OmgModule
var _town: OmgModule
var _year: OmgYear
var _seen: Array = []


func before() -> void:
	_seen = []
	for e in ["notice", "deed", "season_changed"]:
		Omg.events.on(e, _hear)


func after() -> void:
	for e in ["notice", "deed", "season_changed"]:
		Omg.events.off(e, _hear)
	if not Omg.world.is_empty():
		Omg.end_world()


func _hear(e: Dictionary) -> void:
	_seen.append(e.get("key", e.get("kind", e.get("season", ""))))


func _begin(rules: Dictionary = {}, more: Dictionary = {}) -> void:
	var p := {"seed": 5, "people": 60, "hour": 8.0, "rival": false, "story": false, "creature": false, "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false, "finds": false}}
	p.rules.merge(rules, true)
	p.merge(more, true)
	Omg.begin_world(p)
	_sky = Omg.mod("sky")
	_town = Omg.mod("settlement")
	_year = Omg.mod("year")


## Stellt den Kalender: Tag 1 ist Frühlingsmitte, bei acht Tagen je Jahr folgt alle zwei Tage die nächste Jahreszeit.
func _date(day: int, hour := 8.0) -> void:
	_sky.day = day
	_sky.hour = hour
	_sky.season = _sky._year()


func _stock(res: int) -> float:
	return _town.people.stock(0)[res]


func test_calendar_turns() -> void:
	_begin()
	eq(_sky.SEASONS[_sky.quarter()], "spring", "Anfang im Frühling")
	for q in [[2, "summer"], [3, "summer"], [4, "autumn"], [6, "winter"], [8, "spring"], [10, "summer"]]:
		_date(q[0], 1.0)
		eq(_sky.SEASONS[_sky.quarter()], q[1], "Tag %d" % q[0])
	_date(1, 23.9)
	simulate(1.2)
	_seen.clear()
	simulate(4.0)
	ok("year.begins.summer" in _seen and "summer" in _seen, "der Sommer wird angekündigt")
	near(_sky.until_next(), 2.0, 0.05, "Tage bis zum Herbst")
	Omg.end_world()
	_begin({}, {"year": 4})
	_date(2, 0.5)
	eq(_sky.SEASONS[_sky.quarter()], "summer" if _sky.season < 1.5 else "autumn", "kurzes Jahr")
	near(_sky.season, 1.02, 0.02, "in vier Tagen ist das Jahr herum")


func test_without_seasons_nothing_changes() -> void:
	_begin({"seasons": false})
	_date(6)
	simulate(2.0)
	eq(_sky.season, 1.0, "es bleibt Sommer")
	for table in [_sky.HARVEST, _sky.GROWTH]:
		near(_sky.along(table), 1.0, 0.001, "neutral")
	near(_sky.along(_sky.COLD) + _sky.along(_sky.FUEL), 0.0, 0.001, "niemand heizt")
	eq(_year.outlook(), "", "die Uhr nennt keine Jahreszeit")


func test_harvest_follows_the_year() -> void:
	var got := {}
	for day in [5, 7]:
		_begin({"hunger": 0.25})
		_date(day)
		var had := _stock(0)
		simulate(150.0)
		got[day] = _stock(0) - had
		Omg.end_world()
	note("Nahrung in 150 s: Herbst %+.1f, Winter %+.1f" % [got[5], got[7]])
	ok(got[5] > got[7] + 10.0, "im Herbst kommt deutlich mehr herein")


func test_stoves_burn_wood() -> void:
	_begin({}, {"hour": 0.5})
	_date(7, 0.5)
	_town.people.add_stock(0, 1, 300.0 - _stock(1))
	var folk: float = _town.people.summary(0)[0]
	simulate(48.0)
	var burnt := 300.0 - _stock(1)
	near(burnt, folk * 0.8 * 0.1, folk * 0.016, "ein Zehntel Tag im Frost für %d Leute" % folk)
	ok(_town.firewood(0) > folk * 0.5, "der Vorrat bis zum Frühling ist bekannt")


func test_frost_and_help() -> void:
	# Einmal mit vollem, einmal mit leerem Lager durch dieselbe Winternacht.
	var mood := 0.0
	var dead := [0]
	var count := func(e: Dictionary) -> void: dead[0] += int(e.cause != 1)   # wer alt ist, darf gehen
	Omg.events.on("person_died", count)
	for wood in [400.0, -999.0]:
		if not Omg.world.is_empty():
			mood = _town.people.summary(0)[1]
			ok(_year.frost.is_empty(), "mit Holz friert niemand")
			Omg.end_world()
		_begin({}, {"hour": 1.0})
		_date(7, 1.0)
		for i in 45:
			_town.people.add_stock(0, 1, wood)
			simulate(2.0)
	Omg.events.off("person_died", count)
	ok(_year.frost.has(0), "das Dorf friert")
	ok(_year.alerts().any(func(a: Dictionary) -> bool: return a.id == "cold:0" and a.level == 2), "die Welt zeigt, wo")
	ok(_town.people.summary(0)[1] < mood - 0.1, "die Laune leidet (%.2f, gewärmt %.2f)" % [_town.people.summary(0)[1], mood])
	eq(dead[0], 0, "niemand erfriert")
	var kept: Dictionary = _year.save_state().duplicate(true)
	_year.load_state(kept)
	ok(_year.frost.has(0), "auch nach dem Laden")
	_seen.clear()
	_town._got("wood", 1, 80.0, _year._store(_town.town(0)), 0)
	ok("rescue" in _seen, "Holz in der Not gilt als Rettung")
	simulate(1.2)
	ok(not _year.frost.has(0) and "year.relief.cold" in _seen, "die Öfen brennen wieder")
	eq(_year.alerts().size(), 0, "die Meldung verschwindet")
	_seen.clear()
	_town._got("wood", 1, 5.0, _year._store(_town.town(0)), 0)
	ok(not "rescue" in _seen, "ohne Not ist es nur ein Geschenk")


func test_empty_store_is_reported() -> void:
	_begin({"hunger": 2.5})
	for i in 80:
		_town.people.add_stock(0, 0, -999.0)
		simulate(2.0)
		if _year.famine.has(0):
			break
	ok(_year.famine.has(0), "Hunger wird gemeldet")
	_town._got("food", 0, 200.0, _year._store(_town.town(0)), 0)
	ok("rescue" in _seen, "Nahrung in der Not gilt als Rettung")
	simulate(1.2)
	ok("year.relief.hunger" in _seen, "und wird bemerkt")


func test_people_prepare() -> void:
	_begin()
	_date(4)
	_town.people.add_stock(0, 1, 30.0 - _stock(1))
	simulate(60.0)
	var cutters: int = _town.people.jobs(0)[2]
	Omg.end_world()
	_begin({"seasons": false})
	_town.people.add_stock(0, 1, 30.0 - _stock(1))
	simulate(60.0)
	ok(cutters >= _town.people.jobs(0)[2], "vor dem Winter gehen nicht weniger ins Holz (%d, sonst %d)" % [cutters, _town.people.jobs(0)[2]])
	ok(_town.people.stock(0)[1] >= 0.0, "Vorrat gültig")
