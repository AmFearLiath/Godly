extends Node
## Wir folgen den echten Bewohnern. Die zweite Meldung „pilgrims“ kommt
## vom Heiligtum, wo es keinen Familienzug gibt.
var members := PackedInt32Array()
var _home := Vector3.ZERO
var _edge := .0
var _expiry := 0
var _tick := -1
var _town: OmgModule
var _welcome := false


func _ready() -> void:
	_town=Omg.mod("settlement")
	set_process(false)


func _exit_tree() -> void:
	if not members.is_empty(): OmgCrowd.travellers(PackedVector4Array())


func follow(e: Dictionary, town: Dictionary) -> void:
	if not e.has("pos") or not e.has("count") or not _town: return
	var people: Object = _town.people
	# Beim Ereignis wurden gerade zwei Erwachsene und ihre Kinder angelegt.
	# Freie Plätze im Personenpuffer dürfen die Reihenfolge wechseln.
	var newest := 0
	for id in people.ids(): newest=maxi(newest,id)
	members.clear()
	for i in 12:
		if members.size()>=mini(4,e.count): break
		var id := newest-i
		var p: Dictionary = _town.person(id)
		if not p.is_empty() and p.town==e.town and Vector2(p.pos.x-e.pos.x,p.pos.z-e.pos.z).length()<4.25:
			members.append(id)
	_home=town.center
	_edge=maxf(28.,_home.distance_to(e.pos)*.56)
	_expiry=Omg.tick+Omg.SIM_HZ*154
	_welcome=false
	_tick=-1
	set_process(true)
	_process(.0)


func _process(_dt: float) -> void:
	if _tick==Omg.tick or not _town.people: return
	_tick=Omg.tick
	var near_edge := Vector3.INF
	var points := PackedVector4Array()
	var nature:=Omg.mod("alignment")
	var grim: bool = nature and nature.side()<-.15
	if _tick<_expiry:
		for id in members:
			var f: PackedFloat32Array=_town.people.info_f(id)
			if f.is_empty(): continue
			var p:=Vector3(f[0],f[1],f[2])
			if p.distance_to(_home)<_edge: near_edge=p
			var mark:=floorf(minf(.999,_town.people.look(id))*256.)
			points.append(Vector4(p.x,p.z,mark,-1. if grim else 1.))
	if near_edge.is_finite() and not _welcome:
		_welcome=true
		_expiry=mini(_expiry,Omg.tick+Omg.SIM_HZ*7)
		var fx:=Omg.mod("fx")
		fx._seals.mark(near_edge,6.,Color("f7b664") if grim else Color("94eaca"),7,.46)
		if not Omg.config.get_value("access/reduced_motion"):
			fx.burst("magic",near_edge+Vector3.UP,.97,Color("ffc267"))
	OmgCrowd.travellers(points)
	if points.is_empty():
		members.clear()
		set_process(false)
