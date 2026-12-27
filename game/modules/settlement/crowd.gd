class_name OmgCrowd
extends Node3D
## Zeichnet alle Bewohner in wenigen Aufrufen: drei Figuren mal drei Detailstufen.

const Portraits = preload("res://modules/settlement/portraits.gd")
const WHO := ["man", "woman", "child"]
const RINGS := [0.0, 19.0, 54.0, 900.0]

static var _mats: Array[ShaderMaterial] = []
var _groups: Array = []


static func material(detail: int, who := 0) -> ShaderMaterial:
	if _mats.is_empty():
		var info: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/crowd/clips.json"))
		var clips: Array = []
		for c in info:
			clips.append(Vector4(c[0], c[1], c[2], c[4] if c[4] > 0.5 else 0.0))
		for i in 9:
			var d := i%3
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/crowd.gdshader")
			m.set_shader_parameter("bones", load("res://assets/crowd/bones.res"))
			m.set_shader_parameter("cloth_n", OmgMaterials.tex("cloth_n"))
			m.set_shader_parameter("weave",OmgMaterials.tex("cloth_a"))
			m.set_shader_parameter("hide_a",OmgMaterials.tex("leather_a"))
			m.set_shader_parameter("ribbon",preload("res://assets/tex/brocade.png"))
			m.set_shader_parameter("figure",floori(i/3.))
			m.set_shader_parameter("clips", clips)
			m.set_shader_parameter("detail", d)
			_mats.append(m)
	return _mats[detail+3*who]


func _ready() -> void:
	for lod in 3:
		for who in 3:
			var n := _node(who, lod)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.custom_aabb = AABB(Vector3(-1200, -50, -1200), Vector3(2400, 500, 2400))
			add_child(n)
			_groups.append(n)


static func _node(who: int, lod: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Portraits.new().build("res://assets/crowd/%s_%d.res" % [WHO[who], lod],who,lod)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = material(2 - lod,who)
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return n


## Einzelne Figur, z. B. in der Hand. `data` = Bewegung, Zeitversatz, Aussehen, Beruf
static func single(who: int, data: Color, size := 1.0) -> MultiMeshInstance3D:
	var n := _node(who, 0)
	n.multimesh.instance_count = 1
	n.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO))
	n.multimesh.set_instance_custom_data(0, data)
	return n


## Die native Auswahl misst horizontal. Benachbarte Stufen teilen sich immer
## dieselbe Grenze, auch wenn die Kamera direkt über einem Bewohner steht.
static func reach(ring: int, high: float) -> float:
	var radius: float = RINGS[ring]
	if ring==3:
		return radius
	return sqrt(maxf(0.,radius*radius-high*high))


func show_(people: Object, cam: Vector3, high: float) -> void:
	for lod in 3:
		var near := reach(lod,high)
		var far := reach(lod+1,high)
		for who in 3:
			var mm: MultiMesh = _groups[lod * 3 + who].multimesh
			if far<=near:
				mm.visible_instance_count = 0
				continue
			var data: PackedFloat32Array = people.render(cam.x, cam.z, near, far, who)
			var n := data.size() / 16
			if mm.instance_count < n or mm.instance_count == 0:
				mm.instance_count = maxi(32, n * 2)
			data.resize(mm.instance_count * 16)
			mm.buffer = data
			mm.visible_instance_count = n
