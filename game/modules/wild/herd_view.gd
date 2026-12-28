extends Node3D
## Zeigt die Rudel: je Modell eine Instanzgruppe aus `fx/fauna.gd`, dazu Klänge und Staub.
## Reines Bild. Die Lage kommt jeden Augenblick aus den Strecken der Simulation, die Beine folgen
## dem zurückgelegten Weg.

const Batch := preload("res://modules/fx/fauna.gd")
const FAR := 460.0
const STRIDE := {1: 0.93, 2: 2.45}      ## Schrittlänge je Schulterhöhe, siehe documents/presentation/fauna.md
const ROOM := 48

var wild: OmgWild
var _packs: Dictionary = {}             ## Modell -> Instanzgruppe
var _seen: Dictionary = {}              ## Tier -> [Blickrichtung, Weg, letzter Ort, frei, Neigung]
var _mood: Dictionary = {}              ## Rudel -> letzte Laune
var _due := 0.0
var _spears: Array = []                 ## [Speer, von, nach, Zeit]


func _ready() -> void:
	name = "Herds"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for kind in ["deer", "doe", "wolf"]:
		var b := Batch.new()
		add_child(b)
		b.setup(kind, ROOM)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# Die Tiere sind über die ganze Insel verteilt; ohne Rahmen würde jedes Setzen neu gemessen.
		b.custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 1200, 6000))
		_packs[kind] = b
	Omg.events.on("howl", _howl)
	Omg.events.on("kill", _kill)
	Omg.events.on("spear", _spear)


func _exit_tree() -> void:
	Omg.events.off("howl", _howl)
	Omg.events.off("kill", _kill)
	Omg.events.off("spear", _spear)


func _howl(e: Dictionary) -> void:
	if Omg.mod("fx") != null:
		Omg.mod("fx").play("wolfruf", e.pos + Vector3.UP * 2.0, 1.0, 6.0)


func _kill(e: Dictionary) -> void:
	if Omg.mod("fx") != null and e.by != "hand":
		Omg.mod("fx").burst("dust", e.pos + Vector3.UP * 0.6, 0.7)
		if e.by == "wolf":
			Omg.mod("fx").play("wolfknurr", e.pos, 1.0, 0.0)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or wild == null:
		return
	_due -= delta
	if _due <= 0.0:
		_due = 0.4
		_listen(cam.global_position)
	var now := Omg.tick + clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0)
	var used := {"deer": 0, "doe": 0, "wolf": 0}
	var map := Omg.mod("discovery")
	var eye := cam.global_position
	for h in wild.herds.values():
		if Vector2(eye.x, eye.z).distance_to(h.mid) > FAR or map != null and not map.knows(wild._ground.on(h.mid.x, h.mid.y)):
			continue
		for id in h.ids:
			_show(wild.beasts[id], now, delta, used)
		if not h.meal.is_empty():
			_carcass(h.meal, used)
	for band in wild.hunters.bands.values():
		if not band.bag.is_empty() and Vector2(eye.x, eye.z).distance_to(band.bag[0]) < FAR:
			_carcass(band.bag, used)
	_fly(delta)
	for kind in _packs:
		_packs[kind].multimesh.visible_instance_count = used[kind]


func _show(b: Dictionary, now: float, delta: float, used: Dictionary) -> void:
	var kind: String = wild.model(b)
	if used[kind] >= ROOM:
		return
	var p: Vector2 = wild.pos(b, now)
	var s: Array = _seen.get_or_add(b.id, [b.yaw, 0.0, p, 0, Vector3.UP])
	var moved: Vector2 = p - s[2]
	var going: bool = now < b.t1 and b.a.distance_squared_to(b.b) > 0.01
	s[1] += moved.length() if moved.length() < 4.0 else 0.0
	s[2] = p
	s[0] = lerp_angle(s[0], b.yaw, 1.0 - exp(-delta * (9.0 if b.run else 5.0)))
	var up: Vector3 = wild._ground.normal(p.x, p.y)
	s[4] = (s[4] as Vector3).lerp(up, 1.0 - exp(-delta * 6.0)).normalized()
	var k: float = wild.scale_of(b)
	var clip: int = (2 if b.run else 1) if going else int(b.act)
	var speed := 1.0
	var phase := fposmod(b.id * 0.37, 1.0)
	if going:
		speed = 0.0
		phase = fposmod(s[1] / (STRIDE[clip] * wild.TALL[kind] * k) + phase, 1.0)
	elif clip == 6 and b.run:
		speed = 1.2
	var face := Basis(Quaternion(Vector3.UP, Vector3.UP.lerp(s[4], 0.75).normalized())) * Basis(Vector3.UP, s[0])
	var shade := 0.93 + 0.13 * fposmod(b.id * 0.618, 1.0)
	_packs[kind].pose(used[kind], Transform3D(face.scaled(Vector3.ONE * k), wild._ground.on(p.x, p.y)), clip, phase, speed, shade)
	used[kind] += 1


