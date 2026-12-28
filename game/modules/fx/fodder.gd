extends Node3D
## Zeigt, was in jeder Futterstätte liegt: Obst, Honigkuchen oder Fleisch. Nur Bild; die Kost steht in `life.fare`.

const FILL := {"mixed": "fruit", "fruit": "fruit", "honey": "honey", "meat": "meat"}
var _heaps: Dictionary = {}             ## Gebäude -> MeshInstance3D
var _due := 0.0


func _process(delta: float) -> void:
	_due -= delta
	if _due > 0.0:
		return
	_due = 0.5
	var build := Omg.mod("structures")
	var life := Omg.mod("life")
	if life.list.is_empty():
		return
	var beasts: Array = life.list.values()
	for id: int in _heaps.keys():
		if not build.list.has(id):
			_heaps[id].queue_free()
			_heaps.erase(id)
	for id: int in build.list:
		var b: Object = build.list[id]
		if not b.done or not life.is_trough(id):
			continue
		if not _heaps.has(id):
			var n := MeshInstance3D.new()
			n.visibility_range_end = 240.0
			add_child(n)
			n.global_transform = b.at
			_heaps[id] = n
		# Wer am nächsten steht, dessen Pflegeplan zählt; eine feste Wahl des Spielers gilt für alle.
		var near: OmgCreature = beasts.reduce(func(a: OmgCreature, c: OmgCreature) -> OmgCreature: return c if c.pos.distance_squared_to(b.at.origin) < a.pos.distance_squared_to(b.at.origin) else a)
		var what: String = FILL[life.fare(id, near)]
		if _heaps[id].get_meta("what", "") != what:
			_heaps[id].set_meta("what", what)
			_heaps[id].mesh = build.mesh("decor_manger_" + what)
		_heaps[id].visible = build.whole(id) > 0.6
