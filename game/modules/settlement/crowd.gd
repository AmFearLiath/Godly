class_name OmgCrowd
extends Node3D
## Zeichnet alle Bewohner in wenigen Aufrufen: drei Figuren mal drei Detailstufen.

const Tracks := preload("res://modules/fx/tracks.gd")
const Portraits = preload("res://modules/settlement/portraits.gd")
const WHO := ["man", "woman", "child"]
const RINGS := [0.0, 14.0, 42.0, 900.0]
## Eigene Bewegungen je Beruf, Last und Lage: Platz -> [Name in clips.json, allgemeine Bewegung als Ersatz].
## Steht der Name in clips.json, nutzt das Spiel ihn von selbst; an der Simulation ist nichts zu ändern.
const WISHES := {
	16: ["work-farmer", 4], 17: ["work-mason", 5], 18: ["work-crafter", 5], 19: ["work-priest", 6], 20: ["work-guard", 3],
	21: ["carry-food", 11], 22: ["carry-wood", 11], 23: ["carry-stone", 11], 24: ["draw-water", 4], 25: ["strike", 3], 26: ["panic-run", 2],
	32: ["fish-cast", 4], 33: ["fish-wait", 0], 34: ["net-haul", 4],
}

static var _mats: Array[ShaderMaterial] = []
var _groups: Array = []
var _known := false
var _homes: Array[Vector2] = []
var _cross: Array[MultiMeshInstance3D] = []
var _mist: Array[MultiMesh] = []


static func _calm(key: String, on: Variant) -> void:
	if key=="access/reduced_motion":
		for m in _mats:
			m.set_shader_parameter("calm",bool(on))


## Sichtbares Dorf und Alarmort. Die Einzelfiguren verwenden dieselben Materialien.
static func recover(at: Vector3, radius: float) -> void:
	var crowd: OmgCrowd = Omg.mod("settlement").crowd if Omg.mod("settlement") else null
	if not crowd or Omg.config.get_value("access/reduced_motion"): return
	if crowd._recovery: crowd._recovery.kill()
	crowd._recovery = crowd.create_tween()
	crowd._recovery.tween_method(crowd._rise.bind(at,radius),.0,1.,2.15)


var _recovery: Tween

func _rise(t: float, at: Vector3, radius: float) -> void:
	for m in _mats:
		m.set_shader_parameter("cure",Vector4(at.x,at.z,radius if t<1. else 0.,t))


func _exit_tree() -> void:
	_rise(1.,Vector3.ZERO,0.)


static func notice(area: Vector4, signal_at: Vector3) -> void:
	for m in _mats:
		m.set_shader_parameter("notice",area)
		m.set_shader_parameter("alarm_at",signal_at)


