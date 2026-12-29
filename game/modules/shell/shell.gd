extends OmgModule
## Rahmen des Spiels: Intro, Hauptmenü, Einstellungen, Spielstände, Pause und Tasten.

const Regalia := preload("regalia.gd")
const Theatre := preload("theatre.gd")
const AUTOSAVE := 300.0

var _scene: Camera3D
var _version: Label
var _language: Button
var _shade: ColorRect
var _last_entry: Button
var _menu_tween: Tween
var _idle_time := 0.0
var _joke := -1
var _layout := Vector2.ZERO
var _loading: Label
var _speaker_side := 0.

var state := ""                         ## intro, menu, arrival, game, pause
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
var _arrival: OmgArrival                ## Startsequenz einer neuen Welt
var _choice: OmgChoice                  ## Bühne, auf der man sein Tier wählt
var _path: OmgStarPath                  ## Sternenpfad der Kampagne
var _ending: OmgEpilogue                ## Ende eines Kapitels
var _pending: Dictionary = {}           ## Weltangaben, solange die Wahl läuft
var _new := {"creature_name": "", "guide": true, "world": {}}
var _busy := false
var _quitting := false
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
	if Omg.mod("campaign") != null:
		Omg.mod("campaign").passed.connect(_on_passed)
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
	DisplayServer.set_icon(load("res://modules/shell/sigil.svg").get_image())
	root = Control.new()
	root.theme = OmgStyle.get_theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_menu = VBoxContainer.new()
	_menu.hide()
	_menu.draw.connect(Regalia.flourish.bind(_menu))
	Omg.look.changed.connect(_menu.queue_redraw)
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_menu)
	_version = OmgStyle.label("", "Strong")
	_version.text = "v%s" % ProjectSettings.get_setting("application/config/version","")
	_version.add_theme_color_override("font_color",Regalia.IVORY)
	_version.add_theme_color_override("font_outline_color",Color("0a0712"))
	_version.add_theme_constant_override("outline_size",7)
	_version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT,Control.PRESET_MODE_MINSIZE,28)
	root.add_child(_version)
	_language = Button.new()
	_language.pressed.connect(_switch_language)
	_language.custom_minimum_size = Vector2(158,44)
	Regalia.decorate(_language,"shell.menu.main")
	root.add_child(_language)
	_language.visible = false
	_version.visible = false
	_shade = ColorRect.new()
	_shade.color = Color("0305109c")
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	root.add_child(_shade)
	_page = PanelContainer.new()
	Regalia.panel(_page)
	_page.visible = false
	root.add_child(_page)
	_sub = PanelContainer.new()
	Regalia.panel(_sub)
	_sub.visible = false
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	_sub_name = OmgStyle.label("", "Small")
	_sub_text = OmgStyle.label("")
	_sub_name.theme_type_variation = "Strong"
	_sub_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_text.add_theme_font_size_override("font_size", 24)
	_sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_sub_name)
	v.add_child(_sub_text)
	_sub.add_child(v)
	root.add_child(_sub)
	_skip = OmgStyle.label("shell.skip", "Small")
	_skip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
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
	_loading = OmgStyle.label("shell.loading","Strong")
	_loading.add_theme_color_override("font_color",Regalia.IVORY)
	_loading.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
	_loading.hide()
	_fade.add_child(_loading)
	get_tree().auto_accept_quit = false


func world_end() -> void:
	if is_instance_valid(_intro):
		_intro.free()
	if is_instance_valid(_arrival):
		_arrival.free()
	if is_instance_valid(_ending):
		_ending.free()
	stage = null


func _drop_scene() -> void:
	if is_instance_valid(_intro):
		_intro.queue_free()
	if is_instance_valid(_scene):
		_scene.free()
	stage = null
	_scene = null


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
	if Omg.args.has("intro") or (Omg.config.get_value("game/intro") and not Omg.args.has("menu")):
		_start_intro()
	else:
		stage.corner = 1.0
		_enter_menu(true)
	_fade_to(0.0, 1.2)


