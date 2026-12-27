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
const ROLE := {"home": HOME, "store": STORE, "temple": TEMPLE, "workshop": WORKSHOP}
## Kennungen eigener Stätten liegen über denen der Gebäude.
const PLACES := 100000
const FIXING := 200000
## Arten von Erlebnissen für Erinnerungen und Legenden
const DEEDS := {"miracle_heal": 1, "miracle_rain": 2, "miracle_food": 3, "wrath": 4, "throw": 5, "gift": 6, "rescue": 7, "ruin": 8, "creature_good": 9, "creature_bad": 10, "growth": 11}

var people: Object
var crowd: OmgCrowd
var names: Dictionary = {}
var towns: Array[Dictionary] = []
var fields: Array[Dictionary] = []
var _ground: OmgModule
var _build: OmgModule
var _things: OmgModule
var _flora: OmgModule
var _rng := OmgRng.new()
var _site_no := 0
var _plots: Array[Dictionary] = []
var _wood_seen := 0.0
var _projects: Dictionary = {}          ## Gebäude -> Arbeit gesamt


func setup() -> void:
	names = JSON.parse_string(FileAccess.get_file_as_string("res://modules/settlement/names.json"))
	Omg.events.define("person_born", {"id": TYPE_INT})
	Omg.events.define("person_died", {"id": TYPE_INT, "cause": TYPE_INT})
	Omg.events.define("gift", {"what": TYPE_STRING, "amount": TYPE_FLOAT, "pos": TYPE_VECTOR3})
	Omg.events.define("wedding", {"a": TYPE_INT, "b": TYPE_INT})
	Omg.events.define("legend", {"event": TYPE_INT, "kind": TYPE_INT, "knowers": TYPE_INT})
	Omg.events.define("deed", {"kind": TYPE_STRING, "pos": TYPE_VECTOR3, "seen": TYPE_INT, "valence": TYPE_FLOAT})


func world_begin(params: Dictionary) -> void:
	_ground = Omg.mod("terrain")
	_build = Omg.mod("structures")
	_things = Omg.mod("things")
	_flora = Omg.mod("flora")
	_rng = OmgRng.new(int(params.seed) + 13)
	people = ClassDB.instantiate("OmgPopulation")
	people.set_seed(int(params.seed))
	people.set_heights(_ground.n, _ground.cell, -_ground.half, _ground.heights)
	_block_water()
	_things.makers.person = _loose
	if not _ground.changed.is_connected(_on_ground):
		_things.settled.connect(_on_rest)
		_things.splash.connect(func(t: OmgThing, _at: Vector3, speed: float) -> void: _bump(t, speed * 0.5))
		_ground.changed.connect(_on_ground)
		_build.changed.connect(_on_building)
		_build.finished.connect(_on_finished)
		_build.lost.connect(func(id: int) -> void: people.remove_site(id))
		_things.hit.connect(_on_hit)


func world_ready() -> void:
	if not Omg.is_headless():
		crowd = OmgCrowd.new()
		add_child(crowd)
	if Omg.world.get("people", 200) > 0:
		found(int(Omg.world.get("people", 200)))
	var sky := Omg.mod("sky")
	people.set_clock(sky.hour if sky != null else 8.0, sky.DAY if sky != null else 480.0)


func world_end() -> void:
	if crowd != null:
		crowd.queue_free()
		crowd = null
	people = null
	towns.clear()
	fields.clear()
	_plots.clear()
	_projects.clear()
	_wood_seen = 0.0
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


func _block_water() -> void:
	for p in _ground.info.river:
		people.mark_block(p[0], p[1], p[3] + 0.5, 1)
	var l: Array = _ground.info.lake
	people.mark_block(l[0], l[2], l[3], 1)


# ---------------------------------------------------------------- Dorf gründen

func site(type: int, at: Vector3, r: float, cap: int, work := 0.0, town := 0, id := -1) -> int:
	if id < 0:
		_site_no += 1
		id = PLACES + _site_no
	people.set_site(id, type, at.x, at.z, r, cap, work, town)
	return id


