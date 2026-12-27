extends Node3D
## Leinen, die nicht in der eigenen Hand liegen: am Pflock oder bei einem Mitspieler. Die eigene
## zeichnet `fx/bond.gd`. Bewusst schlicht; die Gestaltung liegt bei der Oberfläche.

const Lines := preload("res://modules/fx/lead.gd")

var life: OmgModule
var _ropes: Dictionary = {}             ## Kreatur -> [Leine, Pflock]
var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	for id in _ropes.keys():
		if not _wanted(life.list.get(id)):
			for n in _ropes[id]:
				n.queue_free()
			_ropes.erase(id)
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	for id in life.list:
		var c: OmgCreature = life.list[id]
		if not _wanted(c):
			continue
		if not _ropes.has(id):
			_ropes[id] = [Lines.new(), _peg()]
			for n in _ropes[id]:
				add_child(n)
		var rope: Lines = _ropes[id][0]
		var peg: MeshInstance3D = _ropes[id][1]
		var tall := 0.55 + 0.35 * c.node.size
		peg.visible = c.lead.tied
		peg.scale = Vector3.ONE * tall
		peg.position = c.lead.at + Vector3.UP * tall * 0.4
		var end := peg.position + Vector3.UP * tall * 0.36
		if not c.lead.tied:
			var h: Object = Omg.mod("touch").hands.get(c.lead.who)
			end = (h.live if h != null else c.lead.at) + Vector3.UP * 1.5
		var b := c.node.body
		rope.begin(_time, calm)
		rope.collar(b.global_transform * b.skeleton.get_bone_global_pose(b.bone.neck), end, c.node.size, 1.0)
		rope.finish()


func _wanted(c: OmgCreature) -> bool:
	return c != null and c.node != null and not c.lead.is_empty() and (c.lead.tied or c.lead.who != Omg.actions.me)


func _peg() -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 0.11
	m.bottom_radius = 0.08
	m.height = 1.0
	m.radial_segments = 7
	m.rings = 0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.24, 0.15)
	mat.roughness = 0.9
	m.material = mat
	var n := MeshInstance3D.new()
	n.mesh = m
	return n