## Das Titelbild benötigt weder Bewohnerticks noch eine temporäre Spielwelt.
func _backdrop() -> void:
	if not Omg.world.is_empty():
		Omg.end_world()
	_scene = Theatre.new()
	add_child(_scene)
	stage = _scene.stage
	await get_tree().process_frame


func _start_intro() -> void:
	if _menu_tween:
		_menu_tween.kill()
	_language.hide()
	_version.hide()
	_shade.hide()
	_sub.hide()
	stage.logo.rest_hand()
	stage.fire = 0.
	stage.close_up = 0.
	stage.punch = 0.
	for a in [stage.good,stage.bad]:
		a.flying = true
		a.scale = Vector3.ONE * 1.04
		a.play("idle")
		a.look_at_ = Vector3.INF
		a.speaking = 0.
	state = "intro"
	_menu.visible = false
	_page.visible = false
	_skip.visible = true
	stage.visible = true
	stage.corner = 0.0
	stage.burn = 0.0
	stage.good.visible = true
	stage.bad.visible = true
	if Omg.mod("fx") != null:
		Omg.mod("fx").music("home")
	_intro = OmgIntro.new()
	_intro.stage = stage
	_intro.calm = Omg.config.get_value("access/reduced_motion")
	_intro.say = _subtitle
	add_child(_intro)
	_intro.begin()
	_intro.finished.connect(func() -> void: _enter_menu(_intro.skipped))


func _subtitle(who: String, key: String, seconds: float) -> void:
	if key == "":
		_sub.visible = false
		return
	_speaker_side = -1. if who=="good" else 1.
	_sub_name.text = OmgLoc.t("advisors." + who) if who != "" else ""
	_sub_name.visible = who != ""
	_sub_text.add_theme_font_size_override("font_size", 24 if who != "" else 44)
	_sub_text.text = OmgLoc.t(key)
	_sub_text.custom_minimum_size.x = clampf(_sub_text.text.length() * (13.0 if who != "" else 29.0), 292.0, minf(920.,root.size.x*.62))
	if state=="menu" and who!="":
		_sub_text.custom_minimum_size.x = minf(360.,root.size.x*.188)
	_sub.visible = true
	var text := _sub_text.text
	get_tree().create_timer(seconds).timeout.connect(func() -> void: if _sub_text.text == text: _sub.visible = false)


func _enter_menu(at_once: bool) -> void:
	state = "menu"
	_skip.visible = false
	_sub.visible = false
	for a in [stage.good,stage.bad]:
		a.visible = false
		a.play("idle")
		a.look_at_ = Vector3.INF
		a.speaking = 0.
	_idle_time = 0.
	_joke = [0,2].pick_random()
	at_once = at_once or Omg.config.get_value("access/reduced_motion")
	if at_once:
		stage.corner = 1.
	if Omg.mod("fx") != null:
		Omg.mod("fx").music("menu")
	_build_menu()
	_menu_tween = create_tween().set_parallel(true)
	if not at_once:
		_menu_tween.tween_property(stage,"corner",1.,2.65)
	for c: Control in [_menu,_version,_language]:
		c.modulate.a = 0.
		_menu_tween.tween_property(c,"modulate:a",1.,.36).set_delay(0. if at_once else 1.92)
	if not at_once:
		_lock_input(true)
		_menu_tween.tween_callback(_lock_input.bind(false)).set_delay(1.92)


func _lock_input(locked: bool) -> void:
	for button: Button in _menu.get_children()+[_language]:
		button.disabled = locked
	if not locked:
		_menu.get_child(0).grab_focus()


