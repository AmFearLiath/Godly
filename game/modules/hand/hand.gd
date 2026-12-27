extends OmgModule
## Die göttliche Hand: schwebt unter dem Mauszeiger, greift, trägt, wirft, pflanzt
## und streichelt. Linke Taste auf leerem Boden zieht die Welt.

## Ziel unter dem Zeiger hat gewechselt.
signal hovered(target: Dictionary)
signal grabbed(thing: OmgThing)
signal released(thing: OmgThing, speed: float)

const REACH := 6000.0

var root: Node3D
var body: OmgBody
var pose: OmgHandPose
var skin: ShaderMaterial
var enabled := false
## Ziel unter dem Zeiger: type (ground, plant, building, person, thing, creature ...), id, at, ref
var target: Dictionary = {}
var held: OmgThing
## Punkt, auf den die Hand zeigt.
var spot := Vector3.ZERO
var velocity := Vector3.ZERO
## Übernimmt ein Modul die linke Taste (z. B. Wunder), steht hier seine Funktion (Phase, Ort).
var capture := Callable()
var gesture := "rest"
## Anheben mit Umschalt + Mausrad, in Metern.
var lift := 0.0
var power := 0.0                        ## Leuchten der Zeichen, 0..1

var _cam: OmgModule
var _ground: OmgModule
var _mouse := Vector2.ZERO
var _drag := Vector3.INF
var _trail: Array = []
var _pos := Vector3.ZERO
var _tilt := Vector2.ZERO
var _size := 1.0
var _stroke := 0.0
var _down := false
var _touch := 0                         ## Kreatur, die gerade gestreichelt wird
var _slapped := 0.0
var _fade := 1.0
var _light: OmniLight3D


func setup() -> void:
	Omg.events.define("hand_grab", {"type": TYPE_STRING, "id": TYPE_INT})
	Omg.events.define("hand_throw", {"type": TYPE_STRING, "speed": TYPE_FLOAT, "pos": TYPE_VECTOR3})
	Omg.events.define("stroke", {"id": TYPE_INT, "amount": TYPE_FLOAT})


func world_begin(_p: Dictionary) -> void:
	_cam = Omg.mod("camera")
	_ground = Omg.mod("terrain")
	root = Node3D.new()
	root.name = "Hand"
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(root)
	body = OmgBody.make("res://assets/bodies/hand.res")
	skin = ShaderMaterial.new()
	skin.shader = load("res://shaders/skin.gdshader")
	skin.set_shader_parameter("skin_n", OmgMaterials.tex("skin_n"))
	skin.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	body.view.material_override = skin
	body.view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(body)
	pose = OmgHandPose.new(body)
	_light = OmniLight3D.new()
	_light.omni_range = 4.0
	_light.light_energy = 0.0
	_light.position = Vector3(0, -0.5, -0.8)
	root.add_child(_light)


func world_end() -> void:
	held = null
	target = {}
	enabled = false
	root.queue_free()
	root = null


func _unhandled_input(e: InputEvent) -> void:
	if root == null or not enabled:
		return
	if e is InputEventMouseMotion:
		_mouse = e.position
		if _drag != Vector3.INF:
			_cam.drag(_drag, _mouse)
		elif _down and target.get("type", "") == "creature" and held == null:
			_stroke += e.relative.length()
	elif e is InputEventMouseButton:
		_mouse = e.position
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_press()
			else:
				_release()
		elif e.shift_pressed and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			lift = clampf(lift + (1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0) * _cam.dist * 0.06, 0.0, 160.0)


func _press() -> void:
	_down = true
	if capture.is_valid():
		capture.call("press", spot)
		return
	if held != null:
		return
	if not grab(target):
		if target.get("type", "") == "creature":
			_touch = target.id
			Omg.events.send("stroke", {"id": _touch, "amount": 0.0})
		else:
			_drag = spot


func _release() -> void:
	_down = false
	_touch = 0
	_drag = Vector3.INF
	if capture.is_valid():
		capture.call("release", spot)
	elif held != null:
		let_go()
	_stroke = 0.0


