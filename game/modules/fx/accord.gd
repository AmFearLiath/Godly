extends Node3D
## Abmachungen gehören der Spielleitung. Sichtbar bleiben sie auch nach dem Laden.
const Cut = preload("res://modules/fx/chisel.gd")
const Gesture = preload("res://modules/hud/accord.gd")
var _faith: OmgModule
var _cloth := ShaderMaterial.new()
var _seals := {}
var _wager := -1
var _markers: Node3D
var _flash: CanvasLayer


func _ready() -> void:
	name = "Treaties"
	_faith = Omg.mod("faith")
	_cloth.shader = preload("res://shaders/truce.gdshader")
	_option("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))
	Omg.config.changed.connect(_option)
	Omg.events.on("notice",_note)
	_sync()


func _exit_tree() -> void:
	Omg.events.off("notice",_note)
	Omg.config.changed.disconnect(_option)


func _option(k: String, v: Variant) -> void:
	if k=="access/reduced_motion": _cloth.set_shader_parameter("calm",bool(v))


func _note(e: Dictionary) -> void:
	var kind: String = {"faith.pact.made":"peace","faith.bet.made":"coin","faith.pact.broken":"break"}.get(e.key,"")
	if kind=="" or not Omg.mod("hud") or not Omg.mod("hud").shown: return
	if is_instance_valid(_flash): _flash.queue_free()
	_flash = Gesture.new()
	_flash.kind = kind
	add_child(_flash)


func _process(_delta: float) -> void:
	if Engine.get_process_frames()%18==0: _sync()


func _sync() -> void:
	var talking: bool = _faith.parley.open_()
	var peace: bool = talking and _faith.parley.peace()>0
	var bet: Dictionary = _faith.foe.get("deal",{}).get("bet",{})
	var town: int = int(bet.get("town",-1)) if talking else -1
	if town!=_wager:
		_wager = town
		if _markers: _markers.queue_free()
		_markers = null
		if town>=0: _stakes(Omg.mod("settlement").town(town).center)
	if not peace and _seals.is_empty(): return
	var keep := {}
	if peace:
		for t in Omg.mod("settlement").towns:
			if not t.god in [0,1] or not t.has("temple"): continue
			var b: Object = Omg.mod("structures").list.get(t.temple)
			if not b or not b.done: continue
			keep[t.temple] = true
			if not _seals.has(t.temple): _sash(t.temple,b)
	for k in _seals.keys():
		if not keep.has(k):
			_seals[k].queue_free()
			_seals.erase(k)


func _sash(id: int, b: Object) -> void:
	var standard := Node3D.new()
	add_child(standard)
	_seals[id] = standard
	standard.transform = b.at
	var s := .61 if b.kind=="shrine" else 1.
	standard.scale = Vector3.ONE*s
	var m := Cut.new()
	for side: int in [-1,1]:
		var pin := Vector3(2.21*side,5.08,6.37)
		m.bead(pin,Vector3(.32,.33,.32),Cut.GOLD)
		m.curve([pin,Vector3(1.47*side,4.27,6.59),Vector3(.78*side,3.98,6.59),Vector3(0,3.85,6.59)],[.215,.289,.264,.217],Color.WHITE,10,.34)
		for j in 2:
			var start := pin+Vector3(.24*j*side,-.11,.02*j)
			m.curve([start,start+Vector3(.06*side,-.71,.16),start+Vector3(.49*side,-1.69,.41),start+Vector3((1.-.41*j)*side,-2.62+.53*j,.25),start+Vector3((1.02-.36*j)*side,-3.22+.61*j,.39)],[.164,.213,.186,.157,.01],Color.WHITE,8,.28)
	m.jewel(Vector3(0,3.92,6.75),.84)
	var sash := m.mount(standard,_cloth)
	sash.visibility_range_end = 210.
	sash.extra_cull_margin = 1.


func _stakes(at: Vector3) -> void:
	_markers = Node3D.new()
	add_child(_markers)
	_markers.position = at
	var land := Omg.mod("terrain")
	var build := Omg.mod("structures")
	var m := Cut.new()
	for j in 10:
		var a := TAU*j/10.
		var dir := Vector3(sin(a),0,cos(a))
		var pos := at
		for radius: float in [24.,30.,18.,37.,43.]:
			var p := at+dir*radius
			if not land.is_wet(p.x,p.z) and build.near(p,.32).is_empty():
				pos = land.on(p.x,p.z)
				break
		if at==pos: continue
		var pen := Vector3.UP*2.85
		var friendly := j%2==0
		var cloth := Color("2182cc") if friendly else Cut.VIOLET
		m.curve([Vector3.DOWN*.18,pen],[.106,.084],Cut.COPPER,7)
		m.curve([pen-Vector3.UP*.053,pen+Vector3.UP*.467,pen+Vector3.UP*1.29],[.367,.838,.684],cloth,12,.129)
		m.hoop(pen+Vector3.UP*.67,Vector2(.522,.537),.068,Cut.GOLD)
		for side: int in [-1,1]:
			var mid := pen+Vector3.UP*.671+Vector3.BACK*side*.17
			if friendly:
				m.bead(mid,Vector3(.232,.232,.064),Cut.PALE)
				for k in 8:
					var v := Vector3(cos(k*PI/4.),sin(k*PI/4.),0)
					m.curve([mid+v*.266,mid+v*.48],[.077,.0],Cut.GOLD,5)
			else:
				m.jewel(mid,.97)
		var post := m.mount(_markers,_cloth,pos-at)
		post.rotation.y = a
		post.visibility_range_end = 216.
