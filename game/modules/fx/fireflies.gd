extends MultiMeshInstance3D
## Pro Ufergruppe ein paar warme Punkte. Die Bewegung läuft auf der Grafikkarte.
func _ready() -> void:
	name = "Uferlichter"
	var land := Omg.mod("terrain")
	var river = land.info.river
	if river.size()<3: return
	var dots := MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.mesh = QuadMesh.new()
	dots.mesh.size = Vector2(.276,.276)
	dots.instance_count = 0
	var sites := PackedVector3Array()
	var last := Vector3.INF
	for j in range(1,river.size()-1):
		var a = river[j]
		var at := Vector3(a[0],a[2],a[1])
		if at.distance_to(last)<14.: continue
		var b = river[j+1]
		var edge := Vector3(b[1]-a[1],0,a[0]-b[0]).normalized()
		for i in 12:
			var p := at+edge*float(a[3])*(.92+.19*cos(j+i*1.78))*(1. if i%2 else -1.)+Vector3(sin(53.*i),0,cos(i*17.))*4.
			p.y = maxf(land.height(p.x,p.z),at.y)+.918+.467*sin(i*7.75)
			sites.append(p)
		last = at
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flies.gdshader")
	material_override = m
	dots.instance_count = sites.size()
	for i in sites.size(): dots.set_instance_transform(i,Transform3D(Basis.IDENTITY,sites[i]))
	multimesh = dots
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Omg.config.changed.connect(_change)
	_change("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))


func _change(key: String,v: Variant) -> void:
	if key=="access/reduced_motion": material_override.set_shader_parameter("calm",v)


func _process(_dt: float) -> void:
	if Engine.get_process_frames()%17==0:
		var sky := Omg.mod("sky")
		visible = sky and sky.night>.24 and sky.snow_cover<.34 and sky.rain<.6
