class_name OmgLandBar
extends CanvasLayer
## Werkzeugleiste der Landformung (L) und Pinselring auf dem Boden.

const Art = preload("res://modules/hud/ornament.gd")
var land: OmgModule
var _box: PanelContainer
var _tools: Dictionary = {}
var _hint: Label
var _size: HSlider
var _power: HSlider
var _ring: MeshInstance3D
var _mesh := ImmediateMesh.new()
var _mat := StandardMaterial3D.new()
var _due := 0.0
var _quote := 0.0


func _ready() -> void:
	layer = 5
	_box = PanelContainer.new()
	_box.theme = Art.skin()
	_box.theme_type_variation = "Card"
	_box.visible = false
	add_child(_box)
	_box.add_to_group("omg_skin")
	Art.inlay(_box)
	var all := VBoxContainer.new()
	_box.add_child(all)
	var row := HBoxContainer.new()
	all.add_child(row)
	for k in land.info:
		var b := OmgStyle.button("land.tool." + k, func() -> void: land.arm(k))
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		OmgLoc.bind(b, "tooltip_text", "land.tip." + k)
		row.add_child(b)
		_tools[k] = b
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 14)
	all.add_child(low)
	low.add_child(OmgStyle.label("land.size", "Small"))
	_size = _slider(low, 2.0, 30.0, func(v: float) -> void: land.radius = v)
	low.add_child(OmgStyle.label("land.power", "Small"))
	_power = _slider(low, 0.1, 1.0, func(v: float) -> void: land.power = v)
	var back := OmgStyle.button("land.undo", func() -> void: Omg.actions.request("shape_undo"))
	back.focus_mode = Control.FOCUS_NONE
	low.add_child(back)
	_hint = OmgStyle.label("", "Small")
	low.add_child(_hint)
	_ring = MeshInstance3D.new()
	_ring.mesh = _mesh
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.no_depth_test = true
	_ring.material_override = _mat
	_ring.visible = false
	add_child(_ring)


func _slider(to: Control, lo: float, hi: float, fn: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.custom_minimum_size.x = 130
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(fn)
	to.add_child(s)
	return s


func is_open() -> bool:
	return Art.showing(_box)


func open(on: bool) -> void:
	if on and not land.allowed():
		Omg.events.send("notice", {"key": "land.fault.off", "args": {}, "tone": "bad"})
		return
	Art.fold(_box,on)
	if on:
		var hud := Omg.mod("hud")
		if hud != null:
			hud.open_plans(false)
	else:
		land.drop()


func _process(delta: float) -> void:
	var hand := Omg.mod("hand")
	if is_open() and (hand == null or not hand.enabled or Omg.world.is_empty()):
		open(false)
	_ring.visible = is_open() and land.tool != ""
	if not is_open():
		return
	_box.reset_size()
	var view := get_viewport().get_visible_rect().size
	_box.position = Vector2((view.x - _box.size.x) * 0.5, view.y - _box.size.y - 112.0)
	for k in _tools:
		_tools[k].set_pressed_no_signal(land.tool == k)
	if land.tool != "":
		_size.min_value = land.info[land.tool].size[0]
		_size.max_value = land.info[land.tool].size[1]
	_size.set_value_no_signal(land.radius)
	_power.set_value_no_signal(land.power)
	_due -= delta
	if land.tool == "":
		_hint.text = OmgLoc.t("land.hint.pick")
		return
	if _due <= 0.0:
		_due = 0.2
		_quote = land.quote(hand.spot)
		var k: Dictionary = land.info[land.tool]
		_hint.text = OmgLoc.t("land.hint." + ("drag" if k.get("drag", false) else "once" if k.get("once", false) else "hold"), {"n": ceili(_quote)})
	_draw_ring(hand.spot)


func _draw_ring(at: Vector3) -> void:
	var ok: bool = _quote > 0.0 and (Omg.mod("miracles") == null or _quote <= Omg.mod("miracles").power) or land.info[land.tool].get("drag", false) and land._from == Vector3.INF
	_mat.albedo_color = Color(0.55, 1.0, 0.6, 0.75) if ok else Color(1.0, 0.4, 0.3, 0.75)
	_mesh.clear_surfaces()
	var ground := Omg.mod("terrain")
	var wide: float = clampf(land.radius * 0.03, 0.12, 0.5)
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 65:
		var d := Vector3(cos(i * TAU / 64), 0, sin(i * TAU / 64))
		for r in [land.radius - wide, land.radius]:
			var p: Vector3 = at + d * r
			_mesh.surface_add_vertex(ground.on(p.x, p.z, 0.15))
	_mesh.surface_end()
	if land.info[land.tool].get("drag", false) and land._from != Vector3.INF:
		var a: Vector3 = land._from
		var side: Vector3 = (at - a).cross(Vector3.UP).normalized() * land.radius
		if side.length() > 0.1:
			_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for v in [a - side, a + side, at - side, at + side]:
				_mesh.surface_add_vertex(v + Vector3.UP * 0.2)
			_mesh.surface_end()
