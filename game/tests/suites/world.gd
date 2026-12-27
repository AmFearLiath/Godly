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
		var id: int = _build.raise("house", at + Vector3(0 if st == "wood" else 30, 1, 0), 0.0, {"style": st})
		broken[st] = _build.strike(_build.list[id].at.origin + Vector3(0, 1.5, 2.0), 14.0, 2.5)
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
