extends OmgModule
## Siedlungen: verbindet den nativen Bevölkerungskern mit Gebäuden, Feldern, Wald
## und Darstellung. Gründet das Dorf, plant Neubauten und lässt Schäden reparieren.

signal born(id: int)
signal died(id: int, cause: int)
signal legend(event: int, kind: int, knowers: int)
signal grown(town: int, building: int)

const HOME := 1
const FIELD := 2
const FOREST := 3
const QUARRY := 4
const STORE := 5
const TEMPLE := 6
const SQUARE := 7
const WORKSHOP := 8
const REPAIR := 9
const WELL := 10
const CAMP := 11
const TARGET := 12
const LODGE := 14
const ROLE := {"home": HOME, "store": STORE, "temple": TEMPLE, "workshop": WORKSHOP, "square": SQUARE, "field": FIELD, "camp": CAMP, "lodge": LODGE}
## Kennungen eigener Stätten liegen über denen der Gebäude.
const PLACES := 100000
const FIXING := 200000
## Arten von Erlebnissen für Erinnerungen und Legenden
const DEEDS := {"miracle_heal": 1, "miracle_rain": 2, "miracle_food": 3, "wrath": 4, "throw": 5, "gift": 6, "rescue": 7, "ruin": 8, "creature_good": 9, "creature_bad": 10, "growth": 11, "raid": 12, "feast": 13, "offering": 14, "sacrifice": 15, "wonder": 16, "plunder": 17, "repair": 18, "amends": 18}
const RES := ["food", "wood", "stone", "goods"]

var people: Object
var crowd: OmgCrowd
var stairs: OmgStairs
var _podiums: Array = []                 ## Sockel der Tempel, vor ihnen enden Wegtreppen
var _podium_key := Vector2i(-1, -1)
var crops: OmgFields                    ## Wachstum und Ernte der Felder
var stock: OmgStock
var names: Dictionary = {}
var towns: Array[Dictionary] = []
var fields: Array[Dictionary] = []
var _ground: OmgModule
var _build: OmgModule
var _things: OmgModule
var _flora: OmgModule
var _sky: OmgModule
var _rng := OmgRng.new()
var _site_no := 0
var _specs: Array = []
var herd := OmgLivestock.new()           ## Weidevieh
var trails: OmgTrails                    ## Pfade, die sich die Leute selbst treten
var _trodden: PackedVector2Array = []   ## Wegpunkte, an die neue Pfade anschließen
var _lanes: Dictionary = {}              ## Dorf -> OmgLanes; Dörfer aus älteren Spielständen haben keine
var _projects: Dictionary = {}          ## Gebäude -> Arbeit gesamt
var _tide := -1                          ## Wasserstand, den die Wegsuche kennt (terrain.tide)
var _heads := false                     ## Führen Wege an beide Brückenköpfe?
var _worn: Dictionary = {}               ## Bauten, deren Stufen neu zu vermessen sind


