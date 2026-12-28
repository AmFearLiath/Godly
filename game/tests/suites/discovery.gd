extends OmgTest
## Verdeckte Karte: was bekannt ist, wer aufdeckt und was dort gilt.

var _town: OmgModule
var _d: OmgDiscovery


func before() -> void:
	Omg.begin_world({"seed": 5, "people": 60, "hour": 9.0, "rival": false, "story": false, "rules": {"self_build": false, "births": 0.0, "migration": false}})
	_town = Omg.mod("settlement")
	_d = Omg.mod("discovery")


func after() -> void:
	Omg.end_world()


func test_only_home_is_known() -> void:
	ok(_d.knows(_town.towns[0].center), "das eigene Dorf")
	ok(not _d.knows(_town.towns[1].center), "der Nachbar liegt unter Wolken")
	ok(_d.knows(Vector3(-Omg.mod("terrain").half + 4.0, 0, -Omg.mod("terrain").half + 4.0)), "offenes Meer ist frei")
	var part := _d.known()
	ok(part > 0.01 and part < 0.35, "zu Beginn %.0f %% bekannt" % (part * 100.0))


func test_miracles_need_sight() -> void:
	var m := Omg.mod("miracles")
	m.power = 300.0
	var said: Array = []
	Omg.events.on("notice", func(e: Dictionary) -> void: said.append(e.key))
	ok(not Omg.actions.request("cast", {"kind": "heal", "at": _town.towns[1].center}), "unter Wolken wirkt nichts")
	ok(said.has("discovery.unseen"), "und der Grund wird genannt")
	near(m.power, 300.0, 0.01, "es kostet nichts")
	ok(Omg.actions.request("cast", {"kind": "heal", "at": _town.towns[0].center}), "daheim schon")


func test_scout_goes_and_returns() -> void:
	var said: Array = []
	Omg.events.on("notice", func(e: Dictionary) -> void: said.append(e.key))
	var goal: Vector3 = _town.towns[1].center
	var all: Dictionary = {}
	for id in _town.people.ids():
		if _town.people.info_i(id)[10] == 0:
			all[id] = _town.people.info_f(id)[3]
	var t0 := Time.get_ticks_usec()
	ok(Omg.actions.request("scout", {"at": goal}), "bricht auf")
	note("Aufbruch in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	ok(not _d.send(goal), "ohne Wachturm nur einer")
	var s: Dictionary = _d.scouts[0]
	eq(_town.people.info_i(s.who)[12], 1, "fehlt so lange im Dorf")
	var before := _d.known()
	for i in 60:
		if s.back:
			break
		simulate(10.0)
	ok(s.back and _d.knows(goal), "findet das Nachbardorf")
	ok(1 in _d.met and said.has("discovery.town"), "und meldet es")
	ok(_d.known() > before + 0.02, "%.0f auf %.0f %%" % [before * 100.0, _d.known() * 100.0])
	for i in 60:
		if _d.scouts.is_empty():
			break
		simulate(10.0)
	ok(said.has("discovery.back") and _town.people.info_i(s.who)[12] == 0, "kommt zurück")
	# Wer in dieser Zeit an Altersschwäche stirbt, zählt nicht als verloren.
	var gone: Array = all.keys().filter(func(id: int) -> bool: return all[id] < 60.0 and _town.people.info_i(id).is_empty())
	eq(gone, [], "niemand geht verloren")


func test_watchtower_sends_scouts() -> void:
	Omg.mod("works").place("watchtower", _town.towns[0])
	eq(_d.spare(), 2, "ein Turm, ein Kundschafter mehr")
	_d._own = 10
	simulate(2.0)
	eq(_d.scouts.size(), 1, "der Turm schickt selbst jemanden")


func test_creature_uncovers_land() -> void:
	var c: OmgCreature = Omg.mod("life").list.values()[0]
	var at: Vector3 = _town.towns[1].center
	c.pos = at
	simulate(1.2)
	ok(_d.knows(at), "wo die Kreatur war, ist es hell")


func test_rule_opens_the_map() -> void:
	Omg.world.rules.fog = false
	simulate(1.2)
	ok(_d.knows(_town.towns[1].center) and is_equal_approx(_d.known(), 1.0), "ohne die Regel ist alles offen")


func test_state_survives() -> void:
	_d.send(_town.towns[1].center)
	simulate(20.0)
	var was := hash(_d.save_state())
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	simulate(20.0)
	Omg.saves.restore(snap)
	eq(hash(_d.save_state()), was, "Karte und Kundschafter im Spielstand")
	simulate(1.0)
	eq(_d.scouts.size(), 1, "er läuft weiter")


func test_scout_finds_a_way_to_any_land() -> void:
	# Auch Klippen und Schluchten lassen sich anklicken; der Kundschafter geht so nah heran wie möglich.
	var from: Vector3 = _town.towns[0].center
	var none := 0
	var all := 0
	for i in range(3, _d.N * _d.N, 97):
		if _d.land[i] == 0 or _d.seen[i]:
			continue
		var c := _d.cell()
		all += 1
		if _d._road(from, Vector3((i % _d.N + 0.5) * c - _d._ground.half, 0, (i / _d.N + 0.5) * c - _d._ground.half)).size() < 6:
			none += 1
	ok(all > 20 and none <= all / 50, "%d von %d Zielen ohne Weg" % [none, all])
	ok(not _d.landfall(Vector3(-_d._ground.half + 4.0, 0, -_d._ground.half + 4.0)).is_finite(), "auf offenem Meer liegt kein Ziel")
