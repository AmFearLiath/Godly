class_name OmgThumbs
extends Node
## Vorschaubilder der Gebäude, aus den echten Bauteilen gerendert. Höchstens eines je Bild,
## damit das Öffnen der Bauleiste nicht ruckelt; danach liegen sie im Vorrat.

static var _done: Dictionary = {}
var _queue: Array = []
var _view: SubViewport
var _root: Node3D
var _cam: Camera3D
var _now := ""
var _left := 0


## Füllt `target.texture`, sobald das Bild da ist.
func want(kind: String, target: TextureRect) -> void:
	if _done.has(kind):
		target.texture = _done[kind]
	else:
		_queue.append([kind, target])


func _process(_delta: float) -> void:
	if _now != "":
		_left -= 1
		if _left > 0:
			return
		_done[_now] = ImageTexture.create_from_image(_view.get_texture().get_image())
		for q in _queue.duplicate():
			if q[0] == _now:
				if is_instance_valid(q[1]):
					q[1].texture = _done[_now]
				_queue.erase(q)
		_now = ""
		_root.queue_free()
		_root = null
		if _queue.is_empty():
			_view.queue_free()
			_view = null
		return
	if _queue.is_empty() or Omg.mod("structures") == null:
		return
	_now = _queue[0][0]
	_left = 3
	if _view == null:
		_open()
	_place(_now)


func _open() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(128, 128)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.environment.ambient_light_energy = 1.25
	_view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 40, 0)
	sun.light_energy = 2.4
	sun.light_color = Color(1.0, 0.94, 0.84)
	_view.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 26
	_view.add_child(_cam)


func _place(kind: String) -> void:
	var build := Omg.mod("structures")
	_root = Node3D.new()
	_view.add_child(_root)
	var all := AABB()
	var parts: Array = build.plan(kind, build.info[kind].get("style", "timber"), 3) if build.info.has(kind) else [{"k": "decor_veggies", "p": Vector3.ZERO, "y": 0.0}]
	for p in parts:
		var m := MeshInstance3D.new()
		m.mesh = build.mesh(p.k)
		if m.mesh == null:
			continue
		m.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(p.y)), p.p)
		_root.add_child(m)
		var b: AABB = m.transform * m.mesh.get_aabb()
		b = b.intersection(AABB(Vector3(-100, -0.2, -100), Vector3(200, 200, 200)))
		all = b if all.size == Vector3.ZERO else all.merge(b)
	var r := maxf(all.size.length() * 0.5, 0.6)
	_cam.position = all.get_center() + Vector3(0.55, 0.5, 1.0).normalized() * r * 4.3
	_cam.look_at(all.get_center())