func setup() -> void:
	use_content("towns", func(d: Array) -> void: _specs = d)
	use_content("names", func(d: Dictionary) -> void: names = d)
	use_content("folks", func(_d: Dictionary) -> void: OmgFolks.read())
	Omg.events.define("person_born", {"id": TYPE_INT})
	Omg.events.define("person_died", {"id": TYPE_INT, "cause": TYPE_INT})
	Omg.events.define("gift", {"what": TYPE_STRING, "amount": TYPE_FLOAT, "pos": TYPE_VECTOR3})
	Omg.events.define("wedding", {"a": TYPE_INT, "b": TYPE_INT})
	Omg.events.define("friends", {"a": TYPE_INT, "b": TYPE_INT})
	Omg.events.define("quarrel", {"a": TYPE_INT, "b": TYPE_INT})
	Omg.events.define("legend", {"event": TYPE_INT, "kind": TYPE_INT, "knowers": TYPE_INT})
	Omg.events.define("assault", {"who": TYPE_INT, "town": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("deed", {"kind": TYPE_STRING, "pos": TYPE_VECTOR3, "seen": TYPE_INT, "valence": TYPE_FLOAT, "god": TYPE_INT})


func start() -> void:
	Omg.events.on("rule_changed", func(_e: Dictionary) -> void: _rules())


func world_begin(params: Dictionary) -> void:
	_ground = Omg.mod("terrain")
	_build = Omg.mod("structures")
	_things = Omg.mod("things")
	_flora = Omg.mod("flora")
	_sky = Omg.mod("sky")
	_rng = OmgRng.new(int(params.seed) + 13)
	people = ClassDB.instantiate("OmgPopulation")
	people.set_seed(int(params.seed))
	people.callv("set_moves", OmgCrowd.moves())
	crops = OmgFields.new(fields, people)
	_rules()
	people.set_heights(_ground.n, _ground.cell, -_ground.half, _ground.heights)
	_flow()
	_things.makers.person = _loose
	stock = OmgStock.new()
	add_child(stock)
	stock.setup(self, _build)
	trails = OmgTrails.new(self)
	herd = OmgLivestock.new()
	_things.makers.goods = stock.loose
	if not _ground.changed.is_connected(_on_ground):
		_things.settled.connect(_on_rest)
		_things.splash.connect(func(t: OmgThing, _at: Vector3, speed: float) -> void: _bump(t, speed * 0.5))
		_ground.changed.connect(_on_ground)
		_build.changed.connect(_on_building)
		_build.finished.connect(_on_finished)
		for s in [_build.raised, _build.finished, _build.changed, _build.lost]:
			s.connect(func(id: int) -> void: _worn[id] = true)
		_build.lost.connect(func(id: int) -> void:
			people.remove_site(id)
			people.remove_site(OmgWorks.BODY + id))
		_things.hit.connect(_on_hit)
		_flora.removed.connect(func(id: int) -> void:
			if people != null and _flora.props(id).has("stone") and _flora.size[id] * float(_flora.props(id).solid) > 1.2:
				people.mark_block(_flora.pos[id].x, _flora.pos[id].z, _flora.size[id] * 2.7, 0))


func world_ready() -> void:
	if not Omg.is_headless():
		crowd = OmgCrowd.new()
		add_child(crowd)
		stairs = OmgStairs.new()
		stairs.people = people
		add_child(stairs)
	var sky := Omg.mod("sky")
	people.set_clock(sky.hour if sky != null else 8.0, sky.DAY if sky != null else 480.0)
	_round_rocks()
	if Omg.world.get("people", 200) > 0:
		var called := {}
		var specs := OmgFolks.assign(_ground.info.get("towns", _specs), str(Omg.world.get("folk", "vale")), Omg.world.get("kin", {}))
		# Ein Kapitel der Kampagne kann einzelne Dörfer auslassen.
		specs = specs.filter(func(s: Dictionary) -> bool: return not int(s.id) in Omg.world.get("without", []))
		for spec in specs:
			called[{0: "own", 1: "free", 2: "foe", 3: "third"}.get(int(spec.id), "far")] = str(spec.name)
		Omg.loc.names = called.merged({"own": "Morgenthal", "free": "Erlenbruch", "foe": "Rabenfels", "third": "Krummfurt"})
		for spec in specs:
			if int(spec.id) == 0 or Omg.world.get("others", true):
				found(spec, int(Omg.world.get("people", 200)) if int(spec.id) == 0 else int(spec.people))
	_step_ways()


func world_end() -> void:
	if crowd != null:
		crowd.queue_free()
		crowd = null
	if stairs != null:
		stairs.queue_free()
		stairs = null
	if stock != null:
		stock.queue_free()
		stock = null
	people = null
	crops = null
	towns.clear()
	fields.clear()
	_trodden.clear()
	trails = null
	_lanes.clear()
	_projects.clear()
	_worn.clear()
	_site_no = 0


func _on_ground(area: Rect2) -> void:
	if people == null:
		return
	var c: float = _ground.cell
	var x0 := clampi(int((area.position.x + _ground.half) / c), 0, _ground.n - 1)
	var z0 := clampi(int((area.position.y + _ground.half) / c), 0, _ground.n - 1)
	var w := clampi(int(area.size.x / c) + 1, 1, _ground.n - x0)
	var d := clampi(int(area.size.y / c) + 1, 1, _ground.n - z0)
	var out := PackedFloat32Array()
	for j in d:
		out.append_array(_ground.heights.slice((z0 + j) * _ground.n + x0, (z0 + j) * _ground.n + x0 + w))
	people.patch_heights(x0, z0, w, d, out)


## Flüsse und Teiche an die Wegsuche weiterreichen, sobald sich das Wasser ändert.
func _flow() -> void:
	_tide = _ground.tide
	people.set_water(_ground.levels)


## Weltregeln an die Bewohnersimulation weiterreichen.
func _rules() -> void:
	if people != null:
		people.set_rules(float(Omg.rule("births")), float(Omg.rule("hunger")))


# ---------------------------------------------------------------- Dorf gründen

func site(type: int, at: Vector3, r: float, cap: int, work := 0.0, town := 0, id := -1) -> int:
	if id < 0:
		_site_no += 1
		id = PLACES + _site_no
	people.set_site(id, type, at.x, at.z, r, cap, work, town)
	return id


## Ein Spielstand von früher bekommt die Felsgruppen nachgereicht, aber nicht auf Häuser, Wege, Felder und Funde.
func _sweep_rocks() -> void:
	_flora.fresh_rocks = false
	var finds := Omg.mod("finds")
	for id: int in _flora.planned():
		if not _flora.alive[id]:
			continue
		var at: Vector3 = _flora.pos[id]
		var r: float = float(_flora.props(id).solid) * _flora.size[id] + 1.6
		var busy: bool = not _build.near(at, r).is_empty() or way_under(at, r) or _ground.ground_at("cover", at.x, at.z).b > 0.1
		if finds != null:
			busy = busy or finds.list.values().any(func(f: Dictionary) -> bool: return f.at.distance_to(at) < r + 8.0)
		if busy:
			_flora.take(id)
	_flora.make_room()
	_round_rocks()


## Stellt ein fremdes Volk vor, sobald sein Dorf entdeckt ist.
func _meet() -> void:
	var map := Omg.mod("discovery")
	for t in towns:
		if t.has("met") or t.id == 0 or t.get("folk", "vale") == "vale" or map != null and not map.knows(t.center):
			continue
		t.met = true
		Omg.events.send("notice", {"key": "settlement.folk.%s.met" % t.folk, "args": {"town": t.name}, "tone": "good"})
		return


## Um große Felsen gehen die Leute herum.
func _round_rocks() -> void:
	for b in _flora.boulders():
		people.mark_block(b[1].x, b[1].z, b[2], 1)


## Gründet ein Dorf mit Häusern, Feldern, Tempel, Treffpunkten und Bewohnern.
func found(spec: Dictionary, count: int) -> void:
	var id := int(spec.id)
	var mid: Vector3 = _ground.place(spec.place)
	var town := {"id": id, "name": spec.name, "center": mid, "folk": spec.folk, "style": spec.style, "rough": spec.rough, "god": int(spec.god), "homes": [], "temple": 0, "store": 0, "plots": [], "greens": [], "wood_seen": 0.0, "stone_seen": 0.0}
	towns.append(town)
	people.set_foreign(id, int(town.god != 0))
	_streets(town, count, int(spec.rings))
	site(SQUARE, mid, 11.0, 14 if id else 22, 0.0, id)
	var stuff := [["stall", -8.5, 3.0, 1.9], ["cart", 8.0, 6.5, 0.7], ["bench", 5.5, -4.5, 2.4], ["streetlamp", 5.0, 2.8, 0.0], ["signpost", 1.0, 9.5, 0.4], ["barrel", -9.6, 0.6, 0.0], ["crate", -9.7, 1.4, 0.4]]
	if id == 0:
		stuff.append_array([["stall", -7.5, -5.0, 1.1], ["bench", -3.5, -6.5, 0.2], ["streetlamp", -4.4, 1.2, 0.0], ["crate", -9.2, 1.9, 1.0], ["haybale", 9.8, 4.2, 0.6]])
	if Omg.mod("works") != null and (id != 0 or count >= 60):
		stuff = [["booth", -10.2, 5.0, 1.75], ["booth", -10.4, -2.4, 1.45], ["cart", 9.8, 8.0, 0.7], ["signpost", 1.5, 11.0, 0.4], ["barrel", -10.9, 2.0, 0.0], ["crate", -10.8, 1.2, 0.4]]
		if id == 0:
			_raise(mid, 0.0, "plaza", "stone", id)
			stuff.append_array([["booth", 10.4, -3.0, -1.5], ["haybale", 11.4, 6.2, 0.6], ["garland", 0.0, -9.6, 0.0], ["garland", 0.0, 9.8, 0.0]])
		else:
			stuff.append_array([["bench", 5.5, -4.5, 2.4], ["lantern", 5.0, 3.2, 0.0], ["bannerpole", -4.0, -6.0, 0.4]])
	for k in stuff:
		var aside := _aside(mid, Vector3(k[1], 0, k[2]))
		_place(k[0], mid + aside[0], k[3] + aside[1], id)
	_well(mid + (_aside(mid, Vector3(-3.0, 0, 13.5), 2.6)[0] if works_plaza(id) else Vector3(2.5, 0, -1.5)), id)
	_find_plots(town)
	town.store = _raise_at(town, _take_plot(town, 5.6), "store")
	# Ein kleiner Anfang: sechs Hütten, ein Brunnen, eine Werkstatt. Der Rest ist Sache der Bewohner.
	var small := count < 60 and id == 0
	for i in (2 if id == 0 and not small else 1):
		_raise_at(town, _take_plot(town, 5.0), "workshop")
	_shrine(town, spec)
	_greens(town, mini(int(spec.greens), 2) if small else int(spec.greens), 1 if small else int(spec.wells))
	var room := 0
	while room < count * 1.12:
		var kind: String = "hut" if small else _rng.pick(["house", "house", "cottage", "hut", "manor"] if id == 0 else ["house", "hut", "cottage", "hut"])
		var plot := _take_plot(town, {"hut": 3.6, "house": 4.4, "cottage": 5.0, "manor": 6.0}[kind])
		if plot.is_empty():
			break
		_yard(town, _raise_at(town, plot, kind))
		room += int(_build.info[kind].cap)
	_first_works(town, spec, count)
	_make_fields(town, spec)
	var wood := _densest(mid, 45.0, 170.0, "wood")
	site(FOREST, wood, 26.0, 40, 1.0, id)
	town.forest = wood
	_quarry(town)
	_boulders(town)
	if id == 0:
		_bridge()
	var share := count / 200.0 * (float(Omg.world.get("stock", 1.0)) if id == 0 else 1.0)
	people.add_stock(id, 0, 900.0 * share)
	people.add_stock(id, 1, 160.0 * share + 20.0)
	people.add_stock(id, 2, 90.0 * share + 15.0)
	_settle_people(count, town)
	people.settle(id)


## Wer in der Nähe wohnt: das Dorf, das einem Ort am nächsten liegt, oder {}.
func town_at(at: Vector3, reach := 1e9) -> Dictionary:
	var best: Dictionary = {}
	for t in towns:
		var d := Vector2(t.center.x - at.x, t.center.z - at.z).length()
		if d < reach:
			reach = d
			best = t
	return best


func town(id: int) -> Dictionary:
	for t in towns:
		if t.id == id:
			return t
	return {}


## Tempel oder, abseits des Startdorfs, ein eigener Schrein am Dorfrand.
func _shrine(town: Dictionary, spec: Dictionary) -> void:
	var mid: Vector3 = town.center
	if not spec.has("temple") and town.god < 0:
		var plot := _take_plot(town, 5.0)
		if not plot.is_empty():
			_place("statue", plot.at, plot.yaw, town.id)
			_place("brazier", plot.at + Vector3(3, 0, 1), 0.0, town.id)
			var s := site(TEMPLE, plot.at, 9.0, 20, 0.0, town.id)
			people.face_site(s, plot.yaw)
			town.shrine = plot.at
		return
	var temple := Vector3.ZERO
	if spec.has("temple"):
		temple = _ground.place(spec.temple)
	else:
		temple = _flat(mid, 34.0, 95.0, 11.0)
	var to := mid - temple
	var yaw := atan2(to.x, to.z)
	var small: bool = town.id == 0 and int(Omg.world.get("people", 200)) < 60
	town.temple = _raise(temple, yaw, "shrine" if small and Omg.mod("works") != null else "temple", OmgFolks.of(town).temple, town.id)
	town.shrine = temple
	for k in [[-1, 1], [1, 1]]:
		_place("brazier", temple + Basis(Vector3.UP, yaw) * Vector3(k[0] * 5.4, 0, 9.5), 0.0, town.id)
	# Die Statue steht vor dem Tempel, aber neben dem Weg, der dort endet.
	for x: float in [0.0, 4.0, -4.0, 5.6, -5.6]:
		var at := temple + Basis(Vector3.UP, yaw) * Vector3(x, 0, 13.0)
		if absf(x) > 5.0 or not way_under(at, 1.4):
			_place("statue", at, yaw, town.id)
			break


## Womit ein Dorf anfängt: der kleine Anfang mit Dorfhalle und Kreaturenhort, größere Dörfer mit ihrem Handwerk.
func _first_works(town: Dictionary, spec: Dictionary, count: int) -> void:
	var works := Omg.mod("works")
	if works == null:
		return
	var list: Array = spec.get("works", [])
	if town.id == 0:
		list = ["den", "hall"] if count < 60 else list
	for k in list:
		if works.info.has(k) and int(works.info[k].get("needs", {}).get("people", 0)) <= count * 1.3:
			works.place(k, town)


## Steinbruch am Hang: Felswand, Sohle, Brocken, Kran und fertige Werksteine.
func _quarry(town: Dictionary) -> void:
	var mid: Vector3 = town.center
	var at := mid + Vector3(80, 0, 0)
	var low := 1e9
	for i in 260:
		var a := _rng.f() * TAU
		var d := _rng.between(66.0, 135.0)
		var q := _ground.on(mid.x + cos(a) * d, mid.z + sin(a) * d) as Vector3
		var away := Vector3(cos(a), 0, sin(a))
		var back := _ground.on(q.x + away.x * 15.0, q.z + away.z * 15.0) as Vector3
		if not _ground.inside(back.x, back.z) or not _build.near(q + away * 8.0, 27.0).is_empty() or q.distance_to(town.forest) < 45.0 or people.passable(q.x, q.z) == 0:
			continue
		var wet := false
		for k in 10:
			var e := q + away * 6.0 + Vector3(cos(k * TAU / 10), 0, sin(k * TAU / 10)) * 21.0
			wet = wet or _ground.is_wet(e.x, e.z)
		if wet or way_under(q + away * 6.0, 21.0) or fields.any(func(f: Dictionary) -> bool: return f.at.distance_to(q) < 34.0) or town.has("shrine") and town.shrine.distance_to(q) < 38.0:
			continue
		var score: float = absf(d - 88.0) * 0.12 - clampf(back.y - q.y, -4.0, 6.0) * 1.5 + _flora.around(q, 16.0, "wood").size() * 0.4
		if score < low:
			low = score
			at = q
	var out := Vector3(at.x - mid.x, 0, at.z - mid.z).normalized()
	var side := out.cross(Vector3.UP)
	for c in [[at, 20.0], [at + out * 12.0, 18.0]]:
		for id in _flora.around(c[0], c[1]):
			_flora.take(id)
	var floor_: float = at.y - 0.5
	_ground.sculpt(at + out * 12.0, 19.0, 9.5)
	_ground.sculpt(at + out * 9.0 + side * 9.0, 12.0, 4.5)
	_ground.sculpt(at + out * 9.0 - side * 9.0, 12.0, 3.5)
	_ground.flatten(at + out * 10.5 + side * 5.5, 2.6, floor_ + 3.6, 1.5)
	_ground.flatten(at, 8.6, floor_, 2.0)
	at = _ground.on(at.x, at.z)
	for p in [[Vector3.ZERO, 9.5, 0.75], [out * -7.0, 6.0, 0.8]]:
		_ground.paint("splat", 1, at + p[0], p[1], p[2], 0.4)
		_ground.paint("cover", 0, at + p[0], p[1], 0.0, 0.3)
	_ground.paint("cover", 0, at + out * 11.0, 13.0, 0.0, 0.25)
	for i in 15:
		var a := lerpf(-1.75, 1.75, i / 14.0) + _rng.between(-0.08, 0.08)
		var dir := out.rotated(Vector3.UP, a)
		_flora.plant("rock_l" if i % 3 == 0 else "rock_m", at + dir * _rng.between(7.4, 9.0), _rng.between(0.34, 0.56) if i % 3 == 0 else _rng.between(0.7, 1.15), 1.0, _rng.f() * TAU)
	for i in 14:
		_flora.plant("rock_s", at + Vector3(_rng.between(-7, 7), 0, _rng.between(-7, 7)), _rng.between(0.7, 1.4), 1.0, _rng.f() * TAU)
	var face := atan2(-out.x, -out.z)
	for k in [["crane", 3.4, 3.0, 0.9], ["blockpile", -6.2, -5.2, 0.2], ["blockpile", -8.3, -1.8, 1.5], ["blockpile", 6.8, -5.4, 0.1], ["rubble", -3.6, 5.6, 0.0], ["rubble", 6.4, 2.2, 1.2], ["cart", 2.6, -8.4, 0.4], ["workbench", -1.6, -7.8, 0.1]]:
		_place(k[0], at + side * k[1] + out * k[2], face + k[3], town.id)
	site(QUARRY, at, 6.5, 24, 1.0, town.id)
	town.quarry = at
	_path_from(at - out * 9.0, mid)


## Einzelne Findlinge rund ums Dorf: Baustoff zum Aufheben und Wurfgeschoss.
func _boulders(town: Dictionary) -> void:
	var left := 20 if town.id == 0 else 10
	for i in 120:
		if left == 0:
			return
		var a := _rng.f() * TAU
		var d := _rng.between(24.0, 105.0)
		var at := _ground.on(town.center.x + cos(a) * d, town.center.z + sin(a) * d) as Vector3
		if _free(at, 3.0) and _ground.ground_at("cover", at.x, at.z).b < 0.2:
			# Jeder zweite ist ein richtiger Findling, an dem ein Brocken lehnt.
			var big := left % 2 == 0
			var s := _rng.between(0.42, 0.68) if big else _rng.between(0.8, 1.35)
			_flora.plant("rock_l" if big else "rock_m", at, s, 1.0, _rng.f() * TAU)
			if big:
				_flora.plant("rock_m", at + Vector3(s * 2.9, 0, 0).rotated(Vector3.UP, _rng.f() * TAU), _rng.between(0.5, 0.9), 1.0, _rng.f() * TAU)
			left -= 1


## Brunnen mit Platz für ein paar Wartende.
func _well(at: Vector3, town: int) -> void:
	_place("well", at, 0.3, town)
	site(WELL, _ground.on(at.x, at.z), 3.4, 5, 0.0, town)


## Steht auf dem Dorfplatz schon ein Brunnenplatz?
func works_plaza(id: int) -> bool:
	return Omg.mod("works") != null and Omg.mod("works").has(id, "plaza")


## Kleine Treffpunkte zwischen den Häusern, damit sich das Leben über das ganze Dorf verteilt.
func _greens(town: Dictionary, count: int, wells: int) -> void:
	var mid: Vector3 = town.center
	for i in count:
		var want := TAU * (i + 0.35) / count
		var best: Dictionary = {}
		var score := 1e9
		for p in town.plots:
			if p.get("used", false) or p.ring < 30.0 or p.ring > 84.0 or not _free(p.at, 4.2):
				continue
			var off := absf(angle_difference(atan2(p.at.x - mid.x, p.at.z - mid.z), want)) * 40.0 + absf(p.ring - (42.0 if i % 2 else 62.0))
			if off < score:
				score = off
				best = p
		if best.is_empty():
			continue
		best.used = true
		var at: Vector3 = best.at
		var turn := Basis(Vector3.UP, best.yaw)
		_ground.paint("splat", 1, at, 3.6, 0.55, 0.6)
		if i < wells - 1:
			_well(at, town.id)
		else:
			_place("campfire", at, 0.0, town.id)
		_place("bench", at + turn * Vector3(-3.4, 0, 0.4), best.yaw + PI / 2, town.id)
		_place("lantern" if i % 2 else "planter", at + turn * Vector3(2.8, 0, 2.4), 0.0, town.id)
		site(SQUARE, at, 6.0, 8, 0.0, town.id)
		town.greens.append(at)


## Hof: Beet, Holzstapel, Fass oder Heu neben dem Haus und ein Pfad von der Tür zum nächsten Weg.
func _yard(town: Dictionary, id: int) -> void:
	if id <= 0:
		return
	var b: Object = _build.list[id]
	var k: Dictionary = _build.info[b.kind]
	var side := 1.0 if _rng.chance(0.5) else -1.0
	var what: String = _rng.pick(["garden", "garden", "garden", "woodpile", "planter", "haybale", "cart"])
	var at: Vector3 = b.at * Vector3(side * (k.w + (3.2 if what == "garden" else 1.5)), 0, _rng.between(-0.5, 1.0))
	if what == "garden" and not _build.near(at, 1.6).filter(func(o: int) -> bool: return o != id).is_empty():
		what = "planter"
		at = b.at * Vector3(side * (k.w + 1.1), 0, 1.4)
	if _build.near(at, 0.6).size() <= 1 and not _ground.is_wet(at.x, at.z) and not on_way(at, 2.6 if what == "garden" else 1.3) and not way_under(at, 0.8):
		_place(what, at, b.yaw + _rng.between(-0.2, 0.2), town.id)
	_path_from(b.at * Vector3(0, 0, k.d + 1.2), town.center)


## Pfad von einer Tür zum nächsten schon vorhandenen Weg. Weite Wege schlängeln sich und weichen Häusern aus.
func _path_from(door: Vector3, mid: Vector3) -> void:
	var from := Vector2(door.x, door.z)
	var to := Vector2(mid.x, mid.z)
	var near := from.distance_to(to)
	for p in _trodden:
		if from.distance_to(p) < near:
			near = from.distance_to(p)
			to = p
	var line := PackedVector2Array()
	if near > 14.0:
		var lay := OmgLanes.new(to, near)
		lay.free = _open_ground
		line = lay.curve(from, to, _rng)
	else:
		var bend := (to - from).orthogonal() * _rng.between(-0.12, 0.12)
		var n := maxi(int(near / 1.4), 1)
		for i in n + 1:
			line.append(from.lerp(to, float(i) / n) + bend * sin(float(i) / n * PI))
	for i in line.size():
		var q := line[i]
		if _build.near(Vector3(q.x, 0, q.y), -1.4).size() > 0:
			continue
		_ground.paint("splat", 1, Vector3(q.x, 0, q.y), 1.35, 0.62, 0.7)
		_ground.paint("cover", 0, Vector3(q.x, 0, q.y), 1.2, 0.0, 0.5)
		_clear_way(q, 1.0)
		people.mark_road(q.x, q.y, 0.5, 1)
		if i % 3 == 0:
			_trodden.append(q)

## Legt das Gassennetz des Dorfs an. Landstraßen enden am Dorfrand; innen ersetzt das Netz den Stern aus
## Straßen, der sich früher auf dem Dorfplatz traf.
func _streets(town: Dictionary, count: int, rings: int) -> void:
	var mid := Vector2(town.center.x, town.center.z)
	var net := OmgLanes.new(mid, 28.0 + rings * 9.0)
	_lanes[town.id] = net
	net.free = _open_ground
	var gates := {}
	var green := _meadow_tone(mid, net.reach)
	var e: Array = _ground.info.get("bridge", [54.4, 202.6, 78.0, 207.2])
	var span := Vector2(e[0] + e[2], e[1] + e[3]) * 0.5 if e.size() == 4 else Vector2.INF
	# Die Zufahrt zur Brücke bleibt, wie sie ist; das Dorf schließt dahinter an.
	var within := func(q: Vector2) -> bool: return q.distance_to(mid) < net.reach and q.distance_to(span) > 27.0
	for path in _ground.info.paths:
		if town.id == 0:
			_level_road(path, within, span)
		for i in path.size():
			var q := Vector2(path[i][0], path[i][1])
			var inside: bool = within.call(q)
			var last := Vector2(path[i - 1][0], path[i - 1][1]) if i > 0 else q
			if inside:
				for k in maxi(ceili(last.distance_to(q) / 1.5), 1):
					var c := q.lerp(last, k * 1.5 / maxf(last.distance_to(q), 1.5))
					_ground.paint("splat", 1, Vector3(c.x, 0, c.y), 4.6, 0.0, 0.25)
					_ground.paint("cover", 0, Vector3(c.x, 0, c.y), 3.8, green, 0.4)
			elif town.id == 0:
				# Auch zwischen den Stützpunkten: Auf dem Weg wächst weder Baum noch Gras.
				for k in maxi(ceili(last.distance_to(q) / 2.0), 1):
					var c := q.lerp(last, k * 2.0 / maxf(last.distance_to(q), 2.0))
					_clear_way(c, OmgLanes.MAIN + 0.6)
					if _ground.ground_at("splat", c.x, c.y).g > 0.3:
						_ground.paint("cover", 0, Vector3(c.x, 0, c.y), 2.4, 0.0, 0.4)
				people.mark_road(q.x, q.y, 1.0, 1)
			if i > 0 and inside != within.call(last):
				var gate := last if inside else q
				if gates.keys().all(func(o: Vector2) -> bool: return o.distance_to(gate) > 7.0):
					gates[gate] = (q - last).normalized() if inside else (last - q).normalized()
	net.grow(gates, 120.0 + count * 3.3, _rng)
	for i in net.lines.size():
		_pave(net, i)


## Ebnet die Landstraße außerhalb des Dorfs und abseits der Brücke, wo sie steil oder schräg am Hang liegt.
func _level_road(path: Array, within: Callable, bridge: Vector2) -> void:
	var line := PackedVector2Array()
	for i in path.size() + 1:
		var q := Vector2(path[i][0], path[i][1]) if i < path.size() else Vector2.INF
		if i < path.size() and not within.call(q) and q.distance_to(bridge) > 26.0 and not _ground.is_wet(q.x, q.y):
			if not line.is_empty():
				for k in range(1, 3):
					line.append(line[-1].lerp(q, 1.0 / (4 - k)))
			line.append(q)
			continue
		if line.size() > 3:
			_level(line, OmgLanes.MAIN + 0.4)
		line.clear()


## Färbt eine Gasse, räumt sie frei und meldet sie der Wegsuche.
func _pave(net: OmgLanes, i: int) -> void:
	var w: float = net.widths[i]
	_level(net.lines[i], w + 0.3)
	for k in net.lines[i].size():
		var q := net.lines[i][k]
		if _ground.is_wet(q.x, q.y):
			continue
		_ground.paint("splat", 1, Vector3(q.x, 0, q.y), w + 0.35, 0.85, 0.6)
		_ground.paint("cover", 0, Vector3(q.x, 0, q.y), w + 0.1, 0.0, 0.6)
		_clear_way(q, w)
		people.mark_road(q.x, q.y, 0.5, 1)
		_trodden.append(q)


## Ebnet einen Weg quer zur Laufrichtung, damit er am Hang nicht kippt und Treppen gerade liegen.
func _level(line: PackedVector2Array, half: float) -> void:
	var floor_ := PackedVector3Array()
	for k in line.size():
		var sum := 0.0
		for o in range(-2, 3):
			var q := line[clampi(k + o, 0, line.size() - 1)]
			sum += _ground.height(q.x, q.y)
		floor_.append(Vector3(line[k].x, sum / 5.0, line[k].y))
	_ground.grade(floor_, half)


## Nimmt weg, was auf dem Weg wächst oder liegt oder mit der Krone hineinragt.
func _clear_way(q: Vector2, w: float) -> void:
	for id: int in _flora.around(_ground.on(q.x, q.y), w + 2.2):
		var f: Dictionary = _flora.props(id)
		var far: float = w + (1.9 if f.has("wood") else (1.5 if f.has("stone") else 0.4)) * _flora.size[id]
		if Vector2(_flora.pos[id].x, _flora.pos[id].z).distance_to(q) < far:
			_flora.take(id)


## Trocken, begehbar und unbebaut: Hier darf eine Gasse verlaufen.
func _open_ground(q: Vector2) -> bool:
	return _ground.inside(q.x, q.y) and not _ground.is_wet(q.x, q.y) and _ground.normal(q.x, q.y).y > 0.84 and _build.near(Vector3(q.x, 0, q.y), 2.0).is_empty()


## Alle Wege der Welt, außen wie im Dorf: [[Linie, halbe Breite], …].
func all_ways() -> Array:
	var out := []
	for path in _ground.info.paths:
		var line := PackedVector2Array()
		for q in path:
			line.append(Vector2(q[0], q[1]))
		out.append([line, 1.9])
	for id in _lanes:
		var net: OmgLanes = _lanes[id]
		for i in net.lines.size():
			out.append([net.lines[i], net.widths[i]])
	return out


## Steile Wege bekommen Treppen, siehe OmgStairs.
func _step_ways() -> void:
	if stairs != null:
		stairs.lay(_ground, all_ways(), steppable)


## Liegt hier wirklich Weg und kein Wasser? Die Brücke hat ihre eigenen Rampen, Tempel ihre eigenen Stufen.
func steppable(x: float, z: float) -> bool:
	if _ground.ground_at("splat", x, z).g < 0.35 or _ground.is_wet(x, z):
		return false
	if _podium_key != Vector2i(_build.list.size(), _build._next):
		_podium_key = Vector2i(_build.list.size(), _build._next)
		_podiums.clear()
		for id in _build.list:
			var k: Dictionary = _build.info[_build.list[id].kind]
			if k.get("form", "") == "hall":
				var rim := 2.0 * (int(k.get("steps", 2)) - 1) + 0.45
				_podiums.append([_build.list[id].at.affine_inverse(), k.w + rim, k.d + rim])
	for p: Array in _podiums:
		var q: Vector3 = p[0] * Vector3(x, p[0].origin.y, z)
		if absf(q.x) < p[1] and absf(q.z) < p[2]:
			return false
	var e: Array = _ground.info.get("bridge", [54.4, 202.6, 78.0, 207.2])
	return e.size() < 4 or Vector2(x - (e[0] + e[2]) * 0.5, z - (e[1] + e[3]) * 0.5).length() > 18.0


## Übliche Grasdichte rund um einen Ort, um alte Wege wieder zuwachsen zu lassen.
func _meadow_tone(mid: Vector2, r: float) -> float:
	var all: Array[float] = []
	for i in 40:
		var q := mid + Vector2.from_angle(i * 2.4) * r * sqrt((i + 0.5) / 40.0)
		if _ground.ground_at("splat", q.x, q.y).g < 0.1 and not _ground.is_wet(q.x, q.y):
			all.append(_ground.ground_at("cover", q.x, q.y).r)
	all.sort()
	return all[all.size() / 2] if not all.is_empty() else 0.6


## Verläuft in diesem Abstand ein Weg oder eine Gasse?
func on_way(at: Vector3, r: float) -> bool:
	for id in _lanes:
		var net: OmgLanes = _lanes[id]
		if net.mid.distance_to(Vector2(at.x, at.z)) < net.reach + 12.0 and net.distance(Vector2(at.x, at.z), r + 0.1) < r:
			return true
	return _ground.ground_at("splat", at.x, at.z).g > 0.5


## Führt irgendwo in diesem Kreis ein Weg hindurch? Darauf darf nichts gebaut, gepflanzt oder abgestellt werden.
func way_under(at: Vector3, r: float) -> bool:
	if on_way(at, r):
		return true
	for ring in range(1, ceili(r / 1.6) + 1):
		var far := minf(ring * 1.6, r)
		var n := maxi(int(far * TAU / 2.2), 6)
		for i in n:
			if _ground.ground_at("splat", at.x + cos(i * TAU / n) * far, at.z + sin(i * TAU / n) * far).g > 0.6:
				return true
	return false


## Dreht einen Gegenstand um den Platz, bis er keiner Gasse im Weg steht: [Abstand zur Mitte, Drehung].
func _aside(mid: Vector3, off: Vector3, r := 1.7) -> Array:
	for k in 24:
		var turn := (k + 1) / 2 * 0.13 * (1.0 if k % 2 else -1.0)
		var to := off.rotated(Vector3.UP, turn)
		var net: OmgLanes = _lanes.get(town_at(mid).get("id", 0))
		if net == null or net.distance(Vector2(mid.x + to.x, mid.z + to.z), r + 0.1) >= r:
			return [to, turn]
	return [off, 0.0]


## Das Dorf wächst: neue Gassen mit neuen Bauplätzen, sobald die alten vergeben sind.
func _extend(town: Dictionary) -> bool:
	var net: OmgLanes = _lanes.get(town.id)
	if net == null or net.reach > 125.0:
		return false
	net.reach += 7.0
	net.free = _open_ground
	var fresh := net.extend(net.length() + 70.0, _rng)
	for i in fresh:
		_pave(net, i)
		for p in net.lots(i, _rng):
			p.at = _ground.on(p.at.x, p.at.y)
			town.plots.append(p)
	town.plots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.get("rank", a.ring) < b.get("rank", b.ring))
	_step_ways()
	return not fresh.is_empty()

## Ebener, freier Platz im Umkreis.
func _flat(mid: Vector3, near_: float, far: float, r: float) -> Vector3:
	var best := mid + Vector3(near_, 0, 0)
	var low := 1e9
	for i in 220:
		var a := _rng.f() * TAU
		var d := _rng.between(near_, far)
		var at := _ground.on(mid.x + cos(a) * d, mid.z + sin(a) * d) as Vector3
		if not _ground.inside(at.x, at.z) or not _build.near(at, r).is_empty() or way_under(at, r):
			continue
		var lo := 1e9
		var hi := -1e9
		var wet := false
		for k in 12:
			var q := at + Vector3(cos(k * TAU / 12), 0, sin(k * TAU / 12)) * r
			wet = wet or _ground.is_wet(q.x, q.z)
			lo = minf(lo, _ground.height(q.x, q.z))
			hi = maxf(hi, _ground.height(q.x, q.z))
		var score := (hi - lo) * 10.0 + d * 0.12
		if not wet and score < low:
			low = score
			best = at
	return best


func _settle_people(count: int, town: Dictionary) -> void:
	var made := 0
	var family := 0
	for h in town.homes:
		var b: Object = _build.list[h]
		var cap := int(_build.info[b.kind].cap)
		var at: Vector3 = b.at.origin
		var name_: int = OmgFolks.family(town.folk, family)
		family += 1
		var n := mini(cap - 1, count - made)
		var where: int = town.id
		if n <= 0:
			break
		var pa: int = people.add(where, at.x, at.z, _rng.between(23, 46), 0, _rng.below(64), name_)
		people.set_home(pa, h)
		made += 1
		if n > 1:
			var ma: int = people.add(where, at.x, at.z, _rng.between(21, 41), 1, _rng.below(64), name_)
			people.set_home(ma, h)
			people.marry(pa, ma)
			made += 1
			for c in n - 2:
				var age := _rng.between(1, 17) if c < 3 else _rng.between(52, 70)
				var kid: int = people.add(where, at.x, at.z, age, _rng.below(2), _rng.below(64), name_)
				people.set_home(kid, h)
				if age < 20:
					people.kin(kid, ma, pa)
				made += 1


func _place(kind: String, at: Vector3, yaw: float, town := 0) -> int:
	return _build.raise(kind, _ground.on(at.x, at.z), yaw, {"style": "decor", "town": town})


## Bauplätze zu beiden Seiten der Gassen, von der Dorfmitte nach außen.
func _find_plots(town: Dictionary) -> void:
	var net: OmgLanes = _lanes[town.id]
	for i in net.lines.size():
		for p in net.lots(i, _rng):
			p.at = _ground.on(p.at.x, p.at.y)
			town.plots.append(p)
	town.plots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank < b.rank)

