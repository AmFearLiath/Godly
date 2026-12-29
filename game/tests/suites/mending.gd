extends OmgTest
## Wiedergutmachung: Trümmer fliegen an ihren Platz zurück, eigener Schaden wird verziehen, aber nie belohnt.

var _m: OmgModule
var _build: OmgModule
var _town: OmgModule
var _things: OmgModule
var _being: OmgModule
var _power: OmgModule


func before() -> void:
	Omg.begin_world({"seed": 7, "id": "genesis"})
	_m = Omg.mod("mending")
	_build = Omg.mod("structures")
	_town = Omg.mod("settlement")
	_things = Omg.mod("things")
	_being = Omg.mod("alignment")
	_power = Omg.mod("miracles")
	_power.power = 120.0


func after() -> void:
	Omg.end_world()


func _home(n := 1) -> int:
	return _town.towns[0].homes[n]


## Ein Unglück durch die Hand des Gottes.
func _accident(id: int, energy := 400.0) -> void:
	var o: Vector3 = _build.list[id].at.origin
	_build.accuse(o, 1.0)
	_build.strike(o + Vector3.UP * 1.5, energy, 5.0)
	_build.accuse(o, 1.0, 1.0)
	_being.judge("ruin", 1.0)
	simulate(1.0)


func test_a_ruin_flies_back_together() -> void:
	var id := _home()
	_accident(id)
	var b: Object = _build.list[id]
	var low: float = _build.whole(id)
	ok(low < 0.6, "Haus liegt in Trümmern: %.2f" % low)
	eq(b.own, _build.fallen(id).size(), "alles davon war der Gott")
	ok(_m._rubble(id).size() > 0, "Trümmer kennen ihr Haus")
	var price: float = _m.cost(id)
	var spent := 0.0
	ok(Omg.actions.request("mend", {"id": id}), "Wiederaufbau beginnt")
	var ticks := 0
	while not b.done and ticks < 200:
		Omg.sim_step()
		spent = _m.jobs[id].spent if _m.jobs.has(id) else spent
		ticks += 1
	simulate(0.3)
	near(_build.whole(id), 1.0, 0.001, "steht wieder ganz")
	ok(ticks < 100, "in unter zehn Sekunden (%.1f s)" % (ticks / 10.0))
	eq(_m._rubble(id).size(), 0, "keine Trümmer bleiben liegen")
	near(spent, price, 0.1, "kostet, was die Karte sagt")
	ok(not _town._projects.has(id), "keine Baustelle bleibt zurück")
	note("%.0f Kraft, %.1f s" % [price, ticks / 10.0])


func test_making_amends_never_pays() -> void:
	var id := _home()
	var start: float = _being.lean()
	for i in 3:
		_power.power = 120.0
		_accident(id)
		var fallen: float = _being.lean()
		_m.mend(id)
		simulate(9.0)
		ok(_build.list[id].done, "Haus steht nach Runde %d" % (i + 1))
		ok(_being.lean() > fallen, "Wiedergutmachen hebt das Ansehen")
	ok(_being.lean() < start, "unterm Strich bleibt ein Rest: %.4f auf %.4f" % [start, _being.lean()])
	# Ein bloß herausgerissenes Teil wurde nie angerechnet, also gibt es auch nichts zu verzeihen.
	var calm: float = _being.lean()
	_things.remove(_build.tear(id, _build.list[id].at.origin + Vector3.UP * 3.0))
	simulate(0.5)
	_m.mend(id)
	simulate(3.0)
	near(_being.lean(), calm, 0.0001, "kein Gewinn aus eigenem Rütteln")


func test_a_fire_stays_the_gods_fire() -> void:
	var id := _home()
	var start: float = _being.lean()
	var b: Object = _build.list[id]
	_power.burn(b.at.origin, 0.5, 2.0)
	simulate(30.0)
	var first: int = b.own
	simulate(15.0)
	ok(b.own > first, "der Brand frisst weiter: %d, dann %d" % [first, b.own])
	ok(_build.fallen(id).size() > 0, "es brennt nieder")
	eq(b.own, _build.fallen(id).size(), "auch was erst nach einer halben Minute verbrennt, war der Gott")
	_power.power = 120.0
	_m.mend(id)
	simulate(9.0)
	ok(b.done and b.fire == 0.0, "gelöscht und wieder aufgebaut")
	ok(_being.lean() < start, "Anzünden und Aufbauen lohnt nicht: %.4f auf %.4f" % [start, _being.lean()])


func test_helping_after_a_raid_is_a_good_deed() -> void:
	var id := _home()
	var o: Vector3 = _build.list[id].at.origin
	_build.strike(o + Vector3.UP * 1.5, 400.0, 5.0)
	simulate(1.0)
	eq(_build.list[id].own, 0, "fremder Schaden zählt nicht als eigener")
	var full: float = _m.cost(id)
	_build.list[id].own = 999
	near(_m.cost(id), full * 0.5, 0.01, "eigener Schaden kostet die Hälfte")
	_build.list[id].own = 0
	var deeds: Array = []
	var hear := func(e: Dictionary) -> void: deeds.append(e.kind)
	Omg.events.on("deed", hear)
	var was: float = _being.lean()
	_m.mend(id)
	simulate(1.5)
	_m.mend(id)
	ok(not _m.jobs.has(id) and not "repair" in deeds, "Anhalten bringt kein Lob")
	simulate(1.0)
	_m.mend(id)
	simulate(9.0)
	Omg.events.off("deed", hear)
	eq(deeds.count("repair"), 1, "das fertige Haus gilt einmal als gute Tat")
	ok(_being.lean() > was, "macht gütiger")


