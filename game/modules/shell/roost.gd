extends Node3D
## Nestmulden, Flechtwerk und Apfelast. Das gesamte Plateau teilt sich ein Netz.
var _st := OmgTrim._tool()
var _rng := OmgRng.new(724)
var fruit := Node3D.new()
const APPLE := Vector3(-1.323,2.167,-.973)


func _ready() -> void:
	var earth := Color("735345")
	for i in range(-5,6):
		var x := 1.53*i
		var deep := 3.2+1.4*sin(absf(x)*.55)
		OmgTrim._stone(_st,_rng,Vector3(x-.879,-4.,-deep),Vector3(x+.88,-.43,2.85),earth.lightened(_rng.f()*.19),"-y")
		OmgTrim._stone(_st,_rng,Vector3(x-.893,-.46,-deep-.11),Vector3(x+.87,-.136,2.96),Color("78903c").lightened(_rng.f()*.14),"-y")
	for side: float in [-1.,1.]:
		var center := Vector3(3.13*side,0,0)
		for j in 17:
			var a := j*TAU/17.
			var p := center + Vector3(cos(a)*2.12,-.17,sin(a)*1.84)
			OmgTrim._stone(_st,_rng,p-Vector3(.51,.46,.467),p+Vector3(.516,.176,.43),Color("91a042").darkened(_rng.f()*.32),"-y")
		for row in 14:
			var tint := Color("bf7534").lightened(_rng.f()*.4)
			var last: Vector3
			for i in 39:
				var a := i*TAU/38.+row*.95
				var w := .91+row*.014+.033*sin(12.*a+row*2.7)
				var p := center+Vector3(2.07*cos(a)*w,-.084+.044*row+.061*sin(6.*a+row*1.41),1.85*w*sin(a))
				if i>0: OmgTrim._beam(_st,last,p,.043,.039,tint)
				last = p
		for i in 472:
			var a := _rng.f()*TAU
			var axis := Vector3(cos(a),0,sin(a))
			var at := center+axis*_rng.between(2.29,3.54)
			if absf(at.x)<1.9 and absf(at.z)>1.52: continue
			at.y = -.12
			var top := at+axis*.119+Vector3.UP*_rng.between(.13,.5)
			OmgTrim._beam(_st,at,top,.021,.036,Color("98b03c"))
			if i%4==0:
				var hue: Color = [Color("ff7c84"),Color("fff8df"),Color("ad82ff")][i%3]
				for k in 5:
					var petal := Vector3(cos(k*TAU/5.),.43,sin(k*TAU/5.))
					OmgTrim._beam(_st,top,top+petal*.11,.044,.019,hue)
				OmgTrim._beam(_st,top,top+Vector3.UP*.056,.039,.037,Color("ffc635"))
	var wood := Color("674124")
	var tip := APPLE+Vector3.UP*.266
	var root := Vector3(-.69,-.369,.039)
	var elbow := Vector3(-.678,1.722,-.321)
	OmgTrim._beam(_st,root,elbow,.128,.145,wood)
	OmgTrim._beam(_st,elbow,tip,.074,.076,wood)
	OmgTrim._beam(_st,elbow,elbow+Vector3(.22,.62,-.13),.04,.046,wood)
	for i in 36:
		var p := tip if i<19 else elbow+Vector3(.22,.62,-.13)
		var d := Vector3(_rng.f()-.4,_rng.f()*.53,_rng.f()-.5)
		OmgTrim._beam(_st,p,p+d,.065,.028,Color("719f32").lightened(.31*_rng.f()))
	var cliff := MeshInstance3D.new()
	_st.index()
	cliff.mesh = _st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://modules/shell/moss.gdshader")
	mat.set_shader_parameter("flecks",OmgMaterials.tex("noise"))
	cliff.material_override = mat
	add_child(cliff)
	_st = null
	add_child(fruit)
	fruit.position = APPLE
	for i in 2:
		var ball := MeshInstance3D.new()
		var form := SphereMesh.new()
		form.radial_segments = 18
		form.rings = 9
		form.radius = [.241,.021][i]
		form.height = [.415,.195][i]
		ball.mesh = form
		ball.position.y = i*.218
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color("fb3821") if i==0 else wood
		skin.roughness = .34
		ball.material_override = skin
		fruit.add_child(ball)