## Freier Bauplatz, von der Dorfmitte nach außen gesucht. `edge` nimmt den Rand des bewohnten Dorfs.
func _take_plot(town: Dictionary, size: float, edge := false, again := true) -> Dictionary:
	var plots: Array = town.plots
	if edge:
		var rim := 24.0
		for h in town.homes:
			if _build.list.has(h):
				rim = maxf(rim, _build.list[h].at.origin.distance_to(town.center))
		plots = plots.duplicate()
		plots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.at.distance_to(town.center) - rim - 8.0) < absf(b.at.distance_to(town.center) - rim - 8.0))
	var taken := _occupied(size * 0.8)
	for p in plots:
		if p.get("used", false):
			continue
		var full := false
		for b: Vector3 in taken.get(Vector2i(floori(p.at.x / 12.0), floori(p.at.z / 12.0)), []):
			full = full or Vector2(b.x - p.at.x, b.y - p.at.z).length() < b.z
		if not full and _free(p.at, size):
			p.used = true
			return p
	if again and _extend(town):
		return _take_plot(town, size, edge, false)
	return {}


## Gebäude nach Kacheln von 12 m, damit die Platzsuche nicht für jeden Bauplatz alle durchgeht: x, z, Sperrkreis.
func _occupied(r: float) -> Dictionary:
	var out := {}
	for id in _build.list:
		var b: Object = _build.list[id]
		var at := Vector3(b.at.origin.x, b.at.origin.z, r + b.radius)
		for x in range(floori((at.x - at.z) / 12.0), floori((at.x + at.z) / 12.0) + 1):
			for z in range(floori((at.y - at.z) / 12.0), floori((at.y + at.z) / 12.0) + 1):
				var key := Vector2i(x, z)
				if not out.has(key):
					out[key] = []
				out[key].append(at)
	return out


