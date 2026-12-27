extends OmgModule
## Rahmen des Spiels: Intro, Hauptmenü, Einstellungen, Spielstände, Pause und Tasten.

const AUTOSAVE := 300.0

var state := ""                         ## intro, menu, game, pause
var layer: CanvasLayer
var root: Control
var stage: OmgStage

var _menu: VBoxContainer
var _page: PanelContainer
var _page_name := ""
var _fade: ColorRect
var _sub: PanelContainer
var _sub_text: Label
var _sub_name: Label
var _skip: Label
var _fps: Label
var _intro: OmgIntro
var _auto := AUTOSAVE
var _new := {"creature_name": "Brumm", "people": 200, "guide": true}
var _busy := false
var _net: OmgModule
var _net_status: Label


func setup() -> void:
	var c := Omg.config
	c.define("graphics/fullscreen", false, {"group": "graphics", "label": "shell.option.fullscreen"})
	c.define("graphics/vsync", true, {"group": "graphics", "label": "shell.option.vsync"})
	c.define("graphics/scale", 1.0, {"min": 0.5, "max": 1.0, "group": "graphics", "label": "shell.option.scale"})
	c.define("graphics/fps", false, {"group": "graphics", "label": "shell.option.fps"})
	c.define("access/text", 1.0, {"min": 0.85, "max": 1.4, "group": "access", "label": "shell.option.text"})
	c.define("net/name", "")
	c.define("net/address", "")
	c.define("net/port", 27420)
	c.define("game/intro", true, {"group": "game", "label": "shell.option.intro"})


func start() -> void:
	if Omg.is_headless():
		return
	Omg.config.changed.connect(func(k: String, _v: Variant) -> void: if k.begins_with("graphics/") or k.begins_with("access/"): _apply())
	_net = Omg.mod("net")
	if _net != null:
		_net.joined.connect(_on_joined)
		_net.refused.connect(func(why: String) -> void: _net_says("net.no." + why))
		_net.lost.connect(_on_lost)
		_net.players_changed.connect(func() -> void: if _page.visible and _page_name in ["host", "multi"]: _refresh_page())
		Omg.events.on("player_joined", func(e: Dictionary) -> void: _notice("net.note.joined", "good", {"name": e.name}))
		Omg.events.on("player_left", func(e: Dictionary) -> void: _notice("net.note.left", "", {"name": e.name}))
	layer = CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	root = Control.new()
	root.theme = OmgStyle.get_theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 10)
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.anchor_left = 0.055
	_menu.anchor_top = 0.47
	_menu.anchor_right = 0.055
	_menu.anchor_bottom = 0.96
	_menu.offset_right = 300
	root.add_child(_menu)
	_page = PanelContainer.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.anchor_left = 0.36
	_page.anchor_right = 0.94
	_page.anchor_top = 0.08
	_page.anchor_bottom = 0.92
	_page.visible = false
	root.add_child(_page)
	_sub = PanelContainer.new()
	_sub.theme_type_variation = "Bubble"
	_sub.visible = false
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	_sub_name = OmgStyle.label("", "Small")
	_sub_text = OmgStyle.label("")
	_sub_text.add_theme_font_size_override("font_size", 24)
	_sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_sub_name)
	v.add_child(_sub_text)
	_sub.add_child(v)
	root.add_child(_sub)
	_skip = OmgStyle.label("shell.skip", "Small")
	_skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	_skip.add_theme_color_override("font_color", Color.WHITE)
	_skip.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_skip.add_theme_constant_override("outline_size", 6)
	_skip.visible = false
	root.add_child(_skip)
	_fps = OmgStyle.label("", "Strong")
	_fps.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 8)
	root.add_child(_fps)
	_fade = ColorRect.new()
	_fade.color = Color(0.03, 0.03, 0.05, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.visible = false
	root.add_child(_fade)
	get_tree().auto_accept_quit = false


func world_end() -> void:
	if is_instance_valid(_intro):
		_intro.free()
	stage = null


func _apply() -> void:
	var c := Omg.config
	var w := get_window()
	var full: bool = c.get_value("graphics/fullscreen")
	if full != (w.mode == Window.MODE_FULLSCREEN):
		w.mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if c.get_value("graphics/vsync") else DisplayServer.VSYNC_DISABLED)
	var s: float = c.get_value("graphics/scale")
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = s
	w.content_scale_factor = c.get_value("access/text")