func test_kind_gods_pay_less() -> void:
	Omg.world["awaken"] = true
	var id := _home()
	_accident(id)
	_being.set_look(0.0, true)
	var plain: float = _m.cost(id)
	_being.set_look(1.0, true)
	var kind: float = _m.cost(id)
	_being.set_look(-1.0, true)
	var cruel: float = _m.cost(id)
	ok(kind < plain and plain < cruel, "gut %.1f, neutral %.1f, böse %.1f" % [kind, plain, cruel])


func test_running_dry_leaves_the_rest_to_the_builders() -> void:
	var id := _home()
	_accident(id)
	_power.power = _m.cost(id) * 0.4
	var low: float = _build.whole(id)
	_m.mend(id)
	simulate(8.0)
	ok(not _m.jobs.has(id), "hört von selbst auf")
	var half: float = _build.whole(id)
	ok(half > low and half < 1.0, "steht zum Teil: %.2f" % half)
	ok(_town.people.site_work(_town.FIXING + id) > 0.0, "Bauleute haben eine Baustelle")
	ok(_power.power >= 0.0, "Kraft fällt nie unter null")
	for i in 40:
		if _build.list[id].done:
			break
		simulate(20.0)
	ok(_build.list[id].done, "Bewohner bauen den Rest fertig")


func test_a_piece_in_the_hand_goes_back() -> void:
	var id := _home()
	var b: Object = _build.list[id]
	var hands := Omg.mod("touch")
	Omg.actions.request("grab", {"type": "building", "id": id, "at": b.at.origin + Vector3.UP * 3.0})
	var t: OmgThing = hands.held(1)
	if not ok(t != null, "Klick reißt ein Teil heraus"):
		return
	ok(_build.whole(id) < 1.0, "es fehlt am Haus")
	Omg.actions.request("drop", {"v": Vector3.ZERO, "lift": 0.0, "view": 40.0})
	simulate(1.0)
	near(_build.whole(id), 1.0, 0.001, "losgelassen, eingerastet")
	eq(b.own, 0, "nichts bleibt offen")
	ok(b.done, "Haus gilt als fertig")
	# Weit weg losgelassen bleibt es ein Trümmerstück.
	Omg.actions.request("grab", {"type": "building", "id": id, "at": b.at.origin + Vector3.UP * 3.0})
	t = hands.held(1)
	t.global_position += Vector3(30, 0, 0)
	Omg.actions.request("drop", {"v": Vector3.ZERO, "lift": 0.0, "view": 40.0})
	ok(_build.whole(id) < 1.0, "weit weg rastet nichts ein")


func test_only_what_once_stood() -> void:
	var id := _home()
	eq(_m.mend(id), false, "ein heiles Haus braucht nichts")
	var at: Vector3 = _build.list[id].at.origin
	var site: int = _build.raise("hut", at + Vector3(60, 0, 60), 0.0, {"done": false, "town": 0})
	eq(_m.mend(site), false, "ein Neubau ist kein Schaden")
	eq(_m.aimed({"type": "building", "id": site, "at": at + Vector3(60, 0, 60)}), 0, "und wird nicht angeboten")
	_accident(id, 4000.0)
	eq(_m.aimed({"type": "ground", "id": 0, "at": at}), id, "eine Ruine findet man auch ohne Wände")
	var bit: OmgThing = _m._rubble(id).values()[0]
	eq(_m.aimed({"type": "thing", "id": 0, "ref": bit, "at": at + Vector3(500, 0, 0)}), id, "ein Trümmerstück führt zu seinem Haus, egal was daneben steht")
	ok(_m.about(id).size() > 0, "die Karte sagt, wie es geht")
	ok(_m.alerts().size() > 0, "ein Zeichen führt hin")


func test_saving_in_mid_flight() -> void:
	var id := _home()
	_accident(id)
	_m.mend(id)
	simulate(1.5)
	ok(_m.flights.size() > 0, "Teile sind unterwegs")
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	simulate(8.0)
	var there: Array = [_build.whole(id), snappedf(_being.lean(), 0.00001)]
	Omg.saves.restore(snap)
	ok(_m.jobs.has(id), "Auftrag überlebt das Laden")
	simulate(8.0)
	eq([_build.whole(id), snappedf(_being.lean(), 0.00001)], there, "endet wie ohne Laden")
	# Ältere Stände kennen das alles noch nicht.
	snap.modules.erase("mending")
	for e in snap.modules.structures.data.list:
		for k in ["own", "guilt", "blame"]:
			e.erase(k)
	Omg.saves.restore(snap)
	eq(_m.jobs.size(), 0, "alter Stand lädt")
	ok(_m.mend(id), "und lässt sich trotzdem reparieren")
