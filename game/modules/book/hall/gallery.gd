extends Node
## Nur der sichtbare Saal lebt. Alle Bauten bleiben bis zum Weltende im selben SubViewport.
const FRIEZE := ["miracle","storm","build","rescue","destruction","birth","wedding","contest","dispute","conversion","feast","find","chance","disgrace"]
const POSES := {
	"map":["point","tumble"],"tasks":["think","torch"],"power":["cheer","facepalm"],
	"being":["shock","laugh"],"creature":["polish","shrug"],"chronicle":["think","facepalm"]
}
const SEATS := {
	"map":[Vector3(-2.87,.55,1.08),Vector3(2.94,.56,-.63)],
	"tasks":[Vector3(-2.62,.49,-1.05),Vector3(2.49,.49,-1.04)],
	"power":[Vector3(-3.61,.91,.39),Vector3(3.99,2.73,.12)],
	"being":[Vector3(-2.63,2.49,.0),Vector3(2.64,2.46,.0)],
	"creature":[Vector3(-1.73,.62,1.22),Vector3(1.71,.62,1.12)],
	"chronicle":[Vector3(-3.12,.96,1.03),Vector3(3.12,.96,1.03)]
}
var _h: OmgHall
var _tiers: Array=[[],[],[],[],[],[]]
var _rank:=-1
var collection:=preload("res://modules/book/keepsakes.gd").new()
var _wings: Array[Node3D]=[]
var _pairs: Array[OmgAdvisor]=[]
var _white: Array[Node3D]=[]
var _red: Array[Node3D]=[]
var _atlas: Node3D
var _seen:=-1
var _fraction:=-1.
var _crowns: Array[Node3D]=[]
var _stones: Array[Node3D]=[]
var _icons: Array[MeshInstance3D]=[]
var _echo:=preload("res://modules/book/hall/echo.gd").new()
var _winds: Array[ShaderMaterial]=[]
var _scale:=-9.


func raise_level(rank: int) -> void:
	if rank==_rank: return
	_rank=rank
	for j in 6:
		for part in _tiers[j]: part.visible=rank>=j
		_crowns[j].visible=j<=rank
		_stones[j].visible=j>rank
	_h._mat("marble").set_shader_parameter("rank",float(rank))


func build(hall: OmgHall) -> void:
	_h=hall
	add_child(_echo)
	var part:=_h._part
	for id in _h.spots:
		var root: Node3D=_h.spots[id]
		_tiers[3].append(part.call("arcade",root))
		_tiers[5].append(part.call("choir",root))
		for sign_ in [-1,1]:
			var p:=Vector3(4.44*sign_,.02,-3.18)
			var brass: MeshInstance3D=part.call("saeule",root,Vector3(3.43*sign_,.02,-4.05))
			brass.scale=Vector3(.32,.54,.32)
			_tiers[4].append(brass)
			var col: MeshInstance3D=part.call("saeule",root,p)
			col.scale=Vector3(.58,.68,.58)
			_tiers[2].append(col)
		for j in 2:
			var effects: Node3D=part.call("spring" if j==0 else "iron",root)
			var fabric: MeshInstance3D=part.call("drape" if j==0 else "torn",root)
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://modules/book/hall/silk.gdshader")
			mat.set_shader_parameter("ruin",j==1)
			fabric.material_override=mat
			_winds.append(mat)
			for obj in [fabric,effects]:
				if j==0: _white.append(obj)
				else: _red.append(obj)
	var basin: Node3D=_h.spots.map
	_h._part("astrolabe",basin)
	for j in 12:
		var a:=TAU*j/12.
		var relief:=_h._part("fries_"+FRIEZE[j],basin,Vector3(sin(a)*2.59,1.186,cos(a)*2.59))
		relief.rotation=Vector3(-PI*.5,a+PI,0.)
		relief.scale=Vector3(.79,.52,.62)
	# Die Bildfelder liegen flach auf dem Rand, ihre Mittelpunkte zeigen zum Betrachter.
	_atlas=Node3D.new()
	basin.add_child(_atlas)
	_h._part("tracery",_h.spots.tasks,Vector3(0,0,-1.6))
	_h._part("reliquary",_h.spots.creature)
	_h.spots.creature.add_child(collection)
	for j in 6:
		var p:=_h.step_at(j)
		var altar:=_h._part("altar%d"%j,_h.spots.power,p)
		_crowns.append(altar)
		var block:=MeshInstance3D.new()
		var rock:=CylinderMesh.new()
		rock.radial_segments=7
		rock.top_radius=.81
		rock.bottom_radius=.91
		rock.height=p.y
		block.mesh=rock
		block.material_override=OmgMaterials.named("rock")
		block.position=Vector3(p.x,p.y*.5,p.z)
		_h.spots.power.add_child(block)
		_stones.append(block)
		_tiers[j].append(_h.steps[j])
	for i in 2:
		var kind: String=["engel","kobold"][i]
		var side:=float(i*2-1)
		var statue:=OmgAdvisor.make(kind,1)
		_h.spots.being.add_child(statue)
		statue.position=Vector3(side*.83,.14,.02)
		statue.scale=Vector3.ONE*1.04
		statue.rotation.y=PI+side*.31
		statue.flying=false
		statue.play("cheer")
		for n in 14: statue._process(.05)
		statue.set_process(false)
		var metal:=StandardMaterial3D.new()
		metal.albedo_color=Color("f7ead1") if i==0 else Color("da8555")
		metal.metallic=.26 if i==0 else .69
		metal.roughness=.34
		for surface in statue.body.view.mesh.get_surface_count():
			statue.body.view.set_surface_override_material(surface,metal)
		var little:=OmgAdvisor.make(kind,3)
		_h.view.add_child(little)
		little.flying=false
		little.scale=Vector3.ONE*.389
		little.rotation.y=PI+side*.66
		_pairs.append(little)
		for j in 4:
			var slot:=MeshInstance3D.new()
			var stamp:=QuadMesh.new()
			stamp.size=Vector2.ONE*.28
			slot.mesh=stamp
			slot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_h._pans[i][0].add_child(slot)
			slot.position=Vector3((j-1.5)*.331,-1.27+.148*cos((j-1.5)*1.6),.574)
			_icons.append(slot)
	var flock:=Node3D.new()
	_h.view.add_child(flock)
	for i in 5:
		var dove:=_h._part("dove",flock)
		_wings.append(dove)
		_white.append(dove)
	raise_level(Omg.mod("ascent").rank)