# ---------------------------------------------------------------- Ablauf

## Einstieg nach dem Laden der Module.
func open() -> void:
	_apply()
	_fade.visible = true
	_fade.color.a = 1.0
	await get_tree().process_frame
	if Omg.args.has("play"):
		await play({"guide": false})
		return
	await _backdrop()
	if Omg.config.get_value("game/intro") and not Omg.args.has("menu"):
		_start_intro()
	else:
		stage.corner = 1.0
		_enter_menu(true)
	_fade_to(0.0, 1.2)


## Lebende Welt hinter Intro und Menü.
func _backdrop() -> void:
	Omg.speed = 1.0
	PhysicsServer3D.set_active(true)
	Omg.begin_world({"id": "genesis", "seed": 4})
	var sky := Omg.mod("sky")
	if sky != null:
		sky.hour = 17.4
		sky.frozen = true
		sky.set_weather("clear", true)
	stage = OmgStage.new()
	Omg.mod("camera").node.add_child(stage)
	Omg.mod("hud").shown = false
	await get_tree().process_frame


func _start_intro() -> void:
	state = "intro"
	_menu.visible = false
	_page.visible = false
	_skip.visible = true
	stage.visible = true
	stage.corner = 0.0
	stage.burn = 0.0
	stage.good.visible = true
	stage.bad.visible = true
	Omg.mod("camera").jump(Omg.mod("terrain").place("village"), 760.0, 0.35, 0.10)
	if Omg.mod("fx") != null:
		Omg.mod("fx").music("")
	_intro = OmgIntro.new()
	_intro.stage = stage
	_intro.calm = Omg.config.get_value("access/reduced_motion")
	_intro.say = _subtitle
	add_child(_intro)
	_intro.begin()
	_intro.finished.connect(func() -> void: _enter_menu(false))


func _subtitle(who: String, key: String, seconds: float) -> void:
	if key == "":
		_sub.visible = false
		return
	_sub_name.text = OmgLoc.t("advisors." + who) if who != "" else ""
	_sub_name.visible = who != ""
	_sub_text.add_theme_font_size_override("font_size", 24 if who != "" else 44)
	_sub_text.text = OmgLoc.t(key)
	_sub_text.custom_minimum_size.x = clampf(_sub_text.text.length() * (13.0 if who != "" else 29.0), 180.0, 760.0)
	_sub.visible = true
	var text := _sub_text.text
	get_tree().create_timer(seconds).timeout.connect(func() -> void: if _sub_text.text == text: _sub.visible = false)


func _enter_menu(at_once: bool) -> void:
	state = "menu"
	_skip.visible = false
	_sub.visible = false
	stage.good.visible = false
	stage.bad.visible = false
	var cam := Omg.mod("camera")
	var at: Vector3 = Omg.mod("terrain").place("village")
	if at_once or Omg.config.get_value("access/reduced_motion"):
		cam.jump(at, 105.0, 0.9, 0.42)
		stage.corner = 1.0
	else:
		cam.fly(at, 105.0, 5.5, 0.9, 0.42)
		create_tween().tween_property(stage, "corner", 1.0, 3.0)
	if Omg.mod("fx") != null:
		Omg.mod("fx").music("menu")
	_build_menu()
	_menu.modulate.a = 0.0
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.5).set_delay(0.0 if at_once else 2.4)


## Beginnt ein Spiel in einer neuen Welt.
func play(params: Dictionary = {}) -> void:
	if _busy:
		return
	_busy = true
	await _fade_to(1.0, 0.5)
	var p := {"id": "genesis", "people": int(_new.people), "creature_name": str(_new.creature_name), "story": true}
	p.merge(params, true)
	Omg.begin_world(p)
	_enter_game()
	var cam := Omg.mod("camera")
	var at: Vector3 = Omg.mod("terrain").place("village")
	cam.jump(at, 320.0, 0.35)
	_fade_to(0.0, 0.8)
	await cam.get_tree().create_timer(0.2).timeout
	cam.fly(at, 85.0, 3.2, 0.35)
	_busy = false
	if p.get("guide", false):
		await get_tree().create_timer(3.0).timeout
		if state == "game":
			Omg.mod("advisors").begin_guide()


