extends Camera3D
## Eigene Kamera ohne Weltstart. Der Bühnenraum existiert nur im Hauptmenü.
var stage := OmgStage.new()
var _horizon := MeshInstance3D.new()
var _sky := ShaderMaterial.new()
var _time := 0.0
var _birds: Array[Node3D] = []
var _petals := MultiMeshInstance3D.new()
var _dust := MultiMeshInstance3D.new()
var _wind := Vector2.ZERO
var _old_cap: int
var _ambience: AudioStreamPlayer

func _ready() -> void:
	fov = 40
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	current = true
	_old_cap = Engine.max_fps
	_limit()
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("050816")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("abb9df")
	environment.ambient_light_energy = 0.54
	environment.glow_enabled = true
	environment.glow_intensity = 0.49
	environment.glow_hdr_threshold = 1.52
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 2.45
	var surface := PlaneMesh.new()
	surface.orientation = PlaneMesh.FACE_Z
	surface.subdivide_width = 60
	surface.subdivide_depth = 40
	_horizon.mesh = surface
	_sky.shader = load("res://modules/shell/horizon.gdshader")
	_sky.set_shader_parameter("riverbank", preload("res://modules/shell/riverbank.svg"))
	_sky.set_shader_parameter("vista", load("res://modules/shell/valley.png"))
	_sky.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	_horizon.material_override = _sky
	_horizon.position.z = -66
	add_child(_horizon)
	for data in [[Vector3(-36,-31,0),Color("ffe1b7"),1.52],[Vector3(-23,145,0),Color("ffb07d"),3.6]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = data[0]
		light.light_color = data[1]
		light.light_energy = data[2]
		add_child(light)
	stage.top_level = true
	add_child(stage)
	_flock()
	_motes()
	var blooms := MultiMesh.new()
	blooms.transform_format = MultiMesh.TRANSFORM_3D
	blooms.mesh = QuadMesh.new()
	var silk := ShaderMaterial.new()
	silk.shader = preload("res://modules/shell/blossom.gdshader")
	blooms.mesh.material = silk
	blooms.instance_count = 32
	for i in blooms.instance_count:
		blooms.set_instance_transform(i,Transform3D.IDENTITY)
	_petals.multimesh = blooms
	_petals.custom_aabb = AABB(Vector3(-12,-7,-16),Vector3(16,14,9))
	_petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_petals)
	if Omg.mod("fx") != null:
		_ambience = AudioStreamPlayer.new()
		_ambience.stream = load("res://assets/sfx/amb_water.ogg")
		_ambience.bus = "Ambient"
		_ambience.volume_db = -19
		add_child(_ambience)
		_ambience.play()

func _limit() -> void:
	var cap := 60 if get_window().has_focus() or Omg.args.has("out") else 15
	Engine.max_fps = mini(cap, _old_cap) if _old_cap > 0 else cap

func _notification(what: int) -> void:
	if is_node_ready() and what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_limit.call_deferred()

func _exit_tree() -> void:
	if is_instance_valid(_ambience):
		_ambience.stop()
		_ambience.stream = null
	Engine.max_fps = _old_cap

func _flock() -> void:
	var wing := ImmediateMesh.new()
	var feather := StandardMaterial3D.new()
	feather.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	feather.albedo_color = Color("2a1e2b")
	feather.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing.surface_begin(Mesh.PRIMITIVE_TRIANGLES,feather)
	for v in [Vector3.ZERO,Vector3(.32,.078,.09),Vector3(.12,.10,0),Vector3.ZERO,Vector3(.12,.10,0),Vector3(0,.044,-.1)]:
		wing.surface_add_vertex(v)
	wing.surface_end()
	for i in 9:
		var bird := Node3D.new()
		for s in [-1,1]:
			var w := MeshInstance3D.new()
			w.mesh = wing
			w.scale.x = s
			bird.add_child(w)
		add_child(bird)
		_birds.append(bird)

func _motes() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	var shader := ShaderMaterial.new()
	shader.shader = load("res://modules/shell/spark.gdshader")
	mm.mesh.material = shader
	mm.instance_count = 155
	_dust.multimesh = mm
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)
	var rng := RandomNumberGenerator.new()
	rng.seed = 371
	for i in mm.instance_count:
		var p := Vector3(rng.randf_range(-15,15),rng.randf_range(-8,8),-rng.randf_range(5.5,19))
		var size := rng.randf_range(.032,.19)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size), p))
		mm.set_instance_color(i,Color("ffe28a") if p.x<0 else Color("ff6a32"))

func _process(delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	if not calm:
		_time += delta
	var t := _time
	var aspect := view.x/view.y
	var h := tan(deg_to_rad(fov*.5))
	var s := smoothstep(.02,.98,stage.corner)
	var target := Vector2.ZERO if calm else (get_viewport().get_mouse_position()/view-Vector2(.5,.5)).limit_length(.65)
	_wind = _wind.lerp(target,1.-exp(-delta*3.))
	# Die Kamera beschreibt beim Austritt einen Bogen um das Siegel.
	var phi := 0. if calm else sin(t*.51)*.065*(1.-s)+.255*sin(PI*s)+_wind.x*.018*s
	var center := Vector3(0,0,-OmgStage.DEPTH)
	position = center + Vector3(sin(phi),0,cos(phi))*OmgStage.DEPTH
	look_at(center)
	var span := 66.*h*(1.025+(1.-s)*.34)
	_horizon.scale = Vector3(span*aspect,span,66.)
	_sky.set_shader_parameter("time",t)
	_sky.set_shader_parameter("aspect",aspect)
	_sky.set_shader_parameter("open",s)
	_sky.set_shader_parameter("flash",stage.punch*2.7)
	_sky.set_shader_parameter("travel",Vector2(-_wind.x,_wind.y)*.009*s)
	_petals.visible = s>.72 and not calm
	if _petals.visible:
		_petals.multimesh.mesh.material.set_shader_parameter("clock",t)
	_dust.visible = not calm
	_dust.multimesh.mesh.material.set_shader_parameter("clock",t)
	for i in _birds.size():
		var b := _birds[i]
		b.visible = s>.65 and not calm
		if b.visible:
			var u := fposmod(t*.041+.12-float(i)*.008,1.)
			b.position = Vector3((u-.5)*48,4.2+1.35*sin(t*.4+i*.18)+sin(i*18.)*.56,-28-i*.37)
			b.rotation.z = .24*sin(t*.58+i*.44)
			for j in 2:
				b.get_child(j).rotation.z = (.15+.58*sin(t*6.+i*2.4))*(1.-2.*j)