func _free(at: Vector3, r: float) -> bool:
	var lo := 1e9
	var hi := -1e9
	for i in 13:
		var q := at if i == 0 else at + Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12)) * r
		if _ground.is_wet(q.x, q.z) or _ground.water(q.x, q.z) > 0.1 or _ground.ground_at("splat", q.x, q.z).g > 0.45 or _ground.ground_at("cover", q.x, q.z).b > 0.3:
			return false
		var h: float = _ground.height(q.x, q.z)
		lo = minf(lo, h)
		hi = maxf(hi, h)
	if hi - lo > r * 0.62 or lo < 1.5:
		return false
	if way_under(at, r * 0.72):
		return false
	for id in _build.near(at, r * 0.8):
		return false
	var finds := Omg.mod("finds")
	return finds == null or not finds.near(at, r)


func _raise_at(town: Dictionary, plot: Dictionary, kind: String, done := true) -> int:
	return _raise(plot.at, plot.yaw, kind, town.style if _rng.f() < 0.7 else town.rough, town.id, done) if not plot.is_empty() else 0


## Errichtet ein Gebäude auf vorbereitetem Grund; `done` falsch legt nur die Baustelle an.
func _raise(at: Vector3, yaw: float, kind: String, style: String, town: int, done := true) -> int:
	var k: Dictionary = _build.info[kind]
	var r: float = maxf(maxf(k.w, k.get("d", 1)) + 0.6, float(k.get("room", 0.0)))
	var top := -1e9
	for i in 9:
		var q := at if i == 0 else at + Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * r * 0.85
		top = maxf(top, _ground.height(q.x, q.z))
	# Baugrund abflachen und Bewuchs räumen
	_ground.flatten(at, r, top - 0.25, 5.0)
	var wide := r + maxf(float(k.get("steps", 1)) - 1.0, 0.0) * 2.0      # Stufen ragen über den Grundriss hinaus
	for id in _flora.around(at, wide + 1.8):
		_flora.take(id)
	_ground.paint("cover", 0, at, wide + 1.5, 0.0, 0.3)
	_ground.paint("splat", 1, at + Vector3(sin(yaw), 0, cos(yaw)) * (r + 1.0), 2.6, 0.7)
	# Höfe und Plätze liegen ebenerdig, Häuser auf einem Sockel.
	at.y = top - 0.21 if k.get("open", false) else top + 0.12
	var id: int = _build.raise(kind, at, yaw, {"style": style, "town": town, "done": done})
	if not k.get("open", false):
		people.mark_block(at.x, at.z, r * 0.72, 1)
	var role: int = ROLE.get(k.get("role", ""), 0)
	if done and (role or k.has("yard")):
		_open(id)
	elif not done:
		_projects[id] = float(k.work)
		people.set_site(FIXING + id, REPAIR, at.x, at.z, r + 1.5, 6, float(k.work), town)
	return id