func load_game(slot: String) -> void:
	if _busy:
		return
	_busy = true
	await _fade_to(1.0, 0.35)
	if Omg.saves.load_slot(slot):
		_enter_game()
	else:
		Omg.events.send("notice", {"key": "core.load.failed", "args": {}, "tone": "bad"})
	_fade_to(0.0, 0.6)
	_busy = false


func _enter_game() -> void:
	if Omg.mod("sky") != null:
		Omg.mod("sky").frozen = false
	state = "game"
	stage = null
	_menu.visible = false
	_page.visible = false
	_auto = AUTOSAVE
	Omg.speed = 1.0
	PhysicsServer3D.set_active(true)
	_steer(true)
	if Omg.mod("fx") != null:
		Omg.mod("fx").music("day")


## Schaltet Hand, Kamera und Anzeigen gemeinsam.
func _steer(on: bool) -> void:
	for m in ["hand", "camera", "advisors"]:
		if Omg.mod(m) != null:
			Omg.mod(m).enabled = on
	Omg.mod("hud").shown = on
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if on and Omg.mod("hand") != null else Input.MOUSE_MODE_VISIBLE


func save(slot: String) -> void:
	var ok := Omg.saves.save(slot)
	Omg.events.send("notice", {"key": "core.save.done" if ok else "core.save.failed", "args": {}, "tone": "good" if ok else "bad"})


func pause() -> void:
	if state != "game":
		return
	state = "pause"
	# Gemeinsame Welten laufen weiter, während einer im Menü ist.
	if not _online():
		Omg.speed = 0.0
		PhysicsServer3D.set_active(false)
	_steer(false)
	_build_menu()
	_menu.modulate.a = 1.0


func resume() -> void:
	state = "game"
	if not _online():
		Omg.speed = 1.0
	PhysicsServer3D.set_active(true)
	_menu.visible = false
	_page.visible = false
	_steer(true)


func to_main() -> void:
	if _busy:
		return
	_busy = true
	_autosave()
	await _fade_to(1.0, 0.4)
	_steer(false)
	await _backdrop()
	_enter_menu(true)
	_fade_to(0.0, 0.8)
	_busy = false


func quit() -> void:
	if state in ["game", "pause"]:
		_autosave()
	Omg.end_world()
	if Omg.mod("fx") != null:
		Omg.mod("fx").silence()
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()


func _fade_to(a: float, seconds: float) -> void:
	_fade.visible = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", a, seconds)
	await t.finished
	_fade.visible = a > 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


func _process(delta: float) -> void:
	if root == null:
		return
	if _sub.visible:
		_sub.reset_size()
		_sub.position = Vector2((root.size.x - _sub.size.x) * 0.5, root.size.y * 0.965 - _sub.size.y)
	_fps.visible = Omg.config.get_value("graphics/fps")
	if _fps.visible:
		_fps.text = "%d" % Engine.get_frames_per_second()
	if state == "menu" and not Omg.config.get_value("access/reduced_motion"):
		Omg.mod("camera").yaw += delta * 0.018
	if state == "game" and Omg.speed > 0.0:
		_auto -= delta
		if _auto <= 0.0:
			_auto = AUTOSAVE
			_autosave()


func _unhandled_input(e: InputEvent) -> void:
	if root == null:
		return
	if state == "intro":
		if (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed):
			_intro.skip()
			get_viewport().set_input_as_handled()
		return
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.keycode:
		KEY_ESCAPE:
			if _page.visible:
				_close_page()
			elif state == "pause":
				resume()
			elif state == "game":
				var m := Omg.mod("miracles")
				if m != null and m.kind != "":
					m.disarm()
				elif Omg.mod("plans") != null and Omg.mod("plans").kind != "":
					Omg.mod("plans").drop()
				else:
					pause()
		KEY_SPACE:
			if state == "game" and Omg.authority:
				Omg.speed = 1.0 if Omg.speed <= 0.0 else 0.0
				PhysicsServer3D.set_active(Omg.speed > 0.0)
		KEY_F:
			if state == "game" and Omg.authority:
				Omg.speed = 1.0 if Omg.speed > 1.0 else 3.0
				PhysicsServer3D.set_active(true)
		KEY_F5:
			if state == "game" and Omg.authority:
				save("quick")
		KEY_F9:
			if state == "game" and Omg.authority and FileAccess.file_exists(Omg.saves.path("quick")):
				load_game("quick")
		KEY_B:
			if state == "game":
				if Omg.mod("land") != null and Omg.mod("land").bar != null:
					Omg.mod("land").bar.open(false)
				Omg.mod("hud").open_plans(not Omg.mod("hud")._plan_row.visible)
		KEY_C:
			if state == "game" and Omg.mod("hand") != null:
				Omg.actions.request("call", {"at": Omg.mod("hand").spot})
		KEY_J:
			# Zum Ziel der wichtigsten Aufgabe fliegen
			var q := Omg.mod("quests")
			if state == "game" and q != null and q.go and q.open.size() > 0:
				var at: Vector3 = q.mark(q.view()[0].id)
				if at.is_finite():
					Omg.mod("camera").fly(Omg.mod("terrain").on(at.x, at.z), 60.0, 1.4)
		KEY_H:
			if state == "game":
				Omg.mod("hud").shown = not Omg.mod("hud").shown
		_:
			return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- Menüs

