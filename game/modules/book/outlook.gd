class_name OmgOutlook
extends Control
## Fenster in die Welt: zeigt einen Ort oder ein Tier live, ohne dass die Kamera des Spielers umzieht.

var at := Vector3.INF                   ## Blickziel
var follow := Callable()                ## liefert laufend ein neues Blickziel, falls gesetzt
var dist := 34.0
var tilt := 0.62
var yaw := 0.6
var spin := 0.03                        ## langsame Fahrt um das Ziel, rad/s
var _view: SubViewport
var _cam: Camera3D
var _frame := 0


func _ready() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	_view = SubViewport.new()
	_view.own_world_3d = false
	_view.world_3d = get_viewport().world_3d
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_view.msaa_3d = Viewport.MSAA_2X
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	_cam.far = 900.0
	_cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	_view.add_child(_cam)
	_cam.current = true
	material = ShaderMaterial.new()
	material.shader = preload("res://modules/book/outlook.gdshader")
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	if _view == null:
		return
	_view.size = Vector2i(size.clamp(Vector2(64, 64), Vector2(1100, 1100)))
	material.set_shader_parameter("extent", size)
	queue_redraw()


func _process(delta: float) -> void:
	var want: Vector3 = follow.call() if follow.is_valid() else at
	visible = want.is_finite()
	if not visible:
		return
	at = want if not at.is_finite() or not follow.is_valid() else at.lerp(want, 1.0 - exp(-delta * 4.0))
	if not Omg.config.get_value("access/reduced_motion"):
		yaw += delta * spin
	var out := Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt)) * dist
	var eye := at + out
	var ground := Omg.mod("terrain")
	if ground != null:
		eye.y = maxf(eye.y, ground.height(eye.x, eye.z) + 3.0)
	_cam.look_at_from_position(eye, at + Vector3.UP * dist * 0.03)
	# Jedes dritte Bild genügt; das Buch deckt die große Ansicht ohnehin zu.
	_frame += 1
	if _frame % 3 == 1:
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	material.set_shader_parameter("rim", Omg.look.color("metal_edge"))


func _draw() -> void:
	draw_texture_rect(_view.get_texture(), Rect2(Vector2.ZERO, size), false)
