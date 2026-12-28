extends OmgTest
## Aufstieg: Ränge, erwachende Wunder, Folgen von Güte und Schrecken, Zuzug, Vorschau und Speichern.

var _up: OmgAscent
var _town: OmgModule
var _magic: OmgModule
var _being: OmgModule


func _world(more := {}) -> void:
	Omg.begin_world({"seed": 11, "people": 24, "hour": 8.0, "power": 100, "rival": false, "awaken": true}.merged(more, true))
	_up = Omg.mod("ascent")
	_town = Omg.mod("settlement")
	_magic = Omg.mod("miracles")
	_being = Omg.mod("alignment")


func after() -> void:
	Omg.end_world()


func _grow(to: int) -> void:
	var mid: Vector3 = _town.town(0).center
	while _up.followers() < to:
		_town.people.add(0, mid.x, mid.z, 25.0, 0, 3, "Test")


func test_ranks_wake_miracles() -> void:
	_world()
	simulate(2.0)
	eq(_up.rank, 0, "24 Leute, erster Rang")
	eq(_magic.asleep("heal"), 0, "Heilung ist von Anfang an wach")
	ok(_magic.asleep("food") > 24 and _magic.asleep("lightning") > _magic.asleep("food"), "Speisung und Blitz schlafen: %d, %d" % [_magic.asleep("food"), _magic.asleep("lightning")])
	eq(roundi(_magic.limit()), 200, "wenig Volk fasst wenig Kraft")
	var at: Vector3 = _town.town(0).center
	var before: float = _magic.power
	Omg.actions.request("cast", {"kind": "food", "at": at})
	simulate(0.5)
	ok(_magic.power >= before, "ein schlafendes Wunder kostet nichts und wirkt nicht")
	var heard := []
	Omg.events.on("ascended", func(e: Dictionary) -> void: heard.append(e.rank))
	_grow(_magic.asleep("food"))
	before = _magic.power
	simulate(2.0)
	eq(_up.rank, 1, "genug Gläubige, nächster Rang")
	eq(heard, [1], "der Aufstieg wird einmal gemeldet")
	eq(_magic.asleep("food"), 0, "Speisung ist erwacht")
	ok(_magic.power > before + 30.0 and _magic.limit() > 200.0, "Geschenk und mehr Fassungsvermögen: %.0f von %.0f" % [_magic.power, _magic.limit()])
	before = _magic.power
	Omg.actions.request("cast", {"kind": "food", "at": at})
	simulate(0.3)
	ok(_magic.power < before - 10.0, "jetzt wirkt sie")


func test_ranks_stay_and_give_more() -> void:
	_world()
	simulate(2.0)
	var dear: float = _magic.cost("heal")
	_grow(185)
	simulate(2.0)
	eq(_up.rank, _up.ranks.size() - 1, "185 Gläubige, höchster Rang")
	ok(_magic.cost("heal") < dear * 0.9, "Wunder kosten weniger: %.1f statt %.1f" % [_magic.cost("heal"), dear])
	ok(_up.factor("reach") > 1.1 and _up.factor("gain") > 1.4, "mehr Reichweite und mehr Kraft")
	eq(_up.view()[0].text, "ascent.goal.last", "der Auftrag nennt keinen weiteren Rang")


func test_rank_is_never_lost() -> void:
	_world()
	simulate(2.0)
	_up.rank = 3
	simulate(3.0)
	eq(_up.rank, 3, "ein erreichter Rang bleibt, auch mit nur %d Gläubigen" % _up.followers())
	eq(_magic.asleep("lightning"), 0, "und seine Wunder bleiben wach")


func test_more_people_more_power() -> void:
	_world()
	simulate(1.0)
	var few: float = _magic.flow()
	_grow(48)
	ok(_magic.flow() > few * 1.3, "doppeltes Volk, mehr Kraft: %.3f, vorher %.3f" % [_magic.flow(), few])