## Greift ein Ziel. Liefert falsch, wenn dort nichts zu greifen ist.
func grab(t: Dictionary) -> bool:
	var got: OmgThing
	match t.get("type", ""):
		"plant": got = Omg.mod("flora").uproot(t.id)
		"person": got = Omg.mod("settlement").lift(t.id)
		"building": got = Omg.mod("structures").tear(t.id, t.at)
		"thing": got = t.ref if is_instance_valid(t.ref) else null
	if got == null:
		return false
	held = got
	held.held = true
	held.gravity_scale = 0.0
	held.sleeping = false
	held.can_sleep = false
	grabbed.emit(got)
	Omg.events.send("hand_grab", {"type": t.type, "id": int(t.get("id", 0))})
	return true


## Lässt los: langsam über dem Boden wird abgesetzt oder eingepflanzt, sonst geworfen.
func let_go() -> void:
	var t := held
	held = null
	if not is_instance_valid(t):
		return
	t.held = false
	t.gravity_scale = 1.0
	t.can_sleep = true
	var v := _swing()
	var speed := v.length()
	var p := t.global_position
	var low: float = p.y - _ground.height(p.x, p.z)
	if speed < 3.5 + _cam.dist * 0.03 and low < maxf(4.0, _cam.dist * 0.10) and lift < 1.0:
		if t.kind == "person":
			t.data.harm = 0.0
			Omg.mod("settlement").put(t)
			released.emit(t, 0.0)
			return
		if t.kind == "plant" and not _ground.is_wet(p.x, p.z) and not Omg.mod("flora").info[t.data.kind].get("round", false) and not _at_store(p):
			Omg.mod("flora").plant(t.data.kind, p, t.data.size, 1.0, t.rotation.y)
			Omg.mod("things").remove(t)
			released.emit(t, 0.0)
			return
		v *= 0.2
	elif speed > 6.0:
		v += Vector3.UP * speed * 0.38
	t.linear_velocity = v.limit_length(95.0)
	t.before = t.linear_velocity
	t.angular_velocity = Vector3(v.z, 0, -v.x) * 0.06
	released.emit(t, speed)
	if speed > 6.0:
		Omg.events.send("hand_throw", {"type": t.kind, "speed": speed, "pos": p})
		if t.kind == "person":
			var town := Omg.mod("settlement")
			town.deed("throw", p, 60.0, -0.8, 0.8, 0.6)


func _at_store(p: Vector3) -> bool:
	var town := Omg.mod("settlement")
	if town == null or town.towns.is_empty():
		return false
	var b: Object = Omg.mod("structures").list.get(town.towns[0].store)
	return b != null and b.at.origin.distance_to(p) < 11.0


## Schwung der letzten Augenblicke, in Metern je Sekunde.
func _swing() -> Vector3:
	if _trail.size() < 2:
		return Vector3.ZERO
	var a: Array = _trail[0]
	var b: Array = _trail[-1]
	var dt: float = b[1] - a[1]
	return (b[0] - a[0]) / maxf(dt, 0.02) if dt > 0.0 else Vector3.ZERO


