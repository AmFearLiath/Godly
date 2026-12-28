extends CanvasLayer
## Kleines Siegel oberhalb des Gesprächs. Entsteht nur für den Vertragsabschluss.
const Cut = preload("res://modules/fx/chisel.gd")
var kind := ""
var _art := Control.new()
var _view: SubViewport
var _mat := ShaderMaterial.new()
var _parts := []
var _time := .0
var _calm := false


func _ready() -> void:
	layer = 8
	_calm = bool(Omg.config.get_value("access/reduced_motion"))
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	_art.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_art.size = Vector2(312,176)
	_art.position = Vector2(get_viewport().get_visible_rect().size.x*.5-156.,18.)
	_art.draw.connect(_draw_seal)
	if kind=="break": return
	var image := TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view = SubViewport.new()
	_view.size = Vector2i(468,264)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE if _calm else SubViewport.UPDATE_ALWAYS
	image.add_child(_view)
	image.texture = _view.get_texture()
	var cam := Camera3D.new()
	cam.position = Vector3(0,0,6)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.4
	cam.environment = Environment.new()
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color("fff4ff")
	cam.environment.ambient_light_energy = .95
	_view.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-37,-31,0)
	sun.light_energy = 1.65
	_view.add_child(sun)
	_mat.shader = preload("res://shaders/regent.gdshader")
	if kind=="peace":
		_hand(-1)
		_hand(1)
	else:
		_coin()
	_pose(.86 if _calm else .0)


func _coin() -> void:
	var m := Cut.new()
	m.bead(Vector3.ZERO,Vector3(.986,.986,.147),Cut.GOLD,0,34)
	for sign_: int in [-1,1]:
		var z := Vector3.BACK*sign_
		m.hoop(z*.073,Vector2.ONE*.901,.072,Cut.PALE)
		for j in 18:
			var at := Vector3(cos(j*TAU/18.),sin(j*TAU/18.),.125*sign_)
			m.bead(at*.777,Vector3.ONE*.045,Cut.COPPER,0,7)
		m.bead(z*.117,Vector3(.667,.667,.067),Cut.DEEP)
		if sign_>0: m.jewel(z*.206,1.28)
		else:
			m.bead(z*.206,Vector3(.33,.33,.13),Cut.PALE)
			for j in 8:
				var p := Vector3(cos(j*PI/4.),sin(j*PI/4.),0)
				m.curve([p*.36+z*.213,p*.59+z*.213],[.086,.0],Cut.GOLD)
	_parts.append(m.mount(_view,_mat))


func _hand(side: int) -> void:
	# Handflächen liegen versetzt, die Daumen umfassen den jeweils anderen Handrücken.
	var m := Cut.new()
	var glove := Cut.VIOLET if side>0 else Color("fff3cf")
	var cuff := Cut.DEEP if side>0 else Color("337ba9")
	var z := .237*side
	m.curve([Vector3(2.54*side,.583,z),Vector3(1.94*side,.386,z),Vector3(1.39*side,.2,z)],[.083,.574,.502],cuff,15)
	m.curve([Vector3(1.75*side,.32,z),Vector3(1.045*side,.07,z),Vector3(.543*side,.0,z)],[.419,.387,.473],glove)
	for i in 2:
		var mid := Vector3(side*(1.71-i*.44),.33-.14*i,z)
		m.curve([mid,mid-Vector3(.136*side,.045,0)],[.581,.567],Cut.GOLD,15)
	m.bead(Vector3(.433*side,-.06,z),Vector3(.76,.533,.317),glove,.32*side)
	m.jewel(Vector3(1.42*side,.3,z+.49),.66)
	for i in 4:
		var p := Vector3(side*(.12-.099*absf(i-1.6)),.198-i*.229,z)
		var q := p+Vector3(-.571*side,-.21,.018)
		var tip := q+Vector3(-.117*side,-.051,-z*1.72)
		m.curve([p,q,tip,tip+Vector3(.128*side,.017,-z)],[.16,.155,.138,.101],glove)
		m.bead(tip,Vector3.ONE*.141,glove)
	m.curve([Vector3(.693*side,.041,z),Vector3(.3*side,.379,z*1.87),Vector3(-.181*side,.413,z*2.08),Vector3(-.393*side,.329,z*2.)],[.268,.216,.186,.098],glove,13)
	m.bead(Vector3(-.329*side,.374,z*2.04),Vector3(.151,.147,.147),glove)
	_parts.append(m.mount(_view,_mat))


func _pose(t: float) -> void:
	if kind=="peace":
		var gap := 1.-smoothstep(.0,.47,t)+smoothstep(1.43,1.9,t)
		var shake := sin(maxf(.0,t-.454)*12.)*.212*(1.-smoothstep(1.08,1.53,t))
		for i in 2:
			_parts[i].position = Vector3((i*2-1)*gap*1.5,shake,0)
			_parts[i].rotation.z = (i*2-1)*(-.16*gap-.54*shake)
	elif kind=="coin":
		var u := clampf(t/1.53,0.,1.)
		_parts[0].rotation = Vector3(.126,3.*TAU*u+.14,.12)
		_parts[0].position.y = -.42+3.46*u*(1.-u)


func _process(dt: float) -> void:
	_time += dt
	_art.modulate.a = smoothstep(.0,.17,_time)*(1.-smoothstep(1.52,1.94,_time))
	if not _calm:
		_pose(_time)
		if kind=="break": _art.queue_redraw()
	if _time>1.96: queue_free()


func _draw_seal() -> void:
	var at := _art.size*.5
	_art.draw_circle(at,83.,Color("17132ff9"),true,-1,true)
	_art.draw_arc(at,82.,0.,TAU,68,Cut.GOLD,4.,true)
	_art.draw_arc(at,76.,0.,TAU,68,Cut.COPPER,1.5,true)
	if kind!="break": return
	var rip := 1. if _calm else smoothstep(.42,.91,_time)
	for s: int in [-1,1]:
		_art.draw_set_transform(at+Vector2(s*33.,4.)*rip,.277*s*rip)
		var paper := PackedVector2Array([Vector2(65*s,-55),Vector2(65*s,55)])
		for j in 12: paper.append(Vector2(6.*(j%2)-3.,55-j*10))
		_art.draw_colored_polygon(paper,Color("ffe5a7"))
		for j in 5: _art.draw_line(Vector2(11*s,-39+j*11),Vector2((51-j%2*13)*s,-39+j*11),Cut.COPPER,3.,true)
		_art.draw_circle(Vector2(26*s,29),14.,Color("b02923"),true,-1,true)
		_art.draw_circle(Vector2(26*s,29),9.,Cut.GOLD,false,2.,true)
