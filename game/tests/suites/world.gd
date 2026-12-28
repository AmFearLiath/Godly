extends OmgTest
## Zusammenspiel in der echten Welt: Dorf, Tragwerk, Reparatur, Greifen, Werfen, Sichern.

var _town: OmgModule
var _build: OmgModule
var _things: OmgModule


func before() -> void:
	Omg.begin_world({"seed": 7, "people": 200, "hour": 9.0})
	_town = Omg.mod("settlement")
	_build = Omg.mod("structures")
	_things = Omg.mod("things")


func after() -> void:
	Omg.end_world()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_every_part_exists() -> void:
	for kind in _build.info:
		var styles: Array = ["decor"] if _build.info[kind].has("model") else ["wood", "timber", "stone", "marble"]
		for st in styles:
			for s in 3:
				for p in _build.plan(kind, st, s):
					if _build.mesh(p.k) == null:
						ok(false, "%s %s: Bauteil %s fehlt" % [kind, st, p.k])
						return
	ok(true, "alle Bauteile vorhanden")


func test_trim_hangs_on_every_house() -> void:
	var seen: Dictionary = {}
	for kind in _build.info:
		var styles: Array = ["decor"] if _build.info[kind].has("model") else ["wood", "timber", "stone", "marble"]
		for st in styles:
			for p in _build.plan(kind, st, 1):
				for n in 40:
					for t in OmgTrim.of(p.k, [0.0, 3.0][n % 2], true, true, n * 131):
						seen[t[0]] = true
	for name in seen:
		var m: Mesh = OmgTrim.mesh(name) if name.begins_with("trim_") else _build.mesh(name)
		if m == null or m.get_surface_count() == 0:
			ok(false, "Zierrat %s fehlt" % name)
	for want in ["trim_plinth_0", "trim_step", "trim_corner_0", "trim_banner", "trim_ivy_0", "trim_box_0", "decor_barrel"]:
		ok(seen.has(want), "%s kommt vor" % want)
	eq(OmgTrim.of("wood_wall", 0.0, true, true, 77), OmgTrim.of("wood_wall", 0.0, true, true, 77), "gleicher Startwert, gleicher Zierrat")


func test_only_standing_trees_have_a_root_ball() -> void:
	var flora: OmgModule = Omg.mod("flora")
	for kind in flora.info:
		var p: Dictionary = flora.info[kind]
		if flora._rooted(p):
			ok(p.has("wood") and flora._clod_size(p, 1.0) >= 0.35, "%s mit Ballen" % kind)
	ok(flora._rooted(flora.info.oak), "Eiche hat einen Ballen")
	ok(not flora._rooted(flora.info.rock_m), "Fels hat keinen")
	var ball := OmgClod.ball(1.0)
	ok(ball.get_child(0).mesh.get_surface_count() == 3, "Ballen aus Erde, Grasnarbe und Wurzeln")
	ball.free()


func test_village_is_founded() -> void:
	ok(_town.people.count() >= 190, "genug Bewohner, erhalten %d" % _town.people.count())
	ok(_town.towns[0].homes.size() >= 24, "genug Häuser, erhalten %d" % _town.towns[0].homes.size())
	ok(_town.fields.size() >= 4, "Felder, erhalten %d" % _town.fields.size())
	ok(_town.full_name(_town.people.ids()[0]).contains(" "), "Bewohner haben Vor- und Nachnamen")
	for id in _town.towns[0].homes:
		var at: Vector3 = _build.list[id].at.origin
		ok(not Omg.mod("terrain").is_wet(at.x, at.z), "Haus %d steht trocken" % id)


func test_nothing_falls_untouched() -> void:
	for id in _build.list:
		_build._settle(_build.list[id])
	eq(_build._falls.size(), 0, "unversehrte Gebäude tragen sich selbst")


func test_cut_columns_bring_the_roof_down() -> void:
	var id: int = _town.towns[0].homes[0]
	var b: Object = _build.list[id]
	for i in b.pieces.size():
		var p: Object = b.pieces[i]
		if p.type.contains("wall") or p.type.contains("window") or p.type.contains("door") or p.type.contains("bigwin"):
			if p.xf.origin.y < b.at.origin.y + 2.0:
				_build._release(b, i, Vector3.ZERO)
	_build._after(b, b.at.origin, "wood", 1)
	await _frames(60)
	var roof := 0
	for p in b.pieces:
		if p.whole and p.xf.origin.y > b.at.origin.y + 2.5:
			roof += 1
	eq(roof, 0, "ohne Wände bleibt kein Dach in der Luft")
	ok(_things.list.size() > 10, "Trümmer liegen herum")


