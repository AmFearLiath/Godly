extends Node3D
## Bild und Ton folgen nur den gemeldeten Ereignissen. Die Hände, Türen und
## Körper bleiben Teil der vorhandenen Instanzgruppen.
const Joinery := preload("res://modules/structures/joinery.gd")
const HOOKS := ["gang_near","gang_fight","raid","raid_over","wolves_near","wolves_over"]
var _calls := {}
var _village: OmgModule
var _terrain: OmgModule
var _town := -1
var _clock := .0
var _wait := .0
var _struck := .0
var _ring := .0
var _strength := .0
var _mode := 0
var _last := Vector4.ZERO
var _last_aim := Vector3.ZERO
var _hurt := {}
var _post: Node3D
var _bell: Node3D
var _cord: MeshInstance3D
var _torches: Array[Vector3] = []
var _parts: Array[MultiMesh] = []
var _center := Vector3.ZERO
var _aim := Vector3.ZERO
var _calm := false

func _ready() -> void:
	name = "Watch"
	_village = Omg.mod("settlement")
	_terrain = Omg.mod("terrain")
	_prepare()
	for k in HOOKS:
		if Omg.events.schemas.has(k): Omg.events.on(k,_hear.bind(k))

func _exit_tree() -> void:
	for k in HOOKS:
		if Omg.events.schemas.has(k): Omg.events.off(k,_hear.bind(k))
	OmgCrowd.notice(Vector4.ZERO,Vector3.ZERO)
	Joinery.finish(Joinery.Surface.BEAM).set_shader_parameter("danger",Vector3.ZERO)

func _hear(e: Dictionary, key: String) -> void:
	if not _village: return
	var t: Dictionary = _village.town(e.town)
	if t.is_empty(): return
	if key in ["raid_over","wolves_over"]:
		if e.beaten: _win(t.id,_calls.get(t.id,{}).get("aim",t.center))
		else: _calls.erase(t.id)
		return
	var at: Vector3 = e.get("pos",t.center)
	if key=="raid":
		var site: Object = Omg.mod("structures").list.get(e.target)
		if site: at = site.at.origin
	_call(t,at,e.get("id",-1) if key=="gang_fight" else -1)
	_wait = .0

func _call(t: Dictionary, at: Vector3, fight := -1) -> void:
	var record: Dictionary = _calls.get(t.id,{})
	if record.is_empty() or record.mode==2:
		record = {"town":t.id,"center":t.center,"mode":1,"fight":-1,"lost":0}
		_calls[t.id] = record
	record.aim = at
	record.until = _clock+8.
	if fight!=-1:
		record.fight = fight
		var f: Dictionary = Omg.mod("finds").list.get(fight,{})
		record.lost = int(f.get("lost",0))

func _win(id: int, at: Vector3) -> void:
	var t: Dictionary = _village.town(id)
	if t.is_empty(): return
	_calls[id] = {"town":id,"center":t.center,"mode":2,"aim":at,"fight":-1,"until":_clock+2.7}
	var fx := Omg.mod("fx")
	if not _calm: fx.burst("magic",at+Vector3.UP,1.14,Color("ffe579"))
	fx.play("done",at,1.16,-5.)
	_wait = .0

## Die Niederlage gehört dem Trupp. Ein Mann schont auf dem Rückweg
## ein Bein. Die Einzelfigur kann außerhalb der Sichtweite neu entstehen.
func _retreat() -> void:
	var finds := Omg.mod("finds")
	for id in _hurt.keys():
		var g: Dictionary = finds.list.get(id,{}).get("gang",{})
		var retreat: bool = g.get("back",false)
		var band: Array = finds.gang._men.get(id,[])
		if not band.is_empty():
			var man: MultiMeshInstance3D = band[0]
			if _hurt[id]!=man.get_instance_id() or not retreat:
				man.set_instance_shader_parameter("injured",retreat)
				_hurt[id] = man.get_instance_id()
		if not retreat: _hurt.erase(id)