func _miniatures() -> void:
	var land:=Omg.mod("terrain")
	var disc:=Omg.mod("discovery")
	if not land or not disc: return
	var towns:=Omg.mod("settlement")
	var known:=0
	for t in towns.towns:
		if disc.knows(t.center): known+=1
	var fraction: float=disc.known()
	if _seen==known and _fraction==fraction and _atlas.get_child_count()>0: return
	_fraction=fraction
	_seen=known
	for n in _atlas.get_children(): n.queue_free()
	for t in towns.towns:
		if not disc.knows(t.center): continue
		var point: Vector3=_h.to_bowl(t.center)-_h.spots.map.position
		for i in 3:
			var pos:=point+Vector3((i-1)*.142,.021,-.089*(i%2))
			var m:=_h._part("mist_village" if t.get("folk","vale")=="mist" else "valley",_atlas,pos,.31*i)
			m.scale=Vector3.ONE*(.116 if i==1 else .081)
	for i in 310:
		var half: float=land.half
		var a:=float(i)*2.4
		var rad:=half*sqrt(float(i)/310.)
		var p: Vector3=land.on(cos(a)*rad,sin(a)*rad)
		if p.y<2. or not disc.knows(p): continue
		var mountain:=p.y>47.
		var point: Vector3=_h.to_bowl(p)-_h.spots.map.position
		if Vector2(point.x,point.z).length()>2.45: continue
		var o:=_h._part("peak" if mountain else "pine",_atlas,point)
		o.scale=Vector3.ONE*(.105 if mountain else .061+.015*(i%3))


func _deeds() -> void:
	for icon in _icons: icon.hide()
	var recent: Array=Omg.mod("alignment").recent
	var pos: Array[int]=[0,0]
	for row: Array in recent:
		var side:=0 if row[1]>0 else 1
		if pos[side]>=4: continue
		var index:=FRIEZE.find(row[0])
		if index<0: index={"gift":11,"miracle_heal":3,"growth":2,"treaty":9,"plunder":4,"raid":8,"miracle_rain":1,"offering":9}.get(row[0],0 if side==0 else 13)
		var icon:=_icons[side*4+pos[side]]
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=preload("res://assets/ui/annals.jpg")
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.uv1_scale=Vector3(.233,.233,1.)
		mat.uv1_offset=Vector3((index%4)*.25+.008,(index/4)*.25+.008,0.)
		icon.material_override=mat
		icon.show()
		pos[side]+=1


func visit(id: String,first: bool) -> void:
	_echo.visit(id,first)
	if id=="map": _miniatures()
	if id=="being": _deeds()
	raise_level(Omg.mod("ascent").rank)
	for i in 2:
		var f:=_pairs[i]
		f.visible=POSES.has(id)
		if not f.visible: continue
		f.position=_h.spots[id].position+SEATS[id][i]
		f.play(POSES[id][i])
		f.set_process(not _h._calm)
		if _h._calm:
			for n in 9: f._process(.05)


