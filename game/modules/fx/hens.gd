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
var _scan := .0
var _cat: MeshInstance3D
static var _cat_model: ArrayMesh


func populate(center: Vector3, ground: OmgModule) -> void:
	var places: Array[Vector3] = []
	var houses := Omg.mod("structures")
	# Eine kleine Gruppe an der Haustür und weitere Vögel vor den Nachbarn.
	for b in houses.list.values():
		if not b.done or b.kind not in ["hut","cottage","house","manor"] or b.at.origin.distance_to(center)>33.: continue
		for piece in b.pieces:
			if not piece.type.ends_with("_door"): continue
			var door: Vector3 = piece.xf*Vector3(1.28,0,2.38)
			if not ground.is_wet(door.x,door.z) and not Omg.mod("settlement").way_under(door,.41):
				places.append(door)
				if places.size()==1: places.append(door+piece.xf.basis.x*.71)
			break
		if places.size()>=4: break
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
		if places.size()>=6:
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
	custom_aabb = AABB(Vector3(-38,-32,-38),Vector3(76,64,76))
	visibility_range_end = 84.
	visibility_range_end_margin = 6.
	# Keine eigenen Schattenpässe im Fernbereich.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cat = MeshInstance3D.new()
	if not _cat_model: _cat_model = _kitten()
	_cat.mesh = _cat_model
	_cat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cat.visibility_range_end = 48.
	_cat.extra_cull_margin = 3.
	add_child(_cat)
	var first: Vector3 = places[0]-center
	var axis := Vector3(first.x,0,first.z).normalized()
	_cat.position = first-axis*2.037
	_cat.rotation.y = atan2(axis.x,axis.z)
	update_motion()
	set_instance_shader_parameter("scare",1.)


func update_motion() -> void:
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	set_instance_shader_parameter("still",float(calm))
	_cat.set_instance_shader_parameter("still",float(calm))
	if calm:
		_scare = 1.
		set_instance_shader_parameter("scare",1.)
		_cat.set_instance_shader_parameter("scare",1.)
	set_process(not calm)


func startle(at: Vector3) -> void:
	if _scare<1. or position.distance_to(at)>48. or Omg.config.get_value("access/reduced_motion"):
		return
	set_instance_shader_parameter("source",at)
	_scare = 0.
	set_process(true)


func _process(delta: float) -> void:
	if _scare<1.:
		_scare = minf(1.,_scare+delta)
		set_instance_shader_parameter("scare",_scare)
		_cat.set_instance_shader_parameter("scare",_scare)
		return
	_scan -= delta
	if _scan>.0: return
	_scan = .36
	var eye := get_viewport().get_camera_3d()
	if not eye or eye.global_position.distance_squared_to(position)>118.*118.: return
	var life := Omg.mod("life")
	var wild := Omg.mod("wild")
	if life:
		for pet in life.list.values():
			if _near(pet.pos): return
	if wild:
		for herd in wild.herds.values():
			if herd.kind!="wolf": continue
			for id in herd.ids:
				var p: Vector2 = wild.pos(wild.beasts[id])
				if _near(Vector3(p.x,position.y,p.y)): return


func _near(at: Vector3) -> bool:
	if position.distance_squared_to(at)>48.*48.: return false
	for i in multimesh.instance_count:
		var p := position+multimesh.get_instance_transform(i).origin
		if Vector2(p.x-at.x,p.z-at.z).length()<6.7:
			startle(at)
			_scan = 3.8
			return true
	return false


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
	sphere.radial_segments = 14
	sphere.rings = 7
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


## Eine Katze pro Dorf. Kopf, Pfoten und der geringelte Schwanz sind Teil desselben Netzes.
func _kitten() -> ArrayMesh:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sphere := SphereMesh.new()
	sphere.radius = 1.
	sphere.height = 2.
	sphere.radial_segments = 12
	sphere.rings = 6
	_sphere = sphere.get_mesh_arrays()
	var rust := Color(.665,.185,.032)
	var brown := Color(.196,.061,.027)
	var chalk := Color(.911,.821,.666)
	_part(Vector3(0,.216,.0),Vector3(.126,.128,.282),rust,0,-.116)
	_part(Vector3(0,.183,.107),Vector3(.106,.098,.213),chalk)
	_part(Vector3(0,.298,.243),Vector3(.131,.126,.118),rust,1)
	for i in 4:
		var z := -.164+.084*i
		_part(Vector3(0,.255,z),Vector3(.117,.102,.018),brown,0,.24)
	for s: float in [-1.,1.]:
		for j in 3:
			var r := .061-.017*j
			_part(Vector3(s*(.087+j*.011),.392+j*.038,.211),Vector3(r,.054-j*.009,.046),brown,1)
			_part(Vector3(s*(.087+j*.011),.398+j*.038,.232),Vector3(r*.61,.032,.029),Color(.89,.336,.236),1)
		_part(Vector3(.051*s,.316,.341),Vector3(.036,.039,.023),Color(.636,.886,.085),1)
		_part(Vector3(.051*s,.317,.359),Vector3(.013,.029,.012),DARK,1)
		_part(Vector3(.053*s,.328,.372),Vector3.ONE*.006,Color.WHITE,1)
		_part(Vector3(.034*s,.269,.347),Vector3(.048,.038,.038),chalk,1)
		for j in 3: _part(Vector3(.113*s,.265+j*.012,.37),Vector3(.071,.0024,.0024),chalk,1)
		for z in [-.165,.156]:
			var joint := 2 if z*s>.0 else 3
			_part(Vector3(s*.078,.141,z),Vector3(.047,.132,.069 if z<.0 else .045),rust,joint)
			_part(Vector3(s*.078,.031,z+.027),Vector3(.045,.037,.062),chalk,joint)
	_part(Vector3(0,.286,.389),Vector3(.022,.014,.014),Color(.71,.162,.109),1)
	for i in 19:
		var f := float(i)/18.
		var at := Vector3(.026*sin(f*PI),.231+.411*f,-.229-.283*sin(f*2.345))
		_part(at,Vector3.ONE*(.047-.013*f),brown if (i/3)%2==0 else rust,4)
	_tool.index()
	var model := _tool.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/kitten.gdshader")
	model.surface_set_material(0,mat)
	return model
