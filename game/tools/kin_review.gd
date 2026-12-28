extends RefCounted
## Familienporträts mit demselben Erbgut. Nur in world_review mit eigenem Datenspeicher.
var host: Node
var life: OmgModule
var cam: OmgModule
var ground: OmgModule
var mid: Vector3
var rng:= OmgRng.new(37)


func run(scene: Node, town: Vector3) -> void:
	host=scene
	life=Omg.mod("life")
	cam=Omg.mod("camera")
	ground=Omg.mod("terrain")
	cam.set_process(false)
	if Omg.args.has("still"): Omg.config.set_value("access/reduced_motion",true)
	Omg.mod("hud").shown=false
	Omg.mod("hand").enabled=false
	var guide:=Omg.mod("advisors")
	guide.set_process(false)
	for actor in guide.figures.values(): actor.hide()
	Omg.speed=0.
	mid=Omg.mod("settlement")._flat(town,58.,82.,9.)
	Omg.mod("discovery").reveal(mid,300.)
	var flora:=Omg.mod("flora")
	for id in flora.around(mid,17.): flora.take(id)
	if Omg.args.has("depart"):
		await _farewell()
		return
	for kind in [OmgGenome.FIRST,"ringel"]:
		await _family(kind)
	if Omg.args.has("film"): await _farewell()


func _place(c: OmgCreature,p: Vector3, yaw:=0.) -> void:
	c.pos=ground.on(p.x,p.z)
	c.was=c.pos
	c.yaw=yaw
	c.yaw_was=yaw
	c.speed=0.
	c.phase="think"
	c.act=""
	c.goal={}
	life.refit(c)
	life._show_at(c,1.)
	c.node.plant_feet()


func _family(kind: String) -> void:
	var g:=OmgGenome.wild(rng,kind)
	var a: OmgCreature=life.create(g,mid,{"age":2.4})
	var b: OmgCreature=life.create(g,mid,{"age":.18,"mother":a.id})
	var s:=a.size()
	for stage in ["cub","prime","elder"]:
		if Omg.args.has("zoom") and stage!="elder": continue
		if Omg.args.has("film"): print("Schnitt ",kind,stage," ",Engine.get_frames_drawn())
		var actor:=b if stage=="cub" else a
		_place(a if actor==b else b,mid+Vector3.RIGHT*45.)
		_place(actor,mid)
		actor.lived=OmgKin.span(actor) if stage=="elder" else 1.
		host._close(cam,mid,Vector3(3.48,2.93,-6.8)*actor.size(),actor.size()*1.66)
		if stage=="elder":
			await host.get_tree().create_timer(.47).timeout
			var actor_body:=actor.node.body
			var head:=actor_body.to_global(actor_body.skeleton.get_bone_global_pose(actor_body.bone.head).origin)
			host._close(cam,head,Vector3(1.52,.244,-3.39)*actor.size(),-.047*actor.size())
			assert(actor.node._elder != null and actor.node._elder.visible)
			await host._photo(kind+"face",.67)
			host._close(cam,mid,Vector3(3.48,2.93,-6.8)*actor.size(),actor.size()*1.66)
		await host._photo(kind+stage,1.08)
	_place(a,mid)
	a.lived=1.
	_place(b,mid+Vector3.FORWARD*1.7*(s+b.size()),PI)
	var center:=mid+Vector3.FORWARD*s*1.35
	host._close(cam,center,Vector3(5.93,2.7,-1.69)*s,1.27*s)
	for row in [["nurse","cradle",5.,1.93],["coach","teach",6.,1.04],["recover","weary",15.,1.79],["vigil","vigil",10.,2.2],["limp","limp",1.,.91],["trail","trail",3.,2.22]]:
		if Omg.args.has("zoom") and row[0]!="vigil": continue
		if Omg.args.has("film"): print("Schnitt ",kind,row[1]," ",Engine.get_frames_drawn())
		var who:=b if row[0]=="trail" else a
		var other:=a if who==b else b
		if row[0]=="vigil":
			_place(b,mid+Vector3(.32,0,-2.35)*s,PI*.42)
			b.phase="do"
			b.act="recover"
			b.goal={"kind":"self","pos":b.pos,"ref":0}
		if row[0]=="limp":
			_place(b,mid+Vector3.RIGHT*42.)
			_place(a,mid+Vector3.BACK*s)
			host._close(cam,mid,Vector3(4.44,2.24,-3.04)*s,s*1.27)
		if row[0]=="trail":
			_place(a,mid+Vector3(0,0,4.7)*s,PI)
			_place(b,mid+Vector3.FORWARD*4.44*b.size(),PI)
			host._close(cam,mid,Vector3(-6.19,2.39,4.05)*b.size(),b.size()*1.41)
		who.phase="go" if row[0] in ["trail","limp"] else "do"
		who.act=row[0]
		who.left=row[2]
		who.goal={"kind":"creature","ref":other.id,"pos":other.pos}
		if who.phase=="go":
			var walk:=_walk.bind(who,who.pos,mid,row[3])
			host.create_tween().tween_method(walk,0.,1.,row[3])
			if row[0]=="trail":
				await host._photo(kind+"trip",1.33)
				await host._photo(kind+row[1],row[3]-1.33)
			else:
				await host._photo(kind+row[1],row[3])
		else:
			await host._photo(kind+row[1],row[3])
		assert(who.node.acting.act==row[1])
		if row[0]=="nurse":
			await host._photo(kind+"wipe",1.94)
		if Omg.args.has("film"):
			if row[0]=="coach": await host.get_tree().create_timer(4.9).timeout
			if row[0]=="nurse": await host.get_tree().create_timer(1.05).timeout
	life.remove(a)
	life.remove(b)


