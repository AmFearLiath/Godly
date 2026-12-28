class_name OmgJourneys
extends OmgModule
## Verkehr zwischen den Dörfern: Familien ziehen dorthin, wo es sich besser lebt, Siedler kommen
## übers Meer, und Händler fahren mit dem Karren zum Markt des Nachbarn. Ein Dorf wächst so nicht
## nur durch Geburten, und guter Handel trägt den Ruf eines Gottes weiter.

const BEAT := 300                       ## Takte zwischen zwei Blicken auf die Lage
const STAY := 14                        ## so viele Bewohner behält jedes Dorf
const PULL := 0.22                      ## so viel besser muss es anderswo sein
const REST := 1800                      ## Takte Ruhe zwischen zwei Umzügen eines Dorfs
const BOAT := 3600                      ## Takte zwischen zwei Booten
const WALK := 1500                      ## Takte zwischen zwei Familien, die zu Fuß kommen
const SAIL := 5.5                       ## Boot, Meter je Sekunde
const PACE := 2.1                       ## Karren, Meter je Sekunde
const LOAD := [45.0, 26.0, 16.0]        ## größte Fuhre je Ware: Nahrung, Holz, Stein
const PLENTY := [5.0, 1.2, 0.8]         ## je Kopf: ab hier hat ein Dorf genug
const WORTH := [1.0, 1.7, 2.6]          ## Tauschwert
const GOODS := ["food", "wood", "stone"]

var trips: Array = []                   ## {id, from, to, way, at, cargo: [Ware, Menge], back, wait}
var quiet: Dictionary = {}              ## Dorf -> Takt, bis zu dem niemand umzieht
var boat := 0                           ## Takt des nächsten Boots
var walkers := WALK                      ## Takt der nächsten Familie zu Fuß
var voyage: Dictionary = {}             ## Boot unterwegs: {town, out, in_, at, back, wait}
var known: Array = []                   ## Handelswege, von denen der Spieler schon weiß
var _next := 1
var _rng := OmgRng.new()
var _town: OmgModule
var _build: OmgModule
var _carts: Dictionary = {}             ## Fahrt -> [Knoten, Händler, Händler]
var _long: Dictionary = {}              ## Fahrt -> Weglänge
const Ferry := preload("res://modules/fx/ferry.gd")
var _ship: Ferry


func setup() -> void:
	Omg.events.define("family_walk", {"town": TYPE_INT, "count": TYPE_INT, "pos": TYPE_VECTOR3, "ids": TYPE_ARRAY})
	Omg.events.define("moved", {"from": TYPE_INT, "to": TYPE_INT, "count": TYPE_INT})
	Omg.events.define("caravan", {"id": TYPE_INT, "from": TYPE_INT, "to": TYPE_INT})
	Omg.events.define("traded", {"from": TYPE_INT, "to": TYPE_INT, "what": TYPE_STRING, "got": TYPE_STRING})


func start() -> void:
	_town = Omg.mod("settlement")
	_build = Omg.mod("structures")
	if Omg.mod("miracles") != null:
		Omg.events.on("miracle", _on_miracle)


func world_begin(p: Dictionary) -> void:
	_rng = OmgRng.new(int(p.seed) + 1301)
	trips = []
	quiet = {}
	known = []
	voyage = {}
	boat = 1200
	walkers = WALK
	_next = 1


func world_end() -> void:
	for id in _carts:
		_carts[id][0].queue_free()
	_carts.clear()
	_long.clear()
	if _ship != null:
		_ship.queue_free()
		_ship = null


func sim_tick(dt: float) -> void:
	if _town.people == null:
		return
	if not voyage.is_empty():
		_sail(dt)
	for t in trips.duplicate():
		_drive(t, dt)
	if Omg.tick % BEAT == 170 and Omg.rule("migration", true):
		_migrate()
		_boats()
		_pilgrims()
	if Omg.tick % BEAT == 20:
		for t in _town.towns:
			_trade(t)


# ---------------------------------------------------------------- Umzug

## Wie gut es sich in einem Dorf lebt, etwa 0 bis 1.5.
func appeal(t: Dictionary) -> float:
	var s: PackedFloat32Array = _town.people.summary(t.id)
	if s[0] <= 0.0:
		return 0.0
	var food: float = _town.people.stock(t.id)[0] / (s[0] * PLENTY[0])
	return s[1] * 0.8 + minf(food, 1.0) * 0.35 + clampf(room(t) / 12.0, 0.0, 1.0) * 0.3 - s[4] * 0.6 - s[6] / s[0] * 0.5


