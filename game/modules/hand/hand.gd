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
var bond: Node3D
var skin: ShaderMaterial
var enabled := false
## Ziel unter dem Zeiger: type (ground, plant, building, person, thing, creature ...), id, at, ref
var target: Dictionary = {}
var held: OmgThing:
	get: return _holding.held(Omg.actions.me)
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
var _holding: OmgModule:
	get: return Omg.mod("touch")
var _ground: OmgModule
var _mouse := Vector2.ZERO
var _drag := Vector3.INF
var _trail: Array = []
var _pos := Vector3.ZERO
var _tilt := Vector2.ZERO
var _size := 1.0
var _stroke := 0.0
var _petted := 0.0
var _pet_due := 0.0
var _down := false
var _touch := 0                         ## Kreatur, die gerade gestreichelt wird
var _slapped := 0.0
var _fade := 1.0
var _light: OmniLight3D


func setup() -> void:
	Omg.config.define("controls/hand_size", 0.65, {"min": 0.35, "max": 1.2, "group": "controls", "label": "hand.option.size"})
	if not Omg.is_headless():
		Input.set_custom_mouse_cursor(load("res://modules/hand/cursor.svg"), Input.CURSOR_ARROW, Vector2(3, 3))


func start() -> void:
	_holding.taken.connect(func(who: int, t: OmgThing) -> void: if who == Omg.actions.me: grabbed.emit(t))
	_holding.dropped.connect(func(who: int, t: OmgThing, speed: float) -> void: if who == Omg.actions.me: released.emit(t, speed))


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
	if Omg.mod("life"):
		bond = preload("res://modules/fx/bond.gd").new()
		add_child(bond)


func world_end() -> void:
	target = {}
	enabled = false
	if bond:
		bond.queue_free()
		bond = null
	_release_touch()
	_drag = Vector3.INF
	_slapped = 0.
	root.queue_free()
	root = null


## Auch über einem Knopf loslassen können. Dort erreicht die Freigabe
## die unbehandelte Eingabe der Welt sonst nicht mehr.
func _input(e: InputEvent) -> void:
	if _touch!=0 and e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		_mouse = e.position
		_release()
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if root == null or not enabled:
		return
	if e is InputEventMouseMotion:
		_mouse = e.position
		if _drag != Vector3.INF:
			_cam.drag(_drag, _mouse)
		elif _touch!=0 and _down and not capture.is_valid():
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
		if target.get("type", "") == "creature" and Input.is_key_pressed(KEY_SHIFT):
			Omg.actions.request("creature_lift", {"id": target.id})
		elif target.get("type", "") == "creature":
			_touch = target.id
			Omg.actions.request("stroke", {"id": _touch, "amount": 0.0})
		elif target.get("type", "") == "find" and Omg.mod("life") != null and Omg.mod("life").menu != null and not Omg.mod("finds").uses(target.id).is_empty():
			# Erst nach diesem Klick öffnen, sonst schließt er das Menü gleich wieder.
			Omg.mod("life").menu.open.call_deferred(target.duplicate(), _mouse)
		else:
			_drag = spot


func _release_touch() -> void:
	_down = false
	_touch = 0
	_petted = 0.
	_stroke = 0.


func _release() -> void:
	if _touch!=0 and (_stroke>0. or _petted>0.):
		_pet_due = 0.
		_rub(get_process_delta_time())
	_release_touch()
	_drag = Vector3.INF
	if capture.is_valid():
		capture.call("release", spot)
	elif held != null:
		let_go()
	elif lifted() != null:
		Omg.actions.request("creature_drop", {"v": _swing(), "view": _cam.dist})
	_stroke = 0.0


## Greift ein Ziel. Liefert falsch, wenn dort nichts zu greifen ist.
func grab(t: Dictionary) -> bool:
	var kind: String = t.get("type", "")
	if not kind in ["plant", "person", "building", "thing", "stock", "beast"] or kind == "thing" and not is_instance_valid(t.ref):
		return false
	Omg.actions.request("grab", {"type": kind, "id": int(t.ref.id if kind == "thing" else t.id), "at": t.at})
	# Im Netz kommt die Antwort einen Augenblick später; bis dahin gilt der Griff als versucht.
	return held != null or Omg.actions.transport.is_valid()