## Gründet das Startdorf mit Häusern, Feldern, Tempel und Bewohnern.
func found(count: int) -> void:
	var mid: Vector3 = _ground.place("village")
	var town := {"id": 0, "name": "Morgenthal", "center": mid, "style": "timber", "homes": [], "temple": 0, "store": 0}
	towns.append(town)
	site(SQUARE, mid, 9.0, 60)
	_place("well", mid + Vector3(2.5, 0, -1.5), 0.3)
	for k in [["stall", -8.5, 3.0, 1.9], ["stall", -7.5, -5.0, 1.1], ["cart", 8.0, 6.5, 0.7], ["bench", 5.5, -4.5, 2.4], ["bench", -3.5, -6.5, 0.2], ["streetlamp", 5.0, 2.8, 0.0], ["streetlamp", -4.4, 1.2, 0.0], ["signpost", 1.0, 9.5, 0.4], ["barrel", -9.6, 0.6, 0.0], ["crate", -9.7, 1.4, 0.4], ["crate", -9.2, 1.9, 1.0], ["haybale", 9.8, 4.2, 0.6]]:
		_place(k[0], mid + Vector3(k[1], 0, k[2]), k[3])
	_find_plots(mid)
	town.store = _raise_at(_take_plot(5.6), "store")
	for i in 2:
		_raise_at(_take_plot(5.0), "workshop")
	var temple: Vector3 = _ground.place("temple")
	var to := mid - temple
	town.temple = _raise(temple, atan2(to.x, to.z), "temple", "stone")
	for k in [[-1, 1], [1, 1]]:
		_place("brazier", temple + Basis(Vector3.UP, atan2(to.x, to.z)) * Vector3(k[0] * 5.4, 0, 9.5), 0.0)
	_place("statue", temple + Basis(Vector3.UP, atan2(to.x, to.z)) * Vector3(0, 0, 13.0), atan2(to.x, to.z))
	var room := 0
	while room < count * 1.12:
		var kind: String = _rng.pick(["house", "house", "cottage", "hut", "manor"])
		var plot := _take_plot({"hut": 3.6, "house": 4.4, "cottage": 5.0, "manor": 6.0}[kind])
		if plot.is_empty():
			break
		_raise_at(plot, kind)
		room += int(_build.info[kind].cap)
	_make_fields()
	var wood := _densest(mid, 60.0, 190.0)
	site(FOREST, wood, 24.0, 40, 1.0)
	town.forest = wood
	var quarry: Vector3 = _ground.place("quarry")
	site(QUARRY, quarry, 12.0, 24, 1.0)
	town.quarry = quarry
	_bridge()
	people.add_stock(0, 0, 900.0)
	people.add_stock(0, 1, 160.0)
	people.add_stock(0, 2, 90.0)
	_settle_people(count, town)


func _settle_people(count: int, town: Dictionary) -> void:
	var made := 0
	var family := 0
	for h in town.homes:
		var b: Object = _build.list[h]
		var cap := int(_build.info[b.kind].cap)
		var at: Vector3 = b.at.origin
		var name_: int = family % names.family.size()
		family += 1
		var n := mini(cap - 1, count - made)
		if n <= 0:
			break
		var pa: int = people.add(0, at.x, at.z, _rng.between(23, 46), 0, _rng.below(64), name_)
		people.set_home(pa, h)
		made += 1
		if n > 1:
			var ma: int = people.add(0, at.x, at.z, _rng.between(21, 41), 1, _rng.below(64), name_)
			people.set_home(ma, h)
			people.marry(pa, ma)
			made += 1
			for c in n - 2:
				var age := _rng.between(1, 17) if c < 3 else _rng.between(52, 70)
				var kid: int = people.add(0, at.x, at.z, age, _rng.below(2), _rng.below(64), name_)
				people.set_home(kid, h)
				if age < 20:
					people.kin(kid, ma, pa)
				made += 1


func _place(kind: String, at: Vector3, yaw: float) -> int:
	return _build.raise(kind, _ground.on(at.x, at.z), yaw, {"style": "decor", "town": 0})


## Bauplätze: Ringe um den Dorfplatz, frei von Wegen, Wasser und Steilhang.
func _find_plots(mid: Vector3) -> void:
	for ring in [22.0, 36.0, 50.0, 64.0, 78.0, 92.0]:
		var n := int(TAU * ring / 13.5)
		for i in n:
			var a := TAU * (i + 0.5 * int(ring / 14.0)) / n + _rng.between(-0.05, 0.05)
			var r: float = ring + _rng.between(-2.0, 2.0)
			var at := _ground.on(mid.x + cos(a) * r, mid.z + sin(a) * r) as Vector3
			_plots.append({"at": at, "yaw": atan2(mid.x - at.x, mid.z - at.z) + _rng.between(-0.12, 0.12), "ring": ring})


