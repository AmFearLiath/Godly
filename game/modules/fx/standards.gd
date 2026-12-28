extends Node
## Bannermaterialien sind auch zwischen Dörfern geteilt. Pro Dorf erhalten Platz
## und Heiligtum dieselben Farben. Ein Wechsel benötigt keine neuen Netze.
const COUNT := 64
var _cloth: Array[ShaderMaterial] = []
var _sites := PackedVector4Array()
var _phases := PackedFloat32Array()
var _places := {}
var _calm := false


func _ready() -> void:
	name = "Standards"
	for k in ["trim_flag","trim_banner"]:
		_cloth.append(OmgTrim.mesh(k).surface_get_material(0))
	var town := Omg.mod("settlement")
	_sites.resize(COUNT)
	_phases.resize(COUNT)
	_phases.fill(1.)
	var count := 0
	for t in town.towns:
		var list := [t.center]
		if t.has("shrine"): list.append(t.shrine)
		for p: Vector3 in list:
			if count==COUNT: break
			_places.get_or_add(t.id,[]).append(count)
			_sites[count] = Vector4(p.x,p.z,t.god,t.god)
			count += 1
	for cloth in _cloth:
		cloth.set_shader_parameter("seats",_sites)
		cloth.set_shader_parameter("seat_count",count)
		cloth.set_shader_parameter("phases",_phases)
	set_process(false)
	Omg.events.on("converted",_win)
	Omg.config.changed.connect(_change)
	_change("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))


func _exit_tree() -> void:
	Omg.events.off("converted",_win)


func _change(key: String,v: Variant) -> void:
	if key!="access/reduced_motion": return
	_calm = v
	for m in _cloth: m.set_shader_parameter("calm",_calm)
	if _calm: _process(2.)


func _win(e: Dictionary) -> void:
	for i in _places.get(e.town,[]):
		var site := _sites[i]
		site.z = e.from
		site.w = e.god
		_sites[i] = site
		_phases[i] = .0
	for cloth in _cloth: cloth.set_shader_parameter("seats",_sites)
	_process(2. if _calm else .0)


func _process(dt: float) -> void:
	var active := false
	for i in _phases.size():
		if _phases[i]>=1.: continue
		_phases[i] = minf(1.,_phases[i]+dt*.73)
		if _phases[i]<1.: active = true
	for m in _cloth: m.set_shader_parameter("phases",_phases)
	set_process(active)
