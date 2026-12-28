extends Node3D
## Die Kollision bleibt auf dem starren Ei. Nur die Schale wippt um ihren Fuß.
var _eggs := {}
var _down: ArrayMesh
var _time := 0.


func _ready() -> void:
	var things := Omg.mod("things")
	things.root.child_entered_tree.connect(_see)
	Omg.events.on("hatched",_hatch)
	set_process(false)
	for t in things.list:
		if is_instance_valid(t): _see(t)


func _exit_tree() -> void:
	Omg.events.off("hatched",_hatch)


func _see(t: Node) -> void:
	if not t is OmgThing or t.kind!="egg" or _eggs.has(t): return
	for skin in t.get_children():
		if not skin is MeshInstance3D: continue
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/egg.gdshader")
		var ring: bool = t.data.genome.get("kind",OmgGenome.FIRST)=="ringel"
		m.set_shader_parameter("ring",ring)
		skin.material_override = m
		if not ring:
			if not _down: _plume()
			var fluff := MeshInstance3D.new()
			fluff.mesh = _down
			fluff.visibility_range_end = 48.
			skin.add_child(fluff)
		_eggs[t] = skin
		t.tree_exiting.connect(_forget.bind(t),CONNECT_ONE_SHOT)
		set_process(true)
		break


func _forget(t: OmgThing) -> void:
	_eggs.erase(t)
	set_process(not _eggs.is_empty())


func _process(dt: float) -> void:
	_time += dt
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	for t in _eggs:
		var shell: MeshInstance3D = _eggs[t]
		var w := float(t.data.warm)
		shell.material_override.set_shader_parameter("warmth",w)
		var pulse := .0 if calm or t.held else smoothstep(.62,1.,w)*smoothstep(-.4,.74,sin(_time*4.2+t.id))
		shell.rotation = Vector3(sin(_time*11.)*.069,.0,sin(_time*16.)*.136)*pulse


func _plume() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 1560:
		var h := 1.-(i+.5)/780.
		if h<.53 and h>-.42 and i%6!=0: continue
		var a := i*2.39996323
		var r := sqrt(1.-h*h)
		var normal := Vector3(cos(a)*r,h,sin(a)*r)
		var base := normal*Vector3(.581*(1.-.16*h),.784,.581*(1.-.16*h))+Vector3.UP*.8
		var side := Vector3(-sin(a),0,cos(a))
		var top := base+normal*(.069+.028*cos(i*71.))+side*.048+Vector3.UP*(.074 if h>.55 else -.065)
		var tint := Color("70412e").lerp(Color("f3c993"),.53+.47*sin(i*31.))
		for p in [base+side*.037,base-side*.037,top]:
			st.set_color(tint)
			st.set_normal(normal)
			st.add_vertex(p)
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	st.set_material(m)
	_down = st.commit()


func _hatch(e: Dictionary) -> void:
	var c: OmgCreature = Omg.mod("life").list.get(e.id)
	if not c: return
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	var bits := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var piece := PrismMesh.new()
	piece.size = Vector3(.34,.32,.052)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	piece.material = m
	mm.mesh = piece
	mm.instance_count = 9 if calm else 36
	bits.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	bits.multimesh = mm
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bits)
	bits.global_position = c.pos
	var color := Color("f49444") if c.genome.kind=="ringel" else Color("965632")
	for i in mm.instance_count: mm.set_instance_color(i,color if i%3==0 else Color("ffe6aa"))
	var fling := func(t: float) -> void:
		for i in mm.instance_count:
			var a := i*2.39996323
			var axis := Vector3(sin(a),0,cos(a))
			var v := t*(.28 if calm else 1.)
			var k := maxf(.001,1.-smoothstep(.59,1.08,t))
			var pos := axis*(.46+v*(1.34+.237*(i%9)))
			pos.y = maxf(.11,.83+.17*sin(a)+v*(3.28+.552*(i%6))-6.89*t*t)
			mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,v*13.+i)*k,pos))
	fling.call(.0)
	var flight := create_tween()
	flight.tween_method(fling,.0,1.08,1.08)
	flight.tween_callback(bits.queue_free)