## Nimmt ein fertiges Gebäude in Betrieb.
func _open(id: int) -> void:
	var b: Object = _build.list[id]
	var k: Dictionary = Omg.mod("works").stages.facts(b.kind, b.level) if Omg.mod("works") != null else _build.info[b.kind]
	var role: int = ROLE.get(k.get("role", ""), 0)
	if role == 0 and not k.has("yard"):
		return
	_solid(b)
	if k.has("yard"):
		# Gelebt wird davor oder auf dem Hof; das Haus selbst ist nur im Weg.
		var out: Vector3 = b.at * Vector3(0, 0, k.yard[0])
		if role:
			people.set_site(id, role, out.x, out.z, k.yard[1], int(k.get("cap", 5)), 1.0, b.town)
		if not k.get("open", false):
			people.set_site(OmgWorks.BODY + id, 13, b.at.origin.x, b.at.origin.z, maxf(k.w, k.d) / 0.82, 0, 0.0, b.town)
		return
	var r: float = maxf(k.w, k.get("d", 1)) + 0.8
	people.set_site(id, role, b.at.origin.x, b.at.origin.z, r if role != TEMPLE else r + 5.0, int(k.get("cap", 5)), 1.0, b.town)
	people.face_site(id, b.yaw)
	var t := town(b.town)
	if role == HOME and not t.is_empty() and not id in t.homes:
		t.homes.append(id)