func _entry(key: String, fn: Callable) -> void:
	var b := OmgStyle.button(key, func() -> void:
		if Omg.mod("fx") != null:
			Omg.mod("fx").ui("tick", -14.0)
		fn.call())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 46
	b.add_theme_font_size_override("font_size", 20)
	b.mouse_entered.connect(func() -> void:
		if Omg.mod("fx") != null:
			Omg.mod("fx").ui("hover", -22.0))
	_menu.add_child(b)


func _build_menu() -> void:
	for c in _menu.get_children():
		c.free()
	_menu.visible = true
	if state == "pause":
		_entry("shell.menu.resume", resume)
		if Omg.authority:
			_entry("shell.menu.save", func() -> void:
				save("welt_%d" % int(Time.get_unix_time_from_system()))
				_open_page("load"))
			_entry("shell.menu.load", _open_page.bind("load"))
		if _net != null:
			_entry("shell.menu.host" if Omg.authority else "shell.menu.players", _open_page.bind("host"))
		_entry("shell.menu.settings", _open_page.bind("settings"))
		_entry("shell.menu.main", to_main)
		_entry("shell.menu.quit", quit)
	else:
		var slots := Omg.saves.slots()
		if slots.size() > 0:
			_entry("shell.menu.continue", load_game.bind(slots[0].slot))
		_entry("shell.menu.new", _open_page.bind("new"))
		if slots.size() > 0:
			_entry("shell.menu.load", _open_page.bind("load"))
		if _net != null:
			_entry("shell.menu.multi", _open_page.bind("multi"))
		_entry("shell.menu.settings", _open_page.bind("settings"))
		_entry("shell.menu.intro", _start_intro)
		_entry("shell.menu.credits", _open_page.bind("credits"))
		_entry("shell.menu.quit", quit)
	_menu.get_child(0).grab_focus.call_deferred()


func _close_page() -> void:
	_page.visible = false
	_page_name = ""
	if _menu.visible:
		_menu.get_child(0).grab_focus()


func _open_page(name_: String) -> void:
	if _page.visible and _page_name == name_ and name_ != "load":
		_close_page()
		return
	_page_name = name_
	for c in _page.get_children():
		c.free()
	_page.visible = true
	_page.anchor_bottom = {"multi": 0.56, "host": 0.6}.get(name_, 0.92)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_page.add_child(v)
	var head := HBoxContainer.new()
	var t := OmgStyle.label("shell.menu.players" if name_ == "host" and _online() else "shell.menu." + name_, "Title")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(OmgStyle.button("shell.back", _close_page))
	v.add_child(head)
	call("_page_" + name_, v)


func _page_new(v: VBoxContainer) -> void:
	var name_ := LineEdit.new()
	name_.text = _new.creature_name
	name_.max_length = 18
	name_.custom_minimum_size.x = 260
	name_.text_changed.connect(func(t: String) -> void: _new.creature_name = t.strip_edges() if t.strip_edges() != "" else "Brumm")
	v.add_child(_row("shell.new.creature", name_))
	var many := OptionButton.new()
	for n in [80, 200, 400]:
		many.add_item(str(n))
		if n == _new.people:
			many.select(many.item_count - 1)
	many.item_selected.connect(func(i: int) -> void: _new.people = [80, 200, 400][i])
	v.add_child(_row("shell.new.people", many))
	var guide := CheckButton.new()
	guide.button_pressed = _new.guide
	guide.toggled.connect(func(on: bool) -> void: _new.guide = on)
	v.add_child(_row("shell.new.guide", guide))
	var go := OmgStyle.button("shell.new.start", func() -> void: play({"guide": _new.guide}))
	go.add_theme_font_size_override("font_size", 22)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(go)
	v.add_child(HSeparator.new())
	var keys := OmgStyle.label("shell.keys")
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(keys)


