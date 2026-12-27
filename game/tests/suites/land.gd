extends OmgTest
## Landformung: Wirkung, Grenzen, Kosten, Rücknahme, Folgen für Pflanzen und Wege.

var land: OmgModule
var ground: OmgModule


func _open(p := {}) -> void:
	Omg.begin_world({"seed": 9, "people": 60, "hour": 10.0, "rival": false}.merged(p, true))
	land = Omg.mod("land")
	ground = Omg.mod("terrain")
	Omg.mod("miracles").power = 300.0


func _do(tool: String, at: Vector3, to := Vector3.INF, r := 10.0, times := 1) -> bool:
	var out := false
	for i in times:
		out = land.shape(tool, at, at if to == Vector3.INF else to, r, 1.0, i == 0, 1)
	return out


## Freies Land ohne Schutz, möglichst eben.
func _spot_free(r := 24.0) -> Vector3:
	var c: Vector3 = Omg.mod("settlement").towns[0].center
	for d in range(60, 220, 12):
		for i in 24:
			var p: Vector3 = ground.on(c.x + cos(i * TAU / 24) * d, c.z + sin(i * TAU / 24) * d)
			if p.y > 4.0 and land._kept(Vector2(p.x, p.z), r, "raise").is_empty() and ground.normal(p.x, p.z).y > 0.9:
				return p
	return Vector3.INF


func test_raise_lower_and_undo() -> void:
	_open()
	var at := _spot_free()
	ok(at != Vector3.INF, "freies Land gefunden")
	var was: PackedFloat32Array = ground.heights.duplicate()
	var purse: float = Omg.mod("miracles").power
	var plant := -1
	for id in Omg.mod("flora").around(at, 6.0):
		plant = id
	ok(_do("raise", at, Vector3.INF, 10.0, 10), "Heben geht")
	var y: float = ground.height(at.x, at.z)
	ok(y > at.y + 3.0 and y < at.y + 4.5, "um etwa 4 m gehoben: %.2f" % (y - at.y))
	var spent: float = purse - Omg.mod("miracles").power
	ok(spent > 3.0 and spent < 20.0, "kostet %.1f Kraft" % spent)
	if plant >= 0:
		var p: Vector3 = Omg.mod("flora").pos[plant]
		near(p.y, ground.height(p.x, p.z), 0.01, "Pflanzen gehen mit")
	near(Omg.mod("settlement").people.height(at.x, at.z), y, 0.1, "Bewohner kennen die neue Höhe")
	eq(land.strokes.size(), 1, "zehn Tupfer sind ein Strich")
	ok(land.undo(1), "zurücknehmen")
	ok(ground.heights == was, "genau wie vorher")
	near(Omg.mod("miracles").power, purse, 0.01, "Kraft erstattet")
	ok(not land.undo(1), "danach ist nichts mehr da")
	ok(not land.undo(2), "fremde Striche bleiben fremd")
	Omg.end_world()


func test_level_smooth_terrace_ramp() -> void:
	_open()
	var at := _spot_free()
	_do("raise", at, Vector3.INF, 12.0, 12)
	var top: float = ground.height(at.x, at.z)
	_do("level", at + Vector3(4, 0, 0), Vector3(at.x + 4, at.y, at.z), 14.0, 40)
	near(ground.height(at.x + 4, at.z), at.y, 0.25, "geebnet von %.1f auf %.1f" % [top, at.y])
	_do("raise", at, Vector3.INF, 6.0, 10)
	var steep: float = ground.normal(at.x + 3, at.z).y
	_do("smooth", at, Vector3.INF, 12.0, 60)
	ok(ground.normal(at.x + 3, at.z).y > steep, "geglättet: %.2f auf %.2f" % [steep, ground.normal(at.x + 3, at.z).y])
	_do("raise", at, Vector3.INF, 14.0, 20)
	var foot: Vector3 = ground.on(at.x + 15, at.z)
	var peak: Vector3 = ground.on(at.x, at.z)
	ok(_do("ramp", foot, peak, 4.0), "Rampe gebaut")
	var mid: Vector3 = ground.on(at.x + 7.5, at.z)
	near(mid.y, (foot.y + peak.y) * 0.5, 0.4, "auf halbem Weg halbe Höhe")
	_do("terrace", at + Vector3(6, 0, 0), Vector3.INF, 14.0, 30)
	Omg.end_world()