func room(t: Dictionary) -> int:
	var n := 0
	for h in t.homes:
		if _build.list.has(h) and _build.list[h].done:
			n += int(_build.info[_build.list[h].kind].cap)
	return n - int(_town.people.summary(t.id)[0])


func _migrate() -> void:
	var from: Dictionary = {}
	var to: Dictionary = {}
	var low := 1e9
	var high := -1e9
	for t in _town.towns:
		var a := appeal(t)
		if a < low and _town.people.summary(t.id)[0] > STAY and quiet.get(t.id, 0) <= Omg.tick:
			low = a
			from = t
		if a > high and room(t) >= 3:
			high = a
			to = t
	if from.is_empty() or to.is_empty() or from.id == to.id or high - low < PULL or not _met(from, to):
		return
	move(from, to)


## Der unglücklichste Haushalt eines Dorfs macht sich auf den Weg. Liefert die Zahl der Umziehenden.
func move(from: Dictionary, to: Dictionary) -> int:
	var id: int = _town.people.restless(from.id)
	var name_: String = _town.full_name(id)
	var n: int = _town.people.move(id, to.id)
	if n == 0:
		return 0
	quiet[from.id] = Omg.tick + REST
	Omg.events.send("moved", {"from": from.id, "to": to.id, "count": n})
	if to.god == 0 or from.god == 0:
		Omg.events.send("notice", {"key": "journeys.moved" if n > 1 else "journeys.moved_one", "args": {"name": name_, "n": n - 1, "from": from.name, "to": to.name}, "tone": "good" if to.god == 0 else "bad"})
	return n


## In einem Hafen legen ab und zu Siedler an, wenn das Dorf Platz und Essen hat.
func _boats() -> void:
	if boat > Omg.tick or not voyage.is_empty():
		return
	for id in _build.list:
		var b: Object = _build.list[id]
		if b.kind != "harbour" or not b.done:
			continue
		var t: Dictionary = _town.town(b.town)
		if t.is_empty() or room(t) < 4 or appeal(t) < 0.75:
			continue
		boat = Omg.tick + BOAT
		var at: Vector3 = b.at * Vector3(3.5, 0, -3.5)
		var lane := _lane(b.at.origin)
		if lane.is_empty():
			_land(t, at)
			return
		voyage = {"town": t.id, "out": lane[1], "in_": lane[0], "shore": at, "at": 0.0, "back": false, "wait": 0}
		if t.god == 0:
			Omg.events.send("notice", {"key": "journeys.sail", "args": {"town": t.name}, "tone": "good"})
		return


## In Welten mit Aufstieg spricht sich ein Gott herum: Familien kommen zu Fuß und bleiben, sobald ein Haus
## frei ist und es zu essen gibt. Zu einem geliebten Gott kommen sie oft, zu einem gefürchteten selten.
func _pilgrims() -> void:
	if walkers > Omg.tick or not Omg.world.get("awaken", false):
		return
	for t in _town.towns:
		if t.god != 0 or room(t) < 2 or _town.people.stock(t.id)[0] < _town.people.summary(t.id)[0] * 1.5:
			continue
		var being := Omg.mod("alignment")
		walkers = Omg.tick + int(WALK / (being.factor("pilgrims") if being != null else 1.0))
		var at: Vector3 = _town._flat(t.center, 62.0, 96.0, 5.0)
		var n := _family(t, at)
		if Omg.mod("discovery") != null:
			Omg.mod("discovery").reveal(at, 26.0)
		Omg.events.send("family_walk", {"town": t.id, "count": n[1], "pos": at, "ids": n[2]})
		Omg.events.send("notice", {"key": "journeys.pilgrims.fear" if being != null and being.side() < -0.15 else "journeys.pilgrims", "args": {"town": t.name, "name": _town.full_name(n[0]), "n": n[1]}, "tone": "good"})
		return