func _page_load(v: VBoxContainer) -> void:
	var list := _scroll(v)
	var slots := Omg.saves.slots()
	if slots.is_empty():
		list.add_child(OmgStyle.label("shell.load.none"))
	var n := slots.size()
	for s in slots:
		var b := Button.new()
		var d := Time.get_datetime_dict_from_unix_time(int(s.time) + int(Time.get_time_zone_from_system().bias) * 60)
		var label_: String = OmgLoc.t("shell.load.auto") if s.slot == "auto" else (OmgLoc.t("shell.load.quick") if s.slot == "quick" else OmgLoc.t("shell.load.manual", {"n": n}))
		b.text = "%s    %02d.%02d.%d  %02d:%02d" % [label_, d.day, d.month, d.year, d.hour, d.minute]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(load_game.bind(s.slot))
		list.add_child(b)
		n -= 1


func _online() -> bool:
	return _net != null and _net.online()


## Als Gast gehört die Welt jemand anderem; der eigene Spielstand bleibt unberührt.
func _autosave() -> void:
	if Omg.authority:
		Omg.saves.save("auto")


func _notice(key: String, tone: String, args := {}) -> void:
	Omg.events.send("notice", {"key": key, "args": args, "tone": tone})


## Baut die offene Seite neu auf, aber erst nach dem Knopfdruck, der sie auslöste.
func _refresh_page() -> void:
	var n := _page_name
	_page_name = ""
	_open_page.call_deferred(n)


func _net_says(key: String) -> void:
	if is_instance_valid(_net_status):
		OmgLoc.bind(_net_status, "text", key)
	else:
		_notice(key, "bad")


func _on_joined() -> void:
	if root == null:
		return
	_enter_game()
	var at: Vector3 = Omg.mod("terrain").place("village")
	Omg.mod("camera").jump(at, 240.0, 0.35)
	Omg.mod("camera").fly(at, 85.0, 2.4, 0.35)


func _on_lost() -> void:
	if state in ["game", "pause"]:
		await to_main()
		_notice("net.lost", "bad")


func _field(key: String, value: String, secret := false) -> LineEdit:
	var f := LineEdit.new()
	f.text = value
	f.secret = secret
	f.max_length = 80
	f.custom_minimum_size.x = 260
	if key != "":
		f.text_changed.connect(func(t: String) -> void: Omg.config.set_value(key, t.strip_edges()))
	return f


func _port_field() -> SpinBox:
	var f := SpinBox.new()
	f.min_value = 1024
	f.max_value = 65535
	f.value = int(Omg.config.get_value("net/port"))
	f.custom_minimum_size.x = 260
	f.value_changed.connect(func(x: float) -> void: Omg.config.set_value("net/port", int(x)))
	return f


func _status(v: VBoxContainer, key: String) -> void:
	_net_status = OmgStyle.label(key)
	_net_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_net_status)


func _go_button(v: VBoxContainer, key: String, fn: Callable) -> void:
	var go := OmgStyle.button(key, fn)
	go.add_theme_font_size_override("font_size", 22)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(go)


func _my_name() -> String:
	var n := str(Omg.config.get_value("net/name"))
	return n if n != "" else OmgLoc.t("shell.net.nobody")


## Einer fremden Welt beitreten.
func _page_multi(v: VBoxContainer) -> void:
	v.add_child(_row("shell.net.name", _field("net/name", str(Omg.config.get_value("net/name")))))
	v.add_child(_row("shell.net.address", _field("net/address", str(Omg.config.get_value("net/address")))))
	v.add_child(_row("shell.net.port", _port_field()))
	var word := _field("", "", true)
	v.add_child(_row("shell.net.password", word))
	_go_button(v, "shell.net.join", func() -> void:
		var to := str(Omg.config.get_value("net/address"))
		if to == "":
			_net_says("shell.net.missing")
		elif _net.join(to, int(Omg.config.get_value("net/port")), word.text, _my_name()):
			_net_says("shell.net.trying")
		else:
			_net_says("net.no.unreachable"))
	_status(v, "shell.net.about")


