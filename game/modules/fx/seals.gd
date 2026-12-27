class_name OmgSeals
extends Node3D
## Je Wirkort höchstens ein bodennahes Siegel und ein gemeinsamer
## Schwarm. Sechs wiederverwendete Plätze, im Leerlauf kein Prozess.
const LIMIT := 6
# Lichtfäden, Segensregen, Nebel, Blätter, Funken, Lichtsäule, Girlande, Sturm.
const ACCENTS := {"heal":1,"food":2,"forest":4,"fireball":5}
const PAIRS := {
	"storm":[8,"a6cfff"],"firestorm":[2,"ff5917"],"steam":[3,"d9faff"],
	"jungle":[4,"50c735"],"harvest":[2,"ffce40"],"banquet":[7,"ff9947"],"grove":[1,"78ffbe"]
}
var _pool: Array[MeshInstance3D] = []
var _time: Array[float] = []
var _speed: Array[float] = []
var _rays: Array[MultiMeshInstance3D] = []
var _next := 0
var _mesh := PlaneMesh.new()
var _swarm := MultiMesh.new()


func _ready() -> void:
	_mesh.size = Vector2.ONE*2.
	_mesh.subdivide_depth = 48
	_mesh.subdivide_width = 48
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/seal.gdshader")
	_mesh.material = mat
	var q := QuadMesh.new()
	var second := ShaderMaterial.new()
	second.shader = preload("res://shaders/omens.gdshader")
	q.material = second
	_swarm.transform_format = MultiMesh.TRANSFORM_3D
	_swarm.mesh = q
	_swarm.instance_count = 84
	for i in _swarm.instance_count:
		_swarm.set_instance_transform(i,Transform3D.IDENTITY)
	set_process(false)


func _slot() -> void:
	var m := MeshInstance3D.new()
	m.mesh = _mesh
	var rays := MultiMeshInstance3D.new()
	rays.multimesh = _swarm
	for node in [m,rays]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(node)
	_pool.append(m)
	_rays.append(rays)
	_time.append(0.)
	_speed.append(0.)


func illuminate(e: Dictionary) -> void:
	var spell: Dictionary = Omg.mod("miracles").info.get(e.kind,{})
	if not spell.is_empty():
		mark(e.pos,spell.radius,Color(str(spell.tint)),ACCENTS.get(Omg.mod("miracles").element(e.kind),0))


func combo(e: Dictionary) -> void:
	if PAIRS.has(e.kind):
		var entry: Array = PAIRS[e.kind]
		mark(e.pos,e.radius,Color(entry[1]),entry[0],.36)


func mark(at: Vector3, radius: float, color: Color, motif: int, rate := .62) -> void:
	if _next==_pool.size():
		_slot()
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	var tint := color.srgb_to_linear()
	var seal := _pool[_next]
	seal.position = at
	seal.scale = Vector3(radius,1.,radius)
	seal.extra_cull_margin = radius*2.
	seal.set_instance_shader_parameter("tint",tint)
	seal.set_instance_shader_parameter("still",float(calm))
	seal.set_instance_shader_parameter("age",0.)
	seal.visible = true
	var rays := _rays[_next]
	rays.visible = motif>0 and not calm
	if rays.visible:
		rays.position = at
		rays.extra_cull_margin = radius+32.
		rays.set_instance_shader_parameter("dye",tint)
		rays.set_instance_shader_parameter("reach",radius)
		rays.set_instance_shader_parameter("motif",motif)
		rays.set_instance_shader_parameter("age",0.)
	_speed[_next] = rate
	_time[_next] = 0.
	_next = (_next+1)%LIMIT
	set_process(true)


func _process(delta: float) -> void:
	var active := false
	for i in _pool.size():
		var seal := _pool[i]
		if seal.visible:
			_time[i] += delta*_speed[i]
			seal.visible = _time[i]<1.
			seal.set_instance_shader_parameter("age",_time[i])
			if _rays[i].visible:
				_rays[i].visible = seal.visible
				_rays[i].set_instance_shader_parameter("age",_time[i])
			active = active or seal.visible
	set_process(active)