func _take_plot(size: float) -> Dictionary:
	for p in _plots:
		if not p.get("used", false) and _free(p.at, size):
			p.used = true
			return p
	return {}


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
	for id in _build.near(at, r * 0.8):
		return false
	return true


func _raise_at(plot: Dictionary, kind: String, done := true) -> int:
	return _raise(plot.at, plot.yaw, kind, "timber" if _rng.f() < 0.7 else "wood", done) if not plot.is_empty() else 0


func _raise(at: Vector3, yaw: float, kind: String, style: String, done := true) -> int:
	var k: Dictionary = _build.info[kind]
	var r: float = maxf(k.w, k.get("d", 1)) * 1.0 + 0.6
	var top := -1e9
	for i in 9:
		var q := at if i == 0 else at + Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * r * 0.85
		top = maxf(top, _ground.height(q.x, q.z))
	# Baugrund abflachen und Bewuchs räumen
	_ground.flatten(at, r, top - 0.25, 5.0)
	for id in _flora.around(at, r + 1.8):
		_flora.take(id)
	_ground.paint("cover", 0, at, r + 1.5, 0.0, 0.3)
	_ground.paint("splat", 1, at + Vector3(sin(yaw), 0, cos(yaw)) * (r + 1.0), 2.6, 0.7)
	at.y = top + 0.12
	var id: int = _build.raise(kind, at, yaw, {"style": style, "town": 0, "done": done})
	people.mark_block(at.x, at.z, r * 0.72, 1)
	var role: int = ROLE.get(k.get("role", ""), 0)
	if done and role:
		_open(id)
	elif not done:
		_projects[id] = float(k.work)
		people.set_site(FIXING + id, REPAIR, at.x, at.z, r + 1.5, 6, float(k.work), 0)
	return id


## Nimmt ein fertiges Gebäude in Betrieb.
func _open(id: int) -> void:
	var b: Object = _build.list[id]
	var k: Dictionary = _build.info[b.kind]
	var role: int = ROLE.get(k.get("role", ""), 0)
	if role == 0:
		return
	var r: float = maxf(k.w, k.get("d", 1)) + 0.8
	people.set_site(id, role, b.at.origin.x, b.at.origin.z, r if role != TEMPLE else r + 5.0, int(k.get("cap", 5)), 1.0, 0)
	if role == HOME and not id in towns[0].homes:
		towns[0].homes.append(id)


func _make_fields() -> void:
	var mid: Vector3 = _ground.place("fields")
	for i in 7:
		var at := _ground.on(mid.x + (i % 3 - 1) * 27.0 + _rng.between(-2, 2), mid.z + (i / 3 - 1) * 25.0 + _rng.between(-2, 2)) as Vector3
		if _ground.is_wet(at.x, at.z) or _ground.ground_at("splat", at.x, at.z).g > 0.5:
			continue
		for a in range(-10, 11):
			for b in range(-8, 9):
				var q := at + Vector3(a, 0, b)
				if _ground.ground_at("splat", q.x, q.z).g < 0.3 and not _ground.is_wet(q.x, q.z):
					_ground.paint("cover", 2, q, 1.4, 1.0, 0.6)
		for id in _flora.around(at, 14.0):
			_flora.take(id)
		fields.append({"at": at, "site": site(FIELD, at, 9.0, 8, 1.0)})


func _densest(mid: Vector3, near_: float, far: float) -> Vector3:
	var best := mid + Vector3(near_, 0, 0)
	var most := -1
	for i in 160:
		var a := _rng.f() * TAU
		var r := _rng.between(near_, far)
		var at := _ground.on(mid.x + cos(a) * r, mid.z + sin(a) * r) as Vector3
		var n := (_flora.around(at, 24.0, "wood") as PackedInt32Array).size() - int(r * 0.12)
		if n > most and at.x < 40.0:
			most = n
			best = at
	return best