func test_strength_depends_on_material() -> void:
	var at := Omg.mod("terrain").place("clearing") as Vector3
	var broken := {}
	for st in ["wood", "stone"]:
		var id: int = _build.raise("house", at + Vector3(0 if st == "wood" else 30, 1, 0), 0.0, {"style": st, "seed": 5})
		_build.strike(_build.list[id].at.origin + Vector3(0, 1.5, 2.0), 14.0, 2.5)
		broken[st] = _build.list[id].pieces.filter(func(p: Object) -> bool: return not p.whole).size()
	ok(broken.wood > broken.stone, "Holz bricht leichter als Stein: %s" % broken)


func test_villagers_repair_damage() -> void:
	var id: int = _town.towns[0].homes[1]
	var b: Object = _build.list[id]
	_build.strike(b.at.origin + Vector3.UP * 2.0, 60.0, 3.0)
	await _frames(50)
	var low: float = _build.whole(id)
	ok(low < 0.95, "Haus ist beschädigt: %.2f" % low)
	simulate(240.0)
	var high: float = _build.whole(id)
	note("Ganz nach dem Schlag %.2f, nach 240 s %.2f" % [low, high])
	ok(high > low + 0.02 or high >= 1.0, "Bewohner reparieren")


func test_thrown_rock_breaks_a_house() -> void:
	var id: int = _town.towns[0].homes[2]
	var at: Vector3 = _build.list[id].at.origin + Vector3.UP * 1.6
	var from := at + Vector3(0, 14, 0)
	_things.make("plant", {"kind": "rock_m", "size": 1.2, "burn": 0.0}, Transform3D(Basis.IDENTITY, from), Vector3.DOWN * 25.0)
	await _frames(70)
	ok(_build.whole(id) < 1.0, "Fels durchschlägt das Dach, ganz: %.2f" % _build.whole(id))


func test_lift_and_put_a_person() -> void:
	simulate(2.0)
	var id: int = _town.people.ids()[5]
	var t: OmgThing = _town.lift(id)
	if not ok(t != null, "Bewohner lässt sich hochheben"):
		return
	eq(_town.people.info_i(id)[12] != 0, true, "Bewohner gilt als gehalten")
	t.global_position = Omg.mod("terrain").place("clearing")
	_town.put(t)
	var p: Vector3 = _town.person(id).pos
	near(p.x, Omg.mod("terrain").place("clearing").x, 1.0, "steht am neuen Ort")
	ok(_town.person(id).health > 0.8, "sanftes Absetzen verletzt nicht")


func test_save_and_load() -> void:
	simulate(20.0)
	_build.strike(_build.list[_town.towns[0].homes[3]].at.origin + Vector3.UP * 2.0, 40.0, 3.0)
	await _frames(40)
	var a := [_town.people.hash(), _build.list.size(), _build.whole(_town.towns[0].homes[3]), Omg.mod("terrain").heights.size()]
	var path := "world_test"
	ok(Omg.saves.save(path), "Stand geschrieben")
	simulate(5.0)
	ok(Omg.saves.load_slot(path), "Stand gelesen")
	var b := [_town.people.hash(), _build.list.size(), _build.whole(_town.towns[0].homes[3]), Omg.mod("terrain").heights.size()]
	eq(b, a, "Welt nach dem Laden gleich")


func test_world_step_cost() -> void:
	simulate(3.0)
	var t := Time.get_ticks_usec()
	simulate(20.0)
	var ms := (Time.get_ticks_usec() - t) / 1000.0 / 200.0
	note("Simulationsschritt der ganzen Welt: %.2f ms (10 je Sekunde), %d Bewohner, %d Gebäude" % [ms, _town.people.count(), _build.list.size()])
	ok(ms < 8.0, "Schritt unter 8 ms, erhalten %.2f" % ms)


func test_every_town_has_visible_stone() -> void:
	var flora := Omg.mod("flora")
	for t in _town.towns:
		var stones: int = flora.around(t.quarry, 11.0, "stone").size()
		ok(stones >= 20, "%s: %d Steine im Bruch" % [t.name, stones])
		var d: float = t.quarry.distance_to(t.center)
		ok(d < 145.0, "%s: Steinbruch in Reichweite, %.0f m" % [t.name, d])
		var wall: float = Omg.mod("terrain").height(t.quarry.x + (t.quarry - t.center).normalized().x * 13.0, t.quarry.z + (t.quarry - t.center).normalized().z * 13.0)
		ok(wall > t.quarry.y + 4.0, "%s: Felswand %.1f m hoch" % [t.name, wall - t.quarry.y])
		var near := 0
		for id in flora.around(t.center, 105.0, "stone"):
			near += int(flora.pos[id].distance_to(t.quarry) > 12.0)
		ok(near >= 6, "%s: %d Findlinge am Dorf" % [t.name, near])


