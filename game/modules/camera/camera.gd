extends OmgModule
## Göttliche Kamera: stufenlos vom einzelnen Bewohner bis zur ganzen Insel.
##
## Ziehen mit der rechten Taste dreht, Rad zoomt auf den Mauszeiger zu, WASD/Pfeile
## verschieben. Das Greifen der Welt mit der linken Taste löst das Modul `hand` aus.

const NEAR := 5.0
const FAR := 1450.0

var faces: Array = []                   ## Schauseiten: [Ort, Drehung der Kamera davor]
var node: Camera3D
var focus := Vector3.ZERO               ## Bodenpunkt, um den sich alles dreht
var dist := 90.0
var yaw := 0.35
var pitch := 0.6                        ## Neigung in Radiant, 0 waagerecht
var enabled := false
## Setzt die Neigung selbst, solange der Spieler sie nicht verändert hat.
var auto_pitch := true
## Körper, in die die Kamera nie eintaucht: Callable() -> [[Ort, Radius], ...]
var solids: Array[Callable] = []

var _focus := Vector3.ZERO
var _dist := 90.0
var _yaw := 0.35
var _pitch := 0.6
var _shake := 0.0
var _turning := false
var _ground: OmgModule
var _flight: Dictionary = {}


func setup() -> void:
	Omg.config.define("controls/pan_speed", 1.0, {"min": 0.3, "max": 3.0, "group": "controls", "label": "camera.option.pan"})
	Omg.config.define("controls/turn_speed", 1.0, {"min": 0.3, "max": 3.0, "group": "controls", "label": "camera.option.turn"})
	Omg.config.define("controls/invert_y", false, {"group": "controls", "label": "camera.option.invert"})
	Omg.config.define("access/reduced_motion", false, {"group": "access", "label": "camera.option.calm"})
	Omg.config.define("access/shake", 1.0, {"min": 0.0, "max": 1.0, "group": "access", "label": "camera.option.shake"})


func world_begin(_p: Dictionary) -> void:
	_ground = Omg.mod("terrain")
	node = Camera3D.new()
	node.fov = 46
	node.far = 9000
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	node.make_current()
	jump(_ground.place("village"), 120.0, 0.35)


func world_end() -> void:
	faces = []
	node.queue_free()
	node = null
	enabled = false


## Sofort an einen Ort.
func jump(at: Vector3, d: float, turn: float = yaw, tilt := -1.0) -> void:
	focus = at
	dist = d
	yaw = turn
	auto_pitch = tilt < 0.0
	pitch = tilt if tilt >= 0.0 else natural(d)
	_flight = {}
	_snap()


## Sanfter Flug; bei reduzierter Bewegung wird gesprungen.
func fly(at: Vector3, d: float, seconds := 1.6, turn: float = yaw, tilt := -1.0) -> void:
	if Omg.config.get_value("access/reduced_motion", false):
		jump(at, d, turn, tilt)
		return
	_flight = {"t": 0.0, "len": seconds, "from": [_focus, _dist, _yaw, _pitch], "to": [at, d, _yaw + angle_difference(_yaw, turn), tilt if tilt >= 0.0 else natural(d)]}


## Fliegt zu einem Ort. Hat er eine Schauseite, dreht sich die Kamera davor.
func visit(at: Vector3, d := 60.0, seconds := 1.4) -> void:
	var turn := yaw
	for f: Array in faces:
		if f[0].distance_to(at) < 14.0:
			turn = f[1]
			d = minf(d, 34.0)
	fly(Omg.mod("terrain").on(at.x, at.z), d, seconds, turn)


func natural(d: float) -> float:
	return lerpf(0.30, 1.02, smoothstep(0.0, 1.0, log(d / NEAR) / log(FAR / NEAR)))


func shake(amount: float) -> void:
	_shake = minf(_shake + amount, 1.0)


func _snap() -> void:
	_focus = focus
	_dist = dist
	_yaw = yaw
	_pitch = pitch
	_place(0.0)


## Punkt unter dem Mauszeiger auf Boden oder Wasser.
func ground_at(screen: Vector2) -> Vector3:
	return _ground.ray(node.project_ray_origin(screen), node.project_ray_normal(screen))


## Verschiebt die Welt so, dass `grab` unter `screen` bleibt.
func drag(grab: Vector3, screen: Vector2) -> void:
	var o := node.project_ray_origin(screen)
	var d := node.project_ray_normal(screen)
	if d.y > -0.03:
		return
	var p := o + d * ((grab.y - o.y) / d.y)
	var move := grab - p
	move.y = 0
	move = move.limit_length(_dist * 1.2)
	focus += move
	_focus += move
	_keep()
	_place(0.0)