## Sucht das Ziel unter einem Bildpunkt.
func look_under(screen: Vector2) -> Dictionary:
	var from: Vector3 = _cam.node.project_ray_origin(screen)
	var dir: Vector3 = _cam.node.project_ray_normal(screen)
	var g: Vector3 = _ground.ray(from, dir)
	if g == Vector3.INF:
		var flat := Vector3(dir.x, 0, dir.z).normalized()
		g = Vector3(from.x, 0, from.z) + flat * 900.0
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * REACH, 2 | 4 | 8 | 16)
	if held != null and is_instance_valid(held):
		q.exclude = [held.get_rid()]
	var hit := root.get_world_3d().direct_space_state.intersect_ray(q)
	var best := {"type": "ground", "id": 0, "at": g}
	var reach := from.distance_to(g)
	if not hit.is_empty() and from.distance_to(hit.position) < reach + 0.4:
		reach = from.distance_to(hit.position)
		best = {"type": "ground", "id": 0, "at": hit.position}
		var o: Object = hit.collider
		if o is OmgThing:
			best = {"type": "person" if o.kind == "person" else "thing", "id": 0, "at": hit.position, "ref": o}
			if o.kind == "person":
				best.type = "thing"
		elif o is Node and o.has_meta("omg_target"):
			best = {"type": o.get_meta("omg_target"), "id": int(o.get_meta("omg_id", 0)), "at": hit.position, "ref": o}
		else:
			var flora := Omg.mod("flora")
			var build := Omg.mod("structures")
			if flora != null and flora.of_body(hit.rid) >= 0:
				best = {"type": "plant", "id": flora.of_body(hit.rid), "at": hit.position}
			elif build != null and build.of_body(hit.rid) >= 0:
				best = {"type": "building", "id": build.of_body(hit.rid), "at": hit.position}
	var town := Omg.mod("settlement")
	if town != null and best.type in ["ground", "building", "plant"] and _cam.dist < 260.0:
		var id: int = town.people.pick(g.x, g.z, clampf(_cam.dist * 0.018, 0.9, 5.0))
		if id > 0 and from.distance_to(g) <= reach + 2.5:
			best = {"type": "person", "id": id, "at": town.person(id).pos}
	return best


## Lesbarer Name eines Ziels in der gewählten Sprache.
func label(t: Dictionary) -> String:
	match t.get("type", ""):
		"person": return Omg.mod("settlement").full_name(t.id)
		"plant":
			var f := Omg.mod("flora")
			return Omg.loc.text("flora.kind." + f.kinds[f.kind[t.id]])
		"building": return Omg.loc.text("structures.kind." + Omg.mod("structures").list[t.id].kind)
		"thing":
			var o: OmgThing = t.ref
			if not is_instance_valid(o):
				return ""
			if o.kind == "plant":
				return Omg.loc.text("flora.kind." + str(o.data.kind))
			if o.kind == "person":
				return Omg.mod("settlement").full_name(int(o.data.id))
			return Omg.loc.text("things.kind." + o.kind)
		"creature": return Omg.mod("life").label(t.id)
	return ""