## Ein Brunnen mitten auf dem Platz: Leute gehen außen herum.
func _solid(b: Object) -> void:
	var k: Dictionary = _build.info[b.kind]
	if k.has("solid") and b.done and people.has_site(OmgWorks.BODY + b.id) == 0:
		people.set_site(OmgWorks.BODY + b.id, 13, b.at.origin.x, b.at.origin.z, float(k.solid) / 0.82, 0, 0.0, b.town)


func _make_fields(town: Dictionary, spec: Dictionary) -> void:
	var spots: Array[Vector3] = []
	if spec.has("fields"):
		var mid: Vector3 = _ground.place(spec.fields)
		for i in (3 if int(Omg.world.get("people", 200)) < 60 else 7):
			spots.append(_ground.on(mid.x + (i % 3 - 1) * 27.0 + _rng.between(-2, 2), mid.z + (i / 3 - 1) * 25.0 + _rng.between(-2, 2)))
	else:
		for i in 3:
			var at := _flat(town.center, 38.0 + i * 8.0, 105.0, 9.0)
			if spots.all(func(o: Vector3) -> bool: return o.distance_to(at) > 24.0):
				spots.append(at)
	for at in spots:
		if _ground.is_wet(at.x, at.z) or _ground.ground_at("splat", at.x, at.z).g > 0.5:
			continue
		make_field(at, town.id)


## Legt ein Feld an: Acker, keine Pflanzen, Arbeitsplätze für Bauern.
func make_field(at: Vector3, town: int) -> int:
	for a in range(-10, 11):
		for b in range(-8, 9):
			var q := at + Vector3(a, 0, b)
			if _ground.ground_at("splat", q.x, q.z).g < 0.3 and not _ground.is_wet(q.x, q.z):
				_ground.paint("cover", 2, q, 1.4, 1.0, 0.6)
	for id in _flora.around(at, 14.0):
		_flora.take(id)
	var s := site(FIELD, at, 9.0, 8, 1.0, town)
	fields.append({"at": at, "site": s, "town": town})
	crops.fit(fields[-1])
	return s


## Liegt kein Fluss zwischen zwei Orten?
func _same_bank(a: Vector3, b: Vector3) -> bool:
	var line := Vector2(b.x - a.x, b.z - a.z)
	var river: Array = _ground.info.river
	for i in range(0, river.size(), 3):
		var p := Vector2(river[i][0] - a.x, river[i][1] - a.z)
		var t := clampf(p.dot(line) / maxf(line.length_squared(), 1.0), 0.0, 1.0)
		if p.distance_to(line * t) < river[i][3] + 3.5:
			return false
	return true


func _densest(mid: Vector3, near_: float, far: float, what: String) -> Vector3:
	var best := mid + Vector3(near_, 0, 0)
	var most := -1e9
	for i in 160:
		var a := _rng.f() * TAU
		var r := _rng.between(near_, far)
		var at := _ground.on(mid.x + cos(a) * r, mid.z + sin(a) * r) as Vector3
		var n := (_flora.around(at, 24.0, what) as PackedInt32Array).size() - r * (0.12 if what == "wood" else 0.03)
		if n > most and _ground.inside(at.x, at.z) and not _ground.is_wet(at.x, at.z) and people.passable(at.x, at.z) > 0 and _same_bank(mid, at):
			most = n
			best = at
	return best


func _bridge() -> void:
	var e: Array = _ground.info.get("bridge", [54.4, 202.6, 78.0, 207.2])
	if e.size() < 4:
		return
	var a := Vector3(e[0], 0, e[1])
	var b := Vector3(e[2], 0, e[3])
	var way := b - a
	var at := (a + b) * 0.5
	var level := maxf(_ground.height(a.x, a.z), _ground.height(b.x, b.z)) + 0.15
	at.y = level
	var yaw := atan2(-way.z, way.x)
	_build.raise("bridge", at, yaw, {"style": "timber", "town": 0})
	var u := way.normalized()
	for end in [a - u * 2.2, b + u * 2.2]:
		_ground.flatten(end, 2.0, level - 0.08, 6.0)
	_treads()
	_approach()


## Führt an beiden Ufern einen Weg gerade auf die Planken. Neue Inseln bringen ihn vom Generator mit;
## die feste Insel, ältere Welten und alte Spielstände bekommen ihn hier.
func _approach() -> void:
	var e: Array = _ground.info.get("bridge", [54.4, 202.6, 78.0, 207.2])
	_heads = true
	if e.size() < 4:
		return
	var ends := [Vector2(e[0], e[1]), Vector2(e[2], e[3])]
	var mid: Vector2 = (ends[0] + ends[1]) * 0.5
	for k in 2:
		var head: Vector2 = ends[k]
		var out := (head - mid).normalized()
		if [2.0, 5.0, 8.0, 11.0].all(func(d: float) -> bool: return _ground.ground_at("splat", head.x + out.x * d, head.y + out.y * d).g > 0.35):
			continue
		var line := _join(head, out, mid)
		_unpaint(head, out, line)
		for i in line.size():
			var q := line[i]
			# Ein Pfad ins Grüne läuft zum Ende hin aus.
			var full := 0.85 if line[-1] != Vector2.INF else 0.85 * smoothstep(line.size() - 1.0, line.size() * 0.5, i)
			if q == Vector2.INF or _ground.is_wet(q.x, q.y):
				continue
			_ground.paint("splat", 1, Vector3(q.x, 0, q.y), 2.3, full, 0.6)
			_ground.paint("cover", 0, Vector3(q.x, 0, q.y), 2.0, 0.0, 0.6)
			people.mark_road(q.x, q.y, 1.0, 1)
			for id in _flora.around(_ground.on(q.x, q.y), 1.8):
				_flora.take(id)


## Linie vom Brückenkopf zum nächsten Weg am selben Ufer. Gibt es dort keinen, geht es geradeaus
## ins Land; dann steht als letzter Punkt INF.
func _join(head: Vector2, out: Vector2, mid: Vector2) -> PackedVector2Array:
	var goal := Vector2.INF
	var low := 1e9
	for path in _ground.info.paths:
		for p in path:
			var q := Vector2(p[0], p[1])
			var d := (q - head - out * 18.0).length()
			if (q - head).dot(out) > 11.0 and d < low and not _lanes.values().any(func(l: OmgLanes) -> bool: return l.mid.distance_to(q) < l.reach):
				low = d
				goal = q
	var knots := PackedVector2Array([head - out, head + out * 4.0, head + out * 9.0])
	if low < 28.0:
		knots.append(goal)
	else:
		var way := PackedFloat32Array()
		if goal != Vector2.INF:
			way = people.route(head.x + out.x * 9.0, head.y + out.y * 9.0, goal.x, goal.y)
		var there := way.size() > 3
		for i in range(0, way.size(), 2):
			there = there and Vector2(way[i], way[i + 1]).distance_to(mid) > 12.0
		if there:
			for i in range(4, way.size() - 4, 6):
				knots.append(Vector2(way[i], way[i + 1]))
			knots.append(goal)
		else:
			knots.append(head + out * 30.0)
			goal = Vector2.INF
	# Ecken dreimal abschneiden ergibt einen weichen Bogen.
	for turn in 3:
		var soft := PackedVector2Array([knots[0]])
		for i in knots.size() - 1:
			soft.append(knots[i].lerp(knots[i + 1], 0.25))
			soft.append(knots[i].lerp(knots[i + 1], 0.75))
		soft.append(knots[-1])
		knots = soft
	var line := PackedVector2Array([knots[0]])
	for i in knots.size() - 1:
		var n := maxi(ceili(knots[i].distance_to(knots[i + 1]) / 1.2), 1)
		for j in n:
			line.append(knots[i].lerp(knots[i + 1], (j + 1.0) / n))
	if goal == Vector2.INF:
		line.append(goal)
	return line


## Ein alter Weg, der schräg neben den Planken ins Wasser lief, wächst zu, wo der neue ihn ersetzt.
func _unpaint(head: Vector2, out: Vector2, line: PackedVector2Array) -> void:
	var side: Vector2 = head + out * 6.0 + out.orthogonal() * 11.0
	var green: float = maxf(_ground.ground_at("cover", side.x, side.y).r, 0.5)
	for path in _ground.info.paths:
		for p in path:
			var q := Vector2(p[0], p[1])
			var along := (q - head).dot(out)
			if along < -12.5 or along > 14.0 or q.distance_to(head) > 16.0:
				continue
			_ground.paint("splat", 1, Vector3(q.x, 0, q.y), 4.0, 0.0, 0.4)
			_ground.paint("cover", 0, Vector3(q.x, 0, q.y), 3.0, green, 0.5)


# ---------------------------------------------------------------- Laufend

