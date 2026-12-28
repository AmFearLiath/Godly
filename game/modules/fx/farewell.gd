extends Node3D
## Ein stiller Nachklang am letzten Ort. Niemand wird zurück in die Simulation gestellt.
var sapling: Array = []
var _body: OmgPuppet
var _visitors: Array[MultiMeshInstance3D] = []
var _lamps: ShaderMaterial
var _clock := 0.0
var _quiet := false
var _parts: Array[GeometryInstance3D] = []


func begin(c: OmgCreature) -> void:
	_quiet = Omg.config.get_value("access/reduced_motion") == true
	global_position = c.pos
	var ground := Omg.mod("terrain")
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(c.pos) > 125.0 + 14.0*c.size():
		return
	_body = load(c.genome.trait_("puppet")).new()
	add_child(_body)
	_body.ground = func(x: float, z: float) -> float: return ground.height(x,z)
	_body.setup(c.genome)
	_body.size = c.size()
	_body.scale = Vector3.ONE*c.size()
	_body.rotation.y = c.yaw
	if is_instance_valid(c.node):
		_body.global_transform = c.node.global_transform
		_body._p = c.node._p.duplicate()
	if cam and _body.to_local(cam.global_position).x < 0:
		_body.resting_side = 1.0
	_body.acting.age = c.age
	_body.pose = "farewell"
	_body.acting.act = "farewell"
	_body.aged(OmgKin.frail(c))
	_body.build(c.fat,c.might)
	_body.detail(cam.global_position.distance_to(c.pos) if cam else 32.0)
	_body.plant_feet()
	if _quiet: _body.curl = 1.0
	if ground.is_wet(c.pos.x,c.pos.z): return
	_company(c,ground)
	if not _quiet: _sparks(c)


func _company(c: OmgCreature, ground: OmgModule) -> void:
	var town := Omg.mod("settlement")
	if not town: return
	var friends: Array[Dictionary] = []
	for key: String in c.soul.friends:
		if not key.begins_with("p") or c.soul.friends[key][0] < OmgSoul.CLOSE: continue
		var friend: Dictionary = town.person(int(key.substr(1)))
		if not friend.is_empty(): friends.append(friend)
		if friends.size() == 3: break
	var village: Dictionary = town.town_at(c.pos)
	for i in maxi(friends.size(),2):
		var friend: Dictionary = friends[i] if i < friends.size() else {}
		var side: float = [-1.25,1.08,-1.92][i]
		var p := c.pos+Vector3.BACK.rotated(Vector3.UP,c.yaw+side)*(1.57*c.size()+.72)
		if ground.is_wet(p.x,p.z): continue
		p.y = ground.height(p.x,p.z)
		var actor := OmgCrowd.single(int(friend.get("female",i%2)),Color(0,0,.24+.31*i,0))
		if friend.get("folk",village.get("folk","vale"))=="mist": OmgCrowd.outfit_mist(actor)
		add_child(actor)
		actor.global_position = p
		actor.rotation.y = c.yaw+side+PI
		actor.set_instance_shader_parameter("vigil",Vector2(1.0,.07))
		actor.transparency = 1.0
		_visitors.append(actor)


func _sparks(c: OmgCreature) -> void:
	_lamps = ShaderMaterial.new()
	_lamps.shader = preload("res://shaders/last_light.gdshader")
	_lamps.set_shader_parameter("size",c.size())
	_lamps.set_shader_parameter("glow",Color("ff6632") if c.mind.moral <= -0.35 else Color("ffdb91"))
	var lights := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 45
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(fmod(i*.618,1.0),fmod(i*.177,1.0),fmod(i*.379,1.0),fmod(i*.871,1.0)))
	lights.multimesh = mm
	lights.custom_aabb = AABB(Vector3(-3,-1,-3)*c.size(),Vector3(6,9,6)*c.size())
	lights.material_override = _lamps
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lights)


func grow(amount: float) -> void:
	for m in sapling:
		if is_instance_valid(m): m.set_instance_shader_parameter("growth",amount)


func _process(dt: float) -> void:
	_clock += dt*(1.85 if _quiet else 1.0)
	if _body:
		_body.curl = 1.0 if _quiet else smoothstep(.16,2.4,_clock)
		if _clock > 3.05:
			if _parts.is_empty():
				for part in _body.find_children("*","GeometryInstance3D",true,false): _parts.append(part)
			for part in _parts:
				if is_instance_valid(part): part.transparency = smoothstep(3.05,4.91,_clock)
		if _clock >= 4.91:
			_body.queue_free()
			_body = null
			_parts.clear()
	for i in _visitors.size():
		var fade := smoothstep(.18,.93,_clock-i*.16)*(1.0-smoothstep(8.45,10.36,_clock-i*.14))
		_visitors[i].transparency = 1.0-fade
	if _lamps: _lamps.set_shader_parameter("time",_clock)
	if _clock > 4.35:
		grow(smoothstep(4.35,8.94,_clock))
	if _clock >= 10.8:
		queue_free()