## Ein Jäger wirft. Der Speer verlässt die Hand, sobald der Arm vorn ist, und bleibt kurz stecken.
func _spear(e: Dictionary) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(e.from) > 260.0:
		return
	var shaft := MeshInstance3D.new()
	shaft.mesh = _shaft()
	shaft.visible = false
	add_child(shaft)
	_spears.append([shaft, e.from, e.to, -0.45])


func _fly(delta: float) -> void:
	for s in _spears.duplicate():
		s[3] += delta * clampf(Omg.speed, 0.2, 3.0)
		var t: float = clampf(s[3] / 0.5, 0.0, 1.0)
		s[0].visible = s[3] > 0.0
		var on := func(k: float) -> Vector3: return (s[1] as Vector3).lerp(s[2], k) + Vector3.UP * 2.4 * k * (1.0 - k)
		var way: Vector3 = on.call(minf(t + 0.02, 1.0)) - on.call(minf(t, 0.98))
		s[0].global_transform = Transform3D(Basis.looking_at(way.normalized(), Vector3.UP if absf(way.normalized().y) < 0.99 else Vector3.RIGHT), on.call(t))
		if s[3] > 6.0:
			s[0].queue_free()
			_spears.erase(s)


static var _stick: Mesh

static func _shaft() -> Mesh:
	if _stick == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var wood := CylinderMesh.new()
		wood.top_radius = 0.022
		wood.bottom_radius = 0.028
		wood.height = 1.9
		wood.radial_segments = 6
		wood.rings = 1
		var tip := CylinderMesh.new()
		tip.top_radius = 0.0
		tip.bottom_radius = 0.05
		tip.height = 0.26
		tip.radial_segments = 4
		tip.rings = 1
		var lie := Basis(Vector3.RIGHT, -PI * 0.5)
		st.append_from(wood, 0, Transform3D(lie, Vector3(0, 0, 0.9)))
		_stick = st.commit()
		var oak := StandardMaterial3D.new()
		oak.albedo_color = Color(0.36, 0.23, 0.12)
		oak.roughness = 0.9
		_stick.surface_set_material(0, oak)
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(tip, 0, Transform3D(lie, Vector3(0, 0, -0.16)))
		st.commit(_stick)
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.45, 0.47, 0.5)
		iron.metallic = 0.7
		iron.roughness = 0.4
		_stick.surface_set_material(1, iron)
	return _stick


## Die Beute, solange Wölfe daran fressen oder bis die Jäger sie holen: das liegende Tier, auf die Seite gelegt.
func _carcass(meal: Array, used: Dictionary) -> void:
	var kind: String = wild.model(meal[1])
	if used[kind] >= ROOM:
		return
	_packs[kind].pose(used[kind], down(wild._ground.on(meal[0].x, meal[0].y), meal[2], wild.scale_of(meal[1]), wild.TALL[kind]), 4, 0.3, 0.0, 0.86)
	used[kind] += 1


## Lage eines erlegten Tiers.
static func down(at: Vector3, yaw: float, k: float, tall: float) -> Transform3D:
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 1.32)
	return Transform3D(turn.scaled(Vector3.ONE * k), at + Vector3.UP * 0.16 * tall * k)


## Hufe und Warnlaute, wenn ein Rudel aufbricht. Fehlt ein Klang, bleibt es still.
func _listen(eye: Vector3) -> void:
	var fx := Omg.mod("fx")
	for h in wild.herds.values():
		var was: String = _mood.get(h.id, h.mood)
		_mood[h.id] = h.mood
		if was == h.mood or h.mood != "flee" or fx == null:
			continue
		var at: Vector3 = wild._ground.on(h.mid.x, h.mid.y)
		if eye.distance_to(at) > 220.0:
			continue
		if h.kind == "deer":
			fx.play("rehschreck", at + Vector3.UP, 1.0, 0.0)
			fx.play("hufe", at, 1.0, 0.0)
			fx.burst("dust", at + Vector3.UP * 0.3, 0.6)
		else:
			fx.play("wolfjaul", at + Vector3.UP, 1.0, 0.0)
	for id in _seen.keys():
		if not wild.beasts.has(id):
			_seen.erase(id)