## Freie Fahrrinne vor einem Hafen: [Anlegestelle, Punkt weit draußen] oder [].
func _lane(from: Vector3) -> Array:
	var ground := Omg.mod("terrain")
	var best: Array = []
	var most := 60.0
	for k in 24:
		var d := Vector3(cos(k * TAU / 24.0), 0, sin(k * TAU / 24.0))
		var first := -1.0
		var last := 0.0
		for i in range(2, 80):
			var p := from + d * i * 4.0
			var deep: bool = not ground.inside(p.x, p.z) or ground.height(p.x, p.z) < -1.1
			if deep and first < 0.0:
				first = i * 4.0
			elif not deep and first >= 0.0:
				break
			if first < 0.0 and i > 14:
				break
			last = i * 4.0
		if first >= 0.0 and last - first > most:
			most = last - first
			best = [from + d * first, from + d * last]
	for p in best.size():
		best[p].y = 0.0
	return best


func _sail(dt: float) -> void:
	var v := voyage
	if v.wait > 0:
		v.wait -= 1
		return
	v.at += SAIL * dt
	if v.at < v.out.distance_to(v.in_):
		return
	if v.back:
		voyage = {}
		return
	v.back = true
	v.at = 0.0
	v.wait = 120
	var t: Dictionary = _town.town(v.town)
	if not t.is_empty():
		_land(t, v.shore)


## Eine Familie geht an Land und gehört fortan zum Dorf.
func _land(t: Dictionary, at: Vector3) -> void:
	var f := _family(t, at)
	if t.god == 0:
		Omg.events.send("notice", {"key": "journeys.boat", "args": {"town": t.name, "name": _town.full_name(f[0]), "n": f[1]}, "tone": "good"})


## Eltern und bis zu zwei Kinder, die an diesem Ort ankommen: [Nummer der Mutter, Kopfzahl, alle Nummern]
func _family(t: Dictionary, at: Vector3) -> Array:
	var family := _rng.below(64)
	var a: int = _town.people.add(t.id, at.x, at.z, _rng.between(20.0, 32.0), 1, _rng.below(64), family)
	var o: int = _town.people.add(t.id, at.x + 1.0, at.z, _rng.between(20.0, 34.0), 0, _rng.below(64), family)
	_town.people.marry(a, o)
	var all := [a, o]
	for i in _rng.below(3):
		var kid: int = _town.people.add(t.id, at.x, at.z + 1.0 + i, _rng.between(2.0, 12.0), _rng.below(2), _rng.below(64), family)
		_town.people.kin(kid, a, o)
		all.append(kid)
	return [a, all.size(), all]


# ---------------------------------------------------------------- Handel

## Wissen zwei Dörfer voneinander? Für das eigene Volk gilt, was es entdeckt hat.
func _met(a: Dictionary, b: Dictionary) -> bool:
	var map := Omg.mod("discovery")
	return map == null or a.god != 0 and b.god != 0 or map.knows(a.center) and map.knows(b.center)


## Vorrat einer Ware gemessen am Bedarf: 1 heißt genug.
func ease_(t: Dictionary, res: int) -> float:
	return _town.people.stock(t.id)[res] / (maxf(_town.people.summary(t.id)[0], 1.0) * PLENTY[res])


## Das lohnendste Geschäft: [Nachbar, eigene Ware, fremde Ware] oder [].
func deal(t: Dictionary) -> Array:
	var best: Array = []
	var gain := 0.35
	for o in _town.towns:
		# Zwischen verfeindeten Göttern fährt kein Karren.
		if o.id == t.id or t.god + o.god == 1 and t.god >= 0 and o.god >= 0 or not _met(t, o):
			continue
		for give in 3:
			for get_ in 3:
				if give == get_ or ease_(t, give) < 0.9 or ease_(o, get_) < 0.6:
					continue
				var g := minf(ease_(t, give) - ease_(t, get_), 1.5) + minf(ease_(o, get_) - ease_(o, give), 1.5)
				if g > gain and ease_(t, give) > ease_(o, give) and ease_(o, get_) > ease_(t, get_):
					gain = g
					best = [o, give, get_]
	return best


func _trade(t: Dictionary) -> void:
	var works := Omg.mod("works")
	if works == null or not works.has(t.id, "market") or trips.any(func(x: Dictionary) -> bool: return x.from == t.id):
		return
	var d := deal(t)
	if not d.is_empty():
		send(t, d[0], d[1], d[2])