## Vor einer neuen Partie sucht man sich sein Tier aus; Welten ohne Kreatur beginnen sofort.
func choose(params: Dictionary) -> void:
	if _busy or _choice != null:
		return
	if not params.get("creature", true):
		play(params)
		return
	_pending = params
	_choice = OmgChoice.new()
	add_child(_choice)
	_choice.layer = layer.layer - 1          # die Blende liegt darüber
	_choice.chosen.connect(func(kind: String) -> void: play(_pending.merged({"creature_kind": kind}, true)))
	_choice.cancelled.connect(func() -> void:
		_choice.queue_free()
		_choice = null
		for behind: CanvasLayer in [_path, _ending]:
			if is_instance_valid(behind):
				behind.show()
				return
		_shade.show()
		_page.show())
	for behind: CanvasLayer in [_path, _ending]:
		if is_instance_valid(behind):
			behind.hide()
	_page.hide()
	_shade.hide()
	_choice.open()


# ---------------------------------------------------------------- Kampagne

## Öffnet den Sternenpfad über dem Hauptmenü.
func star_path(focus := "") -> void:
	if _path != null or _choice != null:
		return
	_path = OmgStarPath.new()
	add_child(_path)
	_path.layer = layer.layer - 1
	_path.chosen.connect(chapter)
	_path.resumed.connect(load_game.bind(OmgCampaign.SLOT))
	_path.closed.connect(func() -> void:
		_drop_path()
		_build_menu()
		_menu.modulate.a = 1.0)
	_menu.hide()
	_language.hide()
	_version.hide()
	_sub.hide()
	_path.open(focus)


func _drop_path() -> void:
	if _path != null:
		_path.queue_free()
		_path = null


## Beginnt ein Kapitel. Ohne mitgebrachtes Tier sucht man sich zuerst eines aus.
func chapter(id: String) -> void:
	var p: Dictionary = Omg.mod("campaign").params(id)
	if p.has("creature_kind"):
		play(p)
	else:
		choose(p)


## Das Ziel eines Kapitels ist erreicht: kurz feiern lassen, dann erzählt die Insel ihr Ende.
func _on_passed(id: String, result: Dictionary) -> void:
	var here := Omg.world
	await get_tree().create_timer(6.0).timeout
	while state != "game" or _busy or Omg.mod("advisors").talking():
		if not is_same(here, Omg.world):
			return
		await get_tree().create_timer(0.3).timeout
	if not is_same(here, Omg.world) or is_instance_valid(_ending):
		return
	for m in Omg.modules.ordered():
		m.dismiss()
	_autosave()
	state = "ending"
	_steer(false)
	_ending = OmgEpilogue.new()
	add_child(_ending)
	_ending.picked.connect(_leave_ending.bind(id))
	_ending.open(id, result)


func _leave_ending(what: String, id: String) -> void:
	if _busy:
		return
	var camp := Omg.mod("campaign")
	match what:
		"next":
			chapter(camp.after(id))
		"path":
			await to_main()
			star_path(camp.upcoming())
		_:
			_ending.queue_free()
			if Omg.mod("alignment") != null:
				Omg.mod("alignment").envision(0.0, 2.2)
				Omg.mod("alignment").wake_up()
			state = "game"
			_steer(true)


## Beginnt ein Spiel in einer neuen Welt.
func play(params: Dictionary = {}) -> void:
	if _busy:
		return
	_busy = true
	_loading.show()
	await _fade_to(1.0, 0.5)
	var p := {"id": "genesis", "people": 200, "creature_kind": OmgGenome.FIRST, "story": true}
	p.merge(params, true)
	if str(p.get("creature_name", "")) == "":
		p.creature_name = OmgGenome.species.get(p.creature_kind, OmgGenome.species[OmgGenome.FIRST]).name
	if _choice != null:
		_choice.queue_free()
		_choice = null
	_drop_path()
	# Die Startsequenz beginnt im ersten Licht und endet am Morgen, wenn das Dorf an die Arbeit geht.
	var opening: bool = p.get("arrival", false) and Omg.mod("ascent") != null and int(p.get("people", 0)) > 0
	if opening and not p.has("hour"):
		p.hour = 5.6
	p.arrival = opening
	Omg.begin_world(p)
	if p.has("campaign"):
		Omg.mod("campaign").enter(p.campaign)
		_autosave()                          # sonst läge im Platz der Kampagne noch das vorige Kapitel
	_enter_game()
	var cam := Omg.mod("camera")
	var at: Vector3 = Omg.mod("terrain").place("village")
	if opening:
		await _open_world()
	else:
		cam.jump(at, 320.0, 0.35)
		_fade_to(0.0, 0.8)
		await cam.get_tree().create_timer(0.2).timeout
		cam.fly(at, 85.0, 3.2, 0.35)
		_busy = false
	if p.get("guide", false):
		await get_tree().create_timer(1.6 if opening else 3.0).timeout
		if state == "game":
			Omg.mod("advisors").begin_guide(opening)
	elif opening:
		Omg.mod("advisors").resume()


