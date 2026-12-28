extends Node3D
## Drei Statisten auf einer freien Wiese. Alle Bewegungen bleiben am Bild.
const Meadow := preload("res://modules/fx/meadow.gd")
var _ground: OmgModule
var _children: MultiMeshInstance3D
var _ball: MeshInstance3D
var _kite: MeshInstance3D
var _line: MeshInstance3D
var _check := .0
var _t := .0

func populate(center: Vector3) -> void:
	_ground = Omg.mod("terrain")
	var build := Omg.mod("structures")
	if not build:
		queue_free()
		return
	for i in 64:
		var at := center+Vector3.RIGHT.rotated(Vector3.UP,2.4*i)*(27.+float(i%11)*2.1)
		if not _ground.inside(at.x,at.z) or _ground.normal(at.x,at.z).y<.981: continue
		at = _ground.on(at.x,at.z)
		if _ground.ground_at("splat",at.x,at.z).g>.14 or _ground.ground_at("cover",at.x,at.z).b>.24: continue
		if not build.near(at,4.6).is_empty(): continue
		if Omg.mod("flora") and not Omg.mod("flora").around(at,4.,"wood").is_empty(): continue
		var ok := true
		for near in get_parent().get_children():
			if near is Meadow:
				for animal in near._lots:
					if animal.at.distance_to(at)<7.5: ok=false
		if not ok: continue
		for j in 8:
			var p := at+Vector3.RIGHT.rotated(Vector3.UP,TAU*j/8.)*3.7
			if _ground.is_wet(p.x,p.z) or absf(_ground.height(p.x,p.z)-at.y)>1.: ok=false
		if ok:
			position = at
			name = "MeadowPlay"
			hide()
			return
	queue_free()

func _make() -> void:
	_ball = MeshInstance3D.new()
	_line = MeshInstance3D.new()
	_kite = MeshInstance3D.new()
	_children = OmgCrowd._node(2,1)
	add_child(_children)
	_children.multimesh.instance_count = 3
	var snow := SphereMesh.new()
	snow.radius = .112
	snow.height = .224
	snow.radial_segments = 8
	snow.rings = 4
	_ball.mesh = snow
	_line.mesh = BoxMesh.new()
	var string := StandardMaterial3D.new()
	string.albedo_color = Color("5e3926")
	_line.material_override = string
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector3(0,.82,0),Vector3(.61,.13,0),Vector3(0,-.96,0),Vector3(-.61,.13,0)]
	for j in 4:
		st.set_color(Color("ffa634") if j%2==0 else Color("bf2130"))
		for v in [rim[j],rim[(j+1)%4],Vector3(0,.13,.16)]: st.add_vertex(v)
	for i in 5:
		var tail: Vector3 = Vector3(.14*sin(i),-1.11-.24*i,-.09*i)
		st.set_color(Color("dd2626") if i%2==0 else Color("fdb92c"))
		for side in [-1.,1.]:
			for v in [tail,tail+Vector3(.15*side,.091,.0),tail+Vector3(.13*side,-.11,.0)]: st.add_vertex(v)
	st.generate_normals()
	_kite.mesh = st.commit()
	var paper := StandardMaterial3D.new()
	paper.vertex_color_use_as_albedo = true
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	_kite.material_override = paper
	for n in [_kite,_line,_ball]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func _process(delta: float) -> void:
	_check -= delta
	if _check<=.0:
		_check = .64
		var camera := get_viewport().get_camera_3d()
		var sky := Omg.mod("sky")
		var map := Omg.mod("discovery")
		visible = camera and sky and camera.global_position.distance_to(position)<53. and sky.hour>7. and sky.hour<19. and (not map or map.knows(position)) and Omg.mod("structures").near(position,3.8).is_empty()
		if visible and not _children: _make()
	if not visible: return
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	_t += delta*minf(1.,Omg.speed)*(.4 if calm else 1.)
	var season: int = Omg.mod("sky").quarter()
	_kite.visible = season==2
	_line.visible = _kite.visible
	_ball.visible = season==3 and not calm
	var kids := _children.multimesh
	for i in 3:
		var a := _t*1.17+i*1.53
		var p := Vector3(sin(a)*2.76,0,cos(a)*1.95)
		var heading := atan2(cos(a)*2.76,-sin(a)*1.95)
		var act := 2
		if season==3:
			p = Vector3((i-1)*2.71,0.,.42*sin(a)+float(i==1)*1.92)
			heading = atan2(-p.x,-p.z)
			act = 0 if i==1 else 13 if fposmod(_t+float(i),4.)<.56 else 7
		p.y = _ground.height(position.x+p.x,position.z+p.z)-position.y
		kids.set_instance_transform(i,Transform3D(Basis(Vector3.UP,heading).scaled(Vector3.ONE*(.67+i*.045)),p))
		kids.set_instance_custom_data(i,Color(act,fposmod(.21*i+_t*1.49,1.),.13+.28*i,0.))
	if _ball.visible:
		var start := kids.get_instance_transform(0).origin
		var end := kids.get_instance_transform(2).origin
		var u := clampf(fposmod(_t-.24,2.)/.86,0.,1.)
		_ball.position = start.lerp(end,u if fposmod(_t-.24,4.)<2. else 1.-u)+Vector3.UP*(.83+5.9*u*(1.-u))
	if _kite.visible:
		var hand := kids.get_instance_transform(0)*Vector3(.38,1.21,.13)
		_kite.position = hand+Vector3(2.+.68*cos(_t),4.7+.51*sin(_t),-2.7)
		_kite.rotation = Vector3(-.39,.45,.22*sin(_t*1.8))
		var d: Vector3 = _kite.position-hand
		_line.position = hand+d*.5
		_line.basis = Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(.015,d.length(),.015))