## Schickt einen Karren los. Falsch, wenn kein Weg hinführt.
func send(t: Dictionary, o: Dictionary, give: int, get_: int) -> bool:
	var pts: PackedFloat32Array = _town.people.route(t.center.x + 9.0, t.center.z + 9.0, o.center.x + 8.0, o.center.z + 8.0)
	if pts.size() < 6:
		return false
	var way := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		var p := Vector2(pts[i], pts[i + 1])
		# Gerade Stücke zusammenfassen
		if way.size() > 1 and absf((way[-1] - way[-2]).angle_to(p - way[-1])) < 0.02:
			way[-1] = p
		else:
			way.append(p)
	var n: float = minf(LOAD[give], _town.people.stock(t.id)[give] * 0.3)
	_town.people.add_stock(t.id, give, -n)
	var trip := {"id": _next, "from": t.id, "to": o.id, "way": way, "at": 0.0, "cargo": [give, n], "want": get_, "back": false, "wait": 0}
	_next += 1
	trips.append(trip)
	Omg.events.send("caravan", {"id": trip.id, "from": t.id, "to": o.id})
	if t.god == 0 or o.god == 0:
		var pair := "%d-%d" % [mini(t.id, o.id), maxi(t.id, o.id)]
		if not pair in known:
			known.append(pair)
			Omg.events.send("notice", {"key": "journeys.route", "args": {"a": t.name, "b": o.name}, "tone": "good"})
	return true


func length(t: Dictionary) -> float:
	if not _long.has(t.id):
		_long[t.id] = OmgWay.length(t.way)
	return _long[t.id]


func _drive(t: Dictionary, dt: float) -> void:
	if t.wait > 0:
		t.wait -= 1
		return
	t.at += PACE * dt
	if Omg.tick % 10 == 3 and not t.get("robbed", false):
		var finds := Omg.mod("finds")
		if finds != null and finds.danger(spot(t, t.at)):
			t.robbed = true
			t.cargo[1] *= 0.5
			var o: Dictionary = _town.town(t.from)
			if o.god == 0:
				Omg.events.send("notice", {"key": "finds.ambush.cart", "args": {"town": o.name}, "tone": "bad"})
	if t.at < length(t):
		return
	if t.back:
		_town.people.add_stock(t.from, t.cargo[0], t.cargo[1])
		_drop(t)
		return
	# Beim Nachbarn: abladen, tauschen, umkehren.
	var o: Dictionary = _town.town(t.to)
	var from: Dictionary = _town.town(t.from)
	_town.people.add_stock(o.id, t.cargo[0], t.cargo[1])
	var n: float = minf(t.cargo[1] * WORTH[t.cargo[0]] / WORTH[t.want] * 1.1, _town.people.stock(o.id)[t.want] * 0.4)
	_town.people.add_stock(o.id, t.want, -n)
	var faith := Omg.mod("faith")
	if faith != null and from.god >= 0 and o.god != from.god:
		faith.push(o.id, from.god, 0.02)
	Omg.events.send("traded", {"from": from.id, "to": o.id, "what": GOODS[t.cargo[0]], "got": GOODS[t.want]})
	t.cargo = [t.want, n]
	var way: PackedVector2Array = t.way
	way.reverse()
	t.way = way
	t.at = 0.0
	t.back = true
	t.wait = 80


func _drop(t: Dictionary) -> void:
	trips.erase(t)
	_long.erase(t.id)
	if _carts.has(t.id):
		_carts[t.id][0].queue_free()
		_carts.erase(t.id)


## Ein Einschlag auf der Straße kostet die Fuhre.
func _on_miracle(e: Dictionary) -> void:
	if not Omg.mod("miracles").element(e.kind) in ["fireball", "lightning"]:
		return
	for t in trips.duplicate():
		var p := spot(t, t.at)
		if p.distance_to(Vector2(e.pos.x, e.pos.z)) < 7.0:
			if Omg.mod("fx") != null:
				Omg.mod("fx").burst("splinters", e.pos + Vector3.UP, 2.0)
			var o: Dictionary = _town.town(t.from)
			if o.god == 0:
				Omg.events.send("notice", {"key": "journeys.lost", "args": {"town": o.name}, "tone": "bad"})
			_drop(t)


# ---------------------------------------------------------------- Bild