## Die laufende Welt für andere öffnen oder sehen, wer da ist.
func _page_host(v: VBoxContainer) -> void:
	if _online():
		for id in _net.players:
			var l := Label.new()
			l.text = "%s%s" % [_net.players[id].name, "   ★" if _net.players[id].role == "owner" else ""]
			l.add_theme_color_override("font_color", (_net.players[id].color as Color).darkened(0.25))
			l.add_theme_constant_override("outline_size", 5)
			l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.06, 0.85))
			l.add_theme_font_size_override("font_size", 20)
			v.add_child(l)
		if Omg.authority:
			_go_button(v, "shell.net.close", func() -> void:
				_net.leave()
				_refresh_page())
			_status(v, "shell.net.open")
		return
	v.add_child(_row("shell.net.name", _field("net/name", str(Omg.config.get_value("net/name")))))
	v.add_child(_row("shell.net.port", _port_field()))
	var word := _field("", "", true)
	v.add_child(_row("shell.net.password", word))
	_go_button(v, "shell.net.host", func() -> void:
		if _net.host(int(Omg.config.get_value("net/port")), word.text, _my_name()):
			Omg.speed = 1.0
			PhysicsServer3D.set_active(true)
			_refresh_page()
		else:
			_net_says("shell.net.busy"))
	_status(v, "shell.net.hosting")


func _page_credits(v: VBoxContainer) -> void:
	var l := OmgStyle.label("shell.credits.text")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scroll(v).add_child(l)


## Baut die Einstellungen aus allem, was Module angemeldet haben.
func _page_settings(v: VBoxContainer) -> void:
	var list := _scroll(v)
	var lang := OptionButton.new()
	for code in Omg.loc.tables:
		lang.add_item(OmgLoc.t("core.language." + code))
		lang.set_item_metadata(lang.item_count - 1, code)
		if code == Omg.loc.language:
			lang.select(lang.item_count - 1)
	lang.item_selected.connect(func(i: int) -> void:
		Omg.config.set_value("core/language", lang.get_item_metadata(i))
		Omg.loc.set_language(lang.get_item_metadata(i))
		_page_name = ""
		_open_page.call_deferred("settings"))
	list.add_child(_row("shell.option.language", lang))
	for g in ["game", "graphics", "audio", "controls", "access"]:
		var keys := Omg.config.entries.keys().filter(func(k: String) -> bool: return Omg.config.entries[k].get("group", "") == g and Omg.config.entries[k].has("label"))
		if keys.is_empty():
			continue
		var h := OmgStyle.label("shell.group." + g, "Strong")
		h.add_theme_font_size_override("font_size", 20)
		list.add_child(h)
		for k in keys:
			list.add_child(_row(Omg.config.entries[k].label, _editor(k)))


func _editor(key: String) -> Control:
	var e: Dictionary = Omg.config.entries[key]
	var value: Variant = Omg.config.get_value(key)
	if e.default is bool:
		var c := CheckButton.new()
		c.button_pressed = value
		c.toggled.connect(func(on: bool) -> void: Omg.config.set_value(key, on))
		return c
	if e.default is int:
		var o := OptionButton.new()
		for i in range(e.min, e.max + 1):
			o.add_item(OmgLoc.t("shell.level.%d" % i))
		o.select(value - e.min)
		o.item_selected.connect(func(i: int) -> void: Omg.config.set_value(key, i + int(e.min)))
		return o
	var box := HBoxContainer.new()
	var s := HSlider.new()
	s.min_value = e.min
	s.max_value = e.max
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(230, 26)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var n := OmgStyle.label("")
	n.text = "%d %%" % roundi(value * 100.0)
	n.custom_minimum_size.x = 64
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(x: float) -> void: n.text = "%d %%" % roundi(x * 100.0))
	# Textgröße und Auflösung erst beim Loslassen anwenden, sonst springt der Regler unter der Maus weg.
	s.drag_ended.connect(func(_c: bool) -> void: Omg.config.set_value(key, s.value))
	if e.get("group", "") == "audio":
		s.value_changed.connect(func(x: float) -> void: Omg.config.set_value(key, x))
	box.add_child(s)
	box.add_child(n)
	return box


func _row(key: String, field: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := OmgStyle.label(key)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(l)
	h.add_child(field)
	return h


func _scroll(v: VBoxContainer) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(s)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_right", 16)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(m)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	m.add_child(list)
	return list
