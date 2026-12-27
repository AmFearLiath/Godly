extends OmgTest
## Verkehr zwischen den Dörfern: Umzüge, Boote und Händlerkarren.

var _town: OmgModule
var _j: OmgJourneys


func before() -> void:
	Omg.begin_world({"seed": 5, "people": 60, "hour": 9.0, "rival": false, "rules": {"self_build": false, "births": 0.0, "fog": false}})
	_town = Omg.mod("settlement")
	_j = Omg.mod("journeys")


func after() -> void:
	Omg.end_world()


func test_unhappy_families_move_and_arrive() -> void:
	var a: Dictionary = _town.towns[1]
	var b: Dictionary = _town.towns[0]
	for i in 6:
		_town._raise_at(b, _town._take_plot(b, 5.0), "cottage")
	_town.people.add_stock(a.id, 0, -10000.0)
	_town.people.sway(a.id, 0.0, -0.5)
	_town.people.add_stock(b.id, 0, 900.0)
	ok(_j.appeal(b) > _j.appeal(a) + _j.PULL, "hier lebt es sich besser: %.2f gegen %.2f" % [_j.appeal(b), _j.appeal(a)])
	var had: float = _town.people.summary(b.id)[0]
	var ids: Array = Array(_town.people.ids()).filter(func(i: int) -> bool: return _town.people.info_i(i)[10] == a.id)
	_j._migrate()
	var gone: Array = ids.filter(func(i: int) -> bool: return _town.people.info_i(i)[10] == b.id)
	ok(gone.size() > 0, "%d ziehen um" % gone.size())
	near(_town.people.summary(b.id)[0], had + gone.size(), 0.1, "das Dorf wächst")
	_j._migrate()
	near(_town.people.summary(b.id)[0], had + gone.size(), 0.1, "danach ist erst Ruhe")
	var start: float = a.center.distance_to(b.center)
	simulate(330.0)
	var far := 0.0
	for i in gone:
		var p: Dictionary = _town.person(i)
		if not p.is_empty():
			far = maxf(far, p.pos.distance_to(b.center))
	ok(far < 130.0, "sie gehen zu Fuß %.0f m und kommen an, noch %.0f m" % [start, far])
	ok(gone.any(func(i: int) -> bool: return not _town.person(i).is_empty() and _town.person(i).home > 0), "und haben ein Zuhause")


func test_carts_trade_between_villages() -> void:
	var a: Dictionary = _town.towns[0]
	var b: Dictionary = _town.towns[1]
	var said: Array = []
	Omg.events.on("notice", func(e: Dictionary) -> void: said.append(e.key))
	_town._raise_at(a, _town._take_plot(a, 7.0), "market")
	for r in 3:
		_town.people.add_stock(a.id, r, -10000.0)
		_town.people.add_stock(b.id, r, -10000.0)
	_town.people.add_stock(a.id, 0, 900.0)
	_town.people.add_stock(b.id, 1, 300.0)
	var d := _j.deal(a)
	ok(d.size() == 3 and d[0].id == b.id and d[1] == 0 and d[2] == 1, "Essen gegen Holz")
	simulate(32.0)
	eq(_j.trips.size(), 1, "ein Karren ist unterwegs")
	ok(said.has("journeys.route"), "der Weg wird gemeldet")
	var t: Dictionary = _j.trips[0]
	ok(_j.length(t) > 80.0, "Weg %.0f m" % _j.length(t))
	var grip: float = Omg.mod("faith").grip[b.id][0]
	var got: Array = []
	Omg.events.on("traded", func(e: Dictionary) -> void: got.append(e))
	for i in 600:
		if t.back:
			break
		simulate(1.0)
	ok(got.size() == 1 and got[0].got == "wood", "beim Nachbarn getauscht")
	ok(t.cargo[0] == 1 and t.cargo[1] > 5.0, "mit %.0f Holz zurück" % t.cargo[1])
	ok(Omg.mod("faith").grip[b.id][0] > grip or b.god == 0, "Handel trägt den Ruf weiter")
	_j._drive(t, 0.1)
	t.wait = 0
	t.at = _j.length(t) - 0.1
	var wood: float = _town.people.stock(a.id)[1]
	_j._drive(t, 0.1)
	ok(_town.people.stock(a.id)[1] > wood + 5.0 and _j.trips.is_empty(), "das Holz liegt im Lager")


func test_lightning_destroys_a_cart() -> void:
	var t0 := Time.get_ticks_usec()
	ok(_j.send(_town.towns[0], _town.towns[1], 0, 1), "fährt los")
	note("Weg zum Nachbarn in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var t: Dictionary = _j.trips[0]
	t.at = 60.0
	var p := _j.spot(t, 60.0)
	Omg.mod("miracles").cast("lightning", Omg.mod("terrain").on(p.x, p.y), true)
	eq(_j.trips.size(), 0, "getroffen")


## Baut am nächsten Ufer einen Hafen, so wie ein Spieler es dürfte.
func _harbour(t: Dictionary) -> bool:
	for r in range(40, 420, 6):
		for k in 24:
			var at: Vector3 = Omg.mod("terrain").on(t.center.x + cos(k * TAU / 24.0) * r, t.center.z + sin(k * TAU / 24.0) * r)
			for i in 8:
				if at.y > 1.0 and at.y < 4.0 and Omg.mod("works").at_shore(at, i * TAU / 8.0):
					_town._raise(at, i * TAU / 8.0, "harbour", "wood", t.id)
					return true
	return false


func test_settlers_come_by_boat() -> void:
	var a: Dictionary = _town.towns[0]
	for i in 6:
		_town._raise_at(a, _town._take_plot(a, 5.0), "cottage")
	_town.people.add_stock(a.id, 0, 900.0)
	var had: float = _town.people.summary(a.id)[0]
	_j.boat = 0
	_j._boats()
	near(_town.people.summary(a.id)[0], had, 0.1, "ohne Hafen kein Boot")
	ok(_harbour(a), "ein Hafen am Ufer")
	_j._boats()
	ok(not _j.voyage.is_empty(), "ein Boot kommt übers Meer")
	near(_town.people.summary(a.id)[0], had, 0.1, "noch ist niemand an Land")
	var old: Array = Array(_town.people.ids())
	var way: float = _j.voyage.out.distance_to(_j.voyage.in_)
	simulate(way / _j.SAIL + 2.0)
	# Gezählt werden die Neuen; Alte dürfen in dieser Zeit sterben.
	var fresh: Array = Array(_town.people.ids()).filter(func(i: int) -> bool: return not i in old)
	ok(fresh.size() >= 2, "nach %.0f m gehen %d Siedler an Land" % [way, fresh.size()])
	simulate(way / _j.SAIL + 16.0)
	ok(_j.voyage.is_empty(), "und fährt wieder ab")
	ok(_j.boat > Omg.tick, "das nächste kommt später")


func test_state_survives() -> void:
	_j.send(_town.towns[0], _town.towns[1], 0, 1)
	simulate(5.0)
	var was := hash(_j.save_state())
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	simulate(5.0)
	Omg.saves.restore(snap)
	eq(hash(_j.save_state()), was, "Fahrten im Spielstand")
