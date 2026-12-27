extends Node
## Eigener Werkzeugprozess mit lokalen Kopien der Profile und der echten Titelbühne.
const Theatre := preload("res://modules/shell/theatre.gd")
const Regalia := preload("res://modules/shell/regalia.gd")
const FILE := "title-preview.json"
var camera := Theatre.new()
var stage: OmgStage
var film: OmgIntro
var timeline := HSlider.new()
var time := Label.new()
var caption := Label.new()
var message := Label.new()
var divine := HSlider.new()
var infernal := HSlider.new()
var colors := {}
var parts := {}
var _seeking := false

func _ready() -> void:
	var fill := ColorRect.new()
	fill.color = Regalia.NIGHT
	add_child(fill)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage = camera.stage
	var surface := SubViewportContainer.new()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.offset_left = 378
	surface.stretch = true
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_2X
	surface.add_child(view)
	view.add_child(camera)
	var panel := PanelContainer.new()
	panel.theme = OmgStyle.get_theme()
	Regalia.panel(panel)
	add_child(panel)
	panel.position = Vector2(18,30)
	panel.size = Vector2(342,975)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",10)
	panel.add_child(list)
	list.add_child(OmgStyle.label("shell.studio.title","Title"))
	for pair in [[divine,"divine"],[infernal,"infernal"]]:
		list.add_child(OmgStyle.label("shell.studio."+pair[1]))
		var slider: HSlider = pair[0]
		slider.max_value = 1.
		slider.step = .01
		slider.value_changed.connect(func(_value: float) -> void: _apply())
		list.add_child(slider)
	for key in ["glow","metal"]:
		var field := ColorPickerButton.new()
		field.edit_alpha = false
		field.custom_minimum_size = Vector2(72,34)
		field.color = Color(Omg.look.profiles.mortal[key])
		colors[key] = field
		field.color_changed.connect(func(_color: Color) -> void: _apply())
		_row(list,"light" if key=="glow" else "gold",field)
	for key in ["badge","type","flight","halo"]:
		var box := CheckButton.new()
		box.button_pressed = true
		parts[key] = box
		box.toggled.connect(func(_on: bool) -> void: _apply())
		_row(list,key,box)
	var test := OmgStyle.button("shell.menu.main",_reset.bind(true))
	Regalia.decorate(test,"shell.menu.main")
	test.custom_minimum_size.y = 56
	list.add_child(test)
	for pair in [["write",_write],["read",_read]]:
		list.add_child(OmgStyle.button("shell.studio."+pair[0],pair[1]))
	list.add_child(message)
	list.add_child(HSeparator.new())
	_row(list,"film",time)
	timeline.max_value = 38.3
	timeline.step = .1
	timeline.value_changed.connect(_seek)
	list.add_child(timeline)
	list.add_child(OmgStyle.button("shell.studio.play",_play))
	add_child(caption)
	caption.position = Vector2(381,get_viewport().get_visible_rect().size.y-104)
	caption.size = Vector2(get_viewport().get_visible_rect().size.x-386,95)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_constant_override("outline_size",7)
	caption.add_theme_font_size_override("font_size",25)
	_reset(false)
	_apply()
	if Omg.args.has("probe") and not OS.get_environment("OMG_DATA").is_empty():
		infernal.value = .3
		_write()
		infernal.value = 0.
		_read()
		assert(is_equal_approx(infernal.value,.3))
		parts.flight.button_pressed = false
		await get_tree().process_frame
		parts.flight.button_pressed = true
		timeline.value = 25.4
		await get_tree().create_timer(.7).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(Omg.data_dir().path_join("studio.png"))
		_reset(true)
		await get_tree().process_frame
		camera.free()
		Omg.mod("shell").quit()

func _row(parent: Control, key: String, edit: Control) -> void:
	var row := HBoxContainer.new()
	var title := OmgStyle.label("shell.studio."+key)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(edit)
	parent.add_child(row)

func _apply() -> void:
	for key in colors:
		Omg.look.profiles.mortal[key] = colors[key].color.to_html(false)
	Omg.look.aim(divine.value,infernal.value,true)
	for key: String in stage.logo.parts:
		var group := "badge"
		if key.begins_with("Text"):
			group = "type"
		elif key in ["Pearl","Quill","Blood","Silk"]:
			group = "flight"
		stage.logo.parts[key].visible = parts[group].button_pressed
	stage.logo.halo.visible = parts.halo.button_pressed
	stage.logo.swirl.visible = parts.type.button_pressed
	for child in stage.get_children():
		if child is MultiMeshInstance3D:
			child.visible = parts.badge.button_pressed

func _write() -> void:
	var file := FileAccess.open(Omg.data_dir().path_join(FILE),FileAccess.WRITE)
	if not file:
		message.text = OmgLoc.t("shell.failed")
		return
	var data := {"divine":divine.value,"infernal":infernal.value}
	for key in colors:
		data[key] = colors[key].color.to_html(false)
	file.store_string(JSON.stringify(data,"  "))
	message.text = OmgLoc.t("shell.studio.ready")

func _read() -> void:
	message.text = OmgLoc.t("shell.studio.error")
	var path := Omg.data_dir().path_join(FILE)
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	for key in colors:
		if not str(data.get(key,"")).is_valid_html_color():
			return
	for key in ["divine","infernal"]:
		if typeof(data.get(key)) not in [TYPE_INT,TYPE_FLOAT] or data[key] < 0. or data[key] > 1.:
			return
	for key in colors:
		colors[key].color = Color(data[key])
	divine.value = data.divine
	infernal.value = data.infernal
	_apply()
	message.text = ""

func _reset(menu: bool) -> void:
	if is_instance_valid(film):
		film.queue_free()
		film.set_process(false)
	film = null
	stage.logo.rest_hand()
	stage.fire = 0.
	stage.burn = 0.
	stage.reveal = 1.
	stage.close_up = 0.
	stage.punch = 0.
	stage.corner = 1. if menu else 0.
	for actor in [stage.good,stage.bad]:
		actor.visible = false
		actor.play("idle")
		actor.look_at_ = Vector3.INF
		actor.speaking = 0.
		actor.rotation = Vector3.ZERO
		actor.scale = Vector3.ONE*1.04
	caption.text = ""
	time.text = ""

func _movie(quiet: bool) -> void:
	_reset(false)
	stage.good.visible = true
	stage.bad.visible = true
	film = OmgIntro.new()
	film.stage = stage
	film.preview = quiet
	film.say = func(_who: String,key: String,_seconds: float) -> void:
		caption.text = OmgLoc.t(key) if key!="" else ""
	add_child(film)
	film.begin()
	film.finished.connect(_reset.bind(true))

func _seek(where: float) -> void:
	if _seeking:
		return
	_movie(true)
	film.set_process(false)
	# Beim Rückwärtssprung auch den Flug und die Hand aus den Marken rekonstruieren.
	for i in roundi(where*10):
		film._process(.1)
	time.text = "%.1f s" % where

func _play() -> void:
	_seek(0. if timeline.value>=38.2 else timeline.value)
	film.preview = false
	film.set_process(true)

func _process(_delta: float) -> void:
	if is_instance_valid(film) and film.is_processing():
		_seeking = true
		timeline.value = film._t
		time.text = "%.1f s" % film._t
		_seeking = false
