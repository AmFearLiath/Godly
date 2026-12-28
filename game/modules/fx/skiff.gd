extends Node3D
## Hafenleben in lokalen Koordinaten. Der gemalte Kahn belegt keinen Angelplatz.
const Cut = preload("res://modules/fx/chisel.gd")
var _boat: MeshInstance3D
var _lamp: MeshInstance3D
var _tail: MeshInstance3D
var _ice: MeshInstance3D
var _birds := []
var _mat := StandardMaterial3D.new()
var _time := .0
var _pier := Transform3D.IDENTITY
var _dist := .0
var _id := -1
var _base := Vector3.ZERO
var _water := 0.
var _calm := false
var _frozen := false


func launch(id: int, frame: Transform3D) -> void:
	_id = id
	name = "Skiff"+str(id)
	add_to_group("skiffs")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = frame
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	var build := Omg.mod("structures")
	var ground := Omg.mod("terrain")
	for p in build.list[id].pieces:
		if p.type=="decor_pier": _pier=frame.affine_inverse()*p.xf
	# Nur über freiem Wasser ablegen. Bei engen Buchten bleibt der Kahn am Steg.
	for side: int in [-1,1]:
		for z in range(10,19):
			var first := frame*Vector3(3.43*side,0,z)
			var water: float = ground.water(first.x,first.z)
			if water-ground.height(first.x,first.z)<.62: continue
			var reach := 0.
			for i in 41:
				var p := first+frame.basis.z*i
				if ground.height(p.x,p.z)>water-.46 or absf(ground.water(p.x,p.z)-water)>.3: break
				reach = i
			if reach>_dist:
				_dist = reach
				_water = water
				_base = Vector3(3.43*side,water-frame.origin.y,z)
			if _dist>=37.: break
		if _dist>=37.: break
	if _dist<2.:
		_base = _pier*Vector3(-2.87,0,9.)
		var p := frame*_base
		_water = ground.water(p.x,p.z)
		_base.y = maxf(_water,ground.height(p.x,p.z)+.24)-frame.origin.y
	_hull()
	_gulls()
	_whale()
	Omg.config.changed.connect(_change)
	_change("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))


func _change(key: String,v: Variant) -> void:
	if key=="access/reduced_motion": _calm = v


func _hull() -> void:
	var m := Cut.new()
	var oak := Color("854527")
	var white := Color("ffd384")
	var sap := Color("166b69")
	for j in 5:
		var y := -.116+.123*j
		var r := .48+j*.113
		var path := []
		var widths := []
		for i in 25:
			var a := i*TAU/24.
			path.append(Vector3(r*sin(a),y+.24*pow(cos(a),4.),cos(a)*(1.43+j*.184)))
			widths.append(.089)
		m.curve(path,widths,white if j==4 else sap if j==3 else oak,7)
	m.bead(Vector3.ZERO,Vector3(.724,.158,1.52),oak)
	for z in [-.76,.66]: m.curve([Vector3(-.84,.32,z),Vector3(.84,.32,z)],[.093,.093],oak,7,2.)
	m.curve([Vector3(0,.35,1.84),Vector3(0,1.28,1.84),Vector3(0,1.28,1.44)],[.056,.044,.036],oak)
	m.bead(Vector3(0,1.22,1.44),Vector3(.195,.109,.195),sap)
	# Fischer mit Südwester
	m.bead(Vector3(0,.694,-.65),Vector3(.247,.411,.22),sap)
	m.bead(Vector3(0,1.123,-.635),Vector3(.201,.22,.21),Color("cc8756"))
	m.bead(Vector3(0,1.007,-.492),Vector3(.182,.176,.153),Color("624437"))
	m.bead(Vector3(0,1.126,-.436),Vector3(.078,.06,.073),Color("e99164"))
	for s: float in [-1,1]:
		m.bead(Vector3(.083*s,1.171,-.453),Vector3.ONE*.025,Color("221911"),0,6)
		m.curve([Vector3(.193*s,.92,-.601),Vector3(.369*s,.63,-.459),Vector3(.16*s,.731,-.247)],[.084,.082,.065],sap)
		m.curve([Vector3(.16*s,.731,-.247),Vector3(s, .406,-.193),Vector3(1.69*s,.0,-.071)],[.031,.049,.107],oak,7)
	m.bead(Vector3(0,1.281,-.634),Vector3(.333,.051,.338),Color("ffa919"))
	m.bead(Vector3(0,1.342,-.634),Vector3(.224,.155,.223),Color("ffa919"))
	_boat = m.mount(self,_mat)
	_boat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var amber: StandardMaterial3D = _mat.duplicate()
	amber.emission_enabled = true
	amber.emission = Color("ff9e26")
	m.bead(Vector3(0,1.053,1.44),Vector3(.118,.152,.118),white)
	_lamp=m.mount(_boat,amber)


func _gulls() -> void:
	var m := Cut.new()
	var gray := Color("becbce")
	var ink := Color("283449")
	for j in 3:
		m.bead(Vector3.ZERO,Vector3(.121,.11,.292),gray,0,10)
		m.bead(Vector3(0,.138,.178),Vector3(.102,.104,.116),Color.WHITE,0,10)
		m.curve([Vector3(0,.126,.25),Vector3(0,.108,.402)],[.044,.003],Color("f49e24"),6)
		for s: float in [-1,1]:
			m.bead(Vector3(.068*s,.155,.246),Vector3.ONE*.018,ink,0,6)
			m.curve([Vector3(.048*s,0,0),Vector3(.048*s,-.174,.025)],[.012,.013],Color("cb5721"),5)
		var gull := m.mount(self,_mat)
		for s: float in [-1,1]:
			m.curve([Vector3.ZERO,Vector3(.27*s,.128,-.06),Vector3(.572*s,.072,-.191)],[.114,.119,.024],gray,7,1.12)
			m.curve([Vector3(.481*s,.094,-.149),Vector3(.689*s,.043,-.313)],[.073,.003],ink,6)
			var wing := m.mount(gull,_mat)
			wing.scale.y = .34
		_birds.append(gull)


func _whale() -> void:
	var m := Cut.new()
	var blue := Color("305369")
	m.curve([Vector3.DOWN*4.,Vector3.DOWN,Vector3.ZERO],[1.62,.766,.52],blue)
	for s: float in [-1,1]:
		m.curve([Vector3(0,-.34,.0),Vector3(s,0,.0),Vector3(2.*s,.407,.0),Vector3(3.13*s,1.241,.0)],[.45,.78,.42,.0],blue,12,1.49)
	_tail = m.mount(self,_mat)


func _holes() -> void:
	if _ice: _ice.queue_free()
	var works := Omg.mod("works")
	if not works or not works.fishers: return
	var m := Cut.new()
	for spot in works.fishers.spots(_id):
		var at: Vector3 = spot[0]+Basis(Vector3.UP,spot[1]).z*2.15
		if Omg.mod("terrain").height(at.x,at.z)>_water-.09: continue
		var p := to_local(at)
		p.y = _water-global_position.y+.074
		m.bead(p,Vector3(.69,.049,.69),Color("0c334b"))
		for j in 19:
			var a := j*TAU/19.
			m.bead(p+Vector3(sin(a),.02,cos(a))*.705,Vector3(.168,.067+.024*cos(5.*j),.169),Color("bbe7f1"),0,7)
	if not m._p.is_empty(): _ice = m.mount(self,_mat)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or cam.global_position.distance_squared_to(global_position)>213.*213.:
		visible=false
		return
	visible=true
	var sky := Omg.mod("sky")
	_time += dt
	var hours: float = sky.hour
	var frost: bool = sky.snow_cover>.54
	if frost and not _frozen: _holes()
	_frozen = frost
	if is_instance_valid(_ice): _ice.visible=frost
	var trip := .0 if frost else smoothstep(5.43,8.48,hours)*(1.-smoothstep(16.36,20.43,hours))
	var turn := smoothstep(15.,16.36,hours)*(1.-smoothstep(20.46,21.88,hours))
	var sway: float = .0 if _calm or frost else 1.+sky.storm
	_boat.position = _base+Vector3.BACK*trip*maxf(.0,_dist-2.6)+Vector3.UP*.096*sway*sin(_time*2.)
	_boat.rotation = Vector3(.054*sin(1.7*_time)*sway,PI*turn,.084*cos(2.4*_time)*sway)
	_lamp.material_override.emission_energy_multiplier = .26+6.*sky.night
	for i in 3:
		var gull: Node3D = _birds[i]
		var phase := i*2.3+_time*(.21 if _calm else 1.)
		var perch := _pier*Vector3(1.15 if i==1 else -1.15,1.17,.6+2.45*(1 if i<2 else 3))
		var fly := smoothstep(.0,.137,trip) if i!=2 else .0
		gull.position = perch.lerp(_boat.position+Vector3(2.6*cos(phase),2.3+.39*sin(phase*2.),3.42*sin(phase)),fly)
		gull.position.y += 1.14*fly*(1.-fly)
		gull.rotation.y = lerp_angle(1.37*i,-phase,fly)
		for j in 2:
			var wing: Node3D = gull.get_child(j)
			wing.rotation.y = (-1. if j==0 else 1.)*(1.297-1.29*fly)
			wing.rotation.z = (.26+.436*sin(phase*9.))*fly*(1. if j==0 else -1.)
	var t := fposmod(_time+_id*3.91,36.)
	_tail.visible = not frost and not _calm and t<4.2 and _dist>28.
	if _tail.visible:
		_tail.position = _base+Vector3(.0,-2.53+sin(t*.748)*4.15,26.)
		_tail.rotation.x = -.87+.39*t
