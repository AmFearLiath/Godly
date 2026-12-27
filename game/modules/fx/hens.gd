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
		if houses and not houses.near(p,.47).is_empty():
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
		var scale_ := .412+.046*(i%3)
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


## Feder mit schmalem Ansatz, gewölbter Fahne und eingerollter Spitze.
func _feather(at: Vector3, shaft: Vector3, bend: Vector3, width: float, tone: Color, joint: int) -> void:
	var cross := Vector3.RIGHT if joint==0 else Vector3.UP
	var face := shaft.cross(cross).normalized()
	for j in 6:
		for i in 6:
			for k in [0,2,1,1,2,3]:
				var t := (j+float(k>>1))/6.
				var a := TAU*(i+float(k%2))/6.
				var bulge := .021+pow(maxf(0.,sin(PI*t)),.69)*(.71+.49*t)
				var axis := cross*cos(a)+face*sin(a)*.37
				_tool.set_color(Color(tone*(.56+.51*t+.065*cos(a)),(joint+.5)/8.))
				_tool.set_normal((cross*cos(a)+face*sin(a)*2.7).normalized())
				_tool.add_vertex(at+shaft*t+bend*sin(t*PI)+axis*bulge*width)


func _model() -> ArrayMesh:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sphere := SphereMesh.new()
	sphere.radius = 1.
	sphere.height = 2.
	sphere.radial_segments = 10
	sphere.rings = 5
	_sphere = sphere.get_mesh_arrays()
	_part(Vector3(0,.334,-.016),Vector3(.199,.198,.306),CREAM,0,.112)
	_part(Vector3(0,.438,.164),Vector3(.142,.204,.132),CREAM,1,.29)
	_part(Vector3(0,.594,.213),Vector3(.128,.134,.138),CREAM,1)
	# Schnabel mit abgesetzter Unterkante und Nasenlöchern.
	_part(Vector3(0,.55,.354),Vector3(.056,.026,.076),Color(.61,.167,.018),1,.21)
	_part(Vector3(0,.573,.359),Vector3(.064,.037,.086),HONEY,1,.26)
	for i in 5:
		var x := float(i-2)
		_part(Vector3(0,.719-.009*x*x,.185+x*.045),Vector3(.031,.077-.008*x*x,.039),COMB,1,-.28)
		_feather(Vector3(.023*x,.357,-.163),Vector3(.063*x,.294-x*x*.038,-.32+.021*x*x),Vector3(0,.103,-.042),.073,Color(.021,.162,.151) if i%2 else DARK,0)
	for s: float in [-1.,1.]:
		_part(Vector3(s*.033,.503,.306),Vector3(.031,.064,.033),COMB,1,-.23)
		_part(Vector3(.096*s,.591,.267),Vector3(.034,.058,.068),Color(.578,.072,.036),1)
		_part(Vector3(.103*s,.612,.277),Vector3.ONE*.037,Color(.96,.62,.22),1)
		_part(Vector3(.114*s,.613,.294),Vector3.ONE*.028,Color(.012,.008,.006),1)
		_part(Vector3(.127*s,.624,.312),Vector3.ONE*.009,Color.WHITE,1)
		_part(Vector3(.037*s,.597,.376),Vector3.ONE*.006,DARK,1)
		_part(Vector3(.173*s,.356,-.024),Vector3(.066,.118,.185),CREAM,2,-.166)
		for j in 5:
			_feather(Vector3(.176*s,.405,.071),Vector3(.033*s,.019-.046*j,-.375+.035*j),Vector3(s*.049,.017,0),.044,CREAM.darkened(.026*j),2)
		for j in 4:
			_feather(Vector3(.176*s,.414,.094),Vector3(.065*s,.023-.049*j,-.211+.024*j),Vector3(s*.04,.013,0),.046,CREAM,2)
		_part(Vector3(.082*s,.207,-.003),Vector3(.062,.075,.075),CREAM,3)
		_part(Vector3(.082*s,.108,-.009),Vector3(.016,.099,.016),HONEY,3,-.08)
		for j in range(-1,2):
			_part(Vector3(s*.082+.022*j,.024,.044),Vector3(.014,.013,.055-.008*abs(j)),HONEY,3,.12)
		_part(Vector3(s*.082,.026,-.036),Vector3(.014,.011,.036),HONEY,3,-.1)
	_tool.index()
	var model := _tool.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hens.gdshader")
	model.surface_set_material(0,mat)
	return model
