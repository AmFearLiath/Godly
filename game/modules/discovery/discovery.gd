class_name OmgDiscovery
extends OmgModule
## Verdeckte Karte: Über Land, das niemand aus dem eigenen Volk gesehen hat, liegen Wolken.
## Eigene Bauten, die Kreatur, Händler und Kundschafter decken die Insel auf. Wunder wirken nur,
## wo der Gott etwas sieht; werfen darf er überallhin.

const N := 128                          ## Zellen je Kante
const SIGHT := {"home": 95.0, "house": 34.0, "creature": 52.0, "scout": 58.0, "cart": 30.0, "quest": 62.0}
const PACE := 4.6                       ## Kundschafter, Meter je Sekunde
const STRIDE := 2.779                   ## Schrittlänge der Laufbewegung (Bewegung 2)
const LOOK := 60                        ## Takte, die ein Kundschafter am Ziel Ausschau hält
const OWN := 900                        ## Takte zwischen zwei Aufbrüchen aus eigenem Antrieb
const MOST := 3

var seen := PackedByteArray()           ## 1, wo jemand war
var land := PackedByteArray()           ## 1, wo Land ist; nur dort liegen Wolken
var scouts: Array = []                  ## {id, who, way, at, back, wait}
var met: Array = []                     ## entdeckte Dörfer
var _town: OmgModule
var _build: OmgModule
var _ground: OmgModule
var _next := 1
var _own := OWN
var _open := true                       ## Regel aus: alles ist bekannt
var _fresh := true                      ## Bild muss neu geladen werden
var _soft := PackedByteArray()          ## gezeigter Stand, 0 bis 255
var _moving: Dictionary = {}            ## Zellen, die gerade aufklaren
var _clear: ImageTexture
var _image: Image
var _texture: ImageTexture
var _veil: MeshInstance3D
var _views: Dictionary = {}
var _long: Dictionary = {}


func setup() -> void:
	var white := Image.create(2, 2, false, Image.FORMAT_L8)
	white.fill(Color.WHITE)
	_clear = ImageTexture.create_from_image(white)
	Omg.shader_global("omg_seen", _clear)
	Omg.events.define("scout_sent", {"id": TYPE_INT, "who": TYPE_INT})
	Omg.events.define("scout_back", {"id": TYPE_INT, "who": TYPE_INT, "known": TYPE_FLOAT})
	Omg.events.define("discovered", {"town": TYPE_INT})
	Omg.actions.define("scout", func(e: Dictionary, _who: int) -> bool: return send(e.at), {"right": "miracle", "rate": 2.0, "check":
		func(e: Dictionary, _who: int) -> bool: return e.get("at") is Vector3 and e.at.is_finite() and _ground.inside(e.at.x, e.at.z)})


func start() -> void:
	_town = Omg.mod("settlement")
	_build = Omg.mod("structures")
	_ground = Omg.mod("terrain")
	Omg.events.on("building_done", _on_building)


func world_begin(_p: Dictionary) -> void:
	seen = PackedByteArray()
	seen.resize(N * N)
	scouts = []
	met = []
	_next = 1
	_own = OWN
	_soft = PackedByteArray()
	_moving.clear()


func world_ready() -> void:
	_open = not Omg.rule("fog", true)
	_survey()
	for t in _town.towns:
		if t.god == 0:
			reveal(t.center, SIGHT.home)
			met.append(t.id)
	for id in _build.list:
		_house(_build.list[id])
	_fresh = true
	if not Omg.is_headless():
		_make_veil()


func world_end() -> void:
	for id in _views:
		_views[id].queue_free()
	_views.clear()
	_long.clear()
	if _veil != null:
		_veil.queue_free()
		_veil = null
		Omg.shader_global("omg_seen", _clear)


## Welche Zellen Land tragen, eine Zelle Rand eingeschlossen.
func _survey() -> void:
	var dry := PackedByteArray()
	dry.resize(N * N)
	var s := cell()
	for z in N:
		for x in N:
			var p: Vector2 = Vector2(x + 0.5, z + 0.5) * s - Vector2.ONE * _ground.half
			for o in [Vector2.ZERO, Vector2(-0.4, -0.4), Vector2(0.4, 0.4), Vector2(-0.4, 0.4), Vector2(0.4, -0.4)]:
				if _ground.height(p.x + o.x * s, p.y + o.y * s) > 0.3:
					dry[z * N + x] = 1
					break
	land = dry


func cell() -> float:
	return _ground.half * 2.0 / N


func _index(at: Vector3) -> int:
	var s := cell()
	return clampi(int((at.z + _ground.half) / s), 0, N - 1) * N + clampi(int((at.x + _ground.half) / s), 0, N - 1)