func _walk(t: float, c: OmgCreature, a: Vector3, b: Vector3, duration: float) -> void:
	var p:=a.lerp(b,t)
	c.pos=ground.on(p.x,p.z)
	c.was=c.pos
	c.speed=a.distance_to(b)/duration


func _farewell() -> void:
	var c: OmgCreature=life.own()
	if Omg.args.has("ape"):
		_place(c,mid+Vector3.RIGHT*44.)
		c=life.create(OmgGenome.wild(rng,"ringel"),mid,{"age":2.4})
	_place(c,mid)
	c.lived=OmgKin.span(c)
	c.mind.moral=float(Omg.args.get("depart","1"))
	if Omg.args.has("film"): print("Schnitt Abschied ",Engine.get_frames_drawn())
	host._close(cam,mid,Vector3(4.5,3.98,-4.32)*c.size(),1.42*c.size())
	await host._photo("before",1.3)
	life.kin.depart(c,"age")
	assert(Omg.mod("fx")._motif.playing)
	for row in [["resting",2.4],["light",2.1],["sprout",2.],["tree",4.9]]:
		if row[0]=="tree": host._close(cam,mid,Vector3(1.56,1.72,-4.35),1.15)
		await host._photo(row[0],row[1]/(1.85 if Omg.args.has("still") else 1.0))
	if Omg.args.has("film"): print("Schnitt Ende ",Engine.get_frames_drawn())
	var flora:=Omg.mod("flora")
	var near: PackedInt32Array=flora.around(mid,.21)
	assert(near.size()==1)
	var id:=near[0]
	var saved: Dictionary=flora.save_state()
	var fx:=Omg.mod("fx")
	assert(fx._grove.get_child_count()==0)
	assert(fx.heritage.has(c.id))
	flora.take(id)
	flora.load_state(saved)
	fx._grove._restore()
	assert(flora._single[id][0].material_override != null)
	flora.size[id]=flora.full[id]
	flora._refresh(id)
	host._close(cam,mid,Vector3(3.12,4.59,-11.4),3.29)
	await host._photo("mature",.71)
	host._close(cam,mid,Vector3(.34,2.38,-4.03),2.02)
	await host._photo("paw",.68)
	flora.take(id)
	assert(not flora._single[id][0].visible)
	print("Grabbaum nachgeladen, ausgewachsen und gefällt")