func _bridge() -> void:
	var a := Vector3(54.4, 0, 202.6)
	var b := Vector3(78.0, 0, 207.2)
	var way := b - a
	var at := (a + b) * 0.5
	var level := maxf(_ground.height(a.x, a.z), _ground.height(b.x, b.z)) + 0.15
	at.y = level
	var yaw := atan2(-way.z, way.x)
	_build.raise("bridge", at, yaw, {"style": "timber", "town": 0})
	var u := way.normalized()
	for i in 14:
		var p := a - u * 1.0 + way * (i / 13.0)
		people.mark_block(p.x, p.z, 3.4, 0)
		people.mark_road(p.x, p.z, 3.0, 1)
	var n: int = _ground.n
	for i in 40:
		for s in range(-2, 3):
			var p := a + way * (i / 39.0) + Vector3(-u.z, 0, u.x) * s * 0.8
			var k: Vector2i = _ground._index(p.x, p.z)
			people.patch_heights(k.x, k.y, 1, 1, PackedFloat32Array([level]))
	if n > 0:
		for e in [a - u * 2.2, b + u * 2.2]:
			_ground.flatten(e, 2.0, level - 0.08, 6.0)


# ---------------------------------------------------------------- Laufend

func sim_tick(dt: float) -> void:
	var cam := get_viewport().get_camera_3d() if not Omg.is_headless() else null
	if Omg.shared:
		# Im Netz rechnet jeder alle Bewohner gleich genau, egal wohin er schaut.
		people.set_focus(0.0, 0.0, 1e6)
	elif cam != null:
		people.set_focus(cam.global_position.x, cam.global_position.z, clampf(cam.global_position.y * 1.5, 220.0, 700.0))
	people.run(dt)
	var ev: PackedInt32Array = people.take_events()
	for i in range(0, ev.size(), 4):
		_event(ev[i], ev[i + 1], ev[i + 2], ev[i + 3])
	if Omg.tick % 10 == 3:
		_watch_sites()
	if Omg.tick % 100 == 40:
		_plan_ahead()


func _event(kind: int, a: int, b: int, c: int) -> void:
	match kind:
		1:
			born.emit(a)
			Omg.events.send("person_born", {"id": a})
		2, 8:
			died.emit(a, b)
			Omg.events.send("person_died", {"id": a, "cause": b})
		3:
			Omg.events.send("wedding", {"a": a, "b": b})
		6:
			legend.emit(a, b, c)
			Omg.events.send("legend", {"event": a, "kind": b, "knowers": c})


## Baustellen fortschreiben, Holzeinschlag sichtbar machen.
func _watch_sites() -> void:
	for id in _projects.keys():
		if not _build.list.has(id):
			_projects.erase(id)
			people.remove_site(FIXING + id)
			continue
		var left: float = people.site_work(FIXING + id)
		_build.build_to(id, 1.0 - maxf(left, 0.0) / _projects[id])
	var stock: PackedFloat32Array = people.stock(0)
	if stock.size() > 1:
		if stock[1] > _wood_seen + 9.0 and towns.size() > 0 and towns[0].has("forest"):
			_wood_seen = stock[1]
			var trees: PackedInt32Array = _flora.around(towns[0].forest, 24.0, "wood")
			if trees.size() > 0:
				var t: int = _rng.pick(Array(trees))
				var gone: Dictionary = _flora.take(t)
				_flora.plant(gone.kind, gone.xform.origin, gone.size, 0.08, _rng.f() * TAU)
		elif stock[1] < _wood_seen:
			_wood_seen = stock[1]


## Neubau, sobald Wohnraum knapp wird und Vorräte reichen.
func _plan_ahead() -> void:
	if towns.is_empty() or _projects.size() >= 2:
		return
	var room := 0
	for h in towns[0].homes:
		if _build.list.has(h):
			room += int(_build.info[_build.list[h].kind].cap)
	var stock: PackedFloat32Array = people.stock(0)
	if people.count() > room * 0.88 and stock[1] > 20.0 and stock[2] > 8.0:
		var kind: String = _rng.pick(["house", "cottage", "house", "hut"])
		var plot := _take_plot(5.0)
		if not plot.is_empty():
			grown.emit(0, _raise_at(plot, kind, false))


