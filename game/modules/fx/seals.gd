class_name OmgSeals
extends Node3D
## Kurzes, bodennahes Echo eines tatsächlich gewirkten Wunders. Bis zu vier
## gleichzeitige Wirkorte teilen ein Gitter und ein Material.
var _pool: Array[MeshInstance3D] = []
var _time: Array[float] = []
var _next := 0
var _mesh := PlaneMesh.new()


func _ready() -> void:
	_mesh.size = Vector2.ONE*2.
	_mesh.subdivide_depth = 48
	_mesh.subdivide_width = 48
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/seal.gdshader")
	_mesh.material = mat
	set_process(false)


func illuminate(e: Dictionary) -> void:
	var spell: Dictionary = Omg.mod("miracles").info.get(e.kind,{})
	if spell.is_empty():
		return
	if _next==_pool.size():
		var m := MeshInstance3D.new()
		m.mesh = _mesh
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(m)
		_pool.append(m)
		_time.append(0.)
	var seal := _pool[_next]
	var radius: float = spell.radius
	seal.position = e.pos
	seal.scale = Vector3(radius,1.,radius)
	seal.extra_cull_margin = radius*2.
	seal.set_instance_shader_parameter("tint",Color(str(spell.tint)).srgb_to_linear())
	seal.set_instance_shader_parameter("still",float(bool(Omg.config.get_value("access/reduced_motion"))))
	seal.set_instance_shader_parameter("age",0.)
	seal.visible = true
	_time[_next] = 0.
	_next = (_next+1)%4
	set_process(true)


func _process(delta: float) -> void:
	var active := false
	for i in _pool.size():
		var seal := _pool[i]
		if seal.visible:
			_time[i] += delta*.74
			seal.visible = _time[i]<1.
			seal.set_instance_shader_parameter("age",_time[i])
			active = active or seal.visible
	set_process(active)
