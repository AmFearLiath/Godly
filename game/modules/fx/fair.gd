extends Node3D
## Vorübergehende Festgruppe. Ohne Personenpuffer, Wegfindung, Kollision oder eigene Spielzeit.
const BANDS:=[["fiddle","drum","flute"],["horn","hurdy","claves"]]
const CARE:=["brush","feed","wash","flee"]
var _rows: Array[Dictionary]=[]
var _time:=0.
var _end:=0.
var _calm:=false
var _sound_at:=.2
var _mist:=false
var _flat:=false
var _chorus:=false
var _band:=false
var _patient: OmgCreature
var _treatment:=""


func begin(at: Vector3, mist: bool, mode: String, flat:=false) -> void:
	global_position=at
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mist=mist
	_flat=flat
	_calm=Omg.config.get_value("access/reduced_motion")
	_end=15.
	_band=mode in ["feast","music"]
	_chorus=mode=="feast"
	if _band:
		for i in 3:
			var key: String=BANDS[int(mist)][i]
			var row:=_person(i,key,Vector3((i-1)*1.48,0.,-4.9 if _chorus else 0.))
			row.prop=_prop(row.who,key)
			match key:
				"fiddle": row.second=_prop(row.who,"bow")
				"drum":
					row.left=_prop(row.who,"stick")
					row.right=_prop(row.who,"stick")
				"claves": row.second=_prop(row.who,"claves")
		var back: float=-6. if _chorus else -1.
		for i in [-1,1]:
			var post:=_prop(self,"lantern" if mist else "straw")
			post.position=_land(Vector3(3.28*i,0.,back))
		if not mist: _prop(self,"garland").position=_land(Vector3(0,0,back))
	if _chorus or mode in ["circle","well","owl","ward"]:
		for i in 8:
			var row:=_person(i,"circle" if _chorus else mode,Vector3.ZERO)
			if mist: _prop(row.who,"owlmask").position=Vector3(0,1.66,.018)
	if mode in CARE:
		_end=4.8
		var row:=_person(1,mode,Vector3.ZERO)
		_prop(row.who,"apron").position.z=.074
		row.prop=_prop(row.who,"bucket")
		row.second=_prop(row.who,"brush" if mode!="feed" else "offering",mode!="feed")
		if mode=="feed": row.second.scale=Vector3.ONE*.29
		var steps:=_prop(self,"ladder")
		steps.position=_land(Vector3(-1.22,0.,.85))
		steps.rotation.x=.16
	pose(.0)


func _person(i: int, role: String, p: Vector3) -> Dictionary:
	var actor:=OmgCrowd.single(i%2,Color(0,0,fmod(.17+i*.381,1.),0))
	if _mist: OmgCrowd.outfit_mist(actor)
	add_child(actor)
	var row:={"who":actor,"role":role,"i":i,"p":_land(p)}
	_rows.append(row)
	return row


func _land(p: Vector3) -> Vector3:
	if not _flat:
		var q:=global_position+p
		p.y=Omg.mod("terrain").height(q.x,q.z)-global_position.y
	return p


func _prop(parent: Node3D,key: String,fest:=true) -> MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=Omg.mod("structures").mesh(("decor_fest_" if fest else "decor_")+key)
	parent.add_child(mesh)
	return mesh


func attend(c: OmgCreature) -> void:
	_patient=c
	_treatment=c.act
	_end=maxf(c.left,.45)
	var feeding:=_treatment=="feed"
	# Erst am Ende der Animation verschwindet der Pfleger wieder. Blick nach +z zum Tier.
	var side:=Vector3(.65,0,-2.61) if feeding else Vector3(.94,0,-.52)
	var rel:=Basis(Vector3.UP,c.yaw)*side*c.size()
	var away:=Vector3(rel.x,0,rel.z).normalized()
	var at:=c.pos+rel+away*(.56 if feeding else .32)
	global_position=Omg.mod("terrain").on(at.x,at.z)
	rotation.y=atan2(-away.x,-away.z)
	var row: Dictionary=_rows[0]
	row.p=Vector3.ZERO
	pose(0.)


func _process(dt: float) -> void:
	if Omg.speed<=.0: return
	_calm=Omg.config.get_value("access/reduced_motion")
	_time+=dt
	if _patient:
		var row: Dictionary=_rows[0]
		if not is_instance_valid(_patient.node):
			queue_free()
			return
		if _patient.act!=_treatment or _patient.phase!="do":
			if _patient.act in ["scare","fight","smash","flee"] and not _calm:
				row.role="flee"
				_time=.0
				_end=2.28
				_patient=null
			else:
				queue_free()
				return
		elif _treatment=="cure" and _time>_end*.56 and row.role=="brush":
			row.role="wash"
			Omg.mod("fx").play("myth_bath",global_position,1.,-9.)
	if _time>_end:
		queue_free()
		return
	if _band and _time>=_sound_at:
		var i:=floori(_time/2.)%3
		Omg.mod("fx").play("myth_"+BANDS[int(_mist)][i],_rows[i].who.global_position,1.,-9.)
		_sound_at+=2.
	var cam:=get_viewport().get_camera_3d()
	var near:=cam and cam.global_position.distance_squared_to(global_position)<180.*180.
	if near!=visible:
		visible=near
	if near and not _calm: pose(_time)