## Die Kreatur, die dieser Spieler gerade trägt, oder null.
func lifted() -> OmgCreature:
	var life := Omg.mod("life")
	return life.lift.of(Omg.actions.me) if life != null else null


func let_go() -> void:
	Omg.actions.request("drop", {"v": _swing(), "lift": lift, "view": _cam.dist})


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
	if town != null and best.type in ["ground", "building"] and _cam.dist < 160.0:
		var pile: int = town.stock.under(from, dir)
		if pile >= 0:
			return {"type": "stock", "id": pile, "at": town.stock.spot(town.town(pile / 4), pile % 4).origin}
	if town != null and best.type in ["ground", "building", "plant"] and _cam.dist < 260.0:
		var id: int = town.people.pick(g.x, g.z, clampf(_cam.dist * 0.018, 0.9, 5.0))
		if id > 0 and from.distance_to(g) <= reach + 2.5:
			best = {"type": "person", "id": id, "at": town.person(id).pos}
	var wild := Omg.mod("wild")
	if wild != null and best.type in ["ground", "plant"] and _cam.dist < 260.0:
		var id: int = wild.under(from, dir, clampf(_cam.dist * 0.018, 0.8, 4.5))
		if id > 0 and from.distance_to(wild.place(id)) <= reach + 3.0:
			best = {"type": "beast", "id": id, "at": wild.place(id)}
	var map := Omg.mod("discovery")
	if map != null and not best.type in ["ground", "creature"] and not map.knows(best.at):
		return {"type": "ground", "id": 0, "at": g}
	if town != null and best.type == "ground" and _cam.dist < 160.0:
		var f: Dictionary = town.crops.under(best.at)
		if not f.is_empty() and (map == null or map.knows(f.at)):
			best = {"type": "field", "id": f.site, "at": best.at}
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
			# Erst prüfen, dann zuweisen: Das Ding kann eben verschwunden sein, während die Maus noch darauf zeigt.
			if not is_instance_valid(t.ref):
				return ""
			var o: OmgThing = t.ref
			if o.kind == "plant":
				return Omg.loc.text("flora.kind." + str(o.data.kind))
			if o.kind == "person":
				return Omg.mod("settlement").full_name(int(o.data.id))
			if o.kind == "beast":
				return Omg.mod("wild").title(o.data.beast)
			if o.kind == "goods":
				return Omg.loc.text("settlement.stock.%d" % int(o.data.res))
			if o.kind == "prop":
				return Omg.mod("mishaps").noun(o.data.thing)
			return Omg.loc.text("things.kind." + o.kind)
		"stock": return Omg.loc.text("settlement.stock.%d" % (int(t.id) % 4))
		"creature": return Omg.mod("life").label(t.id)
		"find": return Omg.mod("finds").label(t.id)
		"beast": return Omg.mod("wild").label(t.id)
		"field": return Omg.loc.text("settlement.field." + str(Omg.mod("settlement").crops.find(t.id).get("kind", "wheat")))
	return ""


## Über Knöpfen und Fenstern liegt die Hand hinter der Tafel, dort übernimmt der Mauszeiger.
func _point() -> void:
	var want := Input.MOUSE_MODE_VISIBLE if get_viewport().gui_get_hovered_control() != null else Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode != want:
		Input.mouse_mode = want


