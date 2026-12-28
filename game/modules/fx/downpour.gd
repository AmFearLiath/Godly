extends MultiMeshInstance3D
## Gemeinsam genutzte Tropfen, Spritzringe und Wolkenfetzen. Die Wolke
## meldet ihr Auslaufen wie der bisherige Partikelemitter an das Wunder.
static var _drops: MultiMesh
var emitting := true:
	set(value):
		if emitting and not value:
			create_tween().tween_method(_clear,.0,1.,3.84)
		emitting = value


static func prepare() -> void:
	if _drops:
		return
	var plane := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/downpour.gdshader")
	plane.material = mat
	_drops = MultiMesh.new()
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.mesh = plane
	_drops.instance_count = 1552
	for i in _drops.instance_count:
		_drops.set_instance_transform(i,Transform3D.IDENTITY)


func _init(radius: float) -> void:
	prepare()
	multimesh = _drops
	custom_aabb = AABB(Vector3(-radius-14.,-12.,-radius-14.),Vector3(2.*radius+28.,62.,2.*radius+28.))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_instance_shader_parameter("reach",radius)
	_adjust("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))
	Omg.config.changed.connect(_adjust)


func _adjust(key: String, on: Variant) -> void:
	if key=="access/reduced_motion":
		set_instance_shader_parameter("calm",bool(on))


func _ready() -> void:
	set_instance_shader_parameter("poison",smoothstep(.31,.89,Omg.look.weights.z))
	set_instance_shader_parameter("bow",float(sin(global_position.x*1.41+global_position.z*.83)>.0))
	create_tween().tween_method(_gather,.0,1.,1.24)


func _gather(t: float) -> void:
	set_instance_shader_parameter("gather",t)


func _clear(t: float) -> void:
	set_instance_shader_parameter("clearing",t)
