extends OmgTest
## Wildtiere: Bestand über ein Jahr, Jagd der Wölfe, Überfall und Abwehr, jagende Kreatur,
## Tiere in der Hand, Regeln der Welt, Speichern.

var _w: OmgWild
var _town: OmgModule
var _said: Array = []
var _kills: Array = []


func before() -> void:
	_said = []
	_kills = []
	Omg.events.on("notice", _hear)
	Omg.events.on("kill", _kill)


func after() -> void:
	Omg.events.off("notice", _hear)
	Omg.events.off("kill", _kill)
	if not Omg.world.is_empty():
		Omg.end_world()


func _hear(e: Dictionary) -> void:
	_said.append(e.key)


func _kill(e: Dictionary) -> void:
	_kills.append(e.by)


func _begin(hour := 10.0, more := {}, rules := {}) -> void:
	var p := {"seed": 5, "people": 60, "hour": hour, "rival": false, "story": false, "creature": false, "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false, "finds": false}}
	p.rules.merge(rules, true)
	p.merge(more, true)
	Omg.begin_world(p)
	_w = Omg.mod("wild")
	_town = Omg.mod("settlement")
	# Das Dorf hätte sonst schon eine Jagdhütte; sie hat ihre eigene Reihe `hunt`.
	for id in Omg.mod("structures").list.keys():
		if Omg.mod("structures").list[id].kind == "lodge":
			Omg.mod("structures").remove(id)
	Omg.mod("works")._count()
	_w.hunters.tick()
	simulate(0.1)


func _pack(kind: String) -> Dictionary:
	for h in _w.herds.values():
		if h.kind == kind:
			return h
	return {}


## Nur Himmel und Tiere, damit ganze Jahre in Sekunden vergehen.
func _pass(seconds: float) -> void:
	for i in int(seconds * Omg.SIM_HZ):
		Omg.tick += 1
		Omg.mod("sky").sim_tick(0.1)
		_w.sim_tick(0.1)


## Setzt ein Rudel an einen anderen Ort.
func _place(h: Dictionary, at: Vector2) -> void:
	for b in _w.members(h):
		var p: Vector2 = _w.acts.ashore(at + b.off * 0.4)
		b.a = p
		b.b = p
		b.t1 = 0
	h.mid = at


## Dauer einer festen Rechenaufgabe in µs. So lässt sich der Aufwand auch auf einem beschäftigten Rechner beurteilen.
func _yardstick() -> float:
	var t0 := Time.get_ticks_usec()
	var v := Vector2.ONE
	for i in 200000:
		v = (v + Vector2(i & 7, 1.0)).rotated(0.1) * 0.9
	return (Time.get_ticks_usec() - t0) / 200.0


func test_a_year_without_a_god() -> void:
	_begin()
	var deer: int = _w.count("deer")
	ok(deer >= 15 and _w.count("wolf") == 4, "am Anfang %d Hirsche und Rehe, %d Wölfe" % [deer, _w.count("wolf")])
	ok(_w.acts._nearest(_pack("wolf").mid) > 110.0, "der Bau liegt abseits")
	var first: int = _w._next_beast
	_pass(1.0)
	var cost := 0.0
	var unit := 0.0
	for i in 8:
		unit += _yardstick() / 8.0
		var t0 := Time.get_ticks_usec()
		_pass(480.0)
		cost += (Time.get_ticks_usec() - t0) / 38400.0
	ok(_w.count("deer") >= 8 and _w.count("deer") <= 40, "nach einem Jahr %d Hirsche und Rehe" % _w.count("deer"))
	ok(_w.count("wolf") >= 1 and _w.count("wolf") <= 10, "und %d Wölfe" % _w.count("wolf"))
	ok(_w._next_beast > first, "%d Junge und Zugewanderte" % (_w._next_beast - first))
	ok(_kills.has("wolf"), "die Wölfe haben %d-mal Beute gemacht" % _kills.count("wolf"))
	ok(cost / unit < 1.3, "%.0f µs je Takt, das %.2f-Fache des Maßes" % [cost, cost / unit])
	for h in _w.herds.values():
		for b in _w.members(h):
			if b.herd != h.id or not _w.beasts.has(b.id):
				ok(false, "Tier %d gehört zu keinem Rudel" % b.id)


## Wild meidet das Wasser. Nur auf der Flucht oder ohne anderen Weg geht es hindurch, stehen bleibt es darin nie.
func test_herds_stay_out_of_the_river() -> void:
	for more: Dictionary in [{}, Omg.mod("worlds").params({"map": "random", "seed": "79"}, {"people": 60, "story": false, "creature": false})]:
		_begin(10.0, more)
		var ground := Omg.mod("terrain")
		var n := [0, 0, 0]
		for i in 720:
			_pass(2.0)
			for b in _w.beasts.values():
				var p: Vector2 = _w.pos(b)
				n[0] += 1
				if ground.is_wet(p.x, p.y):
					n[1] += 1
					n[2] += int(Omg.tick >= b.t1)
		ok(n[0] > 10000 and n[1] < n[0] * 0.005 and n[2] == 0, "%d von %d Blicken zeigen ein Tier im Wasser, %d davon stehend" % [n[1], n[0], n[2]])
	# Steht doch eines darin, etwa aus einem alten Spielstand, sucht es das Ufer.
	var h := _pack("deer")
	var at := Vector2.INF
	for r in Omg.mod("terrain").info.river:
		var q := Vector2(r[0], r[1])
		if at == Vector2.INF and Omg.mod("terrain").is_wet(q.x, q.y) and _w.acts.ashore(q) != Vector2.INF and r[2] > 1.0:
			at = q
	for b in _w.members(h):
		b.a = at
		b.b = at
		b.t1 = 0
	h.mid = at
	h.mood = "graze"
	h.until = Omg.tick + 600
	_pass(25.0)
	eq(_w.members(h).filter(func(b: Dictionary) -> bool: return Omg.mod("terrain").is_wet(_w.pos(b).x, _w.pos(b).y)).size(), 0, "nach 25 s steht niemand mehr im Fluss")


func test_deer_run_from_people_and_thunder() -> void:
	_begin()
	var h := _pack("deer")
	var at: Vector2 = h.mid
	_w.acts.startle(_w._ground.on(at.x + 6.0, at.y), 40.0)
	eq(h.mood, "flee", "ein Donner jagt sie fort")
	_pass(9.0)
	ok(h.mid.distance_to(at) > 25.0, "sie sind %.0f m weiter" % h.mid.distance_to(at))
	_pass(10.0)
	ok(h.mood != "flee", "und beruhigen sich wieder")


func test_village_defends_itself() -> void:
	_begin(18.0)
	var h := _pack("wolf")
	h.hunger = 1.2
	ok(_w.acts.raid(h, 0), "ein Weg führt ins Dorf")
	h.at = maxf(OmgWay.length(h.way) - 60.0, 1.0)
	_place(h, OmgWay.spot(h.way, h.at))
	var fought := false
	for i in 400:
		simulate(0.5)
		fought = fought or h.mood == "stand"
		if h.town < 0:
			break
	ok(_said.has("wild.wolves.near"), "das Dorf wird gewarnt")
	ok(fought, "Bewohner treten den Wölfen entgegen")
	var end: Array = _said.filter(func(k: String) -> bool: return k in ["wild.wolves.beaten", "wild.wolves.stole"])
	eq(end.size(), 1, "der Überfall geht zu Ende: %s" % [end])
	eq(_town.people.has_site(OmgHerds.SITES + h.id), 0, "der Kampfplatz ist geräumt")
	ok(h.shy.get(0, 0) > Omg.tick, "sie meiden das Dorf eine Weile")


func test_sleeping_village_loses_a_sheep() -> void:
	_begin(1.0)
	var h := _pack("wolf")
	_w.acts.raid(h, 0)
	h.at = maxf(OmgWay.length(h.way) - 70.0, 1.0)
	_place(h, OmgWay.spot(h.way, h.at))
	var had: float = _town.people.stock(0)[0]
	var hint := false
	for i in 200:
		simulate(0.5)
		hint = hint or _w.alerts().any(func(a: Dictionary) -> bool: return a.text == "alerts.wolves")
		if h.town < 0:
			break
	ok(hint, "ein Zeichen in der Welt zeigt die Wölfe")
	ok(_said.has("wild.wolves.stole"), "nachts holen sie sich ein Schaf")
	ok(_town.people.stock(0)[0] < had - 5.0, "das kostet Nahrung")


func test_creature_hunts_and_scares_wolves() -> void:
	_begin(10.0, {"creature": true})
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.values()[0]
	c.age = 12.0
	c.mind.mood.bond = 0.9
	var h := _pack("deer")
	var tries := 0
	for i in 14:
		c.mind.need.hunger = 0.8
		c.mind.need.fatigue = 0.1
		if h.mid.distance_to(Vector2(c.pos.x, c.pos.z)) > 90.0:
			var near_: Vector2 = _w.acts.ashore(Vector2(c.pos.x, c.pos.z) + (h.mid - Vector2(c.pos.x, c.pos.z)).normalized() * 60.0)
			_place(h, near_)
			h.home = near_
		var id: int = h.ids[0]
		if c.orders.is_empty() and Omg.actions.request("order", {"creature": c.id, "kind": "hunt", "ref": id, "at": _w.place(id), "again": false}):
			tries += 1
		simulate(12.0)
		if _kills.has("creature"):
			break
	ok(tries > 0, "der Auftrag wird angenommen")
	ok(_kills.has("creature"), "die Kreatur erlegt ein Tier nach %d Aufträgen" % tries)
	ok(c.mind.tried.get("hunt:deer", 0) > 0, "und lernt daraus")
	var p := _pack("wolf")
	_place(p, _w.acts.ashore(Vector2(c.pos.x + 6.0, c.pos.z)))
	eq(p.mood != "flee", true, "die Wölfe stehen bei ihr")
	c.act = "idle"
	_pass(1.2)
	eq(p.mood, "flee", "und fliehen vor ihr")


func test_hand_lifts_puts_and_feeds() -> void:
	_begin()
	var h := _pack("deer")
	var id: int = h.ids[1]
	var n: int = _w.count("deer")
	var p := _w.pos(_w.beasts[id])
	# Es steht allein, damit der Griff eindeutig ist.
	for b in _w.members(h):
		if b.id != id:
			b.a = p + Vector2(20.0 + b.id % 7, 0.0)
			b.b = b.a
	eq(_w.under(_w.place(id) + Vector3.UP * 40.0, Vector3.DOWN, 2.0), id, "die Hand findet das Tier")
	var t: OmgThing = _w.lift(id)
	ok(t != null and _w.count("deer") == n - 1 and h.mood == "flee", "eines in der Hand, das Rudel läuft")
	_w.put(t)
	eq(_w.count("deer"), n, "wieder abgesetzt")
	ok(_w.lift(id) == null, "die alte Nummer gibt es nicht mehr")
	t = _w.lift(_w.beasts.keys()[-1])
	_w._on_hit(t, RID(), t.global_position, 0.0005 * t.mass * t.hard * 6.0 * 6.0)
	ok(not t.data.dead, "ein kleiner Sturz tut ihm nichts")
	_w._on_hit(t, RID(), t.global_position, 0.0005 * t.mass * t.hard * 30.0 * 30.0)
	ok(t.data.dead and _kills.has("hand"), "ein harter Wurf tötet es")
	var had: float = _town.people.stock(0)[0]
	var meat: float = _w.meat(t.data)
	_town.give(t, 0)
	near(_town.people.stock(0)[0] - had, meat, 1.0, "das Dorf nimmt %.0f Nahrung an" % meat)


func test_wrath_and_rot() -> void:
	_begin()
	var h := _pack("wolf")
	var n: int = h.ids.size()
	var at := _w.place(h.ids[0])
	_w.hurt(at, 5.0, 3.0)
	ok(_kills.count("wrath") >= 1 and _w.count("wolf") < n, "ein Blitz erlegt %d Wölfe" % _kills.count("wrath"))
	var dead: Array = Omg.mod("things").list.filter(func(t: OmgThing) -> bool: return _w.dead(t))
	eq(dead.size(), _kills.count("wrath"), "sie bleiben liegen")
	for t in dead:
		t.data.until = Omg.tick
	_pass(2.0)
	eq(Omg.mod("things").list.filter(func(t: OmgThing) -> bool: return _w.dead(t)).size(), 0, "und vergehen nach einer Weile")


func test_world_rules() -> void:
	_begin(10.0, {}, {"wolves": false})
	eq(_w.count("wolf"), 0, "ohne Wölfe")
	ok(_w.count("deer") > 0, "aber mit Hirschen")
	Omg.end_world()
	_begin(10.0, {}, {"wildlife": 0.0})
	eq(_w.beasts.size(), 0, "ganz ohne Wildtiere")


func test_save_and_load() -> void:
	_begin(19.0)
	_w.acts.raid(_pack("wolf"), 0)
	simulate(20.0)
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	var want: Dictionary = bytes_to_var(var_to_bytes(_w.save_state()))
	Omg.saves.restore(snap)
	eq(OmgModule.differ(want, _w.save_state()), "", "Rudel, Wege und Kämpfe stehen im Spielstand")
	# Ein Spielstand von früher kennt keine Wildtiere; die Insel bekommt dann frische.
	snap = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	snap.modules.erase("wild")
	Omg.saves.restore(snap)
	ok(_w.count("deer") > 10, "ein alter Spielstand bekommt neue Rudel")