## Startsequenz: Das Dorf ruft, ein Gott antwortet. Danach übernimmt der Spieler die Hand.
func _open_world() -> void:
	_steer(false)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	state = "arrival"
	var camp := Omg.mod("campaign")
	var id := str(Omg.world.get("campaign", ""))
	if camp != null and camp.chapters.get(id, {}).has("prologue"):
		_arrival = OmgPrologue.new()
		_arrival.chapter = id
	else:
		_arrival = OmgArrival.new()
	add_child(_arrival)
	_arrival.begin()
	_fade_to(0.0, 1.6)
	_busy = false
	await _arrival.finished
	state = "game"
	_steer(true)


func load_game(slot: String) -> void:
	if _busy:
		return
	_busy = true
	_loading.show()
	await _fade_to(1.0, 0.35)
	if Omg.saves.load_slot(slot):
		_drop_path()
		_enter_game()
		Omg.mod("advisors").resume()
	else:
		_subtitle("", "core.load.failed", 3.5)
	_fade_to(0.0, 0.6)
	_busy = false


func _enter_game() -> void:
	if _menu_tween:
		_menu_tween.kill()
	_drop_scene()
	_language.hide()
	_version.hide()
	_shade.hide()
	_sub.hide()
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
	_shade.hide()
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
	if _quitting:
		return
	_quitting = true
	_busy = true
	if state in ["game", "pause"]:
		_autosave()
	_drop_scene()
	if not Omg.world.is_empty():
		Omg.end_world()
	if Omg.mod("fx") != null:
		Omg.mod("fx").silence()
	# OGG-Decoder und den letzten Puffer des Audiothreads auslaufen lassen.
	await get_tree().create_timer(0.4).timeout
	get_tree().quit()


func _fade_to(a: float, seconds: float) -> void:
	_fade.visible = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", a, seconds)
	await t.finished
	_fade.visible = a > 0.0
	if a == 0.:
		_loading.hide()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


func _process(delta: float) -> void:
	if root == null:
		return
	if _sub.visible:
		_sub.reset_size()
		_sub.position = Vector2((root.size.x - _sub.size.x) * 0.5, root.size.y * 0.965 - _sub.size.y)
		if state=="menu" and _sub_name.visible:
			_sub.position.x += root.size.x*.32*_speaker_side
			_sub.position.y = root.size.y*.32
	_fps.visible = Omg.config.get_value("graphics/fps")
	if _fps.visible:
		_fps.text = "%d" % Engine.get_frames_per_second()
	if state in ["menu","pause"]:
		_arrange()
	if state == "menu" and not _page.visible and is_instance_valid(stage) and stage.corner>=.99:
		_idle_time += delta
		if _idle_time > (31. if _joke%2==0 else 4.7) and Omg.config.get_value("game/advisors",true) and not Omg.config.get_value("access/reduced_motion"):
			_idle_time = 0.
			var a := stage.bad if _joke%2==0 else stage.good
			a.say(2.4)
			a.play("shrug" if a==stage.bad else "scold",3.1)
			_subtitle("bad" if a==stage.bad else "good","shell.idle.%d" % (_joke%4+1),3.7)
			_joke = (_joke+1)%4
	if state == "game" and Omg.speed > 0.0:
		_auto -= delta
		if _auto <= 0.0:
			_auto = AUTOSAVE
			_autosave()