func _scan(eye: Vector3) -> void:
	var closest := 155.*155.
	var want := {}
	var news := Omg.mod("alerts")
	if news and news.on():
		for a in news.view():
			if a.level<2 or a.tone!="bad" or a.text not in ["alerts.raid","alerts.fire","alerts.fires","alerts.fight","alerts.gang","alerts.wolves"]: continue
			for t in _village.towns:
				if t.name==a.args.get("town","") and not (_calls.has(t.id) and _calls[t.id].mode==2):
					var fight := int(str(a.id).get_slice(":",1)) if a.text=="alerts.fight" and _calls.get(t.id,{}).get("fight",-1)==-1 else -1
					_call(t,a.pos,fight)
					break
	for id in _calls.keys():
		var entry: Dictionary = _calls[id]
		if entry.fight>=0:
			var f: Dictionary = Omg.mod("finds").list.get(entry.fight,{})
			if int(f.get("lost",0))>entry.lost:
				_hurt[entry.fight] = 0
				_win(id,entry.aim)
				entry = _calls[id]
			elif f.get("gang",{}).has("stand"):
				entry.until = _clock+2.
			else: entry.fight = -1
		if entry.until<_clock:
			_calls.erase(id)
			continue
		var d := minf(eye.distance_squared_to(entry.center),eye.distance_squared_to(entry.aim))
		if d<closest:
			closest = d
			want = entry
	if not _hurt.is_empty(): _retreat()
	var year := Omg.mod("year")
	if want.is_empty() and year and (not year.frost.is_empty() or not year.famine.is_empty()):
		for t in _village.towns:
			if not year.frost.has(t.id) and not year.famine.has(t.id): continue
			var d := eye.distance_squared_to(t.center)
			if d<closest:
				closest = d
				want = {"town":t.id,"center":t.center,"mode":3 if year.frost.has(t.id) else 4,"aim":t.center}
	if want.is_empty():
		_mode = 0
		return
	if _town!=want.town or _mode!=want.mode:
		_off()
		_town = want.town
		_mode = want.mode
		_center = want.center
		_strength = .0
		if _mode==1: _raise_alarm()
	_aim = want.aim

func _process(dt: float) -> void:
	if not _village: return
	_clock += dt
	_wait -= dt
	if _wait<=0.:
		var cam := get_viewport().get_camera_3d()
		if not cam: return
		_wait = .31
		_calm = Omg.config.get_value("access/reduced_motion")
		_scan(cam.global_position)
	if _mode==0 and _strength==0.: return
	_strength = move_toward(_strength,1. if _mode!=0 else .0,dt*(12. if _calm else 2.92))
	var area := Vector4(_center.x,_center.z,_strength,_mode if _mode else _last.w)
	if area!=_last or _aim!=_last_aim:
		_last_aim = _aim
		_last = area
		OmgCrowd.notice(area,_aim)
		Joinery.finish(Joinery.Surface.BEAM).set_shader_parameter("danger",Vector3(area.x,area.y,area.z if area.w==1. else 0.))
	if _strength==0.:
		_off()
		return
	if _mode!=1 or not _post: return
	var swing := sin(Time.get_ticks_msec()*.008) if not _calm else .0
	_bell.rotation.x = swing*.613
	_cord.position.y = 2.14+swing*.139
	_ring -= dt
	if _ring<.0:
		_ring = 3.14
		Omg.mod("fx").play("bell",_post.global_position+Vector3.UP*2.,1.24,-5.)
	if not _calm: _flames()
	_struck -= dt
	if _calls.has(_town) and _calls[_town].fight>=0 and _struck<=0. and not _calm:
		_struck = .71
		var d := Vector3(sin(_clock*4.1),0,cos(_clock*4.1))
		Omg.mod("fx").burst("spark",_aim+d*1.52+Vector3.UP, .26)

func _off() -> void:
	if _post: _post.hide()
	_torches.clear()
	_town = -1

