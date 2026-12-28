extends Node3D
## Zeigt die Rudel: je Modell eine Instanzgruppe aus `fx/fauna.gd`, dazu Klänge und Staub.
## Reines Bild. Die Lage kommt jeden Augenblick aus den Strecken der Simulation, die Beine folgen
## dem zurückgelegten Weg.

const Tracks := preload("res://modules/fx/tracks.gd")
const Batch := preload("res://modules/fx/fauna.gd")
const FAR := 460.0
const STRIDE := {1: 0.93, 2: 2.45}      ## Schrittlänge je Schulterhöhe, siehe documents/presentation/fauna.md
const ROOM := 48

var wild: OmgWild
var _packs: Dictionary = {}             ## Modell -> Instanzgruppe
var _seen: Dictionary = {}              ## Tier -> [Blickrichtung, Weg, letzter Ort, frei, Neigung]
var _mood: Dictionary = {}              ## Rudel -> letzte Laune
var _startle := {}            ## Rudel -> Tick des Warnlauts
var _catches := {}            ## kurz sichtbare Beute, die pounce sofort verzehrt
var _due := 0.0
var _spears: Array = []                 ## [Speer, Spitze, Ziel, Zeit, Standort, Steigung]
var _aiming := false


func _ready() -> void:
	name = "Herds"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for kind in ["deer", "doe", "fawn", "wolf"]:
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
	if _aiming: OmgCrowd.throwing(PackedVector4Array())


func _howl(e: Dictionary) -> void:
	if Omg.mod("fx") != null:
		Omg.mod("fx").play("wolfruf", e.pos + Vector3.UP * 2.0, .89, 6.0)


func _kill(e: Dictionary) -> void:
	if e.by=="creature" and Omg.mod("life"):
		var best := INF
		var hunter: OmgCreature
		for c in Omg.mod("life").list.values():
			if c.act=="hunt" and c.phase=="do" and c.node and c.pos.distance_to(e.pos)<best:
				best = c.pos.distance_to(e.pos)
				hunter = c
		if hunter:
			var last: Array = _seen.get(hunter.goal.ref,[])
			var kind: String = e.kind if last.is_empty() else last[5]
			var scale_at: float = 1. if last.is_empty() else last[6]
			_catches[hunter.id] = [Omg.tick,kind,scale_at,e.pos]
			hunter.node.acting.catch_game()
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
		for id in _seen.keys():
			if not wild.beasts.has(id):
				_seen.erase(id)
	_listen(cam.global_position)
	var now := Omg.tick + clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0)
	var used := {"deer": 0, "doe": 0, "fawn": 0, "wolf": 0}
	var map := Omg.mod("discovery")
	var eye := cam.global_position
	var frustum := cam.get_frustum()
	for id in _catches.keys():
		_catch(id,now,used)
	for h in wild.herds.values():
		if Vector2(eye.x, eye.z).distance_to(h.mid) > FAR or map != null and not map.knows(wild._ground.on(h.mid.x, h.mid.y)):
			continue
		for id in h.ids:
			var animal: Dictionary = wild.beasts[id]
			var horizontal := wild.pos(animal,now)
			var point: Vector3 = wild._ground.on(horizontal.x,horizontal.y)
			if _inside(frustum,point):
				_show(animal,now,delta,used)
		if not h.meal.is_empty():
			_carcass(h.meal, used)
	for band in wild.hunters.bands.values():
		if not band.bag.is_empty() and Vector2(eye.x, eye.z).distance_to(band.bag[0]) < FAR:
			_carcass(band.bag, used)
	_fly(delta)
	for kind in _packs:
		_packs[kind].multimesh.visible_instance_count = used[kind]


## Etwas Platz lassen für tief stehende Sonne, Geweih und die Schrecksekunde.
func _inside(planes: Array[Plane], point: Vector3) -> bool:
	for plane in planes:
		if plane.distance_to(point)>19.: return false
	return true


