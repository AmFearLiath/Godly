class_name OmgStarPath
extends CanvasLayer
## Der Sternenpfad: Auswahl der Kampagnenkapitel im Hauptmenü. Sechs schwebende Inseln, geformt aus den
## echten Welten der Kapitel (`islands/`, siehe tools/inseln.gd), verbunden durch einen Weg aus Sternen.
## Vollendete Inseln tragen das Wesen, mit dem der Gott sie verlassen hat; verschlossene liegen im Dunkeln.
##
## Astra gestaltet Himmel, Inseln und Pfad frei. Signale, `open` und die Texte bleiben.

signal chosen(id: String)
signal resumed
signal closed

const HALL := "res://modules/book/hall/"
const SPAN := 4.2
const EYE := Vector3(-1.95, 1.75, 7.7)
const AIM := Vector3(-1.95, 0.05, 0.0)

var camera: Camera3D
var at := 0
var _camp: OmgModule
var _root: Control
var _view: SubViewport
var _isles: Array[Node3D] = []
var _mats: Array = []                   ## je Insel ihre Materialien
var _moving: Array[ShaderMaterial] = []
var _side: Control
var _row: HBoxContainer
var _eye := Vector3.ZERO
var _aim := Vector3.ZERO
var _clock := 0.0
var _calm := false
var _hover := -1
var _over: Control


func _init() -> void:
	layer = 28


func open(focus := "") -> void:
	_camp = Omg.mod("campaign")
	# Hinter dem Himmel muss die Bühne des Hauptmenüs nicht weiter gezeichnet werden.
	visibility_changed.connect(func() -> void: get_viewport().disable_3d = visible)
	get_viewport().disable_3d = true
	_calm = Omg.config.get_value("access/reduced_motion")
	_root = Control.new()
	_root.theme = OmgKit.sky()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_pick)
	add_child(_root)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_root.add_child(_view)
	var shot := TextureRect.new()
	shot.texture = _view.get_texture()
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill(shot)
	_stage()
	var shade := ColorRect.new()
	shade.material = ShaderMaterial.new()
	shade.material.shader = load(HALL + "shade.gdshader")
	shade.material.set_shader_parameter("noise", OmgMaterials.tex("noise"))
	shade.material.set_shader_parameter("sides", Vector4(0.56, 0.0, 0.0, 0.20))
	shade.material.set_shader_parameter("solid", 0.05)
	shade.material.set_shader_parameter("night", Color("120d2b"))
	_fill(shade)
	_over = Control.new()
	_fill(_over)
	_over.draw.connect(_names)
	_side = Control.new()
	_fill(_side)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 26)
	_root.add_child(_row)
	for i in _camp.order.size():
		_row.add_child(_gem(i))
	_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30)
	_root.resized.connect(_fit)
	_fit()
	go(_camp.order.find(focus) if focus != "" else _camp.order.find(_camp.upcoming()), true)
	# Zuerst liegt der ganze Pfad da, dann gleitet der Blick zur Insel, die ansteht.
	if not _calm:
		_eye = Vector3(-7.0, 9.0, 24.0)
		_aim = Vector3(9.0, 4.5, -24.0)