func _keep() -> void:
	focus.x = clampf(focus.x, -900, 900)
	focus.z = clampf(focus.z, -900, 900)


func _unhandled_input(e: InputEvent) -> void:
	if node == null or not enabled:
		return
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and e.pressed and not e.shift_pressed:
			zoom(-1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0, e.position)
		elif e.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_turning = e.pressed
	elif e is InputEventMouseMotion and _turning:
		var k: float = 0.0042 * Omg.config.get_value("controls/turn_speed", 1.0)
		yaw -= e.relative.x * k
		pitch = clampf(pitch + e.relative.y * k * (-1.0 if Omg.config.get_value("controls/invert_y", false) else 1.0), 0.04, 1.50)
		auto_pitch = false
		_flight = {}


## Eine Raststufe; negativ = heran. Der Punkt unter dem Zeiger bleibt stehen.
func zoom(step: float, screen: Vector2) -> void:
	_flight = {}
	var before := dist
	dist = clampf(dist * pow(1.19, step), NEAR, FAR)
	var g := ground_at(screen)
	if g != Vector3.INF:
		var k := 1.0 - dist / before
		focus += Vector3(g.x - focus.x, 0, g.z - focus.z) * k
	if auto_pitch:
		pitch = natural(dist)
	_keep()


func _process(delta: float) -> void:
	if node == null:
		return
	if enabled:
		var m := Vector2.ZERO
		if get_viewport().gui_get_focus_owner() == null:
			m.x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
			m.y = float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
			yaw += (float(Input.is_physical_key_pressed(KEY_Q)) - float(Input.is_physical_key_pressed(KEY_E))) * delta * 1.6
		if m != Vector2.ZERO:
			_flight = {}
			focus += Vector3(m.x, 0, m.y).normalized().rotated(Vector3.UP, yaw) * delta * (dist * 0.95 + 4.0) * float(Omg.config.get_value("controls/pan_speed", 1.0))
			_keep()
	if not _flight.is_empty():
		_flight.t = minf(_flight.t + delta / _flight.len, 1.0)
		var s := smoothstep(0.0, 1.0, _flight.t)
		var a: Array = _flight.from
		var b: Array = _flight.to
		var hop := sin(s * PI) * minf(a[0].distance_to(b[0]) * 0.25, 180.0)
		focus = a[0].lerp(b[0], s)
		dist = exp(lerpf(log(a[1]), log(b[1]), s)) + hop
		yaw = lerpf(a[2], b[2], s)
		pitch = lerpf(a[3], b[3], s)
		if _flight.t >= 1.0:
			_flight = {}
	focus.y = maxf(_ground.height(focus.x, focus.z), 0.0) if _ground.inside(focus.x, focus.z) else 0.0
	var f := 1.0 - exp(-delta * 13.0)
	_focus = _focus.lerp(focus, f)
	_dist = lerpf(_dist, dist, f)
	_yaw = lerpf(_yaw, yaw, f)
	_pitch = lerpf(_pitch, pitch, f)
	_place(delta)


## Schiebt einen Kamerapunkt aus allen angemeldeten Körpern heraus, zuerst entlang des Blicks zurück.
func _clear(p: Vector3) -> Vector3:
	for f in solids:
		for i in 3:
			var free := true
			for s in f.call():
				var room: float = s[1] * 1.45 + 0.4
				if p.distance_to(s[0]) < room:
					free = false
					var away: Vector3 = (p - s[0]).normalized() + Basis(Vector3.UP, _yaw).z * 0.6 + Vector3.UP * 0.15
					p = s[0] + away.normalized() * room
			if free:
				break
	return p


func _place(delta: float) -> void:
	var b := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -_pitch)
	var p := _focus + Vector3.UP * minf(1.3, _dist * 0.05) + b.z * _dist
	if _ground.inside(p.x, p.z):
		p.y = maxf(p.y, maxf(_ground.height(p.x, p.z), _ground.water(p.x, p.z)) + 1.2 + _dist * 0.02)
	p = _clear(p)
	node.position = p
	node.basis = Basis.looking_at(_focus + Vector3.UP * minf(1.3, _dist * 0.05) - p) if p.distance_squared_to(_focus) > 0.1 else b
	node.near = clampf(_dist * 0.012, 0.08, 2.0)
	_shake = maxf(_shake - delta * 1.8, 0.0)
	var k: float = _shake * _shake * float(Omg.config.get_value("access/shake", 1.0)) if not Omg.config.get_value("access/reduced_motion", false) else 0.0
	node.h_offset = sin(Time.get_ticks_msec() * 0.053) * k * _dist * 0.012
	node.v_offset = cos(Time.get_ticks_msec() * 0.047) * k * _dist * 0.012