func _catch(id: int, now: float, used: Dictionary) -> void:
	var prey: Array = _catches[id]
	var t: float = (now-prey[0])/Omg.SIM_HZ
	var c: OmgCreature = Omg.mod("life").list.get(id)
	if t>=2.6 or not c or not is_instance_valid(c.node) or is_instance_valid(c.load_):
		_catches.erase(id)
		return
	var kind: String = prey[1]
	if used[kind]>=ROOM or not c.node.body: return
	var skull: Transform3D = c.node.global_transform*c.node.body.skeleton.get_bone_global_pose(c.node.body.bone.head)
	var k: float = prey[2]*(1.-smoothstep(2.04,2.6,t))
	var axes := skull.basis.orthonormalized()*Basis(Vector3.UP,PI*.5)
	var center := skull*Vector3(0.,-.23,-1.03+.49*smoothstep(2.04,2.6,t))
	var lift := smoothstep(.0,.32,t)
	var at: Vector3 = prey[3].lerp(center-axes.y*.216*k,lift)
	_packs[kind].pose(used[kind],Transform3D(axes.scaled(Vector3.ONE*k),at),Batch.DEAD,0.,0.)
	used[kind]+=1


func _show(b: Dictionary, now: float, delta: float, used: Dictionary) -> void:
	var kind := Batch.model(wild.model(b),b)
	if used[kind] >= ROOM:
		return
	var p: Vector2 = wild.pos(b, now)
	var s: Array = _seen.get_or_add(b.id, [b.yaw, 0.0, p, Vector2.INF, Vector3.UP, kind, 1.])
	var alarm: float = (now-_startle[b.herd])/Omg.SIM_HZ if _startle.has(b.herd) else 3.
	if alarm<1.88:
		if s[3]==Vector2.INF: s[3] = s[2]
		p = (s[3] as Vector2).lerp(p,smoothstep(.94,1.88,alarm))
	else:
		s[3] = Vector2.INF
	var moved: Vector2 = p - s[2]
	var going: bool = now < b.t1 and b.a.distance_squared_to(b.b) > 0.01
	s[1] += moved.length() if moved.length() < 4.0 else 0.0
	s[2] = p
	if alarm>=.94: s[0] = lerp_angle(s[0], b.yaw, 1.0 - exp(-delta * (9.0 if b.run else 5.0)))
	var up: Vector3 = wild._ground.normal(p.x, p.y)
	s[4] = (s[4] as Vector3).lerp(up, 1.0 - exp(-delta * 6.0)).normalized()
	var k: float = wild.scale_of(b)
	s[5] = kind
	s[6] = k
	var clip: int = (2 if b.run else 1) if going else int(b.act)
	var speed := 1.0
	var phase := fposmod(b.id * 0.37, 1.0)
	if alarm<.94:
		clip = Batch.ALERT
		speed = 0.
		phase = alarm+.15*phase
	elif going or (alarm<1.88 and moved.length_squared()>.0001):
		if alarm<1.88: clip = Batch.RUN
		speed = 0.0
		var stride: float = STRIDE[clip] * wild.TALL[wild.model(b)] * k
		phase = fposmod(s[1]/stride + phase, 1.0)
		if Tracks.active and Tracks.active.visible and floorf(phase*2.)!=floorf((phase-moved.length()/stride)*2.):
			var side := Vector2.from_angle(-s[0])*(.14 if phase<.5 else -.14)*k
			var foot := p+side
			Tracks.active.press(wild._ground.on(foot.x,foot.y),s[0],Tracks.PAW if b.wolf else Tracks.HOOF,(.29 if b.wolf else .24)*k)
	elif clip == 6 and b.run:
		speed = 1.2
	var face := Basis(Quaternion(Vector3.UP, Vector3.UP.lerp(s[4], 0.75).normalized())) * Basis(Vector3.UP, s[0])
	var shade := 0.93 + 0.13 * fposmod(b.id * 0.618, 1.0)
	_packs[kind].pose(used[kind], Transform3D(face.scaled(Vector3.ONE * k), wild._ground.on(p.x, p.y)), clip, phase, speed, shade)
	used[kind] += 1


## Abwurf und Flug nutzen dieselbe Spielzeit. Der Startpunkt ist die Spitze
## des Speers, gut einen Meter vor der rechten Hand (crowd.gdshader).
func _spear(e: Dictionary) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(e.from) > 260.0:
		return
	var shaft := MeshInstance3D.new()
	shaft.mesh = _shaft()
	shaft.visible = false
	add_child(shaft)
	var src: Vector3 = e.from
	var ahead: Vector3 = (e.to-src)*Vector3(1.,0.,1.)
	if ahead.length_squared()<.001:
		shaft.queue_free()
		return
	ahead = ahead.normalized()
	var hand := src+ahead*.594+Vector3.UP.cross(ahead)*.272+Vector3.UP*.034
	var tangent: Vector3 = (e.to-hand+Vector3.UP*2.4).normalized()
	var tip := hand+tangent*1.03
	_spears.append([shaft,tip,e.to,-.45,src,tangent.y])


