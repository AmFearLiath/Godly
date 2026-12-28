extends Node3D
## Das unsichtbare Führungsmodell der Spielleitung bleibt für Kurs und Höhe zuständig.
const Cut = preload("res://modules/fx/chisel.gd")
var _faith: OmgModule
var _driver: Node3D
var _mat := ShaderMaterial.new()
var _palm: Node3D
var _fingers := []
var _shards: MultiMeshInstance3D
var _time := .0
var _death := -1.
var _hurt := .0
var _hit_at := Vector3.ZERO
var _calm := false


func _ready() -> void:
	name = "Blackhand"
	_faith = Omg.mod("faith")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 4
	_mat.shader = preload("res://shaders/regent.gdshader")
	_sculpt()
	hide()
	Omg.events.on("rival_hit",_hit)
	Omg.events.on("rival_beaten",_lost)
	Omg.config.changed.connect(_change)
	_change("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))


func _exit_tree() -> void:
	Omg.events.off("rival_hit",_hit)
	Omg.events.off("rival_beaten",_lost)
	if is_instance_valid(_driver):
		for child in _driver.get_children():
			if child is Node3D: child.show()


func _change(key: String,v: Variant) -> void:
	if key=="access/reduced_motion": _calm = v


func _hit(e: Dictionary) -> void:
	_hit_at = e.pos
	_hurt = 2.45
	_death = -1.
	_mat.set_shader_parameter("breakage",0.)
	set_process(true)


func _lost(_e: Dictionary) -> void:
	_death = .0
	if not visible: position = _faith.foe.pos
	_hurt = .0
	set_process(true)


func _process(dt: float) -> void:
	if not _faith or _faith.foe.is_empty(): return
	var target: Node3D = _faith.view
	if target and _driver!=target:
		_driver = target
		for child in target.get_children():
			if child is Node3D: child.hide()
	var active: bool = is_instance_valid(target) and target.visible and not _faith.foe.beaten
	visible = active or _hurt>0. or _death>=.0
	if not visible: return
	if _death>=.0:
		_death += dt
		var amount := smoothstep(.19,1.44,_death)
		_mat.set_shader_parameter("breakage",amount)
		_shards.visible = not _calm
		if not _calm: _scatter(amount)
		if _death>1.47:
			hide()
			set_process(false)
			return
	elif _hurt>0.:
		_hurt = maxf(.0,_hurt-dt)
		position = _hit_at.lerp(target.global_position if active else _hit_at,1.-smoothstep(.0,.65,_hurt))
		_shards.hide()
	elif active:
		position = target.global_position if not _calm else _faith.foe.pos
		_shards.hide()
	var eye := get_viewport().get_camera_3d()
	if eye and eye.global_position.distance_squared_to(position)>.01:
		var dir := position.direction_to(eye.global_position)
		basis = Basis.looking_at(dir,Vector3.UP if absf(dir.y)<.98 else Vector3.FORWARD,true)
	_time += dt if not _calm else .0
	var sting := smoothstep(1.42,2.4,_hurt)
	var spread := smoothstep(0.,.9,_hurt)+smoothstep(.0,.54,_death)
	_palm.scale = Vector3.ONE*(3.92+spread*1.12)
	_palm.rotation.z = -.26 if _calm else -.27+sin(_time*2.)*.072+sting*sin(_time*28.)*.143
	_palm.rotation.y = .34 if _calm else .39+sin(1.4*_time)*.17
	_mat.set_shader_parameter("wrath",smoothstep(.0,1.86,_hurt))
	_mat.set_shader_parameter("pulse",.61+.32*sin(4.*_time))
	var cast: bool = not _faith.foe.plan.is_empty()
	for i in 5:
		var turn := -.18 if i==4 else (i-1.5)*.135
		var flex := (.55 if cast else .29)+sin(_time*2.7+i)*.082
		if i==0 and cast: flex = .03
		if i==4: flex = .33
		flex = lerpf(flex,.04,spread)
		var root: Node3D = _fingers[i]
		root.rotation.z = -.98-spread*.19 if i==4 else turn*(1.+spread*1.32)
		root.rotation.x = flex*.88
		root.get_child(0).rotation.x = flex*1.48
		root.get_child(0).get_child(0).rotation.x = .18+flex


func _scatter(t: float) -> void:
	for i in _shards.multimesh.instance_count:
		var phase := i*2.39996
		var s := maxf(.001,sin(t*PI)*(.085+.045*sin(i*.713)))
		var at := Vector3(cos(phase),sin(phase),cos(phase*7.)*.4)*(1.3+fmod(i*1.74,2.6)+t*5.1)
		at.y += t*(sin(phase*3.1)*2.1-4.*t)
		var b := Basis(Vector3.BACK,phase+t*5.).scaled_local(Vector3(s,s*3.2,s))
		_shards.multimesh.set_instance_transform(i,Transform3D(b,at))


func _sculpt() -> void:
	var m := Cut.new()
	_palm = Node3D.new()
	add_child(_palm)
	m.bead(Vector3(0,.1,0),Vector3(.774,.789,.363),Cut.DEEP,0,22)
	m.bead(Vector3(0,.16,.179),Vector3(.693,.63,.257),Cut.VIOLET)
	m.curve([Vector3(0,.36,0),Vector3(0,.848,0),Vector3(0,1.23,0),Vector3(0,1.385,0)],[.5,.497,.17,0.],Cut.INK)
	for j in 3:
		m.hoop(Vector3(0,.61+j*.172,0),Vector2(.684-.047*j,.449),.067 if j!=1 else .126,Cut.GOLD if j!=1 else Cut.VIOLET,PI/2.)
	for s in [-1,1]:
		m.curve([Vector3(.08*s,-.41,.349),Vector3(.418*s,.151,.36),Vector3(.651*s,.543,.299),Vector3(.79*s,1.16,.0)],[.02,.111,.16,.0],Cut.GOLD,7)
		m.curve([Vector3(.131*s,.524,.355),Vector3(.406*s,.67,.324),Vector3(.649*s,1.34,.0)],[.038,.144,.0],Cut.PALE,8)
	m.jewel(Vector3(0,.126,.461),1.045)
	var palm := m.mount(_palm,_mat)
	for i in 5:
		var thumb := i==4
		var at := Vector3(-.562,.236,-.12) if thumb else Vector3((i-1.5)*.338,-.424+absf(i-1.5)*.073,.022)
		var last: Node3D = palm
		var size: float = [.985,1.12,1.034,.837,1.111][i]
		for k in 3:
			var r := (.166-k*.015)*size
			var reach := (.48-k*.057)*size
			m.bead(Vector3.ZERO,Vector3.ONE*r,Cut.INK,0,10)
			m.curve([Vector3.ZERO,Vector3.DOWN*reach*.43,Vector3.DOWN*reach],[r,r*1.03,r*.77],Cut.VIOLET,10)
			m.hoop(Vector3.DOWN*.093,Vector2.ONE*r*1.02,.028,Cut.GOLD,PI/2.)
			m.bead(Vector3(0,-reach*.51,r*.81),Vector3(r*.61,reach*.41,.046),Cut.DEEP,0,10)
			if k==2:
				m.curve([Vector3(.0,-reach*.55,.08),Vector3(0,-reach,.063),Vector3(0,-reach-.16,-.03),Vector3(0,-reach-.265,-.213)],[r*.71,r*.88,.068,0.],Cut.PALE,8)
			last = m.mount(last,_mat,at)
			if k==0: _fingers.append(last)
			at = Vector3.DOWN*reach
	var chip := PrismMesh.new()
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color(.22,1.53,1.47)
	chip.material = shine
	_shards = MultiMeshInstance3D.new()
	_shards.multimesh = MultiMesh.new()
	_shards.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_shards.multimesh.mesh = chip
	_shards.multimesh.instance_count = 92
	_shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shards)
	_shards.hide()
