extends OmgTest
## Zwei Völker: Bauweise, Namen, Vorlieben, die Eule, die Wahl des eigenen Volks und ältere Spielstände.

var _town: OmgModule
var _faith: OmgModule


func _begin(more := {}) -> void:
	Omg.begin_world({"seed": 7, "people": 120, "hour": 9.0}.merged(more, true))
	_town = Omg.mod("settlement")
	_faith = Omg.mod("faith")


func _styles(id: int) -> Array:
	var out := {}
	var build := Omg.mod("structures")
	for h in _town.town(id).homes:
		out[build.list[h].style] = true
	return out.keys()


func test_neighbours_are_mist_folk() -> void:
	_begin()
	eq(_town.town(0).folk, "vale", "das eigene Dorf bleibt Talvolk")
	eq(_town.town(1).folk, "mist", "die Nachbarn sind Nebelvolk")
	eq(_styles(1), ["mist"], "alle ihre Häuser haben Schindeldächer")
	ok(not "mist" in _styles(0), "im eigenen Dorf steht keines")
	var book: Dictionary = OmgFolks.info.mist
	var seen := 0
	for id in _town.people.ids():
		var p: Dictionary = _town.person(id)
		eq(p.folk, "mist" if p.town == 1 else "vale", "Herkunft von %s" % p.name)
		if p.town == 1:
			seen += 1
			ok(p.name.get_slice(" ", 1) in book.family, "%s trägt einen Namen des Nebelvolks" % p.name)
	ok(seen > 30, "%d Leute im Nebeldorf" % seen)
	# Die Tracht hängt an der Herkunft: ein Viertel zwischen Beruf und Altersbit im Bildpuffer.
	var dressed := 0
	for who in 3:
		var data: PackedFloat32Array = _town.people.render(0.0, 0.0, 0.0, 9000.0, who)
		for i in range(15, data.size(), 16):
			dressed += int(fmod(data[i] * 2.0, 1.0) > 0.41)
	ok(dressed > 0 and dressed <= seen, "%d tragen im Freien Wolle" % dressed)
	Omg.end_world()


func test_player_may_choose_the_mist_folk() -> void:
	var worlds := Omg.mod("worlds")
	eq(worlds.params({"folk": 1}).folk, "mist", "die Weltauswahl reicht das Volk weiter")
	eq(worlds.params({}).folk, "vale", "Vorgabe ist das Talvolk")
	_begin({"folk": "mist"})
	eq(_styles(0), ["mist"], "das eigene Dorf baut mit Schindeln")
	eq(_town.town(1).folk, "vale", "dafür sind die Nachbarn Talvolk")
	eq(_town.town(2).folk, "vale", "das Dorf des Rivalen bleibt, wie es war")
	var ids: Array[int] = _town.join(3, 1)
	eq(_town.person(ids[0]).folk, "mist", "Zuzügler gehören zum eigenen Volk")
	var build := Omg.mod("structures")
	eq(build.list[_town.town(0).temple].style, "mist", "auch der Tempel")
	Omg.mod("alignment").set_look(1.0, true)
	simulate(20.0)
	eq(_styles(0), ["mist"], "und bleibt es auch bei strahlend guter Gesinnung")
	Omg.end_world()


func test_likes_differ() -> void:
	_begin()
	var got := {}
	for id in [0, 1]:
		var t: Dictionary = _town.town(id)
		for kind in ["weather_fog", "weather_clear"]:
			_faith.grip[id] = [0.4, 0.0]
			_faith._worn.clear()
			_town.deed(kind, t.center, 120.0, 0.0, 0.5, 0.4)
			got["%s%d" % [kind, id]] = _faith.grip[id][0] - 0.4
	note("Eindruck %s" % str(got))
	ok(got.weather_fog1 > got.weather_fog0 * 1.5, "Nebel beeindruckt das Nebelvolk mehr")
	ok(got.weather_clear1 < got.weather_clear0, "Sonne weniger")
	Omg.end_world()


func test_the_owl_decides_at_night() -> void:
	_begin()
	var sky := Omg.mod("sky")
	var heard: Array = []
	Omg.events.on("notice", func(e: Dictionary) -> void: heard.append(e.key))
	sky.hour = 12.0
	_faith.push(1, 0, 1.0)
	eq(_town.town(1).god, -1, "mittags schläft die Eule")
	ok("faith.owl.waits" in heard, "und der Gott erfährt es")
	sky.hour = 20.5
	_faith.grip[1] = [0.9, 0.0]
	simulate(3.0)
	eq(_town.town(1).god, 0, "abends nickt sie")
	_town.town(1).god = -1
	sky.hour = 12.0
	_faith.grip[1] = [0.0, 0.0]
	_faith.push(1, 0, 1.0)
	_faith.grip[1] = [0.3, 0.5]
	sky.hour = 20.5
	simulate(3.0)
	eq(_town.town(1).god, -1, "wer zurückgefallen ist, bekommt ein Kopfschütteln")
	ok("faith.owl.no" in heard, "auch das wird gemeldet")
	_faith.push(1, 0, 1.0)
	eq(_town.town(1).god, 0, "nachts antwortet sie sofort")
	Omg.end_world()


func test_older_worlds_keep_their_people() -> void:
	_begin()
	var state := Omg.saves.snapshot()
	var t: Dictionary = _town.town(1)
	eq(t.folk, "mist", "gespeichert")
	Omg.saves.restore(state)
	eq(_town.town(1).folk, "mist", "und wieder geladen")
	t = _town.town(1)
	t.erase("folk")
	simulate(12.0)
	_faith.push(1, 0, 1.0)
	eq(t.god, 0, "ein Dorf ohne Eintrag entscheidet sofort, wie früher")
	Omg.end_world()