## Punkt auf dem Weg nach `at` Metern.
func spot(t: Dictionary, at: float) -> Vector2:
	return OmgWay.spot(t.way, at)


func _process(_delta: float) -> void:
	if Omg.is_headless() or _town == null or _town.people == null or _build.draw == null:
		return
	for id in _carts.keys():
		if not trips.any(func(t: Dictionary) -> bool: return t.id == id):
			_carts[id][0].queue_free()
			_carts.erase(id)
	_show_ship()
	var cam := get_viewport().get_camera_3d()
	for t in trips:
		var c: Array = _carts.get(t.id, [])
		if c.is_empty():
			c = _make(t)
			_carts[t.id] = c
		var at: float = t.at + (clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0) * PACE / Omg.SIM_HZ if t.wait == 0 else 0.0)
		var here := _stand(t, at)
		c[0].visible = cam == null or cam.global_position.distance_to(here) < 420.0
		if not c[0].visible:
			continue
		var ahead := _stand(t, at + 1.6)
		var back := _stand(t, at - 1.6)
		if ahead.distance_squared_to(back) > 0.01:
			c[0].global_transform = Transform3D(Basis.looking_at(back - ahead), here)
		c[0].roll(at,t.cargo[0],t.wait==0)
		for i in 2:
			var going: bool = t.wait == 0
			var side := Vector3(1.09 if i else -1.12, 0, 1.27 + i * 1.51)
			var man: MultiMeshInstance3D = c[1 + i]
			var p: Vector3 = c[0].global_transform * side
			man.position = Vector3(side.x, c[0].to_local(Vector3(p.x, _town.people.height(p.x, p.z), p.z)).y, side.z)
			man.multimesh.set_instance_custom_data(0, Color(1.0 if going else 7.0, fposmod(at / 1.275 + i * 0.4, 1.0) if going else 0.0, 0.31 + 0.37 * i + t.id * 0.013, 6.0))


## Das Boot der Siedler: gleitet herein, wartet, legt wieder ab.
func _show_ship() -> void:
	if voyage.is_empty():
		if _ship != null:
			_ship.queue_free()
			_ship = null
		return
	if _ship == null:
		_ship = Ferry.new()
		_ship.mesh = _build.mesh("decor_boat")
		_ship.scale = Vector3.ONE * 1.4
		add_child(_ship)
	var v := voyage
	var way: float = v.out.distance_to(v.in_)
	var at: float = v.at + (clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0) * SAIL / Omg.SIM_HZ if v.wait == 0 else 0.0)
	# Sanft auslaufen und anfahren, statt an der Anlegestelle zu stehen wie vor einer Wand.
	var k := clampf(at / way, 0.0, 1.0)
	k = k * (2.0 - k) if not v.back else k * k
	var d: Vector3 = (v.in_ - v.out).normalized()
	var s := Time.get_ticks_msec() * 0.001
	var turn := smoothstep(0.0, 0.08, k) * PI if v.back else 0.0
	_ship.position = (v.out as Vector3).lerp(v.in_, k if not v.back else 1.0 - k)
	_ship.crossing(Basis.looking_at(-d).rotated(Vector3.UP, turn),v.back,k,v.wait==0,s)


func _stand(t: Dictionary, at: float) -> Vector3:
	var p := spot(t, at)
	return Vector3(p.x, _town.people.height(p.x, p.y), p.y)


func _make(t: Dictionary) -> Array:
	var n := preload("res://modules/fx/caravan.gd").new(_build)
	add_child(n)
	n.roll(t.at,t.cargo[0],t.wait==0)
	var out := [n]
	for i in 2:
		var man := OmgCrowd.single(i, Color(1.0, 0.0, 0.3, 6.0))
		n.add_child(man)
		out.append(man)
	return out


func save_state() -> Dictionary:
	return {"trips": trips, "quiet": quiet, "boat": boat, "walkers": walkers, "voyage": voyage, "known": known, "next": _next, "rng": _rng.state}


func load_state(s: Dictionary) -> void:
	trips = s.trips
	quiet = s.quiet
	boat = s.boat
	walkers = s.get("walkers", Omg.tick + WALK)
	voyage = s.get("voyage", {})
	known = s.known
	_next = s.next
	_rng.state = s.rng
	_long.clear()
