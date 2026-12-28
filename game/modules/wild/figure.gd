extends Node3D
## Ein einzelnes Tier in der Hand, im Flug oder erlegt am Boden. Hängt an einem OmgThing und liest
## dessen Daten, damit es sofort daliegt, wenn es den Sturz nicht überlebt.

const Batch := preload("res://modules/fx/fauna.gd")
const View := preload("res://modules/wild/herd_view.gd")

var _one: MultiMeshInstance3D
var _data: Dictionary
var _size := 1.0
var _tall := 1.0
var _dead := false


func setup(kind: String, k: float, data: Dictionary) -> void:
	_data = data
	_size = k
	_tall = OmgWild.TALL[kind]
	_one = Batch.new()
	add_child(_one)
	_one.setup(kind, 1)
	_one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_one.multimesh.visible_instance_count = 1
	_pose()


func _pose() -> void:
	_dead = _data.dead
	if _dead:
		_one.pose(0, View.down(Vector3.UP * 0.12, 0.0, _size, _tall), 4, 0.3, 0.0, 0.86)
	else:
		# Es zappelt in der Luft.
		_one.pose(0, Transform3D(Basis.from_scale(Vector3.ONE * _size), Vector3.ZERO), 2, 0.0, 1.3, 1.0)


func _process(_delta: float) -> void:
	if _dead != _data.dead:
		_pose()
