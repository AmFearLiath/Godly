extends PanelContainer
## Grollmars Sprechbühne läuft nur bei sichtbarem Sprechband.
const Cut = preload("res://modules/fx/chisel.gd")
var audience := false
var _throne: Control
var _view: SubViewport
var _head := Node3D.new()
var _jaw: MeshInstance3D
var _mouth: MeshInstance3D
var _eyes := []
var _brows := []
var _whiskers := []
var _mat := ShaderMaterial.new()
var _line: Label
var _time := .0
var _mood := "mocking"
var _syllables := PackedFloat32Array()
var _life := .0
var _calm := false


func _ready() -> void:
	theme_type_variation = "Bubble"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",9)
	add_child(row)
	var stage := TextureRect.new()
	stage.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stage.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stage.custom_minimum_size = Vector2(151,134)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if audience:
		var velvet := StyleBoxFlat.new()
		velvet.bg_color = Color("201830")
		velvet.border_color = Color("dbac61")
		velvet.set_border_width_all(3)
		velvet.set_corner_radius_all(7)
		velvet.content_margin_right = 21.
		add_theme_stylebox_override("panel",velvet)
		_throne = preload("res://modules/hud/throne.gd").new()
		_throne.custom_minimum_size = Vector2(342,222)
		_throne.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(_throne)
		_throne.add_child(stage)
		stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		row.add_child(stage)
	_view = SubViewport.new()
	_view.size = Vector2i(512,444) if audience else Vector2i(302,268)
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	stage.add_child(_view)
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	stage.texture = _view.get_texture()
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var title := OmgStyle.label("faith.rival","Strong")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if audience:
		title.add_theme_font_size_override("font_size",34)
		title.add_theme_color_override("font_color",Color("ffcf72"))
		title.add_theme_color_override("font_shadow_color",Color("5f2c30"))
		v.add_theme_constant_override("separation",14)
	v.add_child(title)
	_line = OmgStyle.label("")
	if audience:
		_line.add_theme_font_size_override("font_size",23)
		_line.add_theme_color_override("font_color",Color("ffefda"))
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_line)
	var cam := Camera3D.new()
	cam.position = Vector3(0,.01,6.)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.64
	cam.environment = Environment.new()
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color("e1daff")
	cam.environment.ambient_light_energy = .4
	_view.add_child(cam)
	for light in [[Vector3(-32,-32,0),"ffe1af",1.56],[Vector3(-25,138,0),"b5e5ff",2.5]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_color = Color(light[1])
		sun.light_energy = light[2]
		_view.add_child(sun)
	_mat.shader = preload("res://shaders/regent.gdshader")
	_view.add_child(_head)
	_sculpt()
	visibility_changed.connect(_refresh)
	Omg.config.changed.connect(_option)
	_option("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))


func _option(key: String,v: Variant) -> void:
	if key=="access/reduced_motion":
		_calm = v
		if _throne: _throne.still = _calm
		_refresh()


func _refresh() -> void:
	set_process(_life>0. and is_visible_in_tree())
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE if is_processing() and _calm else (SubViewport.UPDATE_ALWAYS if is_processing() else SubViewport.UPDATE_DISABLED)


func lighting(attitude: String) -> void:
	if _throne and _throne.mood!=attitude:
		_throne.mood = attitude
		_throne.queue_redraw()


func speak(text: String, mood: String) -> void:
	_mood = mood
	_line.text = text
	_line.custom_minimum_size.x = minf(clampf(text.length()*9.5,209.,445.),maxf(155.,get_viewport_rect().size.x-245.))
	if audience: _line.custom_minimum_size.x = 360.
	_time = .0
	_life = clampf(2.5+text.length()*.06,3.5,8.)
	_syllables.clear()
	for ch in text.to_lower():
		_syllables.append(.91 if ch in "oaäöu" else (.54 if ch in "eiyü" else (.08 if ch in "pmfb .,!" else .3)))
	_mat.set_shader_parameter("wrath",1. if mood in ["angry","betrayed"] else .0)
	show()
	_refresh()
	_animate()


func _process(dt: float) -> void:
	if not audience: _life -= dt
	if _life<=.0:
		hide()
		return
	if _calm: return
	_time += dt
	_animate()


func _animate() -> void:
	var t := .0 if _calm else _time
	var furious := _mood=="betrayed"
	var bashful := _mood=="ask_help"
	var miffed := _mood=="mock"
	var moved := _mood=="helped"
	var angry := _mood=="angry" or furious
	var hurt := _mood=="beaten"
	var awed := _mood=="impressed"
	var smirk := _mood=="mocking"
	var voice := .0
	if not _calm and not _syllables.is_empty():
		var i := t*15.3
		var j := mini(_syllables.size()-1,int(i))
		voice = lerpf(_syllables[j],_syllables[mini(j+1,_syllables.size()-1)],smoothstep(.0,1.,fmod(i,1.)))*smoothstep(.0,.54,_life)
	var bob := sin(4.4*t)*.045
	var blink := 1.-.94*maxf(0.,1.-absf(fmod(t+1.,2.8)-2.5)*12.)
	_head.rotation = Vector3((.15 if awed else (-.22 if hurt else -.025))+bob,-.12+sin(2.7*t)*.1,(-.122 if smirk else (.086 if hurt else 0.))+bob*.52)
	_head.position.y = (-.15 if hurt else .0)+bob*.55
	_head.position.x = .0
	if furious:
		_head.rotation.x = .087+voice*.146
		_head.position.x = .0 if _calm else sin(t*37.)*.027
	elif bashful:
		_head.rotation += Vector3(-.25,.25,-.145)
		_head.position.y -= .133
	elif miffed:
		_head.rotation += Vector3(.26,-.45,.09)
	elif moved:
		_head.rotation += Vector3(-.04,.17,.24)
		_head.position.y += .077*sin(t*4.8)
	for i in 2:
		var side := 2*i-1
		var squint := .67 if angry or hurt or (i==1 and smirk) else (1.14 if awed else .96)
		_eyes[i].scale.y = blink*squint
		_brows[i].position.y = .436+(.14 if awed or (smirk and i==0) else (-.103 if angry else .0))+bob
		_brows[i].rotation.z = side*(.41 if angry else (-.48 if hurt else (-.13 if awed else (.26 if i==1 else -.25))))
		_whiskers[i].rotation.z = side*((-.57 if hurt else (-.28 if angry else .02))+voice*.14+(.24 if smirk and i==1 else .0))
		if bashful or moved:
			_brows[i].rotation.z = -.36*side
			_brows[i].position.y += .049
			_eyes[i].scale.y = blink*(1.22 if moved else .79)
			_whiskers[i].rotation.z = side*(.35 if moved else -.51)
		elif miffed:
			_brows[i].rotation.z = .14 if i==0 else .51
			_eyes[i].scale.y = blink*(.52 if i==1 else 1.08)
			_whiskers[i].rotation.z = -.39*side
		elif furious:
			_brows[i].rotation.z = .66*side
			_eyes[i].scale.y = blink*1.28
			_whiskers[i].rotation.z = side*(.41+voice*.29)
	_mouth.scale = Vector3(.54 if awed else 1.,(.94 if awed else .41)+voice*.74,1.)
	if furious: _mouth.scale = Vector3(1.11,.98+voice*.92,1.)
	if miffed or bashful: _mouth.scale.x = .57
	_jaw.position.y = -.092*voice-(.084 if furious else .0)
	_mat.set_shader_parameter("pulse",.52+sin(t*3.)*.28)


func _sculpt() -> void:
	var m := Cut.new()
	var black := Cut.INK
	var gold := Cut.GOLD
	var hair := Color("40214c")
	var skin := Cut.SKIN
	# Schulterpanzer und goldene Amtskette
	m.bead(Vector3(0,-1.37,0),Vector3(1.43,.67,.67),Cut.DEEP)
	m.bead(Vector3(0,-1.14,0),Vector3(.58,.68,.58),skin)
	for side: float in [-1,1]:
		var shoulder := Vector3(1.09*side,-1.24,0)
		m.bead(shoulder,Vector3(.76,.44,.54),gold,-.23*side)
		m.bead(shoulder+Vector3(0,-.071,.029),Vector3(.74,.435,.57),Cut.VIOLET,-.23*side)
		for j in 3:
			var x := side*(.82+j*.22)
			m.curve([Vector3(x,-1.21,.17),Vector3(x*1.14,-.94,.26),Vector3(x*1.27,-.67+j*.071,.19)],[.224,.134,0.],gold,8)
		m.curve([Vector3(0,-1.59,.67),Vector3(.62*side,-1.41,.63),Vector3(1.03*side,-.96,.5)],[.067,.062,.047],gold)
	m.jewel(Vector3(0,-1.51,.65),.74)
	m.mount(_view,_mat)
	# Die Stirn bleibt fest. Unterkiefer, Bart, Schnurrbartspitzen und Lider bewegen sich getrennt.
	m.bead(Vector3(0,.084,0),Vector3(.94,1.06,.78),skin,0,28)
	for side: float in [-1,1]:
		m.curve([Vector3(.69*side,.0,.01),Vector3(.994*side,.06,.03),Vector3(1.31*side,.39,.09)],[.32,.19,0.],skin)
		m.hoop(Vector3(.999*side,-.185,.144),Vector2(.095,.154),.034,gold)
		m.bead(Vector3(.51*side,-.108,.482),Vector3(.37,.32,.294),skin,.21*side)
		m.bead(Vector3(.338*side,.154,.697),Vector3(.316,.265,.161),black,.093*side)
		m.curve([Vector3(.75*side,.56,.235),Vector3(.867*side,-.16,.319),Vector3(.626*side,-.69,.418),Vector3(.39*side,-.99,.53)],[.218,.18,.157,0.],hair)
		# Zwei gespaltene, zurückgeschwungene Hörner mit Goldbeschlag.
		m.curve([Vector3(.565*side,.671,0),Vector3(.94*side,.87,.0),Vector3(1.23*side,1.16,-.09),Vector3(1.28*side,1.46,-.3),Vector3(1.175*side,1.71,-.5)],[.34,.268,.17,.082,0.],black,16)
		m.curve([Vector3(.821*side,.818,0),Vector3(.91*side,.869,0),Vector3(1.01*side,.95,-.013)],[.331,.331,.274],gold,16)
		m.curve([Vector3(.12*side,.602,.74),Vector3(.63*side,.745,.52),Vector3(.92*side,.957,.3),Vector3(.956*side,1.42,.21)],[.164,.194,.139,.0],gold)
		m.curve([Vector3(.034*side,.746,.62),Vector3(.357*side,.94,.384),Vector3(.598*side,1.315,.17)],[.37,.259,.0],Cut.VIOLET)
	m.curve([Vector3(0,.574,.66),Vector3(0,1.03,.54),Vector3(0,1.64,.29)],[.18,.283,.0],gold,6)
	m.jewel(Vector3(0,.894,.794),.91)
	m.bead(Vector3(0,.012,.784),Vector3(.166,.336,.199),skin)
	m.bead(Vector3(0,-.112,.913),Vector3(.246,.179,.213),Color("cd7da7"))
	for side in [-1,1]:
		m.bead(Vector3(.124*side,-.20,1.067),Vector3(.055,.033,.027),hair,side*.3)
	m.mount(_head,_mat)
	m.bead(Vector3(0,-.557,.473),Vector3(.595,.371,.36),skin)
	for i in range(-2,3):
		var x := i*.22
		m.curve([Vector3(x,-.45,.533),Vector3(x,-.766,.65),Vector3(x*.85,-1.064+.122*absf(i),.639),Vector3(x*.48,-1.394+.215*absf(i),.814)],[.159,.209,.148,.0],hair if i!=0 else Cut.DEEP,12)
	m.bead(Vector3(0,-1.11,.708),Vector3(.15,.077,.136),gold)
	_jaw = m.mount(_head,_mat)
	m.bead(Vector3.ZERO,Vector3(.39,.19,.075),black)
	m.bead(Vector3(0,.074,.042),Vector3(.34,.072,.054),Color("ffefd9"))
	m.bead(Vector3(0,-.115,.037),Vector3(.219,.059,.044),Color("c14a77"))
	_mouth = m.mount(_head,_mat,Vector3(0,-.426,.856))
	for s: float in [-1,1]:
		m.bead(Vector3.ZERO,Vector3(.257,.188,.127),Cut.JADE,.11*s)
		m.bead(Vector3(-.036*s,0,.108),Vector3(.097,.154,.051),black)
		m.bead(Vector3(-.037*s-.035,.061,.161),Vector3.ONE*.038,Color.WHITE,0,10)
		_eyes.append(m.mount(_head,_mat,Vector3(.336*s,.14,.781)))
		m.curve([Vector3(-.283*s,0,0),Vector3(-.138*s,.019,.016),Vector3(.16*s,.045,0),Vector3(.51*s,.123,-.219)],[.026,.117,.11,.0],hair,12)
		_brows.append(m.mount(_head,_mat,Vector3(.363*s,.396,.877)))
		m.curve([Vector3(0,0,0),Vector3(.165*s,-.013,.018),Vector3(.413*s,-.006,.0),Vector3(.65*s,.075,-.04),Vector3(.712*s,.22,-.1)],[.092,.133,.122,.058,0.],hair,14)
		m.curve([Vector3(.12*s,.059,.117),Vector3(.38*s,.058,.104),Vector3(.635*s,.102,.017)],[.003,.022,0.],Cut.VIOLET,6)
		_whiskers.append(m.mount(_head,_mat,Vector3(.043*s,-.255,.961)))
