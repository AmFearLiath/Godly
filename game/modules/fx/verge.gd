extends Node3D
## Fester Vorrat in Kameranähe. Eine Handvoll Wegpunkte pro Bild prüfen.
const Cut = preload("res://modules/fx/chisel.gd")
const CAP := 640
var _land: OmgModule
var _town: OmgModule
var _build: OmgModule
var _pins := []
var _pending := []
var _start := Vector3.INF
var _epoch := -1
var _count := -1
var _moisture := .0
var _quality := -1
var _stones: MultiMesh
var _blades: MultiMesh
var _at := 0
var _grass := 0
var _next := .0


func _ready() -> void:
	name = "Wegsaum"
	_town = Omg.mod("settlement")
	_land = Omg.mod("terrain")
	_build = Omg.mod("structures")
	var m := Cut.new()
	m.curve([Vector3(-.571,-.01,0),Vector3(-.448,.0,.016),Vector3(.405,.009,-.013),Vector3(.543,.002,0)],
		[.0,.144,.158,.0],Color("a58e78"),8,1.3)
	_stones = _batch(m)
	for i in 7:
		var root := Vector3(sin(1.7*i),0,cos(i*4.))*.107
		m.curve([root,root*1.52+Vector3.UP*.096,root*2.08+Vector3.UP*(.152+.081*cos(i))],[.017,.026,0.],Color("88a830") if i%2 else Color("b0bb49"),4,.48)
	_blades = _batch(m)


func _batch(m: RefCounted) -> MultiMesh:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/verge.gdshader")
	var first: MeshInstance3D = m.mount(self,mat)
	var mesh := first.mesh
	mesh.surface_set_material(0,mat)
	first.free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	var cluster := MultiMeshInstance3D.new()
	cluster.multimesh = mm
	cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cluster.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cluster)
	return mm


func _process(dt: float) -> void:
	var sky := Omg.mod("sky")
	var rain: float = sky.rain if sky else .0
	var wet := maxf(rain,_moisture-dt*.017)
	if wet!=_moisture and _land._mat:
		_moisture = wet
		_land._mat.set_shader_parameter("after_rain",wet)
	var trails: OmgTrails = _town.trails
	if not trails: return
	if not _pending.is_empty():
		for i in mini(32,_pending.size()):
			var k: int = _pending.pop_back()
			if trails.under.has(k): _shoulder(trails,k)
		if _pending.is_empty(): _publish()
		return
	_next -= dt
	if _next>.0: return
	_next = .45
	var detail := int(Omg.config.get_value("graphics/grass",2))
	if detail!=_quality and _land._mat:
		_quality=detail
		_land._mat.set_shader_parameter("distant_grass",detail>=2)
	var eye := get_viewport().get_camera_3d()
	if not eye: return
	var epoch := floori(float(Omg.tick-120)/OmgTrails.PACE)
	var now := eye.global_position
	if _count==trails.under.size() and _epoch==epoch and now.distance_squared_to(_start)<18.*18.: return
	_start = now
	_epoch = epoch
	_count = trails.under.size()
	_pending = trails.under.keys()
	_pins.clear()
	if _pending.is_empty(): _publish()


func _shoulder(trails: OmgTrails,k: int) -> void:
	var p := trails.spot(k)
	if p.distance_squared_to(_start)>124.*124.: return
	var level := trails.level(p)
	if level==0: return
	var cell: float = _land.cell
	var n: int = _land.n
	# Nur Außenkanten. Kreuzungen, Grundstücke, Äcker und bereits gemalte Straßen aussparen.
	for offset: int in [-n,n,1,-1]:
		if trails.under.has(k+offset): continue
		var dir := Vector3(signi(offset),0,0) if absi(offset)==1 else Vector3(0,0,signi(offset))
		var tangent := dir.cross(Vector3.UP)
		if not trails.under.has(k+(n if absi(offset)==1 else 1)) and not trails.under.has(k-(n if absi(offset)==1 else 1)): continue
		var seed_ := fposmod((k+offset*2)*.618034,1.)
		var stone := level==3 and seed_>.087
		if not stone and seed_>.57: continue
		var edge := p+dir*maxf(.79,cell*.598)+tangent*(seed_-.5)*.24
		edge.y = _land.height(edge.x,edge.z)
		if absf(p.y-edge.y)>.54 or trails.level(edge)>0 or _land.is_wet(edge.x,edge.z): continue
		if _land.ground_at("splat",edge.x,edge.z).g>.38 or _land.ground_at("cover",edge.x,edge.z).b>.13: continue
		if not _build.near(edge,.34).is_empty(): continue
		var basis := Basis(Vector3.UP,atan2(-tangent.z,tangent.x)+.23*(seed_-.5))
		var xf := Transform3D(basis.scaled_local(Vector3.ONE*(.77+.39*seed_)),edge)
		_pins.append([stone,xf,Color.WHITE*(.76+.34*seed_)])


func _publish() -> void:
	_at = 0
	_grass = 0
	for pin in _pins:
		var mm := _stones if pin[0] else _blades
		var i := _at if pin[0] else _grass
		if i>=CAP: continue
		mm.set_instance_transform(i,pin[1])
		mm.set_instance_color(i,pin[2])
		if pin[0]: _at += 1
		else: _grass += 1
	_stones.visible_instance_count = _at
	_blades.visible_instance_count = _grass