func _input(e: InputEvent) -> void:
	if state == "menu" and (e is InputEventMouseMotion or e.is_pressed()):
		_idle_time = 0.
		if _joke>=0 and _joke%2==1:
			_joke -= 1


func _unhandled_input(e: InputEvent) -> void:
	if root == null or _busy:
		return
	if state == "intro":
		if (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed) or (e is InputEventJoypadButton and e.pressed):
			_intro.skip()
			get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton and e.is_action_pressed("ui_cancel"):
		if _page.visible:
			_close_page()
		elif state=="pause":
			resume()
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
				for m in Omg.modules.ordered():
					if m.dismiss():
						get_viewport().set_input_as_handled()
						return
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
				Omg.mod("hud").open_plans(not Omg.mod("hud").plans_open())
		KEY_G:
			if state == "game" and Omg.mod("faith") != null:
				var talk: OmgParley = Omg.mod("faith").parley
				if talk.is_shown():
					talk.close()
				else:
					talk.open()
		KEY_V:
			if state == "game":
				Omg.mod("hud").open_air(not Omg.mod("hud").air_open())
		KEY_C:
			if state == "game" and Omg.mod("hand") != null:
				Omg.actions.request("call", {"at": Omg.mod("hand").spot})
		KEY_J:
			# Zum Ziel der wichtigsten Aufgabe fliegen
			var q := Omg.mod("quests")
			if state == "game" and q != null and q.go and q.open.size() > 0:
				var at: Vector3 = q.way(q.open.keys()[0])
				if at.is_finite():
					Omg.mod("camera").visit(at)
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
	Regalia.decorate(b,key,state=="pause")
	b.focus_entered.connect(func() -> void: _last_entry = b)
	b.mouse_entered.connect(func() -> void:
		if Omg.mod("fx") != null:
			Omg.mod("fx").ui("hover", -22.0))
	_menu.add_child(b)


func _switch_language() -> void:
	_sub.hide()
	var codes := Omg.loc.languages()
	var code: String = codes[(codes.find(Omg.loc.language)+1)%codes.size()]
	Omg.config.set_value("core/language",code)
	Omg.loc.set_language(code)
	_language.text = code.to_upper()


func _arrange() -> void:
	var size := root.size
	if _layout==size:
		return
	_layout = size
	var y := 0.433 if state=="menu" else .18
	var rows := maxi(_menu.get_child_count(),1)
	var height := minf(76.,floor(size.y*(.94-y)/rows))
	var width := minf(size.x*.44,clampf(size.y*.399,358.,460.))
	var gap := floorf(height*.10)
	_menu.add_theme_constant_override("separation",int(gap))
	for b: Button in _menu.get_children():
		b.custom_minimum_size.y = height-gap
		b.add_theme_font_size_override("font_size",int(clampf(height*.398,18.,27.)))
	_menu.size = Vector2(width,height*rows-gap)
	_menu.position = ((size-_menu.size)*Vector2(.5,0.)+Vector2(0,size.y*y)).round()
	_language.position = size-_language.size-Vector2(26,24)
	if _page.visible:
		_page.size = Vector2(minf(size.x*.84,880.),minf(size.y*.87,{"multi":506.,"host":610.,"credits":460.,"new":782.}.get(_page_name,868.)))
		_page.position = ((size-_page.size)*.5).round()


func _build_menu() -> void:
	_language.disabled = false
	_language.visible = state=="menu"
	_version.visible = state=="menu"
	_language.text = Omg.loc.language.to_upper()
	_shade.hide()
	_page.hide()
	_page_name = ""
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
		if _net != null and not Omg.world.has("campaign"):
			_entry("shell.menu.host" if Omg.authority else "shell.menu.players", _open_page.bind("host"))
		_entry("shell.menu.settings", _open_page.bind("settings"))
		_entry("shell.menu.main", to_main)
		_entry("shell.menu.quit", quit)
	else:
		var slots := Omg.saves.slots()
		if slots.size() > 0:
			_entry("shell.menu.continue", load_game.bind(slots[0].slot))
		if Omg.mod("campaign") != null:
			_entry("shell.menu.campaign", star_path)
		_entry("shell.menu.new", _open_page.bind("new"))
		if slots.size() > 0:
			_entry("shell.menu.load", _open_page.bind("load"))
		if _net != null:
			_entry("shell.menu.multi", _open_page.bind("multi"))
		_entry("shell.menu.settings", _open_page.bind("settings"))
		_entry("shell.menu.intro", _start_intro)
		_entry("shell.menu.credits", _open_page.bind("credits"))
		_entry("shell.menu.quit", quit)
	_layout = Vector2.ZERO
	_arrange()
	_menu.get_child(0).grab_focus.call_deferred()


