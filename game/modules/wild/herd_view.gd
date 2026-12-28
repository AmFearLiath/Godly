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


func _exit_tree() -> void:
	Omg.events.off("howl", _howl)
	Omg.events.off("kill", _kill)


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


## Die Beute, solange Wölfe daran fressen: das liegende Tier, auf die Seite gelegt.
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