## Hat das eigene Volk diesen Ort gesehen? Offenes Meer gilt als bekannt.
func knows(at: Vector3) -> bool:
	if _open or seen.is_empty():
		return true
	var i := _index(at)
	return seen[i] > 0 or land[i] == 0


## Das nächste Land zu einem Punkt der Karte, höchstens fünf Felder weit; auf offenem Meer INF.
func landfall(at: Vector3) -> Vector3:
	if land.is_empty():
		return at
	var here := _index(at)
	if land[here]:
		return at
	var best := Vector3.INF
	var s := cell()
	for y in range(-5, 6):
		for x in range(-5, 6):
			var p := Vector3(at.x + x * s, 0, at.z + y * s)
			if absf(p.x) < _ground.half and absf(p.z) < _ground.half and land[_index(p)] and (not best.is_finite() or Vector2(x, y).length() < Vector2(best.x - at.x, best.z - at.z).length() / s):
				best = p
	return _ground.on(best.x, best.z) if best.is_finite() else best


## Anteil des bekannten Landes, 0 bis 1.
func known() -> float:
	if _open:
		return 1.0
	var all := 0
	var got := 0
	for i in N * N:
		if land[i]:
			all += 1
			got += seen[i]
	return float(got) / maxi(all, 1)


## Deckt einen Kreis auf. Wahr, wenn etwas Neues dabei war.
func reveal(at: Vector3, r: float) -> bool:
	if seen.is_empty():
		return false
	var s := cell()
	var c := Vector2(at.x + _ground.half, at.z + _ground.half) / s - Vector2(0.5, 0.5)
	var k := r / s
	var new_ := false
	for z in range(maxi(ceili(c.y - k), 0), mini(floori(c.y + k), N - 1) + 1):
		for x in range(maxi(ceili(c.x - k), 0), mini(floori(c.x + k), N - 1) + 1):
			if seen[z * N + x] == 0 and Vector2(x, z).distance_to(c) <= k:
				seen[z * N + x] = 1
				new_ = true
				if land[z * N + x]:
					_moving[z * N + x] = true
	return new_


func _house(b: Object) -> void:
	var t: Dictionary = _town.town(b.town)
	if not t.is_empty() and t.god == 0:
		reveal(b.at.origin, SIGHT.house * (2.6 if b.kind == "watchtower" else 1.0))


func _on_building(e: Dictionary) -> void:
	if _build.list.has(e.id):
		_house(_build.list[e.id])


func sim_tick(dt: float) -> void:
	for s in scouts.duplicate():
		_walk(s, dt)
	if Omg.tick % 10 != 4:
		return
	var open_: bool = not Omg.rule("fog", true)
	if open_ != _open:
		_open = open_
		_fresh = true
	if _open:
		return
	for t in _town.towns:
		if t.god == 0:
			reveal(t.center, SIGHT.home)
	var life := Omg.mod("life")
	if life != null:
		for c in life.list.values():
			if c.held == 0:
				reveal(c.pos, SIGHT.creature)
	var roads := Omg.mod("journeys")
	if roads != null:
		for t in roads.trips:
			if _town.town(t.from).god == 0 or _town.town(t.to).god == 0:
				var p: Vector2 = roads.spot(t, t.at)
				reveal(Vector3(p.x, 0, p.y), SIGHT.cart)
	var quests := Omg.mod("quests")
	if quests != null:
		for id in quests.open:
			_follow(quests, id)
	for t in _town.towns:
		if not t.id in met and knows(t.center):
			met.append(t.id)
			reveal(t.center, SIGHT.home * 0.7)
			Omg.events.send("discovered", {"town": t.id})
			Omg.events.send("notice", {"key": "discovery.town", "args": {"town": t.name}, "tone": "good"})
	_own -= 10
	if _own <= 0:
		_own = OWN
		if towers() > 0 and scouts.is_empty():
			var at := nearest_unknown()
			if at != Vector3.INF:
				send(at)


## Wohin eine Aufgabe führt, darf der Spieler auch sehen.
func _follow(quests: Object, id: String) -> void:
	var o: Dictionary = quests.open[id]
	if quests.data[id].has("town"):
		var t: Dictionary = _town.town(int(quests.data[id].town))
		if not t.is_empty():
			reveal(t.center, SIGHT.home)
	if o.has("who"):
		var p: Dictionary = _town.person(int(o.who))
		if not p.is_empty():
			reveal(p.pos, SIGHT.quest)
	elif str(quests.data[id].steps[o.step].get("mark", "")) in ["egg", "nest", "quarry:0", "quarry"]:
		var at: Vector3 = quests.mark(id)
		if at != Vector3.INF:
			reveal(at, SIGHT.quest)
	if o.has("egg"):
		var t: OmgThing = Omg.mod("things").by_id(int(o.egg))
		if t != null:
			reveal(t.global_position, SIGHT.quest)