func _close_page() -> void:
	_page.visible = false
	_page_name = ""
	_shade.hide()
	_menu.show()
	preload("res://modules/hud/ornament.gd").arrival(_menu)
	_language.visible = state=="menu"
	if is_instance_valid(_last_entry):
		_last_entry.grab_focus()
	else:
		_menu.get_child(0).grab_focus()


func _open_page(name_: String) -> void:
	if _page.visible and _page_name == name_ and name_ != "load":
		_close_page()
		return
	_page_name = name_
	for c in _page.get_children():
		c.free()
	_page.visible = true
	preload("res://modules/hud/ornament.gd").arrival(_page)
	_shade.show()
	_menu.hide()
	_language.hide()
	_sub.hide()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_page.add_child(v)
	var head := HBoxContainer.new()
	var t := OmgStyle.label("shell.menu.players" if name_ == "host" and _online() else "shell.menu." + name_, "Title")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var back := OmgStyle.button("shell.back", _close_page)
	head.add_child(back)
	back.grab_focus.call_deferred()
	v.add_child(head)
	call("_page_" + name_, _scroll(v) if name_ in ["new","host","multi"] else v)
	_layout = Vector2.ZERO
	_arrange()


func _page_new(v: VBoxContainer) -> void:
	var name_ := LineEdit.new()
	name_.text = _new.creature_name
	name_.placeholder_text = OmgLoc.t("shell.new.creature_hint")
	name_.max_length = 18
	name_.custom_minimum_size.x = 260
	name_.text_changed.connect(func(t: String) -> void: _new.creature_name = t.strip_edges())
	v.add_child(_row("shell.new.creature", name_))
	var guide := CheckButton.new()
	guide.button_pressed = _new.guide
	guide.toggled.connect(func(on: bool) -> void: _new.guide = on)
	v.add_child(_row("shell.new.guide", guide))
	var form := OmgWorldForm.new(_new.world)
	var go := OmgStyle.button("shell.new.start", func() -> void:
		_new.world = form.choice.duplicate()
		choose(form.params({"guide": _new.guide, "arrival": true, "creature_name": str(_new.creature_name)})))
	go.add_theme_font_size_override("font_size", 22)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(go)
	v.add_child(HSeparator.new())
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(form)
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
		var label_: String = OmgLoc.t("shell.load.auto") if s.slot == "auto" else (OmgLoc.t("shell.load.quick") if s.slot == "quick" else OmgLoc.t("shell.load.campaign") if s.slot == OmgCampaign.SLOT else OmgLoc.t("shell.load.manual", {"n": n}))
		b.text = "%s    %02d.%02d.%d  %02d:%02d" % [label_, d.day, d.month, d.year, d.hour, d.minute]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(load_game.bind(s.slot))
		list.add_child(b)
		n -= 1


func _online() -> bool:
	return _net != null and _net.online()


## Als Gast gehört die Welt jemand anderem; der eigene Spielstand bleibt unberührt.
func _autosave() -> void:
	if Omg.authority and not Omg.saves.save(OmgCampaign.SLOT if Omg.world.has("campaign") else "auto"):
		_notice("core.save.failed", "bad")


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
		_language.text = Omg.loc.language.to_upper()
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
	s.value_changed.connect(func(x: float) -> void:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			Omg.config.set_value(key,x))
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