func _shape(top: float, base: float, height: float, dye: Color, glow := false) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = base
	mesh.radial_segments = 12
	mesh.rings = 0
	mesh.height = height
	var mat := StandardMaterial3D.new()
	mat.albedo_color = dye
	mat.roughness = .71
	if glow:
		mat.emission_enabled = true
		mat.emission = dye
		mat.emission_energy_multiplier = 3.4
	mesh.material = mat
	return mesh

func _part(parent: Node3D, at: Vector3, top: float, base: float, height: float, dye: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = _shape(top,base,height,dye)
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	item.position = at
	return item

## Glocke und Fackeln einmal beim Start aufbauen. Auch sechs Fackeln
## brauchen nur vier Aufrufe, für Schaft, Kelch und beide Flammen.
func _prepare() -> void:
	_post = Node3D.new()
	_post.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_post.hide()
	add_child(_post)
	var oak := Color("704129")
	var gold := Color("f4b24c")
	for side: float in [-1.,1.]:
		_part(_post,Vector3(side*.71,1.62,0),.089,.144,3.32,oak)
		for y in [.21,2.95,3.31]:
			_part(_post,Vector3(side*.71,y,0),.14,.146,.11,gold)
	_part(_post,Vector3.UP*3.14,.136,.136,1.92,oak).rotation.z = PI*.5
	_bell = Node3D.new()
	_post.add_child(_bell)
	_bell.position.y = 3.09
	_part(_bell,Vector3.DOWN*.43,.24,.45,.69,Color("b67a38"))
	_part(_bell,Vector3.DOWN*.817,.451,.554,.136,gold)
	_part(_bell,Vector3.DOWN*.986,.09,.078,.22,Color("5e3421"))
	_cord = _part(_post,Vector3(.51,2.14,-.035),.027,.023,1.98,Color("e5c290"))
	var man := OmgCrowd.single(0,Color(0,0,.37,4))
	_post.add_child(man)
	man.position = Vector3(.21,0,.49)
	man.rotation.y = PI
	man.set_instance_shader_parameter("ringer",true)
	for piece in [_shape(.073,.048,.96,oak),_shape(.115,.087,.19,Color("453329")),
			_shape(.008,.148,.48,Color("ff7c13"),true),_shape(.024,.159,.23,Color("ffdd56"),true)]:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = piece
		batch.instance_count = 6
		batch.visible_instance_count = 0
		_parts.append(batch)
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_post.add_child(node)

func _flames() -> void:
	for i in _torches.size():
		var height := .96 if _calm else .9+.23*sin(_clock*14.+i*2.7)
		var pose := Transform3D(Basis.from_scale(Vector3(1.,height,1.)),_torches[i]+Vector3.UP*.7)
		_parts[2].set_instance_transform(i,pose)
		pose.origin.y -= .068*height
		_parts[3].set_instance_transform(i,pose)

func _raise_alarm() -> void:
	var build := Omg.mod("structures")
	if not build: return
	_post.position = _terrain.on(_center.x+4.4,_center.z+2.6)
	for j in 72:
		var p := _center+Vector3(cos(j*2.4),0,sin(j*2.4))*(4.4+.22*j)
		if _terrain.is_wet(p.x,p.z) or not build.near(p,.78).is_empty(): continue
		_post.position = _terrain.on(p.x,p.z)
		break
	_post.show()
	_ring = 1.03
	var count := 0
	for b in build.list.values():
		if b.town!=_town or not b.done or b.at.origin.distance_to(_center)>47.: continue
		for p in b.pieces:
			if not p.whole or not p.type.ends_with("_door"): continue
			var root: Vector3 = p.xf*Vector3(.94,1.21,.56)
			var local := root-_post.position
			_torches.append(local)
			_parts[0].set_instance_transform(count,Transform3D(Basis.IDENTITY,local))
			_parts[1].set_instance_transform(count,Transform3D(Basis.IDENTITY,local+Vector3.UP*.43))
			count += 1
			break
		if count>=6: break
	for piece in _parts: piece.visible_instance_count = count
	_flames()
