extends Node3D
## Hunde und Katzen sind Kulisse, Kühe und Schafe kennt die Simulation (OmgLivestock). Die kleinen Wege liegen vollständig
## auf einer freien Fläche. Bei Neubauten wird die Gruppe neu platziert.
const Batch := preload("res://modules/fx/fauna.gd")
const Stock := ["cow","sheep","dog","cat"]
var _land: OmgModule
var _town: Vector3
var _lots := []
var _pens := []
var _birds := []
var _shade := MultiMesh.new()
var _clock := .0
var _scan := .0
var _houses := 0
var _stamp := -1
var _spots: Array[Vector3] = []
var _check := 9.
var _calm := false
static var _wings: ArrayMesh

func populate(center: Vector3) -> void:
	_land = Omg.mod("terrain")
	_town = center
	name = "Meadow"
	position = center
	for kind in Stock:
		var b := Batch.new()
		add_child(b)
		b.setup(kind,5)
		b.visibility_range_end = 107. if kind in ["cow","sheep"] else 61.
		_pens.append(b)
	_flock(center+Vector3.UP*.15,false)
	for i in 12:
		var a := i*2.4
		for j in 17:
			var p := center+Vector3(sin(a),0,cos(a))*(32.+21.*j)
			if not _land.inside(p.x,p.z): break
			if _land.water(p.x,p.z)-_land.height(p.x,p.z)>1.65:
				p.y = _land.water(p.x,p.z)+3.6
				_flock(p,true)
				break
		if _birds.size()>1: break
	update_motion()
	_shadows()
	_place()