func _process(delta: float) -> void:
	if root == null:
		return
	var show := enabled and not Omg.world.is_empty()
	_fade = move_toward(_fade, 1.0 if show else 0.0, delta * 3.0)
	root.visible = _fade > 0.01
	if not show:
		if _touch!=0: _release_touch()
		return
	_point()
	var fresh := look_under(_mouse)
	if _touch > 0 and Omg.mod("life").list.has(_touch):
		var c: OmgCreature = Omg.mod("life").list[_touch]
		if fresh.type != "creature" or fresh.id!=_touch:
			fresh = {"type": "creature", "id": _touch, "at": c.pos + Vector3.UP * 1.9 * c.size()}
	if fresh.type != target.get("type") or fresh.id != target.get("id") or fresh.get("ref") != target.get("ref"):
		target = fresh
		hovered.emit(target)
	else:
		target.at = fresh.at
	var g: Vector3 = target.at
	if held != null or lifted() != null or _drag != Vector3.INF or capture.is_valid():
		g = _cam.ground_at(_mouse)
		if g == Vector3.INF:
			g = spot
	spot = g
	if capture.is_valid() and _down:
		capture.call("move", spot)
	# Langsam streicheln lobt, ein schneller Hieb straft.
	_slapped = maxf(_slapped - delta, 0.0)
	if _touch!=0 and _down and not capture.is_valid() and Omg.mod("life").list.has(_touch):
		_rub(delta)
	# Am unteren Bildrand liegt der Boden dicht vor der Kamera; dort muss die Hand kleiner sein, sonst verdeckt sie alles.
	var away: float = _cam.node.global_position.distance_to(spot)
	_size = lerpf(_size, clampf(minf(_cam.dist, away) * 0.078, 0.4, 95.0) * float(Omg.config.get_value("controls/hand_size")), 1.0 - exp(-delta * 10.0))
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
	var h: Object = _holding.hand(Omg.actions.me)
	h.active = true
	h.live = spot
	h.hold = root.global_position + root.global_basis.orthonormalized() * Vector3(0.0, -0.42, -0.75) * _size
	h.look = [root.global_transform, gesture]
	gesture = _choose()
	pose.toward(gesture, 1.0 - exp(-delta * 13.0))
	power = lerpf(power, 1.0 if capture.is_valid() else (0.45 if held != null else 0.18), 1.0 - exp(-delta * 4.0))
	skin.set_shader_parameter("power", power)
	skin.set_shader_parameter("fade", _fade)
	_light.light_color = Omg.look.color("glow")
	_light.omni_range = _size * 5.0
	_light.light_energy = (0.25 + power * 1.6) * (0.35 + _sky_night() * 1.2)
	Omg.shader_global("omg_hand", Vector4(spot.x, _pos.y - _size, spot.z, clampf(_size, 0.8, 9.0)) if lift < 2.0 else Vector4(0, -999, 0, 0.1))


func _rub(delta: float) -> void:
	if _stroke > 0.0:
		var fast := _stroke / maxf(delta, .00833)
		if fast > 2600.0 and _slapped <= 0.0:
			_slapped = 0.7
			_petted = 0.0
			Omg.actions.request("slap", {"id": _touch, "power": clampf(fast / 7000.0, 0.3, 1.0)})
		elif fast < 1600.0 and _slapped <= 0.0:
			_petted += _stroke
		_stroke = 0.0
	# Gebündelt melden; das schont im Netz die Leitung.
	_pet_due -= delta
	if _petted > 0.0 and _pet_due <= 0.0:
		_pet_due = 0.1
		Omg.actions.request("stroke", {"id": _touch, "amount": _petted})
		_petted = 0.0


func _sky_night() -> float:
	var sky := Omg.mod("sky")
	return sky.night if sky != null else 0.0


## Freiraum, den die gehaltene Last nach unten braucht.
func _load() -> float:
	var pet := lifted()
	if pet != null:
		return pet.air + pet.size() * 2.2
	if held == null or not is_instance_valid(held):
		return 0.0
	return clampf(held.center_of_mass.y * 0.5 + 1.0, 0.6, 5.0)


func _choose() -> String:
	if capture.is_valid():
		return "cast"
	if held != null:
		return "pinch" if held.kind == "person" else "grab"
	if lifted() != null:
		return "pinch"
	if _drag != Vector3.INF:
		return "fist"
	match target.get("type", ""):
		"person", "building": return "point"
		"plant", "thing", "stock", "beast": return "open"
		"creature": return "flat"
	return "rest"