func _on_building(id: int) -> void:
	var b: Object = _build.list.get(id)
	if b == null or b.town < 0:
		return
	var share: float = _build.whole(id)
	var work := maxf(float(_build.info[b.kind].get("work", 10)), 1.0)
	_projects[id] = work
	people.set_site(FIXING + id, REPAIR, b.at.origin.x, b.at.origin.z, b.radius + 1.0, 6, work * (1.0 - share), 0)
	if share < 0.45:
		people.remove_site(id)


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
	elif t.data.has("kind") and towns.size() > 0 and _build.list.has(towns[0].store) and _build.list[towns[0].store].at.origin.distance_to(t.global_position) < 11.0:
		give(t)


## Setzt einen fliegenden oder gehaltenen Bewohner wieder in die Welt.
func put(t: OmgThing) -> void:
	var p := t.global_position
	var harm: float = t.data.harm
	if _ground.water(p.x, p.z) > _ground.height(p.x, p.z) + 1.2:
		harm += 0.25
	people.release(int(t.data.id), p.x, p.z, harm, clampf(harm * 2.0 + 0.2, 0.0, 1.0))
	_things.remove(t)


## Nimmt Holz, Stein oder Nahrung ins Lager auf.
func give(t: OmgThing) -> void:
	var k: Dictionary = _flora.info[t.data.kind]
	var s: float = t.data.size
	var n := 0.0
	for e in [["food", 0, 3.0], ["wood", 1, 1.0], ["stone", 2, 1.0]]:
		if k.has(e[0]):
			n = k[e[0]] * s * s * e[2]
			people.add_stock(0, e[1], n)
			Omg.events.send("gift", {"what": e[0], "amount": n, "pos": t.global_position})
	deed("gift", t.global_position, 45.0, 0.6, 0.6, 0.4)
	_things.remove(t)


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
func deed(kind: String, at: Vector3, r: float, valence: float, strength: float, awe: float) -> int:
	var n: int = people.witness(DEEDS.get(kind, 0), at.x, at.z, r, valence, strength, awe)
	Omg.events.send("deed", {"kind": kind, "pos": at, "seen": n, "valence": valence})
	return n


# ---------------------------------------------------------------- Auskunft

func full_name(id: int) -> String:
	var i: PackedInt32Array = people.info_i(id)
	if i.size() == 0:
		return ""
	return "%s %s" % [names.f[i[0] % 64] if i[2] else names.m[i[0] % 64], names.family[i[1] % names.family.size()]]


## Lesbare Angaben zu einem Bewohner.
func person(id: int) -> Dictionary:
	var i: PackedInt32Array = people.info_i(id)
	var f: PackedFloat32Array = people.info_f(id)
	if i.size() == 0:
		return {}
	return {"id": id, "name": full_name(id), "female": i[2] == 1, "job": i[3], "act": i[4], "partner": i[5], "mother": i[6], "father": i[7], "home": i[8], "pos": Vector3(f[0], f[1], f[2]), "age": f[3], "hunger": f[4], "energy": f[5], "social": f[6], "health": f[7], "mood": f[8], "love": f[9], "fear": f[10], "belief": f[11], "traits": f.slice(12, 18), "scores": f.slice(18)}


## Figur für die Hand oder den Flug, passend zum Bewohner.
func figure(id: int, clip: int) -> Node3D:
	var p := person(id)
	if p.is_empty() or Omg.is_headless():
		return null
	var look: float = people.look(id)
	return OmgCrowd.single(2 if p.age < 14 else int(p.female), Color(clip, 0.0, look, p.job + (0.5 if p.age > 58 else 0.0)), 0.52 + 0.42 * p.age / 14 if p.age < 14 else 1.0)


func _process(_delta: float) -> void:
	if crowd == null or people == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		people.set_alpha(clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0))
		crowd.show_(people, cam.global_position, cam.global_position.y - _ground.height(cam.global_position.x, cam.global_position.z))


func save_state() -> Dictionary:
	return {"people": people.save(), "towns": towns, "fields": fields, "plots": _plots, "projects": _projects, "sites": _site_no, "rng": _rng.state, "wood": _wood_seen, "ways": people.ways().compress(FileAccess.COMPRESSION_ZSTD)}


func load_state(s: Dictionary) -> void:
	people.set_ways((s.ways as PackedByteArray).decompress(256 * 256 * 2, FileAccess.COMPRESSION_ZSTD))
	people.load(s.people)
	_wood_seen = s.wood
	towns.assign(s.towns)
	fields.assign(s.fields)
	_plots.assign(s.plots)
	_projects = s.projects
	_site_no = s.sites
	_rng.state = s.rng
