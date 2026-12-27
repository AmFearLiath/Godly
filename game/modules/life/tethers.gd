extends Node3D
## Das Halsband bleibt am Nacken, der Ring am Pflock oder am Griff des Mitspielers.
const Lines := preload("res://modules/fx/lead.gd")
var life: OmgModule
var _ropes: Dictionary = {}
var _time := 0.


func _ready() -> void:
	process_priority = 13
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	_time += delta
	var calm := bool(Omg.config.get_value("access/reduced_motion"))
	for id in _ropes.keys():
		var pair: Dictionary = _ropes[id]
		var c: OmgCreature = life.list.get(id)
		if _wanted(c) and c.lead.tied==pair.tied: continue
		pair.line.queue_free()
		if pair.tied: _pull_out(pair.peg,calm)
		_ropes.erase(id)
	for c: OmgCreature in life.list.values():
		if not _wanted(c): continue
		if not _ropes.has(c.id):
			var line := Lines.new()
			add_child(line)
			var peg: Lines
			if c.lead.tied:
				peg = Lines.new()
				add_child(peg)
				peg.stake()
			_ropes[c.id] = {"line":line,"peg":peg,"tied":c.lead.tied,"age":.0}
		var pair: Dictionary = _ropes[c.id]
		pair.age += delta
		var rope: Lines = pair.line
		var end: Vector3
		if pair.tied:
			var peg: Lines = pair.peg
			var tall := .64+.39*c.node.size
			var down := 1. if calm else smoothstep(.0,.225,pair.age)
			var settle := .0 if calm else sin(PI*smoothstep(.2,.37,pair.age))
			var aim: Vector3 = c.pos-c.lead.at
			peg.rotation.y = atan2(aim.x,aim.z)
			peg.scale = Vector3.ONE*tall
			peg.position = c.lead.at+Vector3.UP*tall*(.96*(1.-down)-.063*settle)
			end = peg.transform*Vector3(0,.64,.364)
		else:
			var h: Object = Omg.mod("touch").hands.get(c.lead.who)
			end = (h.live if h!=null else c.lead.at)+Vector3.UP*1.5
			if h!=null and h.look.size()==2:
				var grip: Transform3D = h.look[0]
				end = grip*Vector3(-.14,-.38,-.47)
		var b := c.node.body
		rope.begin(_time,calm)
		rope.collar(b.global_transform*b.skeleton.get_bone_global_pose(b.bone.neck),end,c.node.size,1.,c.node.acting.tension)
		rope.finish()


func _wanted(c: OmgCreature) -> bool:
	return c!=null and c.node!=null and not c.lead.is_empty() and (c.lead.tied or c.lead.who!=Omg.actions.me)


func _pull_out(peg: Lines, calm: bool) -> void:
	if calm:
		peg.queue_free()
		return
	var jump := peg.create_tween().set_parallel()
	jump.tween_property(peg,"position:y",peg.position.y+.77*peg.scale.y,.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump.tween_property(peg,"rotation:x",.49,.22)
	jump.tween_property(peg,"scale",Vector3.ONE*.002,.14).set_delay(.1)
	jump.chain().tween_callback(peg.queue_free)
