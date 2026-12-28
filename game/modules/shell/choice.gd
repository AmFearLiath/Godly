class_name OmgChoice
extends CanvasLayer
## Eigene kleine Welt. Die Spielleitung übernimmt erst nach chosen die Art.
signal chosen(kind: String)
signal cancelled

const Roost = preload("res://modules/shell/roost.gd")
const Regalia = preload("res://modules/shell/regalia.gd")
const KINDS := ["brumm","ringel"]
var _page: Control
var _screen: SubViewportContainer
var _view: SubViewport
var _camera: Camera3D
var _nests: Roost
var _pets: Array[OmgPuppet] = []
var _keys: Array[Button] = []
var _spots: Array[OmniLight3D] = []
var _focus := 0
var _winner := -1
var _time := .0
var _after := .0
var _calm := false
var _old: Control
var _done := false
var _caption: Label
var _header: Label


func _init() -> void:
	layer = 29
	hide()
	set_process(false)
	set_process_input(false)


func open() -> void:
	if visible: return
	_old = get_viewport().gui_get_focus_owner()
	_focus = 0
	_time = .0
	_after = .0
	_winner = -1
	_done = false
	_calm = Omg.config.get_value("access/reduced_motion")
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.theme = OmgStyle.get_theme()
	add_child(_page)
	var sky := ColorRect.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dawn := ShaderMaterial.new()
	dawn.shader = preload("res://modules/shell/dawn.gdshader")
	dawn.set_shader_parameter("valley",preload("res://modules/shell/valley.png"))
	sky.material = dawn
	_page.add_child(sky)
	_screen = SubViewportContainer.new()
	_screen.stretch = true
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.gui_input.connect(_pick)
	_page.add_child(_screen)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	_screen.add_child(_view)
	_camera = Camera3D.new()
	_camera.environment = Environment.new()
	var env := _camera.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4c6ff")
	env.ambient_light_energy = .66
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.64
	_view.add_child(_camera)
	_camera.position = Vector3(0,4.35,-12.1)
	_camera.look_at(Vector3(0,1.52,0))
	for data in [[Vector3(-28,151,0),"ffda86",2.3],[Vector3(-38,-26,0),"fff1e0",.82]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = data[0]
		light.light_energy = data[2]
		light.light_color = Color(data[1])
		light.shadow_enabled = data[2]>2.
		light.directional_shadow_max_distance = 24.
		_view.add_child(light)
	_nests = Roost.new()
	_view.add_child(_nests)
	OmgGenome.load_table()
	for i in 2:
		var actor := OmgPuppet.new() if i==0 else OmgPuppetRingel.new()
		_view.add_child(actor)
		_pets.append(actor)
		actor.ground = func(_x,_z): return .0
		actor.setup(OmgGenome.wild(OmgRng.new(7)))
		actor.acting.age = .38
		actor._expression.seed = 7+i
		actor.set_process(false)
		actor.position = Vector3(3.13-6.26*i,0,0)
		actor.rotation.y = .37 if i==0 else -.54
		actor.detail(12.)
		actor.plant_feet()
		actor.joy = .67
		actor.pose = "sit" if i==0 else "look"
		for j in 35: actor._process(.04)
		var gold := OmniLight3D.new()
		gold.omni_range = 5.
		gold.position = actor.position+Vector3(0,2.,-2.)
		gold.light_color = Color("ffcb69")
		gold.shadow_enabled = false
		_view.add_child(gold)
		_spots.append(gold)
	_header = _label("shell.choice.title",Color("fff1bf"))
	_caption = _label("",Color("fff5d5"))
	for i in 2:
		var b := Button.new()
		b.text = Omg.loc.t("shell.choice."+KINDS[i])
		Regalia.decorate(b,"shell.choice."+KINDS[i])
		b.add_theme_color_override("font_disabled_color",Color("fff1ba"))
		b.pressed.connect(_choose.bind(i))
		b.focus_entered.connect(_turn.bind(i))
		_page.add_child(b)
		_keys.append(b)
	_keys[0].focus_neighbor_right = _keys[0].get_path_to(_keys[1])
	_keys[1].focus_neighbor_left = _keys[1].get_path_to(_keys[0])
	var back := Button.new()
	back.text = Omg.loc.t("shell.back")
	Regalia.decorate(back,"shell.menu.back")
	back.pressed.connect(_back)
	_page.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT,Control.PRESET_MODE_MINSIZE,22)
	back.size.y = 42
	_page.resized.connect(_layout)
	_layout()
	show()
	_keys[0].grab_focus()
	_turn(0)
	set_process_input(true)
	set_process(true)