## Vorräte lassen sich greifen und in ein anderes Dorf tragen.
func test_goods_travel_between_towns() -> void:
	var people: Object = _town.people
	var before: float = people.stock(0)[2]
	var there: float = people.stock(1)[2]
	var t: OmgThing = _town.stock.grab(2)
	ok(t != null and is_equal_approx(people.stock(0)[2], before - 10.0), "zehn Stein vom Stapel genommen")
	ok(int(t.data.from) == 0 and t.mass > 500.0, "ein schweres Bündel")
	t.global_position = _town.stock.spot(_town.town(1), 0).origin + Vector3.UP
	_town._on_rest(t)
	ok(people.stock(1)[2] >= there + 10.0, "Stein liegt im anderen Lager")
	eq(_town.stock.grab(999), null, "unbekannter Stapel gibt nichts her")
	people.add_stock(0, 1, -people.stock(0)[1])
	eq(_town.stock.grab(1), null, "leerer Stapel gibt nichts her")
	people.add_stock(0, 1, 180.0)



## Betende stehen auf den Tempelstufen, nicht darin; niemand läuft durch den Brunnen.
func test_people_stand_on_steps() -> void:
	var town := Omg.mod("settlement")
	var build := Omg.mod("structures")
	var ground := Omg.mod("terrain")
	Omg.sim_step()
	var t: Object = null
	for b in build.list.values():
		if b.kind == "temple" and b.done:
			t = b
	ok(t != null, "ein Tempel steht")
	var high := 0.0
	for p in t.pieces:
		if p.type.ends_with("_found"):
			var y: float = town.people.height(p.xf.origin.x, p.xf.origin.z) - ground.height(p.xf.origin.x, p.xf.origin.z)
			high = maxf(high, y)
	ok(high > 1.0, "die oberste Stufe liegt über dem Boden (%.2f m)" % high)
	var far: Vector3 = t.at.origin + Vector3(40, 0, 40)
	near(town.people.height(far.x, far.z), ground.height(far.x, far.z), 0.01, "daneben gilt der Boden")
	var mid: Vector3 = town.town(0).center
	var inside := 0
	var seen := 0
	for i in 300:
		Omg.sim_step()
		if i % 5:
			continue
		for id in town.people.ids():
			var p: Dictionary = town.person(id)
			if p.town == 0 and Vector2(p.pos.x - mid.x, p.pos.z - mid.z).length() < 11.0:
				seen += 1
				inside += int(Vector2(p.pos.x - mid.x, p.pos.z - mid.z).length() < 2.9)
	ok(seen > 50, "auf dem Platz ist etwas los (%d)" % seen)
	ok(inside <= seen * 0.01, "niemand steht im Brunnen (%d von %d)" % [inside, seen])


## Felsen gehören ins Bild: rund ums Dorf sichtbar, nie auf Wegen oder in Häusern, und auch in Spielständen von früher.
func test_rocks_around_the_village() -> void:
	Omg.begin_world({"id": "genesis", "seed": 5, "people": 120, "hour": 9.0, "story": false})
	var town: Object = Omg.mod("settlement")
	var flora: Object = Omg.mod("flora")
	var mid: Vector3 = town.towns[0].center
	var seen := func() -> int:
		var n := 0
		for id in flora.around(mid, 130.0, "stone"):
			n += int(flora.props(id).solid * flora.size[id] > 1.0)
		return n
	ok(seen.call() >= 15, "große Felsen im Umkreis des Dorfs: %d" % seen.call())
	var blocked := 0
	for b in flora.boulders():
		blocked += int(town.way_under(b[1], 1.0) or not Omg.mod("structures").near(b[1], 0.0).is_empty())
	eq(blocked, 0, "keiner steht auf einem Weg oder im Haus")
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	# So sah ein Spielstand vor den Felsgruppen aus.
	var old: Dictionary = snap.modules.flora.data
	var first := int(Omg.mod("terrain").info.plants)
	old.gone = PackedInt32Array(Array(old.gone).filter(func(i: int) -> bool: return i < first))
	var extra: int = old.extra.size()
	old.erase("base")
	Omg.saves.restore(snap)
	eq(flora.save_state().extra.size(), extra, "Nachgepflanztes bleibt erhalten")
	simulate(1.0)
	ok(seen.call() >= 15, "auch der alte Stand hat jetzt Felsen: %d" % seen.call())
	blocked = 0
	for b in flora.boulders():
		blocked += int(town.way_under(b[1], 1.0) or not Omg.mod("structures").near(b[1], 0.0).is_empty())
	eq(blocked, 0, "ohne Häuser oder Wege zu versperren")