static func material(detail: int, who := 0) -> ShaderMaterial:
	if _mats.is_empty():
		var info: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/crowd/clips.json"))
		var clips: Array = []
		for c in info:
			clips.append(Vector4(c[0], c[1], c[2], c[4] if c[4] > 0.5 else 0.0))
		while clips.size() < 48:
			clips.append(clips[0])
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
		_calm("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))
		Omg.config.changed.connect(_calm)
	return _mats[detail+3*who]


## Vier gleichzeitige Wurforte. Leere Plätze haben eine negative Zeit.
static func throwing(arms: PackedVector4Array) -> void:
	while arms.size()<4: arms.append(Vector4(0.,0.,-1.,0.))
	for m in _mats:
		if m.get_shader_parameter("figure")!=2:
			m.set_shader_parameter("volleys",arms)


## Schrittlängen und Zuordnung der Bewegungen für die Simulation, gelesen aus clips.json.
static func moves() -> Array:
	var strides := PackedFloat32Array()
	var use := PackedInt32Array(range(64))
	var names: Dictionary = {}
	for c in JSON.parse_string(FileAccess.get_file_as_string("res://assets/crowd/clips.json")):
		names[c[3]] = strides.size()
		strides.append(c[4] if c[4] > 0.5 else 0.0)
	strides.resize(64)
	for k in WISHES:
		use[k] = names.get(WISHES[k][0], WISHES[k][1])
	return [strides, use]


func _ready() -> void:
	for lod in 3:
		for who in 3:
			var n := _node(who, lod)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.custom_aabb = AABB(Vector3(-1200, -50, -1200), Vector3(2400, 500, 2400))
			add_child(n)
			_groups.append(n)
			if lod<2:
				var next := _node(who,lod+1)
				next.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				next.custom_aabb = n.custom_aabb
				add_child(next)
				_cross.append(next)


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
	# Nur die Einzelfigur hängt am Finger. Im Dorf bleibt Platz 13 der Sprung.
	if int(data.r)==13:
		data.r = 27.
	n.multimesh.set_instance_custom_data(0, data)
	return n


## Der Aufklärer hat sein eigenes Netz, damit Rucksack und Laterne nur
## an den wenigen Reisenden und nicht an jedem Dorfbewohner hängen.
## Tracht für eine einzelne Figur oder einen Ring des Dorfes.
static func outfit_mist(n: MultiMeshInstance3D, lod := 0, whole := true) -> void:
	var who: int = n.material_override.get_shader_parameter("figure")
	n.multimesh.mesh = Portraits.new().build("res://assets/crowd/%s_%d.res"%[WHO[who],lod],who,lod,false,false,true)
	n.set_instance_shader_parameter("mist_people",whole)


func _villages() -> void:
	_known = true
	for t in Omg.mod("settlement").towns:
		if t.style=="mist": _homes.append(Vector2(t.center.x,t.center.z))
	if _homes.is_empty(): return
	for i in 6:
		outfit_mist(_groups[i],i/3,false)
		if i<3: outfit_mist(_cross[i],1,false)


## Das Einwohnernetz liefert Ort, Alter und Tätigkeit, noch keine Dorfkennung.
## Ein Viertel zwischen Tätigkeit und Altersbit bleibt ausschließlich für das Bild.
func _dress(data: PackedFloat32Array) -> void:
	for i in range(0,data.size(),16):
		var p := Vector2(data[i+3],data[i+11])
		for home in _homes:
			if p.distance_squared_to(home)<119.*119.:
				data[i+15] += .25
				break


static func outfit_scout(n: MultiMeshInstance3D) -> void:
	var who: int = n.material_override.get_shader_parameter("figure")
	n.multimesh.mesh = Portraits.new().build("res://assets/crowd/%s_0.res" % WHO[who],who,0,true)
	n.set_instance_shader_parameter("scout",true)


## Wegelagerer behalten die Daten des Kriegers, tragen aber ein eigenes
## Gewand. Knüppel und Korb wechseln innerhalb desselben Netzes.
static func outfit_outlaw(n: MultiMeshInstance3D) -> void:
	var who: int = n.material_override.get_shader_parameter("figure")
	n.multimesh.mesh = Portraits.new().build("res://assets/crowd/%s_0.res" % WHO[who],who,0,false,true)
	n.set_instance_shader_parameter("outlaw",true)


## Die native Auswahl misst horizontal. Benachbarte Stufen teilen sich immer
## dieselbe Grenze, auch wenn die Kamera direkt über einem Bewohner steht.
static func reach(ring: int, high: float) -> float:
	var radius: float = RINGS[ring]
	if ring==3:
		return radius
	return sqrt(maxf(0.,radius*radius-high*high))


## Atem nur an den drei Nahgruppen. Die vorhandenen Positionspuffer werden
## unverändert ein zweites Mal benutzt, ohne eine Abfrage je Person.
func _breath() -> void:
	var plane := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/breath.gdshader")
	plane.material = mat
	for who in 3:
		var n := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = plane
		n.multimesh = mm
		n.custom_aabb = _groups[who].custom_aabb
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_mist.append(mm)


func show_(people: Object, cam: Vector3, high: float) -> void:
	if not _known: _villages()
	var sky := Omg.mod("sky")
	var cold: bool = sky and sky.snow_cover>.21 and high<RINGS[1] and not Omg.config.get_value("access/reduced_motion")
	if cold and _mist.is_empty(): _breath()
	if not cold:
		for vapour in _mist:
			if vapour.visible_instance_count!=0: vapour.visible_instance_count = 0
	for lod in 3:
		var near := reach(lod,high)
		var far := reach(lod+1,high)
		for who in 3:
			var mm: MultiMesh = _groups[lod * 3 + who].multimesh
			if lod<2:
				_blend(people,cam,high,who,lod,far)
			if far<=near:
				mm.visible_instance_count = 0
				continue
			var data: PackedFloat32Array = people.render(cam.x, cam.z, near, far, who)
			if not _homes.is_empty(): _dress(data)
			var n := data.size() / 16
			if mm.instance_count < n or mm.instance_count == 0:
				mm.instance_count = maxi(32, n * 2)
			if lod==0 and Tracks.active and Tracks.active.visible:
				Tracks.active.walkers(data,n,who)
			data.resize(mm.instance_count * 16)
			mm.buffer = data
			mm.visible_instance_count = n
			if cold and lod==0:
				var vapour := _mist[who]
				if vapour.instance_count!=mm.instance_count:
					vapour.instance_count = mm.instance_count
				vapour.buffer = data
				vapour.visible_instance_count = n

## Nur im letzten Streifen des Rings kommt eine zweite Silhouette hinzu.
## Der normale Personenpuffer bleibt eindeutig, Schatten werden nicht verdoppelt.
func _blend(people: Object, cam: Vector3, high: float, who: int, lod: int, far: float) -> void:
	var other := _cross[lod*3+who]
	if far<=0.:
		other.visible = false
		return
	var edge: float = RINGS[lod+1]
	var start := edge-(1.4 if lod==0 else 2.8)
	var limit := start*start-high*high
	var band := Vector3(limit,1./(edge*edge-start*start),1.)
	_groups[lod*3+who].set_instance_shader_parameter("transition",band)
	var data: PackedFloat32Array = people.render(cam.x,cam.z,sqrt(maxf(0.,limit)),far,who)
	if not _homes.is_empty(): _dress(data)
	var n := data.size()/16
	other.visible = n>0
	if n==0: return
	band.z = -1.
	other.set_instance_shader_parameter("transition",band)
	var mm := other.multimesh
	if n>mm.instance_count: mm.instance_count = maxi(4,n*2)
	data.resize(mm.instance_count*16)
	mm.buffer = data
	mm.visible_instance_count = n
