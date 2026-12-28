extends MultiMeshInstance3D
## Flacher Frühnebel liegt direkt über dem Flussbett und lichtet sich am Vormittag.
func _ready() -> void:
	var land := Omg.mod("terrain")
	if not land or land.info.river.size()<2: return
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.,1.)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/river_mist.gdshader")
	mat.render_priority = 3
	sheet.material = mat
	var fog := MultiMesh.new()
	fog.mesh = sheet
	fog.transform_format = MultiMesh.TRANSFORM_3D
	fog.use_custom_data = true
	var river: Array = land.info.river
	fog.instance_count = river.size()
	for i in river.size():
		var p: Array = river[i]
		var at := Vector3(p[0],p[2]+.83,p[1])
		fog.set_instance_transform(i,Transform3D(Basis.IDENTITY,at))
		fog.set_instance_custom_data(i,Color(p[3],fposmod(i*.61803,1.),0.,0.))
	multimesh = fog
	extra_cull_margin = 18.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Omg.config.changed.connect(_option)
	_option("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))


func _option(key: String,v: Variant) -> void:
	if key=="access/reduced_motion": set_instance_shader_parameter("calm",bool(v))


func morning(amount: float) -> void:
	visible = amount>.015 and multimesh!=null
	if visible: set_instance_shader_parameter("haze",amount)
