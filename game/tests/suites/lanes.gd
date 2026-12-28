extends OmgTest
## Dörfer und Wege: verschachtelte Gassen statt großer Kreuzungen, geschwungen, frei von allem, Treppen am Steilhang.

var _town: Object
var _ground: Object


func _begin(o: Dictionary, people := 200) -> void:
	Omg.begin_world(Omg.mod("worlds").params(o.merged({"people": people}), {"hour": 9.0, "people": people, "story": false}))
	_town = Omg.mod("settlement")
	_ground = Omg.mod("terrain")


## Wie viele Arme hat das Wegenetz höchstens an einer Stelle? Ein Ring um den Punkt wird abgetastet und gezählt,
## wie oft er von Wiese auf Weg wechselt. Gezählt wird auf den Linien selbst, nicht auf der Farbe vor Haustüren.
func _arms(at: Vector2, lines: Array, r: float) -> int:
	var hits: Array[float] = []
	for w: Array in lines:
		var line: PackedVector2Array = w[0]
		for i in line.size() - 1:
			var a := line[i].distance_to(at)
			var b := line[i + 1].distance_to(at)
			if (a < r) != (b < r):
				hits.append(line[i].lerp(line[i + 1], (r - a) / (b - a)).angle_to_point(at))
	hits.sort()
	var n := 0
	for i in hits.size():
		n += int(hits.size() == 1 or absf(angle_difference(hits[i], hits[i - 1])) > 0.3)
	return n


func _check(what: String) -> void:
	var lines: Array = _town.all_ways()
	# Im Dorf gelten nur die Gassen, die alten Landstraßen sind dort zugewachsen.
	var inside := func(q: Vector2) -> bool: return _town._lanes.values().any(func(l: OmgLanes) -> bool: return l.mid.distance_to(q) < l.reach - 2.0)
	var most := 0
	for id in _town._lanes:
		var net: OmgLanes = _town._lanes[id]
		var own: Array = net.lines.map(func(l: PackedVector2Array) -> Array: return [l, 1.0])
		for k in net.knots:
			most = maxi(most, _arms(k, own, 6.0))
		most = maxi(most, _arms(net.mid, own, OmgLanes.PLAZA + 3.0))
		ok(net.lines.size() >= (6 if id == 0 else 4), "%s: Dorf %d hat %d Gassen" % [what, id, net.lines.size()])
	ok(most <= 4, "%s: höchstens vier Arme an einer Stelle, gezählt %d" % [what, most])
	# Nichts steht oder wächst auf dem Weg.
	var flora := Omg.mod("flora")
	var build := Omg.mod("structures")
	var grown := 0
	var built := {}
	var turns := 0.0
	var length := 0.0
	for w: Array in lines:
		var line: PackedVector2Array = w[0]
		var net_line: bool = _town._lanes.values().any(func(l: OmgLanes) -> bool: return l.lines.has(line))
		for i in line.size():
			var q := line[i]
			if not net_line and inside.call(q) or _ground.is_wet(q.x, q.y):
				continue
			if i > 0 and i < line.size() - 1:
				turns += absf((line[i] - line[i - 1]).angle_to(line[i + 1] - line[i]))
				length += line[i].distance_to(line[i - 1])
			for id: int in flora.around(_ground.on(q.x, q.y), 1.0):
				var f: Dictionary = flora.props(id)
				grown += 1
				if grown < 6:
					note("%s bei %s auf %s" % [flora.kinds[flora.kind[id]], q, f])
			for id: int in build.near(Vector3(q.x, 0, q.y), 0.0):
				var b: Object = build.list[id]
				# Am Ziel darf ein Weg enden, etwa vor den Säulen des Tempels.
				if b.kind != "bridge" and not build.info[b.kind].get("open", false) and not (b.kind == "temple" and mini(i, line.size() - 1 - i) < 4):
					var p: Vector3 = b.at.affine_inverse() * Vector3(q.x, b.at.origin.y, q.y)
					var k: Dictionary = build.info[b.kind]
					if absf(p.x) < k.get("w", 0.4) and absf(p.z) < k.get("d", 0.4):
						built[b.kind] = built.get(b.kind, 0) + 1
	eq(grown, 0, "%s: kein Baum, Fels oder Busch auf einem Weg" % what)
	eq(built, {}, "%s: kein Bauwerk auf einem Weg" % what)
	ok(rad_to_deg(turns) / length > 0.8, "%s: Wege schlängeln sich, %.1f Grad je Meter" % [what, rad_to_deg(turns) / length])


func _stairs() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for w: Array in _town.all_ways():
		out.append_array(OmgStairs.plan(w[0], w[1], _ground.height, _town.steppable).steps)
	return out