func _shadows() -> void:
	var shadow := MultiMeshInstance3D.new()
	shadow.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(shadow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		st.set_color(Color(.04,.012,.008,.61))
		st.add_vertex(Vector3.ZERO)
		st.set_color(Color(.04,.012,.008,0.))
		for j in [i,i+1]:
			st.add_vertex(Vector3(.76*sin(j*TAU/12.),0,1.31*cos(j*TAU/12.)))
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	st.set_material(mat)
	_shade.transform_format = MultiMesh.TRANSFORM_3D
	_shade.mesh = st.commit()
	_shade.instance_count = 10
	shadow.multimesh = _shade
	shadow.visibility_range_end = 63.
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _place() -> void:
	var build := Omg.mod("structures")
	if not build: return
	_houses = build.list.size()
	_lots.clear()
	for b in _pens: b.multimesh.visible_instance_count = 0
	var used: Array[Vector3] = []
	# Kühe und Schafe stehen, wo die Simulation sie kennt; gefressene fehlen eine Weile.
	var town := Omg.mod("settlement")
	var id := -1
	for t in town.towns:
		if t.center.distance_to(_town)<1.: id = t.id
	_stamp = town.herd.stamp
	_spots = OmgLivestock.spots(_town)
	for i in _spots.size():
		used.append(_spots[i])
		if town.herd.here(id,i): _join(_spots[i],int(i>=OmgLivestock.COWS),i*3+1,Batch.EAT)
	var n := 0
	for i in 116:
		var dir := Vector2.from_angle(2.4*i+.67)
		var p := _town+Vector3(dir.x,0,dir.y)*(4.+sqrt(float(i))*1.59)
		if not _land.inside(p.x,p.z) or _land.is_wet(p.x,p.z) or _land.normal(p.x,p.z).y<.942: continue
		if _land.ground_at("splat",p.x,p.z).g<.36: continue
		p = _land.on(p.x,p.z)
		if used.any(func(other: Vector3) -> bool: return other.distance_to(p)<2.): continue
		if not build.near(p,1.12).is_empty(): continue
		_join(p,2+n%2,i,Batch.IDLE)
		used.append(p)
		n += 1
		if n>=4: break
	_shade.visible_instance_count = _lots.size()

func _join(p: Vector3, kind: int, i: int, clip: int) -> void:
	var b: Batch = _pens[kind]
	var animal := {"at":p,"slot":_lots.size(),"kind":kind,"index":b.multimesh.visible_instance_count,"yaw":i*2.417,"scale":.84+.135*sin(4.5*i),"phase":i*.237,"clip":clip}
	b.multimesh.visible_instance_count += 1
	_lots.append(animal)
	_show(animal,0.)

func _show(a: Dictionary, time: float) -> void:
	var b: Batch = _pens[a.kind]
	var t: float = time+a.phase*19.
	var p: Vector3 = a.at
	var turn: float = a.yaw
	var clip: int = a.clip
	var speed := 1.
	if _calm:
		speed = .0
	elif a.kind>=2:
		# Zwei kleine Kreise mit einer Schnüffelpause pro Runde.
		var step := fposmod(t,16.)
		var arc := minf(1.,step/11.)*TAU
		turn += arc
		p += Vector3(cos(turn),0,-sin(turn))*.81
		p.y = _land.height(p.x,p.z)
		if step<11.:
			clip = Batch.WALK
			speed = 1.04 if a.kind==2 else 1.72
	else:
		clip = Batch.EAT if fposmod(t,17.)<12. else Batch.IDLE
	var size := float(a.scale)
	if a.kind==1 and a.index==2:
		var spring: float = Omg.mod("sky").season
		size *= .57+.43*smoothstep(.37,1.14,spring)
	var frame := Basis(Vector3.UP,turn).scaled(Vector3.ONE*size)
	var up: Vector3 = _land.normal(p.x,p.z)
	var lean := Basis(Quaternion(Vector3.UP,up))
	var widths := [1.32,.81,.56,.34]
	_shade.set_instance_transform(a.slot,Transform3D(lean*frame.scaled(Vector3.ONE*widths[a.kind]),p-position+Vector3.UP*.044))
	b.pose(a.index,Transform3D(lean*frame,p-position),clip,a.phase,speed,.93+.086*sin(a.phase))

func update_motion() -> void:
	_calm = Omg.config.get_value("access/reduced_motion")
	for birds in _birds: birds.set_instance_shader_parameter("calm",_calm)
	for a in _lots: _show(a,_clock)

func _process(dt: float) -> void:
	_clock += dt
	_scan -= dt
	if _scan>0.: return
	var eye := get_viewport().get_camera_3d()
	if not eye or eye.global_position.distance_squared_to(position)>163.*163.:
		_scan = .48
		return
	if _houses!=Omg.mod("structures").list.size() or _stamp!=Omg.mod("settlement").herd.stamp: _place()
	elif _clock>_check:
		_check = _clock+9.
		if _spots!=OmgLivestock.spots(_town): _place()
	_scan = .49 if _calm else .032 if eye.global_position.distance_squared_to(position)<46.*46. else .34
	if _calm: return
	for a in _lots:
		if a.kind<2 or _scan<.1: _show(a,_clock)

func startle(at: Vector3) -> void:
	if _calm: return
	for birds in _birds:
		if at.distance_to(birds.global_position)>56.: continue
		var old: Tween = birds.get_meta("flight") if birds.has_meta("flight") else null
		if old: old.kill()
		var flight: Tween = birds.create_tween()
		birds.set_meta("flight",flight)
		flight.tween_method(func(t: float) -> void: birds.set_instance_shader_parameter("alarm",t),0.,1.,6.6)

func _flock(home: Vector3, sea: bool) -> void:
	var birds := MultiMeshInstance3D.new()
	add_child(birds)
	_birds.append(birds)
	birds.position = home-position
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	if not _wings: _wings = _bird()
	flock.mesh = _wings
	flock.instance_count = 7 if sea else 11
	for i in flock.instance_count:
		flock.set_instance_transform(i,Transform3D.IDENTITY)
		flock.set_instance_custom_data(i,Color(i*.197,i%4,i%3,1. if sea else .0))
	birds.multimesh = flock
	birds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	birds.custom_aabb = AABB(Vector3(-33.,-2.,-33.),Vector3(66.,41.,66.))
	birds.visibility_range_end = 153.

func _bird() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		var pts := [Vector3(0,.01,-.19),Vector3(.058*side,.0,.08),Vector3(0,.03,.24),Vector3(.22*side,.08,-.096),Vector3(.45*side,.026,.13),Vector3(.21*side,.08,.096),Vector3(.085*side,.014,.3),Vector3(0.,-.073,-.024)]
		for i in [0,1,7, 7,1,2, 0,1,2, 2,1,6, 0,3,1, 1,3,5, 3,4,5]:
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[i])
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/swallow.gdshader")
	st.set_material(mat)
	return st.commit()