func test_kind_and_terrible_differ() -> void:
	_world()
	simulate(1.0)
	var heal: float = _magic.cost("heal")
	var fire: float = _magic.cost("fireball")
	eq(_being.factor("bright"), 1.0, "ohne Taten keine Folgen")
	_being.set_look(0.9, true)
	ok(_magic.cost("heal") < heal * 0.8 and _magic.cost("fireball") > fire * 1.2, "gütig: Heilung %.0f, Feuerball %.0f" % [_magic.cost("heal"), _magic.cost("fireball")])
	ok(_being.factor("pilgrims") > 1.8 and _being.factor("charm") > 1.3 and _being.factor("terror") < 0.8, "gütig: Zuzug und Zuneigung")
	_being.set_look(-0.9, true)
	ok(_magic.cost("heal") > heal * 1.2 and _magic.cost("fireball") < fire * 0.8, "schrecklich: Heilung %.0f, Feuerball %.0f" % [_magic.cost("heal"), _magic.cost("fireball")])
	ok(_being.factor("pilgrims") < 0.6 and _being.factor("dread") > 1.8 and _being.factor("terror") > 1.3, "schrecklich: Furcht und Kraft")


func test_deeds_are_remembered() -> void:
	_world()
	_being.recent.clear()
	_magic.cast("heal", _town.town(0).center, true)
	_magic.cast("lightning", _town.town(0).center, true)
	ok(_being.recent.size() >= 1, "Taten stehen in „Dein Weg“: %s" % str(_being.recent))
	for d in _being.data.deeds:
		ok(OmgLoc.t("alignment.deed." + d).find("[") < 0, "Tat hat einen Namen: " + d)


func test_vision_changes_nothing() -> void:
	_world({"creature": false})
	simulate(3.0)
	var was: Dictionary = _being.axes.duplicate()
	var style: Variant = _town.town(0).style
	_being.envision(-1.0, 0.1)
	simulate(8.0)
	eq(_being.axes, was, "die Vorschau lässt das Wesen in Ruhe")
	eq(_town.town(0).style, style, "und auch die Häuser")
	_being.wake_up()
	eq(_being.side(), 0.0, "danach ist alles wie zuvor")


func test_pilgrims_come_on_foot() -> void:
	_world({"id": "genesis"})
	_town.people.add_stock(0, 0, 400.0)
	var came := [0]
	Omg.events.on("family_walk", func(e: Dictionary) -> void: came[0] += e.count)
	Omg.mod("journeys").walkers = Omg.tick + 20
	simulate(Omg.mod("journeys").BEAT / 10.0 + 2.0)
	ok(came[0] >= 1, "eine Familie kommt zu Fuß: %d" % came[0])
	ok(Omg.mod("journeys").walkers > Omg.tick + 500, "die nächste lässt sich Zeit")


func test_plain_worlds_stay_as_they_were() -> void:
	_world({"awaken": false, "people": 24})
	simulate(2.0)
	for k in ["heal", "food", "lightning", "weather"]:
		eq(_magic.asleep(k), 0, "ohne Aufstieg ist alles wach: " + k)
	eq(roundi(_magic.limit()), 300, "und das Fassungsvermögen wie früher")
	_being.set_look(0.9, true)
	eq(_being.factor("bright"), 1.0, "das Wesen bleibt dort Aussehen")
	eq(_up.view(), [], "kein Auftrag in der Leiste")


func test_save_and_continue() -> void:
	_world({"creature": false})             # ein Tier entscheidet nach dem Laden neu, was es tut
	_grow(47)
	simulate(3.0)
	_being.set_look(0.5, true)
	_magic.cast("heal", _town.town(0).center, true)
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	simulate(200.0)
	var a := [_up.rank, _up.followers(), Omg.mod("journeys").walkers, _being.recent]
	var power: float = _magic.power
	Omg.saves.restore(snap)
	eq(_up.rank, 2, "der Rang steht im Spielstand")
	simulate(200.0)
	eq([_up.rank, _up.followers(), Omg.mod("journeys").walkers, _being.recent], a, "nach dem Laden läuft alles gleich weiter")
	near(_magic.power, power, 0.5, "auch der Kraftstrom")      # Wege rechnet jeder Stand nach dem Laden neu


func test_story_waits_for_the_opening() -> void:
	_world({"story": true, "arrival": true})
	var q := Omg.mod("quests")
	simulate(3.0)
	ok(not q.go, "während der Startsequenz beginnt keine Aufgabe")
	Omg.actions.request("story_go")
	simulate(1.0)
	ok(q.go, "danach beginnt die Geschichte")


func test_opening_knows_the_mist_folk() -> void:
	for folk: String in ["vale", "mist"]:
		_world({"folk": folk})
		eq(OmgArrival.is_mist(_town.towns), folk == "mist", "Volk „%s“ kniet in eigener Tracht" % folk)
		Omg.end_world()
	ok(not OmgArrival.is_mist([]), "ohne Dorf gilt die gewöhnliche Tracht")
	_world()