func test_first_island_has_nested_village() -> void:
	_begin({"map": "genesis"})
	_check("Erste Insel")
	var steps := _stairs()
	ok(steps.size() > 20, "Treppe zum Tempel mit %d Stufen" % steps.size())
	# Jedes Haus ist über Wege erreichbar.
	var t: Dictionary = _town.towns[0]
	var cut := 0
	for id in t.homes:
		var b: Object = Omg.mod("structures").list[id]
		var door: Vector3 = b.at * Vector3(0, 0, Omg.mod("structures").info[b.kind].d + 1.6)
		cut += int(_town.people.route(door.x, door.z, t.center.x + 6.0, t.center.z + 6.0).is_empty())
	eq(cut, 0, "alle %d Häuser erreichbar" % t.homes.size())


func test_generated_islands() -> void:
	for s in ["77", "4711"]:
		_begin({"map": "random", "seed": s})
		_check("Insel " + s)
		ok(_stairs().size() > 10, "Insel %s: Treppen am Steilhang" % s)


func test_small_village_grows_new_lanes() -> void:
	_begin({"map": "random", "seed": "78"}, 24)
	var t: Dictionary = _town.towns[0]
	var net: OmgLanes = _town._lanes[0]
	var was := net.lines.size()
	var built := 0
	for i in 60:
		var plot: Dictionary = _town._take_plot(t, 5.0)
		if plot.is_empty():
			break
		built += int(_town._raise_at(t, plot, "hut") > 0)
	ok(built >= 40, "Platz für %d weitere Hütten" % built)
	ok(net.lines.size() > was, "das Dorf legt neue Gassen an, vorher %d, jetzt %d" % [was, net.lines.size()])
	_check("Gewachsenes Dorf")


func test_lanes_survive_saving() -> void:
	_begin({"map": "random", "seed": "78"}, 60)
	var was: Dictionary = _town._pack_lanes()
	var s: Dictionary = _town.save_state().duplicate(true)
	_town._lanes.clear()
	_town.load_state(s)
	eq(hash(_town._pack_lanes()), hash(was), "Gassen stehen im Spielstand")
	# Ein Stand von früher kennt keine Gassen und lädt trotzdem.
	s.erase("lanes")
	_town.load_state(s)
	eq(_town._lanes.size(), 0, "alter Stand ohne Gassen")
	ok(_town._take_plot(_town.towns[0], 5.0) is Dictionary, "und kann weiter bauen")


func test_stairs_only_where_it_is_steep() -> void:
	var line := PackedVector2Array()
	for i in 21:
		line.append(Vector2(0, i * 2.0))
	var always := func(_x: float, _z: float) -> bool: return true
	eq(OmgStairs.plan(line, 1.5, func(_x: float, z: float) -> float: return z * 0.15, always).steps.size(), 0, "sanfter Hang bleibt Weg")
	var up: Array = OmgStairs.plan(line, 1.5, func(_x: float, z: float) -> float: return z * 0.5, always).steps
	near(up.size(), 40.0 * 0.5 / OmgStairs.RISE, 4.0, "steiler Hang, eine Stufe je 22 Zentimeter")
	ok(up.all(func(t: Transform3D) -> bool: return t.basis.z.z < -0.9), "Vorderkanten schauen bergab")
	var down: Array = OmgStairs.plan(line, 1.5, func(_x: float, z: float) -> float: return 20.0 - z * 0.5, always).steps
	ok(down.size() == up.size() and down.all(func(t: Transform3D) -> bool: return t.basis.z.z > 0.9), "bergab ebenso")


## Wer auf einer Treppe geht, steht auf den Stufen und nicht im Hang darunter.
## Stufen, über deren Lauffläche der Boden ragt; am Rand darf eine Böschung hineinreichen.
func _sunk(steps: Array[Transform3D]) -> int:
	return steps.filter(func(s: Transform3D) -> bool:
		return range(-12, 13).any(func(i: int) -> bool:
			var q := s * Vector3(i * 0.05, 0, -0.25)
			return _ground.height(q.x, q.z) > s.origin.y)).size()


## Dörfer, in denen einmal Stufen im Boden steckten.
func test_steps_above_uneven_ground() -> void:
	for s in ["100013", "50010", "50018", "150016"]:
		_begin({"map": "genesis", "seed": s})
		eq(_sunk(_stairs()), 0, "keine Stufe im Boden, Startwert " + s)