func silence() -> void:
	_echo.stop()
	for pair in _pairs: pair.set_process(false)


func shaft(gem: MeshInstance3D,completed: bool,active: bool) -> void:
	var pool:=gem.get_node_or_null("Pool") as MeshInstance3D
	if not pool:
		pool=MeshInstance3D.new()
		pool.name="Pool"
		pool.mesh=QuadMesh.new()
		pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://modules/book/hall/pool.gdshader")
		pool.material_override=mat
		gem.add_child(pool)
		pool.top_level=true
	pool.global_position=gem.global_position+Vector3(.0,-gem.global_position.y+.035,1.89+absf(gem.position.y)*.18)
	pool.rotation.x=-PI*.5
	pool.scale=Vector3(1.37,2.7,1.)
	pool.material_override.set_shader_parameter("completed",completed)
	pool.visible=active or completed
	if completed and not _h._calm:
		gem.set_instance_shader_parameter("power",3.3)
		var tween:=gem.create_tween()
		tween.tween_method(func(f: float)->void: gem.set_instance_shader_parameter("power",f),3.3,1.15,.86)


func update(t: float) -> void:
	var w:=Omg.look.weights
	if _scale!=w.x-w.z:
		_scale=w.x-w.z
		for i in 2:
			var strength: float=w[i*2]
			for p in (_white if i==0 else _red):
				p.visible=strength>.013
				p.scale=Vector3.ONE*maxf(.001,strength)
	for mat in _winds: mat.set_shader_parameter("clock",t)
	var sky:=Omg.mod("sky")
	if sky: _h._mat("heaven").set_shader_parameter("island",Vector2(sky.night,sky.rain))
	if w.x>.013:
		for i in _wings.size():
			var v:=_wings[i]
			v.position=_h.spots[_h.where].position+Vector3(4.5*sin(t*.24+i*.62),3.82+.45*cos(t*.81+i),-3.1-i*.52)
			v.rotation.z=.37*sin(t*3.1+i)
			v.scale=Vector3.ONE*.62*w.x
	if _h.where=="being":
		for i in 2:
			_pairs[i].position.y=_h._pans[i][0].position.y-1.38
			_pairs[i].rotation.z=.082*sin(t*2.7+PI*i)


## Der gewählte Eintrag bestimmt den rechten Fries. Links wachsen die Geschichten
## der aktuellen Buchseite von oben nach unten. Die Feder ruht rechts unten.
const EVENTS:={
	"founded":"build","rescue_hunger":"rescue","rescue_cold":"rescue","hunger":"destruction",
	"cold":"storm","raid_won":"contest","raid_lost":"destruction","gang_beaten":"contest",
	"gang_lost":"destruction","wolves_beaten":"rescue","won_over":"conversion",
	"turned_away":"dispute","risen":"miracle","rival_beaten":"dispute","chapter":"legend",
	"built":"build","grown":"build","moved":"conversion","discovered":"find","find":"find",
	"tale":"chance","wedding":"wedding","wrath":"storm","thrown":"disgrace","wonder":"miracle",
	"sacrifice":"disgrace","treaty":"feast","oathbreak":"dispute","hatched":"birth",
	"champion":"contest","beast_guard":"rescue","memory":"find","mischief":"chance",
	"farewell":"legend","paired":"wedding","elder":"feast","collapse":"rescue","lineage":"birth"
}
var _carvings: Array[Node3D]=[]


func remember(entries: Array, selected: Dictionary) -> void:
	var fields: Array[String]=[]
	for e in entries:
		if e is Dictionary: fields.append(EVENTS.get(e.kind,"chance"))
		if fields.size()==5: break
	while fields.size()<5: fields.append("next")
	fields.append(EVENTS.get(selected.get("kind",""),"next"))
	fields.append("legend" if selected.get("told",0)>0 else "next")
	fields.append("feast" if selected.get("fest",0)>0 else "next")
	for i in fields.size():
		if _carvings.size()<=i:
			var slot:=Node3D.new()
			_h.spots.chronicle.add_child(slot)
			slot.position=_h._on_leaf(-3.09 if i<5 else 3.09,(1.06 if i<5 else .57)-float(i%5)*.49,.07)
			slot.rotation.x=-_h.LEAF
			slot.scale=Vector3.ONE*.489
			_h._part("fries_frame",slot,Vector3.BACK*.005)
			_carvings.append(slot)
		var parent:=_carvings[i]
		var name_:="fries_"+fields[i]
		if parent.get_meta("relief","")==name_: continue
		if parent.get_child_count()>1: parent.get_child(1).free()
		_h._part(name_,parent)
		parent.set_meta("relief",name_)