func pose(t: float) -> void:
	for row in _rows:
		var actor: MultiMeshInstance3D=row.who
		var i: int=row.i
		var beat:=sin(t*TAU*1.65+.37*i)
		var pulse:=absf(beat)
		var l:=Vector3(-.25,1.12,.28)
		var r:=Vector3(.25,1.12,.28)
		var mode: String=row.role
		if mode=="circle" and _chorus and t>8.:
			mode="owl" if _mist else "ward"
		var body: Vector3=row.p
		var turn:=.09*beat
		var bow:=.013*sin(t*5.)
		match mode:
			"fiddle","hurdy":
				var crank:=mode=="hurdy"
				var pivot:=Vector3(.027,1.08 if crank else 1.36,.345)
				var axis:=Vector3(-.92,.17,.354).normalized()
				var neck:=Vector3.FORWARD
				var x:=axis.cross(Vector3.UP+Vector3.BACK*(.61 if crank else .3)).normalized()
				var frame:=Basis(x,x.cross(axis),-axis)
				row.prop.transform=Transform3D(frame,pivot)
				l=pivot+axis*(.32+.045*beat)
				if crank:
					r=pivot-axis*.31+Vector3(0,.086*sin(t*10.),.086*cos(t*10.))
				else:
					var direction:=Vector3(.18,-.71,.68).normalized()
					var bridge:=pivot+axis*.075+frame.y*.071
					row.second.position=bridge+direction*.108*beat
					row.second.basis=Basis(direction,neck.cross(direction).normalized(),direction.cross(neck.cross(direction)).normalized())
					r=row.second.position+direction*.275
			"horn","flute":
				var air:=Vector3(-.37,-.26+.09*beat,.88).normalized()
				if mode=="flute": air=Vector3(-.87,-.24+.09*beat,.46).normalized()
				var mouth:=Vector3(0,1.582,.214)
				var side:=Vector3.UP.cross(air).normalized()
				row.prop.transform=Transform3D(Basis(side,air,side.cross(air)),mouth)
				l=mouth+air*(.36+.019*beat)
				r=mouth+air*.164
			"drum":
				row.prop.position=Vector3(0,.804,.362)
				for s in [-1.,1.]:
					var swing: float=.5+.5*beat*s
					var hand:=Vector3(.257*s,1.134+.18*swing,.197)
					var tip:=Vector3(.084*s,1.15+.32*swing,.387)
					var stick: MeshInstance3D=row.left if s<0. else row.right
					stick.position=hand
					stick.look_at(actor.to_global(tip))
					if s<0.: l=hand
					else: r=hand
			"claves":
				l=Vector3(-.091-.145*pulse,1.19,.427)
				r=Vector3(-l.x,1.21,.412)
				row.prop.position=l
				row.second.position=r
				row.prop.rotation=Vector3(.78,-.59,.0)
				row.second.rotation=Vector3(.57,.59,.0)
			"well","circle","owl","ward":
				var a:=i*TAU/8.
				if mode=="well": a+=TAU*3.*t/_end
				elif mode=="circle" or _chorus: a+=.61*(minf(8.,t) if _chorus else t)
				var radius:=2.68 if mode=="well" else 2.26
				body=_land(Vector3(sin(a)*radius,0,cos(a)*radius))
				turn=a+(PI*.5 if mode=="well" else PI)
				if mode in ["circle","well"]:
					body.y+=pulse*.117
					l=Vector3(-.735,1.31+.087*beat,.202)
					r=Vector3(-l.x,l.y,l.z)
					_step(actor,t,i,mode=="well")
				elif mode=="owl":
					l=Vector3(-.093,1.559+.024*beat,.256)
					r=Vector3(.093,l.y,.256)
					bow=.115*beat
				else:
					r=Vector3(.228*sin(t*4.),1.389-.16*cos(t*8.),.34)
					l=Vector3(-.161,1.16,.22)
					bow=.136*pulse
			"wash","feed","brush","flee":
				l=Vector3(-.39,1.017+.04*beat,.117)
				match mode:
					"brush": r=Vector3(.145,1.293+.297*beat,.53)
					"wash":
						l=Vector3(-.134,1.305+.322*beat,.43)
						r=Vector3(.255,1.22+.2*beat,.38)
					"feed": r=Vector3(.176,1.09+.11*beat,.46+.081*pulse)
					"flee":
						body=_land(Vector3(sin(t*3.)*.52,0.,-t*3.1))
						turn=PI+.14*beat
						body.y+=.123*pulse
						l.y+=.387+.22*beat
						r=Vector3(.37,1.68-.24*beat,.21)
						_step(actor,t,0,true)
				var angle:=1.24*pulse if mode=="wash" else .19*beat
				row.prop.rotation.x=angle
				row.prop.position=l-row.prop.basis.y*.479
				row.second.position=r
				if mode!="feed":
					row.second.rotation.x=.92+.32*beat
					row.second.position=r-row.second.basis.z*.24
		actor.set_instance_shader_parameter("rite_l",l)
		actor.set_instance_shader_parameter("rite_r",r)
		actor.transform=Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,bow),body)


func _step(actor: MultiMeshInstance3D,t: float,i: int,running: bool) -> void:
	var data:=actor.multimesh.get_instance_custom_data(0)
	data.r=2.
	data.g=fmod(t*(2.25 if running else 1.65)+i*.5,1.)
	actor.multimesh.set_instance_custom_data(0,data)