func test_feet_on_the_steps() -> void:
	_begin({"map": "genesis"})
	var steps := _stairs()
	var people: Object = _town.people
	var at := steps[steps.size() / 2].origin - steps[steps.size() / 2].basis.z.normalized() * 0.25
	var before: float = people.stand(at.x, at.z)
	people.set_treads(3, OmgStairs.treads(steps, 1.5))
	near(people.stand(at.x, at.z), at.y, 0.03, "Füße auf der Stufe")
	ok(before < at.y - 0.02, "ohne Stufe %.2f m tiefer" % (at.y - before))
	near(people.height(at.x, at.z), before, 0.001, "die Simulation selbst kennt die Treppe nicht")
	var worst := 0.0
	for i in steps.size() - 1:
		# Vor dem Tempel verschwinden die letzten Stufen im Fundament.
		var to := steps[i + 1].origin
		if steps[i].origin.distance_to(to) < 1.2 and people.height(to.x, to.z) < to.y:
			var was: float = people.stand(steps[i].origin.x, steps[i].origin.z)
			for k in range(1, 11):
				var q := steps[i].origin.lerp(steps[i + 1].origin, k / 10.0)
				var now: float = people.stand(q.x, q.z)
				worst = maxf(worst, absf(now - was))
				was = now
	eq(_sunk(steps), 0, "keine Stufe steckt im Boden, Startwert %s" % Omg.world.seed)
	for id in _town._build.list:
		var b: Object = _town._build.list[id]
		if b.kind == "temple":
			ok(steps.all(func(s: Transform3D) -> bool:
				var q: Vector3 = b.at.affine_inverse() * s.origin
				return absf(q.x) > 8.0 or absf(q.z) > 10.0), "die Treppe endet vor den Stufen des Tempels")
	ok(worst < OmgStairs.RISE + 0.02, "nie mehr als eine Stufe auf einmal, größter Schritt %.2f m" % worst)
	people.set_treads(-1, PackedFloat32Array())
	near(people.stand(at.x, at.z), before, 0.001, "ohne Treppe wieder am Boden")


## Wo die Leute immer wieder gehen, entsteht ein Weg, und den nehmen sie dann lieber. Ungenutzt wächst er zu.
func test_feet_make_roads() -> void:
	Omg.begin_world({"id": "genesis", "seed": 21, "people": 0, "others": false})
	var town := Omg.mod("settlement")
	var ground := Omg.mod("terrain")
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	for i in 400:
		a = ground.on(cos(i * 2.4) * (40.0 + i), sin(i * 2.4) * (40.0 + i))
		b = ground.on(a.x + 60.0, a.z)
		if range(-1, 9).all(func(k: int) -> bool: return range(-3, 4).all(func(j: int) -> bool:
				var q: Vector3 = ground.on(a.x + k * 7.5, a.z + j * 6.0)
				return q.y > 3.0 and absf(q.y - a.y) < 6.0 and not ground.is_wet(q.x, q.z) and ground.ground_at("splat", q.x, q.z).g < 0.05)):
			break
	# Ein Bogen, der gut zehn Meter vom geraden Weg abweicht.
	var bow: Array = range(61).map(func(k: int) -> Vector3: return ground.on(a.x + k, a.z + sin(k / 60.0 * PI) * 12.0))
	var near_bow := func() -> float:
		var way: PackedFloat32Array = town.people.route(a.x, a.z, b.x, b.z)
		var sum := 0.0
		for i in range(0, way.size(), 2):
			sum += bow.map(func(q: Vector3) -> float: return Vector2(q.x - way[i], q.z - way[i + 1]).length()).min()
		return sum / (way.size() / 2.0)
	var before: float = near_bow.call()
	var grass: float = ground.ground_at("cover", bow[30].x, bow[30].z).r
	var seen := []
	for wear in [2000, 8000, 31000]:
		for q in bow:
			town.people.trace(q.x, q.z, wear)
		for i in 300:
			Omg.sim_step()
		seen.append([town.trails.level(bow[30]), ground.ground_at("splat", bow[30].x, bow[30].z).g])
	eq(seen.map(func(e: Array) -> int: return e[0]), [1, 2, 3], "erst Trampelpfad, dann Erdweg, dann Straße")
	ok(seen[0][1] < seen[1][1] and seen[1][1] < seen[2][1], "jede Stufe sieht man deutlicher: %s" % [seen])
	var after: float = near_bow.call()
	ok(after < before - 2.0 and after < 3.0, "der Weg führt jetzt über die Straße: Abstand %.1f statt %.1f m" % [after, before])
	var blocked := 0
	for q in bow:
		for id in Omg.mod("flora").around(q, 0.6):
			blocked += 1
	eq(blocked, 0, "nichts steht im Weg")
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.end_world()
	Omg.saves.restore(snap)
	town = Omg.mod("settlement")
	eq(town.trails.level(bow[30]), 3, "die Straße steht im Spielstand")
	near(near_bow.call(), after, 0.01, "und führt weiter dort entlang")
	for i in 1200 * 58:
		Omg.tick += 1
		if Omg.tick % 300 == 120:
			town.trails.tick()
	eq(town.trails.level(bow[30]), 0, "ungenutzt wächst sie wieder zu")
	near(ground.ground_at("cover", bow[30].x, bow[30].z).r, grass, 0.01, "mit demselben Gras wie vorher")
	eq(town.trails.under.size(), 0, "ohne Rest")
	Omg.end_world()
