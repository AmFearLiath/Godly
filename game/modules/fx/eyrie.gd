extends Node3D
## Geweihteule, an Giebel, Brunnenhaube oder Fahnenmast des Platzes befestigt.
const Cut = preload("res://modules/fx/chisel.gd")
var _stand := {}
var _mesh: Mesh
var _build: OmgModule
var _homes := {}


func _ready() -> void:
	_build = Omg.mod("structures")
	for t in Omg.mod("settlement").towns:
		if t.style=="mist": _homes[t.id] = true
	if _homes.is_empty(): return
	for id in _build.list: _add(id)
	_build.finished.connect(_add)
	_build.raised.connect(_add)
	_build.lost.connect(_gone)
	_build.changed.connect(_change)


func _add(id: int) -> void:
	var b: Object = _build.list.get(id)
	if not b or not b.done or _stand.has(id) or not _homes.has(b.town): return
	if b.kind in ["well","temple","bannerpole","plaza"]:
		_stand[id] = crest(b.kind,b.at)
		_change(id)


func _change(id: int) -> void:
	if not _stand.has(id): return
	var b: Object = _build.list.get(id)
	if not b: return
	var ok := true
	for p in b.pieces:
		if not p.whole and (b.kind!="temple" or p.type.ends_with("_gable") or p.type.ends_with("_beam")):
			ok = false
			break
	_stand[id].visible = ok


func _gone(id: int) -> void:
	if _stand.has(id):
		_stand[id].queue_free()
		_stand.erase(id)


func crest(kind: String, frame: Transform3D) -> MeshInstance3D:
	if not _mesh: _carve()
	var seal := MeshInstance3D.new()
	seal.mesh = _mesh
	seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seal)
	var factor := 1.49
	var where := Vector3(0,5.55,6.17)
	match kind:
		"bannerpole":
			factor = .476
			where = Vector3(0,5.79,0)
		"well":
			factor = .71
			where = Vector3(0,_build.box("decor_well").end.y+.37,0)
		"plaza":
			factor = .74
			where = Vector3(0,_build.box("decor_beastfount").end.y+.35,0)
	seal.transform = frame*Transform3D(Basis.from_scale(Vector3.ONE*factor),where)
	seal.visibility_range_end = 145.
	return seal


func _carve() -> void:
	var m := Cut.new()
	var oak := Color("754123")
	var cream := Color("ffd093")
	var sap := Color("205343")
	var ink := Color("281723")
	m.bead(Vector3(0,-.196,0),Vector3(.456,.608,.272),oak)
	m.bead(Vector3(0,-.235,.108),Vector3(.326,.495,.212),cream)
	for side: float in [-1,1]:
		for i in 3:
			m.bead(Vector3(side*(.33+i*.096),-.292+i*.079,.164),Vector3(.123,.405,.144),sap if i!=1 else oak,-.33*side,10)
		for j in 3:
			m.bead(Vector3(side*(.09+.018*j),-.56+.126*j,.306),Vector3(.053,.081,.017),oak,-.446*side,8)
		m.curve([Vector3(.298*side,.386,0),Vector3(.733*side,.615,0),Vector3(.932*side,.866,-.016),Vector3(.904*side,1.14,-.053)],[.117,.092,.057,.0],cream)
		m.curve([Vector3(.65*side,.583,0),Vector3(.552*side,.819,0),Vector3(.634*side,1.016,0)],[.073,.051,.0],cream)
		m.curve([Vector3(.81*side,.745,0),Vector3(1.09*side,.752,0),Vector3(1.298*side,.952,0)],[.071,.056,.0],cream)
		var mid := Vector3(side*.247,.218,.193)
		m.bead(mid,Vector3(.325,.326,.219),oak)
		m.hoop(mid+Vector3.BACK*.147,Vector2(.23,.222),.057,cream)
		m.bead(mid+Vector3.BACK*.196,Vector3(.167,.178,.081),ink)
		m.bead(mid+Vector3.BACK*.244,Vector3(.115,.128,.071),Color("ffb01c"))
		m.bead(mid+Vector3.BACK*.306,Vector3(.071,.083,.044),ink)
		m.bead(mid+Vector3(-.037,.044,.351),Vector3.ONE*.025,Color.WHITE,0,8)
		m.curve([Vector3(0,.27,.39),Vector3(.228*side,.452,.34),Vector3(.529*side,.536,.242),Vector3(.711*side,.743,.151)],[.059,.104,.082,.0],cream)
	m.curve([Vector3(0,.241,.374),Vector3(0,.074,.446),Vector3(0,-.122,.389)],[.046,.117,.0],Color("f39229"),6)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var first := m.mount(self,mat)
	_mesh = first.mesh
	_mesh.surface_set_material(0,mat)
	first.free()