func sim_tick(dt: float) -> void:
	if _flora.fresh_rocks:
		_sweep_rocks()
	var cam := get_viewport().get_camera_3d() if not Omg.is_headless() else null
	if Omg.shared:
		# Im Netz rechnet jeder alle Bewohner gleich genau, egal wohin er schaut.
		people.set_focus(0.0, 0.0, 1e6)
	elif cam != null:
		people.set_focus(cam.global_position.x, cam.global_position.z, clampf(cam.global_position.y * 1.5, 220.0, 700.0))
	if _tide != _ground.tide:
		_flow()
	if not _worn.is_empty():
		_treads()
	if _sky != null:
		people.set_season(_sky.along(_sky.HARVEST), _sky.along(_sky.COLD), _sky.along(_sky.FUEL))
	people.run(dt)
	trails.tick()
	if Omg.tick % 200 == 100 and Omg.tick > 600:
		_meet()
	var ev: PackedInt32Array = people.take_events()
	for i in range(0, ev.size(), 4):
		_event(ev[i], ev[i + 1], ev[i + 2], ev[i + 3])
	if Omg.tick % 10 == 3:
		_watch_sites()
	if Omg.tick % 10 == 7:
		crops.tick(_sky)
	if Omg.tick % 100 == 40:
		_plan_ahead()
		herd.tick()


func _event(kind: int, a: int, b: int, c: int) -> void:
	match kind:
		1:
			born.emit(a)
			Omg.events.send("person_born", {"id": a})
		2, 8:
			died.emit(a, c & 255)
			Omg.events.send("person_died", {"id": a, "cause": c & 255})
		3:
			Omg.events.send("wedding", {"a": a, "b": b})
		4:
			Omg.events.send("friends", {"a": a, "b": b})
		5:
			Omg.events.send("quarrel", {"a": a, "b": b})
		11:
			var p := person(a)
			if not p.is_empty():
				Omg.events.send("assault", {"who": a, "town": c, "pos": p.pos})
		6:
			legend.emit(a, b, c)
			Omg.events.send("legend", {"event": a, "kind": b, "knowers": c})


## Stufen und Höfe, auf denen man steht: die Oberkanten aller Fundamente, die über dem Boden liegen.
## Bei Brücken sind es die Planken. Fehlt eine, führt kein Weg mehr hinüber, bis sie geflickt ist.
func _treads() -> void:
	for id in _worn:
		var out := PackedFloat32Array()
		var deck := PackedFloat32Array()
		var b: Object = _build.list.get(id)
		if b != null:
			var bridge: bool = b.kind == "bridge"
			if bridge and b.pieces.all(func(p: Object) -> bool: return p.whole or not p.type.ends_with("_floor")):
				var along: Vector3 = b.at.basis.x.normalized() * _build.info.bridge.w
				deck = PackedFloat32Array([b.at.origin.x - along.x, b.at.origin.z - along.z, b.at.origin.x + along.x, b.at.origin.z + along.z, 1.9])
			for p in b.pieces:
				if p.type == "decor_pier" and p.whole:
					# Der Steg eines Hafens: Planken zum Stehen und ein Weg hinaus aufs Wasser.
					var a: Vector3 = p.xf * Vector3(0, 0.6, -0.4)
					var e: Vector3 = p.xf * Vector3(0, 0.6, 11.0)
					out.append_array([(a.x + e.x) * 0.5, (a.z + e.z) * 0.5, p.xf.basis.get_euler().y, 1.27, 5.6, a.y])
					deck = PackedFloat32Array([a.x, a.z, e.x, e.z, 1.1])
				if not p.whole or not p.type.ends_with("_floor" if bridge else "_found"):
					continue
				var box: AABB = _build.box(p.type)
				var at: Vector3 = p.xf * Vector3(box.get_center().x, box.end.y, box.get_center().z)
				if at.y > _ground.height(at.x, at.z) + 0.06:
					out.append_array([at.x, at.z, p.xf.basis.get_euler().y, box.size.x * 0.5, box.size.z * 0.5, at.y])
		people.set_slabs(id, out)
		people.set_deck(id, deck)
	_worn.clear()


## Baustellen fortschreiben, Holzeinschlag sichtbar machen.
func _watch_sites() -> void:
	for id in _projects.keys():
		if not _build.list.has(id):
			_projects.erase(id)
			people.remove_site(FIXING + id)
			continue
		var left: float = people.site_work(FIXING + id)
		_build.build_to(id, 1.0 - maxf(left, 0.0) / _projects[id])
	for t in towns:
		var have: PackedFloat32Array = people.stock(t.id)
		if have[1] > t.wood_seen + 9.0 and t.has("forest"):
			t.wood_seen = have[1]
			var trees: PackedInt32Array = _flora.around(t.forest, 24.0, "wood")
			if trees.size() > 0:
				var n: int = _rng.pick(Array(trees))
				var gone: Dictionary = _flora.take(n)
				_flora.plant(gone.kind, gone.xform.origin, gone.size, 0.08, _rng.f() * TAU)
		elif have[1] < t.wood_seen:
			t.wood_seen = have[1]
		# Ein Brocken wird zerlegt, dafür bricht aus der Wand ein neuer.
		if have[2] > t.stone_seen + 9.0 and t.has("quarry"):
			t.stone_seen = have[2]
			for n in _flora.around(t.quarry, 11.0, "stone"):
				if _flora.kinds[_flora.kind[n]] == "rock_m":
					_flora.take(n)
					var a := _rng.f() * TAU
					_flora.plant("rock_m", t.quarry + Vector3(cos(a), 0, sin(a)) * _rng.between(6.5, 8.8), _rng.between(0.7, 1.1), 1.0, _rng.f() * TAU)
					break
		elif have[2] < t.stone_seen:
			t.stone_seen = have[2]
	stock.refresh()


## Laufende Baustellen eines Dorfs.
func busy(town: int) -> int:
	var n := 0
	for id in _projects:
		n += int(_build.list.has(id) and _build.list[id].town == town and not _build.list[id].done)
	return n


## Holz, das ein Dorf bis zum Frühling noch zum Heizen braucht; es wird nicht verbaut.
func firewood(town_id: int) -> float:
	var warm: float = Omg.mod("wild").hunters.warm(town_id) if Omg.mod("wild") != null else 0.0
	return people.summary(town_id)[0] * _sky.along(_sky.FUEL) * (1.0 - 0.35 * warm) if _sky != null else 0.0


## Neubau, sobald Wohnraum knapp wird und Vorräte reichen.
func _plan_ahead() -> void:
	for t in towns:
		if busy(t.id) >= 2 + int(t.get("govern", 0)):
			continue
		var room := 0
		for h in t.homes:
			if _build.list.has(h):
				room += int(_build.info[_build.list[h].kind].cap)
		var have: PackedFloat32Array = people.stock(t.id)
		var folk: float = people.summary(t.id)[0]
		if folk > room * 0.88 and have[1] > 20.0 + firewood(t.id) and have[2] > 8.0:
			var kind: String = _rng.pick(["house", "cottage", "house", "hut"])
			var plot := _take_plot(t, 5.0)
			if not plot.is_empty():
				grown.emit(t.id, _raise_at(t, plot, kind, false))


func _on_building(id: int) -> void:
	var b: Object = _build.list.get(id)
	if b == null or b.town < 0:
		return
	var work: float = _build.open_work(id)
	_projects[id] = maxf(work / maxf(1.0 - _build.whole(id), 0.001), 1.0)
	people.set_site(FIXING + id, REPAIR, b.at.origin.x, b.at.origin.z, b.radius + 1.0, 6, work, b.town)
	if _build.sound(id) < 0.45:
		people.remove_site(id)



## Fremde Hilfe auf einer Baustelle, etwa durch eine Kreatur.
func help_build(id: int, amount: float) -> bool:
	var b: Object = _build.list.get(id)
	var left: float = people.site_work(FIXING + id) if b != null and _projects.has(id) else 0.0
	if left <= 0.0:
		return false
	people.set_site(FIXING + id, REPAIR, b.at.origin.x, b.at.origin.z, b.radius + 1.0, 6, maxf(left - amount, 0.0), b.town)
	return true


func _on_finished(id: int) -> void:
	_projects.erase(id)
	people.remove_site(FIXING + id)
	_open(id)


## Hebt einen Bewohner aus der Welt; er wird zum losen Körper.
func lift(id: int) -> OmgThing:
	var p := person(id)
	if p.is_empty() or not people.hold(id):
		return null
	return _things.make("person", {"id": id, "harm": 0.0}, Transform3D(Basis.IDENTITY, p.pos + Vector3.UP * 0.1))


func _loose(d: Dictionary) -> Dictionary:
	var s := CapsuleShape3D.new()
	s.radius = 0.28
	s.height = 1.7
	return {"shapes": [[s, Transform3D(Basis.IDENTITY, Vector3(0, 0.88, 0))]], "mass": 75.0, "volume": 0.085, "hard": 0.4, "view": figure(int(d.id), 13), "layer": 8}


func _bump(t: OmgThing, speed: float) -> void:
	if t.kind == "person":
		t.data.harm = float(t.data.harm) + clampf((speed - 7.0) / 16.0, 0.0, 1.2)


