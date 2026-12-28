extends Node3D
## Je fertigem Hafen ein Schwarm. Der Sprung wird nur auf der Grafikkarte berechnet.
var _fish: MultiMesh
var _schools := {}
var _boats := {}


func _ready() -> void:
	_fish = _body()
	var build := Omg.mod("structures")
	for id in build.list:
		var b: Object = build.list[id]
		if b.kind=="harbour" and b.done: _launch(id,b.at)
	build.raised.connect(_raised)
	build.finished.connect(_raised)
	Omg.config.changed.connect(_change)
	_change("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))


func _raised(id: int) -> void:
	var b: Object = Omg.mod("structures").list.get(id)
	if b and b.kind=="harbour" and b.done: _launch(id,b.at)


func _launch(id: int, frame: Transform3D) -> void:
	if _schools.has(id) or _boats.has(id): return
	if id>0:
		var boat := preload("res://modules/fx/skiff.gd").new()
		add_child(boat)
		_boats[id] = boat
		boat.launch(id,frame)
	var ground := Omg.mod("terrain")
	for k in [12.,16.,20.,24.]:
		var at := frame*Vector3(0,0,k)
		if ground.height(at.x,at.z)>-1.: continue
		var school := MultiMeshInstance3D.new()
		school.multimesh = _fish
		school.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		school.custom_aabb = AABB(Vector3(-7.,-1.,-7.),Vector3(14.,4.,14.))
		school.visibility_range_end = 72.
		school.position = Vector3(at.x,0,at.z)
		add_child(school)
		_schools[id] = school
		break


func _change(key: String,value: Variant) -> void:
	if key=="access/reduced_motion":
		_fish.mesh.surface_get_material(0).set_shader_parameter("calm",bool(value))


func _process(_dt: float) -> void:
	if Engine.get_process_frames()%60!=0: return
	var build := Omg.mod("structures")
	for id in _boats.keys():
		var berth: Object = build.list.get(id)
		if berth and berth.done: continue
		_boats[id].queue_free()
		_boats.erase(id)
	for id in _schools.keys():
		var b: Object = build.list.get(id)
		if b and b.done:
			var works := Omg.mod("works")
			if works and works.fishers:
				_schools[id].set_instance_shader_parameter("bite",works.fishers.bite(id))
			continue
		_schools[id].queue_free()
		_schools.erase(id)


func _body() -> MultiMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := ShaderMaterial.new()
	mat.render_priority = 2
	mat.shader = preload("res://shaders/shoal.gdshader")
	st.set_material(mat)
	for s in [-1,1]:
		var flank := Vector3(.093*s,.0,.042)
		var nose := Vector3(0,0,.24)
		var tail := Vector3(0,0,-.209)
		var fin := Vector3(.106*s,.0,-.349)
		for y in [-.076,.087]:
			var keel := Vector3(0,y,.031)
			for p in [nose,flank,keel,tail,keel,flank]: st.add_vertex(p)
		for p in [fin,tail,Vector3(0,0,-.29)]: st.add_vertex(p)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = st.commit()
	many.instance_count = 15
	for i in many.instance_count: many.set_instance_transform(i,Transform3D.IDENTITY)
	return many