func test_houses_fields_and_banks_are_safe() -> void:
	_open()
	var town: Dictionary = Omg.mod("settlement").towns[0]
	var build := Omg.mod("structures")
	var b: Object = build.list[town.homes[0]]
	var home: Vector3 = b.at.origin
	var y: float = ground.height(home.x, home.z)
	_do("raise", home + Vector3(6, 0, 0), Vector3.INF, 14.0, 10)
	near(ground.height(home.x, home.z), y, 0.001, "unter dem Haus bleibt alles")
	var f: Vector3 = Omg.mod("settlement").fields[0].at
	y = ground.height(f.x, f.z)
	ok(not _do("lower", f, Vector3.INF, 8.0), "Feld lässt sich nicht versenken")
	near(ground.height(f.x, f.z), y, 0.001, "Feld unverändert")
	var r: Array = ground.info.river[ground.info.river.size() / 2]
	ok(not _do("lower", Vector3(r[0], 0, r[1]), Vector3.INF, 5.0), "das Flussbett auch nicht")
	Omg.mod("miracles").power = 0.5
	ok(not _do("raise", _spot_free()), "ohne Kraft kein Land")
	Omg.end_world()
	_open({"rules": {"shaping": false}})
	ok(not _do("raise", _spot_free()), "die Weltregel kann es ganz verbieten")
	Omg.end_world()


func test_pond_holds_water_and_survives_saving() -> void:
	_open()
	var at := _spot_free()
	ok(_do("pond", at, Vector3.INF, 10.0), "Teich angelegt")
	ok(ground.is_wet(at.x, at.z), "in der Mitte steht Wasser")
	ok(not ground.is_wet(at.x + 14, at.z) and not ground.is_wet(at.x, at.z - 14), "drumherum ist es trocken")
	var level: float = ground.water(at.x, at.z)
	var low := 1e9
	for i in 48:
		low = minf(low, ground.height(at.x + cos(i * TAU / 48) * 10.8, at.z + sin(i * TAU / 48) * 10.8))
	ok(low >= level, "der Rand hält: %.2f über %.2f" % [low, level])
	var drink: Vector3 = Omg.mod("life")._shore(at + Vector3(20, 0, 0))
	ok(drink.distance_to(at) < 14.0, "Tiere trinken daraus")
	_do("road", at + Vector3(30, 0, 0), Vector3.INF, 3.0, 4)
	ok(ground.ground_at("splat", at.x + 30, at.z).g > 0.4 or land._kept(Vector2(at.x + 30, at.z), 3.0, "road").size() > 0, "Weg gemalt")
	var s: Dictionary = bytes_to_var(var_to_bytes(ground.save_state()))
	var l: Dictionary = bytes_to_var(var_to_bytes(land.save_state()))
	var h: int = ground.sync_hash()
	land.undo(1)
	land.undo(1)
	ok(not ground.is_wet(at.x, at.z), "zurückgenommen ist er trocken")
	ground.load_state(s)
	land.load_state(l)
	eq(ground.sync_hash(), h, "nach dem Laden wieder da")
	ok(ground.is_wet(at.x, at.z) and land.strokes.size() == 2, "samt Wasser und Rücknahme")
	Omg.end_world()


func test_people_walk_the_new_ramp() -> void:
	_open()
	var at := _spot_free()
	var people: Object = Omg.mod("settlement").people
	_do("raise", at, Vector3.INF, 7.0, 40)
	var open_ := 0
	for i in 12:
		open_ += 1 if people.passable(at.x + cos(i * TAU / 12) * 4.5, at.z + sin(i * TAU / 12) * 4.5) > 0 else 0
	Omg.mod("miracles").power = 300.0
	ok(_do("ramp", ground.on(at.x + 34, at.z), ground.on(at.x, at.z), 7.0), "Rampe hinauf")
	var way := true
	for i in 7:
		way = way and people.passable(at.x + 30 - i * 5, at.z) > 0
	ok(way, "die Rampe ist begehbar, vorher waren %d von 12 Seiten offen" % open_)
	Omg.end_world()