func _on_rest(t: OmgThing) -> void:
	if t.kind == "person":
		put(t)
	elif t.data.has("kind") or t.kind in ["goods", "beast"]:
		var at := store_near(t.global_position)
		if at >= 0:
			give(t, at)


## Setzt einen fliegenden oder gehaltenen Bewohner wieder in die Welt.
func put(t: OmgThing) -> void:
	var p := t.global_position
	var harm: float = t.data.harm
	if _ground.water(p.x, p.z) > _ground.height(p.x, p.z) + 1.2:
		harm += 0.25
	people.release(int(t.data.id), p.x, p.z, harm, clampf(harm * 2.0 + 0.2, 0.0, 1.0))
	_things.remove(t)


## Dorf, dessen Lager gleich nebenan steht, sonst -1.
func store_near(at: Vector3, reach := 12.0) -> int:
	for t in towns:
		if _build.list.has(t.store) and _build.list[t.store].at.origin.distance_to(at) < reach:
			return t.id
	return -1


## Nimmt Holz, Stein oder Nahrung ins Lager eines Dorfs auf.
func give(t: OmgThing, town := 0) -> void:
	if t.kind == "goods":
		_got(RES[int(t.data.res)], int(t.data.res), float(t.data.amount), t.global_position, town)
	elif t.kind == "beast":
		_got("food", 0, Omg.mod("wild").hunters.dress(t.data, town), t.global_position, town)
	else:
		var k: Dictionary = _flora.info[t.data.kind]
		var s: float = t.data.size
		for e in [["food", 0, 3.0], ["wood", 1, 1.0], ["stone", 2, 1.0]]:
			if k.has(e[0]):
				_got(e[0], e[1], k[e[0]] * s * s * e[2], t.global_position, town)
	# Waren aus dem eigenen Lager umzuräumen beeindruckt niemanden.
	if t.kind != "goods" or int(t.data.get("from", -1)) != town:
		deed("gift", t.global_position, 45.0, 0.6, 0.6, 0.4)
	_things.remove(t)


func _got(what: String, res: int, n: float, at: Vector3, town: int) -> void:
	people.add_stock(town, res, n)
	Omg.events.send("gift", {"what": what, "amount": n, "pos": at})


func _on_hit(t: OmgThing, _other: RID, at: Vector3, energy: float) -> void:
	if t.kind == "person":
		_bump(t, sqrt(energy / (0.0005 * t.mass * t.hard)))
		return
	if energy < 1.5:
		return
	var hurt: PackedInt32Array = people.impact(at.x, at.z, clampf(0.9 + pow(energy, 0.33) * 0.35, 1.0, 5.0), clampf(energy * 0.03, 0.05, 1.5))
	if hurt.size() > 0:
		deed("wrath", at, 40.0, -0.7, 0.8, 0.5)


## Bewohner sehen eine Tat. valence -1..1, strength und awe 0..1. Liefert die Zahl der Zeugen.
func deed(kind: String, at: Vector3, r: float, valence: float, strength: float, awe: float, god := 0) -> int:
	# Taten eines fremden Gottes beeindrucken, stärken aber nicht den Glauben an den eigenen.
	var t := town_at(at, 140.0)
	if not t.is_empty() and god == 0:
		# Was dem einen Volk gefällt, ist dem anderen zu grell oder zu nass.
		valence = OmgFolks.of(t).feel.get(kind, valence)
	var n: int = people.witness(DEEDS.get(kind, 0), at.x, at.z, r, valence, strength, awe if t.is_empty() or t.god == god else awe * 0.2)
	Omg.events.send("deed", {"kind": kind, "pos": at, "seen": n, "valence": valence, "god": god})
	return n


# ---------------------------------------------------------------- Auskunft

func full_name(id: int) -> String:
	var i: PackedInt32Array = people.info_i(id)
	if i.size() == 0:
		return ""
	var own: Dictionary = OmgFolks.info[OmgFolks.of_family(i[1])]
	var book: Dictionary = own if own.has("family") else names
	var first: Array = book.f if i[2] else book.m
	return "%s %s" % [first[i[0] % first.size()], book.family[i[1] % OmgFolks.SPAN % book.family.size()]]


## Neue Bürger ziehen ins eigene Dorf; die letzten `kids` von ihnen sind Kinder. Liefert ihre Nummern.
func join(n: int, kids: int) -> Array[int]:
	var t: Dictionary = towns[0]
	var rng := OmgRng.new(Omg.tick * 31 + int(Omg.world.seed))
	var family := OmgFolks.family(t.get("folk", "vale"), rng.below(64))
	var ids: Array[int] = []
	for i in n:
		var age := rng.between(4.0, 12.0) if i >= n - kids else rng.between(20.0, 36.0)
		ids.append(people.add(t.id, t.center.x + 6.0 + i, t.center.z + 6.0, age, i % 2, rng.below(64), family))
	if n - kids > 1:
		people.marry(ids[0], ids[1])
	for i in range(n - kids, n):
		people.kin(ids[i], ids[0], ids[mini(1, n - kids - 1)])
	return ids


## Lesbare Angaben zu einem Bewohner.
func person(id: int) -> Dictionary:
	var i: PackedInt32Array = people.info_i(id)
	var f: PackedFloat32Array = people.info_f(id)
	if i.size() == 0:
		return {}
	return {"id": id, "name": full_name(id), "female": i[2] == 1, "folk": OmgFolks.of_family(i[1]), "job": i[3], "act": i[4], "partner": i[5], "mother": i[6], "father": i[7], "home": i[8], "town": i[10], "pos": Vector3(f[0], f[1], f[2]), "age": f[3], "hunger": f[4], "energy": f[5], "social": f[6], "health": f[7], "mood": f[8], "love": f[9], "fear": f[10], "belief": f[11], "traits": f.slice(12, 18), "scores": f.slice(18)}


## Figur für die Hand oder den Flug, passend zum Bewohner und mit erschrockener Miene.
func figure(id: int, clip: int) -> Node3D:
	var p := person(id)
	if p.is_empty() or Omg.is_headless():
		return null
	var look: float = people.look(id)
	return OmgCrowd.single(2 if p.age < 14 else int(p.female), Color(clip, 0.0, look, p.job + (0.5 if p.age > 58 else 0.0) + (0.25 if p.folk == "mist" else 0.0) + 2.0 / 32.0), 0.52 + 0.42 * p.age / 14 if p.age < 14 else 1.0)


func _process(_delta: float) -> void:
	if crowd == null or people == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		people.set_alpha(clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0))
		crowd.show_(people, cam.global_position, cam.global_position.y - _ground.height(cam.global_position.x, cam.global_position.z))


func save_state() -> Dictionary:
	return {"people": people.save(), "towns": towns, "fields": fields, "projects": _projects, "sites": _site_no, "rng": _rng.state, "trodden": _trodden, "ways": people.ways().compress(FileAccess.COMPRESSION_ZSTD), "heads": _heads, "lanes": _pack_lanes(), "trails": trails.save(), "herd": herd.gone}


func _pack_lanes() -> Dictionary:
	var out := {}
	for id in _lanes:
		out[id] = _lanes[id].pack()
	return out


func load_state(s: Dictionary) -> void:
	people.set_ways((s.ways as PackedByteArray).decompress(256 * 256 * 2, FileAccess.COMPRESSION_ZSTD))
	people.load(s.people)
	trails.load_(s.get("trails", {}))
	herd.gone = s.get("herd", {})
	herd.stamp += 1
	# Ältere Stände kennen manche Angaben noch nicht; dann gelten die der frisch angelegten Dörfer.
	_trodden = s.get("trodden", _trodden)
	_lanes.clear()
	var lanes: Dictionary = s.get("lanes", {})
	for id in lanes:
		_lanes[id] = OmgLanes.unpack(lanes[id])
	var fresh: Dictionary = {}
	for t in towns:
		fresh[t.id] = t
	towns.assign(s.towns)
	for t in towns:
		for k in fresh.get(t.id, {}):
			if not t.has(k):
				t[k] = fresh[t.id][k]
	fields.assign(s.fields)
	for f in fields:
		crops.fit(f)
	_projects = s.projects
	_site_no = s.sites
	_rng.state = s.rng
	for b in _build.list.values():
		_solid(b)
	# Ein Stand von früher bekommt seine Brückenzufahrten einmal nachgereicht.
	_heads = s.get("heads", false)
	if not _heads:
		_approach()
	_step_ways()


## Hinweise in der Welt: Brände in eigenen Dörfern, je Dorf einer am stärksten Feuer, siehe OmgAlerts.
func alerts() -> Array:
	var worst: Dictionary = {}
	for b in _build.list.values():
		if b.fire > 0.05:
			var w: Array = worst.get_or_add(b.town, [b, 0])
			w[1] += 1
			if b.fire > w[0].fire:
				w[0] = b
	var out: Array = []
	for id in worst:
		var t := town(id)
		if not t.is_empty() and t.god == 0:
			out.append({"id": "fire:%d" % id, "pos": worst[id][0].at.origin, "sign": "fireball", "tone": "bad", "level": 2, "text": "alerts.fire" if worst[id][1] == 1 else "alerts.fires", "args": {"town": t.name, "n": worst[id][1]}})
	return out