func _fill(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(c)


func _fit() -> void:
	_view.size = Vector2i((Vector2(get_window().size) * clampf(Omg.config.get_value("graphics/scale"), 0.5, 1.0)).max(Vector2(320, 200)))


# ---------------------------------------------------------------- Bühne

static func spot(i: int) -> Vector3:
	return Vector3(3.2 * i + (0.8 if i % 2 == 1 else 0.0), 2.15 * i, -12.0 * i)


func _mat(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(file)
	_moving.append(m)
	return m


func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7f8fe0")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	camera = Camera3D.new()
	camera.environment = env
	camera.fov = 40.0
	camera.far = 1200.0
	_view.add_child(camera)
	for e: Array in [[Vector3(-34, -118, 0), "ffcf92", 2.5, true], [Vector3(-20, 60, 0), "8fa2ff", 0.6, false], [Vector3(52, 20, 0), "ff9a78", 0.55, false]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = e[0]
		l.light_color = Color(e[1])
		l.light_energy = e[2]
		l.shadow_enabled = e[3]
		l.directional_shadow_max_distance = 60.0
		_view.add_child(l)
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 600.0
	ball.height = 1200.0
	dome.mesh = ball
	dome.material_override = _mat(HALL + "heaven.gdshader")
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.name = "Dome"
	_view.add_child(dome)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * SPAN
	sheet.subdivide_width = 150
	sheet.subdivide_depth = 150
	for i in _camp.order.size():
		var id: String = _camp.order[i]
		var isle := Node3D.new()
		isle.position = spot(i)
		_view.add_child(isle)
		_isles.append(isle)
		var form := ImageTexture.create_from_image(load("res://modules/campaign/islands/%s_form.res" % id))
		var picture := ImageTexture.create_from_image(load("res://modules/campaign/islands/%s_bild.res" % id))
		var pair: Array = []
		for under in 2:
			var m := _mat("res://modules/campaign/island.gdshader")
			m.set_shader_parameter("form", form)
			m.set_shader_parameter("picture", picture)
			m.set_shader_parameter("span", SPAN)
			m.set_shader_parameter("under", float(under))
			var part := MeshInstance3D.new()
			part.mesh = sheet
			part.material_override = m
			part.custom_aabb = AABB(Vector3(-3, -4, -3), Vector3(6, 7, 6))
			isle.add_child(part)
			pair.append(m)
		_mats.append(pair)
		_paint(i)
	_sparks()


func _paint(i: int) -> void:
	var id: String = _camp.order[i]
	var r: Dictionary = _camp.progress.done.get(id, {})
	for m: ShaderMaterial in _mats[i]:
		m.set_shader_parameter("state", 1.0 if _camp.is_open(id) else 0.0)
		m.set_shader_parameter("done", 1.0 if not r.is_empty() else 0.0)
		m.set_shader_parameter("mood", {"good": 1.0, "bad": -1.0}.get(r.get("end", ""), 0.0))


func _sparks() -> void:
	var each := 30
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.6
	mm.mesh = q
	mm.instance_count = each * (_isles.size() - 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in _isles.size() - 1:
		var a := spot(i) + Vector3(1.3, 0.5, -1.2)
		var b := spot(i + 1) + Vector3(-1.3, 0.25, 1.2)
		for k in each:
			var t := (k + 0.5) / each
			var p := a.lerp(b, t) + Vector3(sin(t * TAU) * 0.5, sin(t * PI) * 0.9, 0) + Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5) * 0.35
			mm.set_instance_transform(i * each + k, Transform3D(Basis.IDENTITY, p))
			mm.set_instance_custom_data(i * each + k, Color(t, rng.randf_range(0.35, 1.0), rng.randf(), 1.0 if _camp.is_open(_camp.order[i + 1]) else 0.0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = _mat("res://modules/campaign/spark.gdshader")
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_view.add_child(n)


# ---------------------------------------------------------------- Auswahl

func go(i: int, at_once := false) -> void:
	i = clampi(i, 0, _isles.size() - 1)
	if i != at and not at_once and Omg.mod("fx") != null:
		Omg.mod("fx").ui("tick", -12.0)
	at = i
	if at_once or _calm:
		_eye = spot(i) + EYE
		_aim = spot(i) + AIM
	_text()
	_gems()


## Textspalte der gewählten Insel.
func _text() -> void:
	OmgKit.clear(_side)
	var id: String = _camp.order[at]
	var v := OmgKit.column(_side, true, 560.0, 14)
	OmgKit.text(v, "campaign.count", "Caption", {"n": at + 1, "all": _camp.order.size()})
	OmgKit.text(v, "campaign.%s.title" % id, "Huge")
	OmgKit.text(v, "campaign.%s.motto" % id, "Heading")
	OmgKit.thread(v)
	OmgKit.text(v, "campaign.%s.about" % id)
	OmgKit.gap(v, 4.0)
	var r: Dictionary = _camp.progress.done.get(id, {})
	if not r.is_empty():
		var h := OmgKit.box(false, 12)
		v.add_child(h)
		h.add_child(OmgKit.medal({"good": "sun", "bad": "horns"}.get(r.end, "star"), 38, tint(r.end)))
		var two := OmgKit.box(true, 0)
		two.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(two)
		OmgKit.text(two, "campaign.done." + str(r.end), "Strong")
		if int(r.get("days", 0)) > 0:
			OmgKit.text(two, "campaign.record", "Small", {"days": r.days, "folk": r.folk})
	if not _camp.is_open(id):
		OmgKit.text(v, "campaign.locked", "", {"name": OmgLoc.t("campaign.%s.title" % _camp.order[at - 1])})
	else:
		var heir: Dictionary = _camp.heir_for(id)
		if at == 0:
			OmgKit.text(v, "campaign.heir.none", "Small")
		elif not heir.get("pet", {}).is_empty():
			OmgKit.text(v, "campaign.heir", "Small", {"name": heir.pet.name})
		OmgKit.gap(v, 6.0)
		var foot := OmgKit.box(false, 18)
		v.add_child(foot)
		if _camp.can_resume(id):
			OmgKit.rune(foot, "campaign.resume", func() -> void: resumed.emit(), 230.0)
			OmgKit.rune(foot, "campaign.restart", func() -> void: chosen.emit(id), 250.0)
		else:
			OmgKit.rune(foot, "campaign.begin" if r.is_empty() else "campaign.again", func() -> void: chosen.emit(id), 290.0)
	var back := OmgKit.rune(_side, "campaign.back", close, 170.0)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 34)


static func tint(end: String) -> Color:
	return {"good": OmgKit.GOLD, "bad": OmgKit.EMBER}.get(end, OmgKit.SKY)


## Edelstein in der Leiste unten: einer je Kapitel.
func _gem(i: int) -> Button:
	var b := Button.new()
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(62, 62)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	OmgLoc.bind(b, "tooltip_text", "campaign.%s.title" % _camp.order[i])
	b.pressed.connect(func() -> void: go(i))
	b.add_child(OmgKit.medal(_camp.chapters[_camp.order[i]].sign, 50))
	return b


func _gems() -> void:
	for i in _row.get_child_count():
		var id: String = _camp.order[i]
		var m: Control = _row.get_child(i).get_child(0)
		m.size = Vector2.ONE * (60.0 if i == at else 44.0)
		m.position = (Vector2(62, 62) - m.size) * 0.5
		m.set("tint", tint(_camp.progress.done[id].end) if _camp.progress.done.has(id) else Color("fff0c8") if _camp.is_open(id) else Color("5a6196"))
		m.modulate.a = 1.0 if i == at else 0.85 if _camp.is_open(id) else 0.6


## Namen unter den Inseln.
func _names() -> void:
	var font: Font = load("res://assets/fonts/CrimsonText.ttf")
	for i in _isles.size():
		if not _isles[i].visible or i == at or absi(i - at) > 1 and i != _hover:
			continue
		var p := _on_screen(spot(i) + Vector3.DOWN * 2.0)
		var far := camera.global_position.distance_to(spot(i))
		var size_ := int(clampf(420.0 / far, 17.0, 30.0))
		var words := OmgLoc.t("campaign.%s.title" % _camp.order[i])
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
		var fade := clampf(1.5 - far / 60.0, 0.55, 1.0) * (1.0 if i == _hover else 0.85)
		_over.draw_string_outline(font, p - Vector2(w * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 9, Color(0.05, 0.03, 0.16, 0.85 * fade))
		_over.draw_string(font, p - Vector2(w * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, Color(Color("ffe7b4") if _camp.is_open(_camp.order[i]) else Color("dfe2ff"), fade))


func _on_screen(p: Vector3) -> Vector2:
	return camera.unproject_position(p) * _root.size / Vector2(_view.size)


func _under(mouse: Vector2) -> int:
	var best := -1
	var near := INF
	for i in _isles.size():
		if not _isles[i].visible or camera.is_position_behind(spot(i)):
			continue
		var far := camera.global_position.distance_to(spot(i))
		var reach := _root.size.y * 0.5 / tan(deg_to_rad(camera.fov * 0.5)) * SPAN * 0.45 / far
		if far < near and _on_screen(spot(i)).distance_to(mouse) < reach:
			near = far
			best = i
	return best


func _pick(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_hover = _under(e.position)
		_root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover >= 0 and _hover != at else Control.CURSOR_ARROW
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT and _under(e.position) >= 0:
			go(_under(e.position))
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			go(at + (1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1))


func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey or e is InputEventJoypadButton) or not e.is_pressed() or e.is_echo():
		return
	if e.is_action_pressed("ui_cancel"):
		close()
	elif e.is_action_pressed("ui_right") or e.is_action_pressed("ui_up"):
		go(at + 1)
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_down"):
		go(at - 1)
	elif e.is_action_pressed("ui_accept"):
		var id: String = _camp.order[at]
		if _camp.can_resume(id):
			resumed.emit()
		elif _camp.is_open(id):
			chosen.emit(id)
	else:
		return
	get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	get_viewport().disable_3d = false


func close() -> void:
	closed.emit()


func _process(delta: float) -> void:
	_clock += 0.0 if _calm else delta
	for m in _moving:
		m.set_shader_parameter("clock", _clock)
	var f := 1.0 if _calm else 1.0 - exp(-delta * 2.1)
	_eye = _eye.lerp(spot(at) + EYE, f)
	_aim = _aim.lerp(spot(at) + AIM, f)
	var sway := Vector3.ZERO if _calm else Vector3(sin(_clock * 0.23) * 0.12, sin(_clock * 0.31) * 0.07, 0)
	camera.look_at_from_position(_eye + sway, _aim)
	_view.get_node("Dome").position = _eye
	for i in _isles.size():
		_isles[i].position.y = spot(i).y + (0.0 if _calm else sin(_clock * 0.5 + i * 1.9) * 0.06)
		_isles[i].rotation.y = 0.0 if _calm else sin(_clock * 0.11 + i) * 0.10
		_isles[i].visible = _eye.z - spot(i).z > 3.4
	_over.queue_redraw()
