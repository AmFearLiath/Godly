extends OmgTest
## Brücken und Wasser in der Wegsuche: Wer über den Fluss will, nimmt die Planken und nicht das Wasser daneben.

const FAR := 990001
var _town: Object
var _ground: Object
var _a: Vector2                             ## Brückenköpfe
var _b: Vector2


func _begin(more := {}) -> void:
	var p := {"seed": 5, "people": 60, "hour": 9.0, "rival": false, "story": false, "creature": false, "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false, "finds": false}}
	p.merge(more, true)
	if more.has("map"):
		p = Omg.mod("worlds").params(more, p).merged(p)
	Omg.begin_world(p)
	_town = Omg.mod("settlement")
	_ground = Omg.mod("terrain")
	var e: Array = _ground.info.get("bridge", [54.4, 202.6, 78.0, 207.2])
	_a = Vector2(e[0], e[1])
	_b = Vector2(e[2], e[3])
	simulate(1.0)


func _bridge() -> Object:
	return Omg.mod("structures").list.values().filter(func(b: Object) -> bool: return b.kind == "bridge")[0]


## Schickt Leute von Plätzen links und rechts der Brücke ans andere Ufer; meldet [Angekommene, tiefster Stand im Wasser, höchste Zahl auf den Planken].
func _send(from: Vector2, to: Vector2, seconds: float) -> Array:
	var u := (to - from).normalized()
	var goal: Vector2 = to + u * 22.0
	_town.people.set_site(FAR, 0, goal.x, goal.y, 3.0, 40, 0.0, 0)
	var who: PackedInt32Array = []
	for id in _town.people.ids():
		var q: PackedFloat32Array = _town.people.info_f(id)
		if q[3] >= 18.0 and q[3] < 55.0 and who.size() < 14:
			# Quer zum Weg verteilt, auch dicht neben dem Brückenkopf
			var at: Vector2 = from - u * (5.0 + who.size() % 3 * 4.0) + u.orthogonal() * (who.size() - 6.5) * 1.6
			_town.people.release(id, at.x, at.y, 0.0, 0.0)
			who.append(id)
	simulate(3.0)
	_town.people.rally(FAR, 90.0, 40)
	var deep := 0.0
	var over := 0
	var there := {}
	for i in int(seconds * 2.0):
		simulate(0.5)
		var now := 0
		for id in who:
			var p: Vector3 = _town.person(id).pos
			var on := Vector2(p.x, p.z)
			if on.distance_to(goal) < 9.0:
				there[id] = true
			deep = maxf(deep, _ground.water(p.x, p.z) - p.y)
			if _ground.water(p.x, p.z) - _ground.height(p.x, p.z) > 0.5 and p.y > _ground.water(p.x, p.z):
				now += 1
		over = maxi(over, now)
	_town.people.remove_site(FAR)
	return [there.size(), deep, over]


func test_people_take_the_bridge() -> void:
	for map: Dictionary in [{}, {"map": "random", "seed": "77", "people": 60}, {"map": "random", "seed": "78", "people": 60}]:
		_begin(map)
		for way in [[_a, _b], [_b, _a]]:
			var r := _send(way[0], way[1], 75.0)
			var text := "%s: %d drüben, %.2f m tief im Wasser, bis zu %d zugleich auf den Planken" % [map.get("seed", "feste Karte"), r[0], r[1], r[2]]
			print(text)
			# Wer morgens gerade Hunger hat oder arbeitet, folgt dem Ruf nicht.
			ok(r[0] >= 4, "sie kommen an, " + text)
			ok(r[1] < 0.35, "niemand watet neben der Brücke, " + text)
			ok(r[2] >= 2, "sie gehen oben, " + text)
		Omg.end_world()


func test_carts_and_wild() -> void:
	_begin()
	var u := (_b - _a).normalized()
	var from := _a - u * 40.0 + u.orthogonal() * 25.0
	var to := _b + u * 40.0 - u.orthogonal() * 20.0
	var wet := [0, 0]
	for k in 2:
		var pts: PackedFloat32Array = _town.people.route(from.x, from.y, to.x, to.y) if k == 0 else _town.people.trail(from.x, from.y, to.x, to.y)
		ok(pts.size() > 6, "es gibt einen Weg")
		for i in range(2, pts.size(), 2):
			var p := Vector2(pts[i - 2], pts[i - 1])
			var q := Vector2(pts[i], pts[i + 1])
			for s in 10:
				var at := p.lerp(q, s / 10.0)
				if _ground.water(at.x, at.y) - _ground.height(at.x, at.y) > 0.4 and _town.people.height(at.x, at.y) < _ground.water(at.x, at.y):
					wet[k] += 1
	eq(wet[0], 0, "der Karren bleibt trocken")
	ok(wet[1] > 0, "gibt es drüben ein Ziel und keinen trockenen Weg, watet Wild und nimmt nicht die Brücke")
	# Zwei Orte am selben Ufer, der Fluss biegt sich dazwischen: Hier bleibt auch Wild trocken.
	var here := _a - u * 30.0 + u.orthogonal() * 60.0
	var there := _a - u * 30.0 - u.orthogonal() * 60.0
	var pts: PackedFloat32Array = _town.people.trail(here.x, here.y, there.x, there.y)
	var damp := 0
	for i in range(0, pts.size(), 2):
		damp += int(_ground.is_wet(pts[i], pts[i + 1]))
	ok(pts.size() > 6 and damp == 0, "am eigenen Ufer führt der Wildwechsel nicht durchs Wasser: %d Punkte, %d nass" % [pts.size() / 2, damp])


## Weg an beiden Brückenköpfen, gerade auf die Planken zu.
func _roads() -> Array:
	var u := (_b - _a).normalized()
	var out: Array = []
	for e: Array in [[_a, -u], [_b, u]]:
		for d: float in [2.0, 5.0, 8.0, 11.0]:
			var p: Vector2 = e[0] + e[1] * d
			out.append(_ground.ground_at("splat", p.x, p.y).g)
	return out


func test_roads_lead_onto_the_bridge() -> void:
	_begin()
	ok(_roads().min() > 0.35, "feste Insel: an beiden Ufern führt ein Weg auf die Planken, schwächste Stelle %.2f" % _roads().min())
	# Ein Stand von früher kennt die Zufahrten noch nicht und bekommt sie beim Laden.
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	snap.modules.settlement.data.erase("heads")
	var bare := Image.create_from_data(_ground.n, _ground.n, false, Image.FORMAT_RGBA8, snap.modules.terrain.data.splat)
	for k in 2:
		var at: Vector2 = [_a, _b][k]
		for j in range(-14, 15):
			for i in range(-14, 15):
				var c: Vector2i = _ground._index(at.x + i * _ground.cell, at.y + j * _ground.cell)
				var ink := bare.get_pixelv(c)
				ink.g = 0.0
				bare.set_pixelv(c, ink)
	snap.modules.terrain.data.splat = bare.get_data()
	Omg.saves.restore(snap)
	ok(_roads().min() > 0.35, "alter Spielstand: schwächste Stelle %.2f" % _roads().min())
	# Startwert 78 hatte in der ersten Generatorfassung gar keinen Weg zur Brücke, 82 einen schrägen.
	for s: String in ["78", "82"]:
		_begin({"map": "random", "seed": s})
		ok(_ground.info.bridge.size() == 4 and _roads().min() > 0.3, "Insel %s: schwächste Stelle %.2f" % [s, _roads().min()])


func test_broken_bridge() -> void:
	_begin()
	var build := Omg.mod("structures")
	var b := _bridge()
	var mid := (_a + _b) * 0.5
	var level: float = _town.people.height(mid.x, mid.y)
	ok(level > _ground.water(mid.x, mid.y) + 0.3, "auf den Planken steht man über dem Wasser")
	eq(_town.people.passable(mid.x, mid.y), 4, "die Brücke ist der günstigste Weg")
	var n: int = range(b.pieces.size()).filter(func(i: int) -> bool: return b.pieces[i].type.ends_with("_floor"))[8]
	build._unset(b, n)
	build.changed.emit(b.id)
	simulate(0.3)
	ok(_town.people.passable(mid.x, mid.y) > 60, "fehlt ein Stück, führt kein Weg mehr hinüber")
	build._set_piece(b, n)
	build.changed.emit(b.id)
	simulate(0.3)
	eq(_town.people.passable(mid.x, mid.y), 4, "geflickt trägt sie wieder")


func test_loaded_world_keeps_the_bridge() -> void:
	_begin()
	var mid := (_a + _b) * 0.5
	var level: float = _town.people.height(mid.x, mid.y)
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.saves.restore(snap)
	simulate(0.3)
	near(_town.people.height(mid.x, mid.y), level, 0.01, "nach dem Laden steht man wieder auf den Planken")
	eq(_town.people.passable(mid.x, mid.y), 4, "und der Weg führt hinüber")
	var r := _send(_a, _b, 75.0)
	ok(r[0] >= 6 and r[1] < 0.35, "nach dem Laden: %d drüben, %.2f m tief im Wasser" % [r[0], r[1]])


func test_nobody_stays_stuck_on_a_slope() -> void:
	_begin()
	var p: Object = _town.people
	var mid: Vector3 = _town.towns[0].center
	# Gesperrte Zellen an Land, dicht neben begehbarem Boden
	var spots: Array[Vector2] = []
	for r in range(24, 260, 6):
		for i in 36:
			var at := Vector2(mid.x, mid.z) + Vector2.from_angle(i * TAU / 36.0) * r
			if spots.size() > 7 or p.passable(at.x, at.y) > 0 or _ground.height(at.x, at.y) < 1.0 or spots.any(func(o: Vector2) -> bool: return o.distance_to(at) < 12.0):
				continue
			for side: Vector2 in [Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6)]:
				if p.passable(at.x + side.x, at.y + side.y) > 0 and p.route(at.x + side.x, at.y + side.y, mid.x, mid.z).size() > 3:
					spots.append(at)
					break
	ok(spots.size() > 2, "%d Steilstellen gefunden" % spots.size())
	var who := {}
	for id in p.ids():
		if who.size() < spots.size() and p.info_f(id)[3] > 18.0:
			who[id] = spots[who.size()]
			p.release(id, who[id].x, who[id].y, 0.0, 0.0)
	simulate(90.0)
	var stuck := who.keys().filter(func(id: int) -> bool: return Vector2(_town.person(id).pos.x, _town.person(id).pos.z).distance_to(who[id]) < 3.0)
	eq(stuck.size(), 0, "alle sind von der Steilstelle weggekommen")