# ---------------------------------------------------------------- Kundschafter

func towers() -> int:
	var n := 0
	for id in _build.list:
		var b: Object = _build.list[id]
		if b.kind == "watchtower" and b.done and _town.town(b.town).get("god", -1) == 0:
			n += 1
	return n


## So viele Kundschafter können noch aufbrechen.
func spare() -> int:
	return mini(1 + towers(), MOST) - scouts.size()


## Nächstes unbekanntes Land beim eigenen Dorf, sonst INF.
func nearest_unknown() -> Vector3:
	var from: Vector3 = _town.towns[0].center
	var s := cell()
	var best := Vector3.INF
	var near := 1e9
	for i in N * N:
		if land[i] == 0 or seen[i]:
			continue
		var at := Vector3((i % N + 0.5) * s - _ground.half, 0, (i / N + 0.5) * s - _ground.half)
		var d := Vector2(at.x - from.x, at.z - from.z).length()
		if d < near and _town.people.passable(at.x, at.z) > 0:
			near = d
			best = at
	return best


## Schickt den mutigsten freien Erwachsenen los. Falsch, wenn niemand gehen kann.
func send(at: Vector3) -> bool:
	if _open:
		return false
	if spare() <= 0:
		_say("discovery.none_free", {}, "bad")
		return false
	var who := 0
	var most := -1.0
	var from := Vector3.ZERO
	var own: Array = _town.towns.filter(func(t: Dictionary) -> bool: return t.god == 0).map(func(t: Dictionary) -> int: return t.id)
	for id in _town.people.ids():
		var i: PackedInt32Array = _town.people.info_i(id)
		if not i[10] in own or i[12] != 0:
			continue
		var f: PackedFloat32Array = _town.people.info_f(id)
		if f[3] < 17.0 or f[3] > 50.0 or f[7] < 0.5:
			continue
		var v: float = 1.0 - absf(f[3] - 24.0) * 0.02 - Vector2(f[0] - at.x, f[2] - at.z).length() * 0.001
		if v > most:
			most = v
			who = id
			from = Vector3(f[0], f[1], f[2])
	if who == 0:
		_say("discovery.none_free", {}, "bad")
		return false
	var pts := _road(from, at)
	if pts.size() < 6 or not _town.people.hold(who):
		_say("discovery.no_way", {}, "bad")
		return false
	var way := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		way.append(Vector2(pts[i], pts[i + 1]))
	var s := {"id": _next, "who": who, "way": way, "at": 0.0, "back": false, "wait": 0}
	_next += 1
	scouts.append(s)
	_say("discovery.sent", {"name": _town.full_name(who)}, "good")
	Omg.events.send("scout_sent", {"id": s.id, "who": who})
	return true


## Weg zum Ziel. Liegt es auf einer Klippe oder in einer Schlucht, zählt der nächste erreichbare Punkt.
func _road(from: Vector3, at: Vector3) -> PackedFloat32Array:
	for k in 60:
		var q := at + Vector3.BACK.rotated(Vector3.UP, k * 2.39996) * (0.0 if k == 0 else 10.0 * sqrt(float(k)))
		if not _ground.inside(q.x, q.z) or _ground.is_wet(q.x, q.z):
			continue
		var pts: PackedFloat32Array = _town.people.route(from.x, from.z, q.x, q.z)
		if pts.size() >= 6:
			return pts
	# Eine Insel vor der Küste: so weit in ihre Richtung, wie Füße tragen
	for k in range(1, 20):
		var q := at.lerp(from, k * 0.05)
		if not _ground.is_wet(q.x, q.z):
			var pts: PackedFloat32Array = _town.people.route(from.x, from.z, q.x, q.z)
			if pts.size() >= 6:
				return pts
	return PackedFloat32Array()


func _say(key: String, args: Dictionary, tone: String) -> void:
	Omg.events.send("notice", {"key": key, "args": args, "tone": tone})


func _walk(s: Dictionary, dt: float) -> void:
	if s.wait > 0:
		s.wait -= 1
		return
	s.at += PACE * dt
	var p := spot(s, s.at)
	if (Omg.tick + s.id) % 5 == 0:
		reveal(Vector3(p.x, 0, p.y), SIGHT.scout)
		if not s.back and Omg.mod("finds") != null and Omg.mod("finds").danger(p):
			_flee(s, p)
			return
	if s.at < _length(s):
		return
	if not s.back:
		reveal(Vector3(p.x, 0, p.y), SIGHT.scout * 1.35)
		var way: PackedVector2Array = s.way
		way.reverse()
		s.way = way
		s.at = 0.0
		s.back = true
		s.wait = LOOK
		return
	scouts.erase(s)
	_long.erase(s.id)
	_town.people.release(s.who, p.x, p.y, 0.0, 0.0)
	var part := known()
	_say("discovery.back", {"name": _town.full_name(s.who), "n": roundi(part * 100.0)}, "good")
	Omg.events.send("scout_back", {"id": s.id, "who": s.who, "known": part})


