extends Node3D
## Geweihteule, an Giebel, Brunnenhaube oder Fahnenmast des Platzes befestigt.
const Cut = preload("res://modules/fx/chisel.gd")
var _stand := {}
var _carvings := {}
var _mood := 0
var _build: OmgModule
var _homes := {}


func _ready() -> void:
	_build = Omg.mod("structures")
	for t in Omg.mod("settlement").towns:
		if t.style in ["mist","pearl","thorn"]: _homes[t.id] = true
	if _homes.is_empty():
		set_process(false)
		return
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


func _process(_delta: float) -> void:
	if Engine.get_process_frames()%12: return
	var w: Vector3 = Omg.look.weights
	var mood := 1 if w.x>.60 else (-1 if w.z>.60 else (0 if maxf(w.x,w.z)<.35 else _mood))
	if mood == _mood: return
	_mood = mood
	for seal in _stand.values(): seal.mesh = _carve(_mood)


func crest(kind: String, frame: Transform3D, mood := _mood) -> MeshInstance3D:
	var seal := MeshInstance3D.new()
	seal.mesh = _carve(mood)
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


func _carve(mood: int) -> Mesh:
	if _carvings.has(mood): return _carvings[mood]
	var m := Cut.new()
	var oak := Color("d49c47" if mood>0 else ("49232b" if mood<0 else "754123"))
	var cream := Color("fff6df" if mood>0 else ("d96836" if mood<0 else "ffd093"))
	var sap := Color("6dc7ca" if mood>0 else ("251428" if mood<0 else "205343"))
	var ink := Color("281723")
	m.bead(Vector3(0,-.196,0),Vector3(.456,.608,.272),oak)
	m.bead(Vector3(0,-.235,.108),Vector3(.326,.495,.212),cream)
	for side: float in [-1,1]:
		for i in 3:
			m.bead(Vector3(side*(.33+i*.096),-.292+i*.079,.164),Vector3(.123,.405,.144),sap if i!=1 else oak,-.33*side,10)
		for j in 3:
			m.bead(Vector3(side*(.09+.018*j),-.56+.126*j,.306),Vector3(.053,.081,.017),oak,-.446*side,8)
		if mood < 0:
			m.curve([Vector3(.32*side,.397,0),Vector3(.768*side,.511,-.061),Vector3(.844*side,.906,-.106),Vector3(.58*side,1.22,-.052),Vector3(.545*side,1.314,0)],[.187,.193,.144,.069,0.],sap,10)
			m.curve([Vector3(.69*side,.524,-.046),Vector3(.767*side,.562,-.071)],[.208,.217],cream,10)
			m.curve([Vector3(.55*side,-.13,0),Vector3(.88*side,-.05,0),Vector3(.994*side,.143,0)],[.102,.071,0.],cream)
		elif mood > 0:
			for i in 4:
				m.curve([Vector3(.361*side,.007,0),Vector3(side*(.74+.087*i),.086+.12*i,-.041),Vector3(side*(1.106+.097*i),.197+.24*i,-.138)],[.063,.115,.0],cream if i%2 else sap,8)
		else:
			m.curve([Vector3(.298*side,.386,0),Vector3(.733*side,.615,0),Vector3(.932*side,.866,-.016),Vector3(.904*side,1.14,-.053)],[.117,.092,.057,.0],cream)
			m.curve([Vector3(.65*side,.583,0),Vector3(.552*side,.819,0),Vector3(.634*side,1.016,0)],[.073,.051,.0],cream)
			m.curve([Vector3(.81*side,.745,0),Vector3(1.09*side,.752,0),Vector3(1.298*side,.952,0)],[.071,.056,.0],cream)
		var mid := Vector3(side*.247,.218,.193)
		m.bead(mid,Vector3(.325,.326,.219),oak)
		m.hoop(mid+Vector3.BACK*.147,Vector2(.23,.222),.057,cream)
		m.bead(mid+Vector3.BACK*.196,Vector3(.167,.178,.081),ink)
		m.bead(mid+Vector3.BACK*.244,Vector3(.115,.128,.071),Color("ff3813" if mood<0 else "ffbc18"))
		m.bead(mid+Vector3.BACK*.306,Vector3(.071,.083,.044),ink)
		m.bead(mid+Vector3(-.037,.044,.351),Vector3.ONE*.025,Color.WHITE,0,8)
		m.curve([Vector3(0,.27,.39),Vector3(.228*side,.452,.34),Vector3(.529*side,.536,.242),Vector3(.711*side,.743,.151)],[.059,.104,.082,.0],cream)
	m.curve([Vector3(0,.241,.374),Vector3(0,.074,.446),Vector3(0,-.122,.389)],[.046,.117,.0],Color("f39229"),6)
	if mood>0:
		m.hoop(Vector3(0,.558,-.12),Vector2(.628,.59),.051,Color("ffd24b"))
		m.bead(Vector3(0,.899,.0),Vector3(.141,.196,.11),Color("85e6ff"))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var first := m.mount(self,mat)
	var carving: Mesh = first.mesh
	carving.surface_set_material(0,mat)
	first.free()
	_carvings[mood] = carving
	return carving
