extends MultiMeshInstance3D
## Kleine Statisten am Markt. Pro Dorf ein Zeichenaufruf und keine Physikkörper.
## Die Flügel, Füße und Köpfe werden im Shader relativ zum Rumpf bewegt.
const HONEY := Color(.89,.38,.032)
const COMB := Color(.84,.034,.015)
const CREAM := Color(.98,.84,.59)
const DARK := Color(.03,.055,.062)
static var _mesh: ArrayMesh
var _tool := SurfaceTool.new()
var _sphere: Array
var _scare := 1.


func populate(center: Vector3, ground: OmgModule) -> void:
	var places: Array[Vector3] = []
	var houses := Omg.mod("structures")
	for i in 74:
		var dir := Vector2.from_angle(2.4*i)
		var d := 3.+sqrt(float(i))*1.6
		var p := center + Vector3(dir.x,0,dir.y)*d
		if ground.ground_at("splat",p.x,p.z).g<.58 or ground.is_wet(p.x,p.z):
			continue
		if houses and not houses.near(p,.65).is_empty():
			continue
		if places.any(func(old: Vector3) -> bool: return old.distance_to(p)<2.):
			continue
		places.append(p)
		if places.size()==6:
			break
	if places.is_empty():
		queue_free()
		return
	position = center
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	if not _mesh:
		_mesh = _model()
	multimesh.mesh = _mesh
	multimesh.instance_count = places.size()
	for i in places.size():
		var scale_ := .82+.21*(i%3)
		var turn := Basis(Vector3.UP,i*2.41).scaled(Vector3.ONE*scale_)
		multimesh.set_instance_transform(i,Transform3D(turn,places[i]-center))
		multimesh.set_instance_custom_data(i,Color(i*.15,float(i%3),0.,0.))
	custom_aabb = AABB(Vector3(-21,-32,-21),Vector3(42,64,42))
	visibility_range_end = 84.
	visibility_range_end_margin = 6.
	# Keine eigenen Schattenpässe im Fernbereich.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	update_motion()
	set_instance_shader_parameter("scare",1.)
	set_process(false)


func update_motion() -> void:
	set_instance_shader_parameter("still",float(bool(Omg.config.get_value("access/reduced_motion"))))


func startle(at: Vector3) -> void:
	if position.distance_to(at)>36. or Omg.config.get_value("access/reduced_motion"):
		return
	set_instance_shader_parameter("source",at)
	_scare = 0.
	set_process(true)


func _process(delta: float) -> void:
	_scare = minf(1.,_scare+delta)
	set_instance_shader_parameter("scare",_scare)
	set_process(_scare<1.)


func _part(p: Vector3, radius: Vector3, color: Color, joint := 0, tilt := 0.) -> void:
	var rot := Basis(Vector3.RIGHT,tilt)
	for i in _sphere[Mesh.ARRAY_INDEX]:
		var dir: Vector3 = _sphere[Mesh.ARRAY_VERTEX][i]
		_tool.set_normal(rot*(dir/radius).normalized())
		_tool.set_color(Color(color,(joint+.5)/8.))
		_tool.add_vertex(p+rot*(dir*radius))


func _model() -> ArrayMesh:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sphere := SphereMesh.new()
	sphere.radius = 1.
	sphere.height = 2.
	sphere.radial_segments = 8
	sphere.rings = 4
	_sphere = sphere.get_mesh_arrays()
	_part(Vector3(0,.34,0),Vector3(.229,.239,.303),CREAM)
	_part(Vector3(0,.55,.217),Vector3(.147,.184,.141),CREAM,1)
	_part(Vector3(0,.56,.365),Vector3(.073,.045,.086),HONEY,1,.15)
	_part(Vector3(0,.476,.32),Vector3(.046,.065,.046),COMB,1)
	for i in 3:
		_part(Vector3(0,.72,.127+i*.068),Vector3(.036,.064+.018*(i%2),.052),COMB,1)
		_part(Vector3((i-1)*.067,.494,-.284),Vector3(.077,.176,.085),DARK,0,-.8+i*.19)
	for side in [-1,1]:
		var s := float(side)
		_part(Vector3(.094*s,.611,.288),Vector3.ONE*.045,Color.WHITE,1)
		_part(Vector3(.108*s,.618,.323),Vector3.ONE*.025,Color(.012,.009,.006),1)
		_part(Vector3(.195*s,.344,-.015),Vector3(.086,.168,.227),Color(.74,.37,.135),2,.25)
		_part(Vector3(.096*s,.122,0),Vector3(.021,.116,.023),HONEY,3)
		_part(Vector3(.096*s,.044,.036),Vector3(.047,.024,.085),HONEY,3)
	_tool.index()
	var model := _tool.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hens.gdshader")
	model.surface_set_material(0,mat)
	return model