func _process(delta: float) -> void:
	if root == null:
		return
	var show := enabled and not Omg.world.is_empty()
	_fade = move_toward(_fade, 1.0 if show else 0.0, delta * 3.0)
	root.visible = _fade > 0.01
	if not show:
		return
	var fresh := look_under(_mouse)
	if _touch > 0 and Omg.mod("life").list.has(_touch):
		var c: OmgCreature = Omg.mod("life").list[_touch]
		if fresh.type != "creature":
			fresh = {"type": "creature", "id": _touch, "at": c.pos + Vector3.UP * 1.9 * c.size()}
	if fresh.type != target.get("type") or fresh.id != target.get("id") or fresh.get("ref") != target.get("ref"):
		target = fresh
		hovered.emit(target)
	else:
		target.at = fresh.at
	var g: Vector3 = target.at
	if held != null or _drag != Vector3.INF or capture.is_valid():
		g = _cam.ground_at(_mouse)
		if g == Vector3.INF:
			g = spot
	spot = g
	if capture.is_valid() and _down:
		capture.call("move", spot)
	# Langsam streicheln lobt, ein schneller Hieb straft.
	_slapped = maxf(_slapped - delta, 0.0)
	if _down and target.type == "creature" and _stroke > 0.0:
		var fast := _stroke / maxf(delta, 0.004)
		if fast > 2600.0 and _slapped <= 0.0:
			_slapped = 0.7
			Omg.events.send("slap", {"id": target.id, "power": clampf(fast / 7000.0, 0.3, 1.0)})
		elif fast < 1600.0 and _slapped <= 0.0:
			Omg.events.send("stroke", {"id": target.id, "amount": _stroke})
		_stroke = 0.0
	_size = lerpf(_size, clampf(_cam.dist * 0.078, 0.75, 95.0), 1.0 - exp(-delta * 10.0))
	var hang := _load()
	var back := Basis(Vector3.UP, _cam._yaw)
	var want: Vector3 = spot + Vector3.UP * (lift + hang + _size * 0.95) + back * Vector3(0.52, 0, 0.90) * _size
	var old := _pos
	_pos = _pos.lerp(want, 1.0 - exp(-delta * (22.0 if held == null else clampf(26.0 - held.mass * 0.0016, 9.0, 24.0)))) if _pos.distance_to(want) < _cam.dist * 3.0 else want
	velocity = velocity.lerp((_pos - old) / maxf(delta, 0.001), 1.0 - exp(-delta * 18.0))
	_trail.append([_pos, Time.get_ticks_usec() / 1e6])
	while _trail.size() > 2 and _trail[-1][1] - _trail[0][1] > 0.11:
		_trail.pop_front()
	# Neigung aus der Bewegung: die Hand legt sich in die Kurve.
	var side := back.inverse() * velocity / maxf(_size * 22.0, 1.0)
	_tilt = _tilt.lerp(Vector2(clampf(side.x, -0.9, 0.9), clampf(side.z, -0.9, 0.9)), 1.0 - exp(-delta * 9.0))
	var t := Time.get_ticks_msec() * 0.001
	var idle := Vector3(sin(t * 0.9) * 0.03, sin(t * 1.3) * 0.035, 0)
	root.global_transform = Transform3D((back * Basis(Vector3.UP, 0.50) * Basis(Vector3.RIGHT, -0.34 + _tilt.y * 0.55 + idle.y) * Basis(Vector3.BACK, -_tilt.x * 0.7 + idle.x)).scaled(Vector3.ONE * _size), _pos + Vector3.UP * sin(t * 1.1) * _size * 0.03)
	gesture = _choose()
	pose.toward(gesture, 1.0 - exp(-delta * 13.0))
	power = lerpf(power, 1.0 if capture.is_valid() else (0.45 if held != null else 0.18), 1.0 - exp(-delta * 4.0))
	skin.set_shader_parameter("power", power)
	skin.set_shader_parameter("fade", _fade)
	_light.light_color = Omg.look.color("glow")
	_light.omni_range = _size * 5.0
	_light.light_energy = (0.25 + power * 1.6) * (0.35 + _sky_night() * 1.2)
	Omg.shader_global("omg_hand", Vector4(spot.x, _pos.y - _size, spot.z, clampf(_size, 0.8, 9.0)) if lift < 2.0 else Vector4(0, -999, 0, 0.1))


func _sky_night() -> float:
	var sky := Omg.mod("sky")
	return sky.night if sky != null else 0.0


## Freiraum, den die gehaltene Last nach unten braucht.
func _load() -> float:
	if held == null or not is_instance_valid(held):
		return 0.0
	return clampf(held.center_of_mass.y * 0.5 + 1.0, 0.6, 5.0)


func _choose() -> String:
	if capture.is_valid():
		return "cast"
	if held != null:
		return "pinch" if held.kind == "person" else "grab"
	if _drag != Vector3.INF:
		return "fist"
	match target.get("type", ""):
		"person", "building": return "point"
		"plant", "thing": return "open"
		"creature": return "flat"
	return "rest"


func _physics_process(delta: float) -> void:
	if held == null or root == null:
		return
	if not is_instance_valid(held):
		held = null
		return
	# Federnde Führung: Lasten schwingen nach und stoßen an, statt durch Wände zu gleiten.
	var hold := root.global_position + root.global_basis.orthonormalized() * Vector3(0.0, -0.42, -0.75) * _size - Vector3.UP * held.center_of_mass.y * 0.55
	var to := hold - held.global_position
	held.linear_velocity = held.linear_velocity.lerp((to * 14.0).limit_length(140.0), 1.0 - exp(-delta * clampf(30.0 - held.mass * 0.002, 12.0, 30.0)))
	var up := held.global_basis.y
	var turn := up.cross(Vector3.UP) * 7.0 - held.angular_velocity * 3.0
	held.angular_velocity += turn * delta * 6.0