func _label(key: String,tint: Color) -> Label:
	var label := Label.new()
	label.text = Omg.loc.t(key) if key!="" else ""
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",preload("res://assets/fonts/Inter-schwer.ttf"))
	label.add_theme_color_override("font_color",tint)
	label.add_theme_color_override("font_outline_color",Color("140e27"))
	label.add_theme_constant_override("outline_size",8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(label)
	return label


func _layout() -> void:
	var size := _page.size
	var s := clampf(minf(size.x/1280.,size.y/720.),.67,1.5)
	_camera.fov = rad_to_deg(2.*atan(.297*maxf(1.,1.77*size.y/maxf(1.,size.x))))
	_header.add_theme_font_size_override("font_size",int(40.*s))
	_caption.add_theme_font_size_override("font_size",int(21.*s))
	for label: Label in [_header,_caption]:
		label.size = Vector2(size.x,58.*s)
		label.position = Vector2(0,size.y*(.072 if label==_header else .907))
	for i in 2:
		var b := _keys[i]
		b.add_theme_font_size_override("font_size",int(27.*s))
		b.size = Vector2(321.*s,62.*s)
		b.position = Vector2(size.x*(.261+.478*i)-b.size.x*.5,size.y*.795)


func _turn(i: int) -> void:
	if _winner>=0: return
	_focus = i
	_caption.text = Omg.loc.t("shell.choice.line"+str(i))
	for j in 2:
		_spots[j].light_energy = .53 if j==i else .045
		_keys[j].modulate = Color.WHITE if j==i else Color("c9c4cf")
		_pets[j].look_at_ = _camera.position-Vector3.UP*(4.4 if j==0 else .76) if j==i else _pets[i].position+Vector3.UP*2.
		if _calm:
			for k in 16: _pets[j]._process(.048)


func _pick(e: InputEvent) -> void:
	if _winner>=0 or not (e is InputEventMouseMotion or e is InputEventMouseButton): return
	var p: Vector2 = e.position/_screen.size
	if p.y<.21 or p.y>.78: return
	var i := int(p.x>.5)
	if absf(p.x-(.261+.478*i))>.205: return
	if not _keys[i].has_focus(): _keys[i].grab_focus()
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: _choose(i)


func _input(e: InputEvent) -> void:
	if not visible: return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
	elif e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		if _winner<0: _keys[int(e.is_action_pressed("ui_right"))].grab_focus()


func _back() -> void:
	if _winner>=0: return
	close()
	cancelled.emit()


func _choose(i: int) -> void:
	if _winner>=0: return
	_turn(i)
	_winner = i
	_header.text = _keys[i].text
	_caption.text = Omg.loc.t("shell.choice.welcome")
	for b in _keys: b.disabled = true
	_keys[i].modulate = Color.WHITE
	Omg.mod("fx").ui("sigil_cheer",-8.)


func _process(delta: float) -> void:
	_time += delta
	if _winner>=0: _after += delta
	if not _calm:
		for i in 2: _act(i,delta)
	if not _done and _after>(.3 if _calm else 1.07):
		_done = true
		chosen.emit(KINDS[_winner])


func _act(i: int,delta: float) -> void:
	var pet := _pets[i]
	var phase := fmod(_time,7.36)
	var win := _winner==i
	var left := _winner>=0 and not win
	var hop := clampf((_after-.136)/.731,.0,1.) if win else .0
	var spring := 4.*hop*(1.-hop)
	var grab := smoothstep(1.43,2.52,phase)*(1.-smoothstep(5.83,6.94,phase))
	var bow := smoothstep(.5,.91,phase)*(1.-smoothstep(.97,1.36,phase))
	var climb := grab if i==1 else .0
	if _winner>=0:
		climb *= 1.-smoothstep(.0,.44,_after)
		bow = .0
	var slump := smoothstep(.0,.46,_after) if left else .0
	pet.joy = 1. if win else (.0 if left else .75 if i==_focus else .32)
	pet.anger = .59*slump
	pet.pose = "cower" if left else ("dance" if win else ("sniff" if bow>.34 and i==0 else "sit" if i==0 else "look"))
	pet.look_at_ = _camera.position-Vector3.UP*(4.4 if i==0 else .76) if win or (_focus==i and not left) else Vector3(7.-14.*i,.3,-1.) if left else Roost.APPLE
	pet.position = Vector3((3.13-6.26*i)*(1.-.24*hop),.79*spring+.36*climb,-1.91*hop-.34*climb-.27*bow*(1-i))
	pet.air = spring
	pet.rotation.y = (.37 if i==0 else -.54)*(.94-1.6*slump)+climb*.38
	pet.plant_feet()
	pet._process(delta)
	if i==0:
		var wave := smoothstep(1.1,1.36,phase)*(1.-smoothstep(2.48,2.89,phase))
		if _winner<0 and wave>0.:
			var paw: Vector3 = pet.acting.paw[1]
			pet.acting.paw[1] = Vector3(1.+.32*sin(phase*14.),2.06,-.53)*wave
			pet._leg(3)
			pet.acting.paw[1] = paw
	else:
		var snatch := smoothstep(1.56,2.54,phase)*(1.-smoothstep(3.05,3.54,phase))
		if _winner>=0: snatch = .0
		if snatch>.0:
			var paw: Vector3 = pet.acting.paw[1]
			pet.acting.paw[1] = Vector3(.75,.892,-.371)*snatch
			pet._leg(3)
			pet.acting.paw[1] = paw
		var palm := pet.global_transform*pet.body.skeleton.get_bone_global_pose(pet.body.bone.leg_r3).origin
		var steal := smoothstep(2.31,2.66,phase)*(1.-smoothstep(5.62,6.22,phase))
		var bite := smoothstep(2.68,3.11,phase)
		_nests.fruit.position = Roost.APPLE.lerp(palm.lerp(pet.carry,bite),steal)
		var scale_ := 1.-smoothstep(3.56,4.1,phase)+smoothstep(6.31,6.93,phase)
		_nests.fruit.scale = Vector3.ONE*maxf(.001,scale_)


func close() -> void:
	if not visible: return
	hide()
	set_process(false)
	set_process_input(false)
	_page.queue_free()
	_pets.clear()
	_keys.clear()
	_spots.clear()
	if is_instance_valid(_old) and _old.is_visible_in_tree(): _old.grab_focus()
	_old = null