## Von Wegelagerern überrascht: denselben Weg zurück, das Ziel bleibt unerreicht.
func _flee(s: Dictionary, p: Vector2) -> void:
	var done := PackedVector2Array([p])
	var left: float = s.at
	var past := PackedVector2Array([s.way[0]])
	for i in range(1, s.way.size()):
		left -= s.way[i].distance_to(s.way[i - 1])
		if left <= 0.0:
			break
		past.append(s.way[i])
	past.reverse()
	done.append_array(past)
	s.way = done
	s.at = 0.0
	s.back = true
	_long.erase(s.id)
	_say("finds.ambush.scout", {"name": _town.full_name(s.who)}, "bad")


func _length(s: Dictionary) -> float:
	if not _long.has(s.id):
		_long[s.id] = OmgWay.length(s.way)
	return _long[s.id]


func spot(s: Dictionary, at: float) -> Vector2:
	return OmgWay.spot(s.way, at)


# ---------------------------------------------------------------- Bild

func _make_veil() -> void:
	_image = Image.create(N, N, false, Image.FORMAT_L8)
	_texture = ImageTexture.create_from_image(_image)
	Omg.shader_global("omg_seen", _texture)
	_veil = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	_veil.mesh = q
	_veil.extra_cull_margin = 16384.0
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/veil.gdshader")
	m.render_priority = 100
	_veil.material_override = m
	add_child(_veil)


func _process(delta: float) -> void:
	if _veil == null or _town.people == null:
		return
	_clear_up(delta)
	var sky := Omg.mod("sky")
	if sky != null and _veil.visible and sky.env != null:
		_veil.material_override.set_shader_parameter("haze", sky.env.fog_light_color)
		_veil.material_override.set_shader_parameter("sun_dir", sky.sun.global_basis.z)
		_veil.material_override.set_shader_parameter("sun_tint", sky.sun.light_color)
	var cam := get_viewport().get_camera_3d()
	for id in _views.keys():
		if not scouts.any(func(s: Dictionary) -> bool: return s.id == id):
			_views[id].queue_free()
			_views.erase(id)
	for s in scouts:
		if not _views.has(s.id):
			var made: Node3D = _town.figure(s.who, 2)
			if made == null:
				continue
			OmgCrowd.outfit_scout(made)
			add_child(made)
			_views[s.id] = made
		var man: MultiMeshInstance3D = _views[s.id]
		var at: float = s.at + (clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0) * PACE / Omg.SIM_HZ if s.wait == 0 else 0.0)
		var p := spot(s, at)
		var q := spot(s, at + 1.0)
		var here := Vector3(p.x, _town.people.height(p.x, p.y), p.y)
		man.visible = cam == null or cam.global_position.distance_to(here) < 300.0
		if q.distance_squared_to(p) > 0.001:
			man.rotation.y = lerp_angle(man.rotation.y, atan2(q.x - p.x, q.y - p.y), 1.0 - exp(-delta * 8.0))
		man.position = here
		var c := man.multimesh.get_instance_custom_data(0)
		man.multimesh.set_instance_custom_data(0, Color(2.0 if s.wait == 0 else 0.0, fposmod(at / STRIDE, 1.0), c.b, c.a))


## Wolken ziehen weich ab, statt zu springen. Nur Zellen in Bewegung kosten Zeit.
func _clear_up(delta: float) -> void:
	if _fresh:
		_fresh = false
		_moving.clear()
		_soft.resize(N * N)
		for i in N * N:
			_soft[i] = 255 if _open or seen[i] or land[i] == 0 else 0
	elif _moving.is_empty():
		return
	var step := maxi(int(delta * 190.0), 1)
	for i in _moving.keys():
		_soft[i] = mini(_soft[i] + step, 255)
		if _soft[i] == 255:
			_moving.erase(i)
	_image.set_data(N, N, false, Image.FORMAT_L8, _soft)
	_texture.update(_image)
	_veil.visible = _soft.has(0)


func save_state() -> Dictionary:
	return {"seen": seen.compress(FileAccess.COMPRESSION_ZSTD), "scouts": scouts, "met": met, "next": _next, "own": _own}


func load_state(s: Dictionary) -> void:
	seen = s.seen.decompress(N * N, FileAccess.COMPRESSION_ZSTD)
	scouts = s.scouts
	met = s.met
	_next = s.next
	_own = s.own
	_long.clear()
	_open = not Omg.rule("fog", true)
	_fresh = true