func _fly(delta: float) -> void:
	if _spears.is_empty(): return
	var arms := PackedVector4Array()
	for s in _spears.duplicate():
		s[3] += delta*maxf(Omg.speed,0.)
		var age: float = s[3]
		if age<.99 and arms.size()<4:
			arms.append(Vector4(s[4].x,s[4].z,age+.45,s[5]))
		if age<0.: continue
		if age>6.:
			s[0].queue_free()
			_spears.erase(s)
			continue
		if age-delta*Omg.speed>.45 and s[0].visible: continue
		var t := minf(1.,age/.45)
		var path: Vector3 = s[2]-s[1]
		var tip: Vector3 = s[1]+path*t+Vector3.UP*2.4*t*(1.-t)
		var way := (path+Vector3.UP*2.4*(1.-2.*t)).normalized()
		# Spitze des Flugmodells bei lokal -0,29 m, Gesamtlänge 2,14 m.
		var turn := Basis.looking_at(way,Vector3.UP).scaled_local(Vector3(1.,1.,.93))
		s[0].global_transform = Transform3D(turn,tip-way*.2697)
		s[0].visible = true
	if not arms.is_empty() or _aiming:
		_aiming = not arms.is_empty()
		OmgCrowd.throwing(arms)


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
		tip.bottom_radius = 0.073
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
		iron.albedo_color = Color(0.55, 0.54, 0.51)
		iron.metallic = 0.7
		iron.roughness = 0.4
		_stick.surface_set_material(1, iron)
	return _stick


## Die Beute, solange Wölfe daran fressen oder bis die Jäger sie holen: das liegende Tier, auf die Seite gelegt.
func _carcass(meal: Array, used: Dictionary) -> void:
	var kind := Batch.model(wild.model(meal[1]),meal[1])
	if used[kind] >= ROOM:
		return
	_packs[kind].pose(used[kind], down(wild._ground.on(meal[0].x, meal[0].y), meal[2], wild.scale_of(meal[1]), wild.TALL[wild.model(meal[1])]), Batch.DEAD, 0.3, 0.0, 0.86)
	used[kind] += 1


## Lage eines erlegten Tiers.
static func down(at: Vector3, yaw: float, k: float, _tall: float) -> Transform3D:
	var turn := Basis(Vector3.UP, yaw)
	return Transform3D(turn.scaled(Vector3.ONE * k), at)


## Hufe und Warnlaute, wenn ein Rudel aufbricht. Fehlt ein Klang, bleibt es still.
func _listen(eye: Vector3) -> void:
	var fx := Omg.mod("fx")
	for id in _startle.keys():
		var elapsed: int = Omg.tick-_startle[id]
		if elapsed>=2*Omg.SIM_HZ or not wild.herds.has(id):
			_startle.erase(id)
		elif elapsed>=.94*Omg.SIM_HZ and _mood.get(id)=="alert":
			var herd: Dictionary = wild.herds[id]
			_mood[id] = herd.mood
			if fx and herd.kind=="deer" and not herd.ids.is_empty():
				var p: Vector2 = _seen.get(herd.ids[0],[0,0,herd.mid])[2]
				var ground: Vector3 = wild._ground.on(p.x,p.y)
				fx.play("hufe",ground,1.19,0.)
				fx.burst("dust",ground+Vector3.UP*.3,.6)
	for h in wild.herds.values():
		if _startle.has(h.id): continue
		var was: String = _mood.get(h.id, h.mood)
		_mood[h.id] = h.mood
		if was == h.mood or h.mood != "flee" or fx == null:
			continue
		var at: Vector3 = wild._ground.on(h.mid.x, h.mid.y)
		if eye.distance_to(at) > 220.0:
			continue
		if Omg.mod("discovery") and not Omg.mod("discovery").knows(at): continue
		_startle[h.id] = Omg.tick
		_mood[h.id] = "alert"
		if h.kind == "deer":
			fx.play("rehschreck", at + Vector3.UP, 1.0, 3.0)
		else:
			fx.play("wolfjaul", at + Vector3.UP, .79, 0.0)
