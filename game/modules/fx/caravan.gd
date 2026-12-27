extends Node3D
## Bild des Gespanns. Raddrehung und Tritt folgen der vorhandenen Strecke.
const GOODS := ["harvest","timber","quarry"]
const HIPS := [Vector3(-.182,.762,.36),Vector3(.182,.762,.36),Vector3(-.17,.762,-.382),Vector3(.17,.762,-.382)]
var _parts: OmgModule
var _wheels: Array[MeshInstance3D] = []
var _legs: Array[MeshInstance3D] = []
var _animal: MeshInstance3D
var _goods: MeshInstance3D
var _which := -1
var _calm := false


func _init(parts: OmgModule) -> void:
	_parts = parts
	_piece("wagon",Vector3.ZERO)
	_goods = _piece("harvest",Vector3.ZERO)
	_animal = _piece("donkey",Vector3(0,0,2.184))
	for d in [-1,1]:
		_wheels.append(_piece("wheel",Vector3(.839*d,.503,0)))
	for hip in HIPS:
		_legs.append(_piece("hoof",_animal.position+hip))
	_calm = Omg.config.get_value("access/reduced_motion")
	Omg.config.changed.connect(_option)


func _option(key: String, on: Variant) -> void:
	if key=="access/reduced_motion":
		_calm = bool(on)


func _piece(id: String, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _parts.mesh("decor_trade_"+id)
	add_child(part)
	part.position = at
	return part


func roll(metres: float, cargo: int, moving: bool) -> void:
	if cargo!=_which:
		_goods.mesh = _parts.mesh("decor_trade_"+GOODS[cargo])
		_which = cargo
	for w in _wheels:
		w.rotation.x = fposmod(metres/.503,TAU)
	var phase := fposmod(metres/1.49,1.)*TAU
	var step := 1. if moving else .0
	_animal.position.y = .022*step*sin(phase*2.) if not _calm else 0.
	for i in 4:
		var t: float = phase+[0.,PI,PI+.49,.49][i]
		_legs[i].rotation.x = .406*sin(t)*step
		_legs[i].position.y = HIPS[i].y+step*(.116*maxf(0.,-cos(t))-.055*pow(sin(t),2.))
