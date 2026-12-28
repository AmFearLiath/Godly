extends Node
## Bildprobe in einer isolierten Partie. Stellt die Figur in der Lichtung auf.
var _hand: OmgModule
var _cam: OmgModule
var _life: OmgModule
var _c: OmgCreature
var _here: Vector3
var _shot := true
var _previous := Vector2.ZERO


func _move(where: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = where
	e.relative = where-_previous
	_hand._unhandled_input(e)
	_previous = where


func _press(on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = _previous
	if on: _hand._unhandled_input(e)
	else: _hand._input(e)


func _key(k: Key, shift := false) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.shift_pressed = shift
	e.pressed = true
	_life.menu._unhandled_input(e)


func _wait(sec: float, title := "") -> void:
	if sec>0.: await get_tree().create_timer(sec).timeout
	if title=="" or not _shot: return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print(title," ",Engine.get_frames_drawn()," ",_hand.bond._mode)
	img.save_png(Omg.data_dir().path_join(title+".png"))


func _view(offset: Vector3, focus: Vector3) -> void:
	_cam.jump(_here,offset.length()*_c.size(),atan2(offset.x,offset.z),.33)
	_cam.node.global_position = _here+offset*_c.size()
	_cam.node.look_at(_here+focus*_c.size())


## Tauscht nur die Darstellung in der isolierten Testpartie aus.
func _ringel() -> void:
	if Omg.args.has("vergleich"):
		_c.age = 20.
		_life.refit(_c)
		_life._show_at(_c,1.)
		_c.node.size = _c.size()
		_c.node.plant_feet()
	var bear := _c.node
	var n := OmgPuppetRingel.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	n.ground = bear.ground
	bear.get_parent().add_child(n)
	n.setup(_c.genome)
	for key in bear.body.bone:
		assert(n.body.bone.get(key)==bear.body.bone[key],key)
	for mesh in [n.body.view.mesh,n.body.fell.mesh]:
		assert(mesh.get_blend_shape_count()==11)
	_c.node = n
	n.global_transform = bear.global_transform
	n.size = _c.size()
	n.plant_feet()
	bear.hide()
	if not Omg.args.has("vergleich"):
		bear.queue_free()
		return
	_hand.enabled = false
	Omg.speed = .0
	_view(Vector3(9.,6.,-11.79)/n.size,Vector3(.0,1.3,.0))
	print("Größe ",n.size," Kameraabstand ",_cam.node.global_position.distance_to(_here))
	await _wait(1.)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var costs := [[],[]]
	for mode in [0,1,1,0,1,0,0,1]:
		bear.visible = mode==0
		n.visible = mode==1
		_c.node = n if mode==1 else bear
		_c.node.plant_feet()
		for i in 125:
			await get_tree().process_frame
			if i>=25: costs[mode].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		if costs[mode].size()==100:
			await _wait(.0,"art"+str(mode))
	for a in costs: a.sort()
	print("GPU-Median ganze Szene bei 16 m in ms, Brumm ",costs[0][200]," Ringel ",costs[1][200])
	_c.node = n
	bear.queue_free()


func _ready() -> void:
	if OS.get_environment("OMG_DATA").is_empty():
		get_tree().quit(2)
		return
	var menu := Omg.mod("shell")
	Omg.args.menu = "1"
	await menu.open()
	var ring := Omg.args.has("ringel") and not Omg.args.has("vergleich")
	await menu.play({"guide":false,"seed":7,"creature_kind":"ringel" if ring else OmgGenome.FIRST})
	_life = Omg.mod("life")
	_hand = Omg.mod("hand")
	_cam = Omg.mod("camera")
	var sky := Omg.mod("sky")
	sky.frozen = true
	sky.hour = 10.1
	await _wait(2.4)
	_shot = not Omg.args.has("movie")
	var guide := Omg.mod("advisors")
	guide.set_process(false)
	for actor in guide.figures.values(): actor.hide()
	Omg.mod("hud").shown = Omg.args.has("hud")
	_cam.set_process(false)
	_cam.set_process_unhandled_input(false)
	_hand.set_process_unhandled_input(false)
	_hand.set_process_input(false)
	_c = _life.list.values()[0]
	var ground := Omg.mod("terrain")
	var town: Vector3 = ground.place("village")
	_here = ground.on(town.x+95.,town.z+50.)
	_c.pos = _here
	_c.was = _here
	_c.yaw = 0.
	_c.yaw_was = 0.
	_c.phase = "think"
	_c.pause = 45.
	_c.act = ""
	_c.speed = 0.
	_view(Vector3(3.96,3.54,-6.8),Vector3(0,1.71,-.81))
	Omg.mod("discovery").reveal(_here,120.)
	if Omg.args.has("tone"):
		print(Omg.tools.run("alignment "+str(Omg.args.tone)))
		await _wait(5.)
	await _wait(.9)
	_c.node.plant_feet()
	if Omg.args.has("calm"): Omg.config.set_value("access/reduced_motion",true)
	if Omg.args.has("ringel"):
		if Omg.args.has("vergleich"):
			await _ringel()
			await menu.quit()
			return
		assert(_c.genome.kind=="ringel" and _c.node is OmgPuppetRingel)
		print("Spielstart ",_c.genome.kind)
		_view(Vector3(4.59,2.38,-6.14),Vector3(0,1.62,-.06))
		await _wait(1.13,"ringel")
	if Omg.args.has("study"):
		await _study()
		await menu.quit()
		return
	if Omg.args.has("pasture"):
		await _pasture()
		await menu.quit()
		return
	if Omg.args.has("angles"):
		Omg.speed = 0.
		var count := 0
		for i in 8:
			var a := i*TAU/8.
			_view(Vector3(sin(a)*7.,3.4,cos(a)*7.),Vector3.UP*1.6)
			await _wait(.18)
			for key in ["hip","chest","head"]:
				var joint: Transform3D = _hand.bond._joint(_c,key)
				_move(_cam.node.unproject_position(joint.origin))
				await _wait(.12)
				if _hand.target.get("type")=="creature": count += 1
				else: print("Daneben ",i," ",key," ",_hand.target.get("type")," ",_c.node.to_local(joint.origin))
		print("Treffer aus acht Richtungen ",count,"/24")
		await menu.quit()
		return
	if Omg.args.has("nursery"):
		await _nursery()
		await menu.quit()
		return
	if Omg.args.has("supper") or Omg.args.has("pelt"):
		await _supper()
		await menu.quit()
		return
	if Omg.args.has("figure"):
		_hand.enabled = false
		Omg.speed = 0.
		_view(Vector3(5.15,2.48,-4.76),Vector3(.0,1.53,-.09))
		for pair in [Vector2.ZERO,Vector2(1.,.0),Vector2(-1.,.0),Vector2(.0,1.),Vector2(.8,1.)]:
			_c.fat = pair.x
			_c.might = pair.y
			_c.node._set = false
			_c.node.build(pair.x,pair.y)
			_c.node.plant_feet()
			var a = _c.node.acting
			a._idle_time = .57 if pair==Vector2(0,1) else .0
			a._idle_index = 0
			await _wait(.66,"build"+str(roundi(pair.x*10))+"_"+str(roundi(pair.y*10)))
			if pair==Vector2(0,1): print("Kraftprobe ",_c.node._flex)
		await menu.quit()
		return
	if Omg.args.has("faces"):
		_hand.enabled = false
		Omg.speed = 0.
		_view(Vector3(1.09,2.72,-4.21),Vector3(0,2.23,-1.57))
		var a = _c.node.acting
		for i in 5:
			if i==3: _view(Vector3(-4.75,2.47,-2.61),Vector3(0,1.58,-1.23))
			if i==4: _view(Vector3(1.44,2.42,-5.27),Vector3(0,1.94,-1.61))
			a._idle_time = 3.32 if i!=2 else 3.75
			a._idle_index = i
			await _wait(.39 if i==3 else .23,"habit"+str(i))
		_view(Vector3(4.,2.8,-5.7),Vector3(0.,1.4,-1.1))
		_c.act = "hunt"
		_c.phase = "do"
		_c.left = .49
		_c.goal = {"kind":"deer","pos":_here+Vector3.FORWARD*4.,"ref":0}
		await _wait(.61,"leap")
		Omg.events.send("kill",{"kind":"doe","by":"creature","pos":_here+Vector3.FORWARD*3.})
		_c.phase = "think"
		_c.act = ""
		Omg.speed = 1.
		await _wait(.86,"prey")
	elif Omg.args.has("cargo"):
		_hand.enabled = false
		Omg.speed = 0.
		_view(Vector3(6.,3.55,-8.),Vector3(.32,1.5,-.77))
		for spec in [["rock_s",.69],["rock_m",.79],["oak",.73]]:
			var cargo: OmgThing = Omg.mod("things").make("plant",{"kind":spec[0],"size":spec[1],"burn":.0},Transform3D(Basis.IDENTITY,_here))
			cargo.freeze = true
			_c.load_ = cargo
			for i in 33:
				await get_tree().process_frame
				cargo.global_position = _c.node.carry
			await _wait(.0,spec[0])
			print(spec[0]," Last ",_c.node.acting.radius," Arm ",_c.node.acting.arm)
			_c.load_ = null
			cargo.queue_free()
		Omg.speed = 1.
	elif Omg.args.has("remote"):
		await _remote()
	elif Omg.args.has("lift"):
		_view(Vector3(5.2,5.1,-9.),Vector3(0,3.54,-.54))
		_move(_cam.node.unproject_position(_here))
		await _wait(.55)
		Omg.actions.request("creature_lift",{"id":_c.id})
		await _wait(1.44,"lift")
		if _c.phase!="held" or _c.air<1.: push_error("Hochheben fehlgeschlagen")
		Omg.actions.request("creature_drop",{"v":Vector3.ZERO,"view":_cam.dist})
		await _wait(1.1,"land")
		if _c.held!=0 or _c.air>.05: push_error("Absetzen fehlgeschlagen")
	elif Omg.args.has("acts"):
		_hand.enabled = false
		Omg.speed = 0.
		var selected := ["chase","eat_gift","drink","sleep","dance","fight","comfort","build","plant","douse","spell_fire","spell_nature","spell_storm","spell_water"]
		for act in (OmgMind.acts.keys() if Omg.args.has("all") else selected):
			_c.act = act
			_c.phase = "do"
			_c.left = 1.5
			_c.goal = {"kind":"self","pos":_here,"ref":0}
			await _wait(.49 if act=="fight" else 1.05,act if act in selected else "")
			if _c.node.acting.act!=act or not _c.node.carry.is_finite(): push_error("Haltung fehlt für "+act)
		print("Haltungen ",OmgMind.acts.size() if Omg.args.has("all") else selected.size())
		Omg.speed = 1.
	else:
		await _gestures()
	await menu.quit()


## Eine zweite Hand vor Ort mit zwei aufeinanderfolgenden Netzposen stellen.
func _remote() -> void:
	var net := Omg.mod("net")
	var touch := Omg.mod("touch")
	_hand.enabled = false
	_view(Vector3(4.2,5.1,-11.2),Vector3(-2.2,1.26,-1.7))
	var who := 441
	var h: Object = touch.hand(who)
	h.live = _here + Vector3(-5.,0,-2.)
	h.spot = h.live
	h.active = true
	var basis := Basis(Vector3.UP,_cam._yaw+.91)*Basis(Vector3.RIGHT,-.45)*Basis(Vector3.BACK,-.42)
	h.look = [Transform3D(basis,h.live+Vector3.UP*2.7),"grab"]
	Omg.speed = 0.
	if not _life.leash.take(_c.id,who): push_error("Zweite Hand fehlt")
	net._draw_hands(1.)
	await _wait(.5)
	h.look[0].origin += Vector3(-2.1,1.0,0.)
	net._draw_hands(.022)
	await _wait(.2,"remote")
	var view: Node3D = net._views[who]
	var held: Vector3 = view.global_transform*preload("res://modules/fx/lead.gd").GRIP
	if not _life.tethers._ropes.has(_c.id) or not held.is_equal_approx(_life.tethers._palm(_c.lead)):
		push_error("Leine nicht in der angezeigten Hand")
	print("Abstand zum nächsten Paket ",view.global_position.distance_to(h.look[0].origin))
	_life.leash.off(_c)
	touch.leave(who)
	net._draw_hands(.05)
	Omg.speed = 1.


func _gestures() -> void:
	var face: Vector2 = _cam.node.unproject_position(_here+Vector3(0,2.29,-1.59)*_c.size())
	if _c.node is OmgPuppetRingel:
		face = _cam.node.unproject_position(_hand.bond._joint(_c,"head")*Vector3(0,-.14,-.33))
		print("Kopf ",_hand.bond._joint(_c,"head").origin," Ziel ",face)
	var reach := get_viewport().get_visible_rect().size.x*.056
	_move(face)
	await _wait(.66,"before")
	print("Treffer ",_hand.target.get("type"),", Hand ",_hand.enabled)
	if _hand.target.get("type")!="creature":
		push_error("Kreatur nicht unter dem Zeiger")
		return
	print("Anfang ",Engine.get_frames_drawn())
	print("Ziel am Druck ",_hand.target.get("type"),", Position ",_hand._mouse,", Kopf ",face," Tier ",_c.pos," Kamera ",_cam.node.position)
	_press(true)
	for i in 80:
		_move(face+Vector2(sin(i*.125),sin(i*.233)*.42)*reach*smoothstep(0.,13.,i))
		await get_tree().process_frame
		if i in [17,39,55]:
			if _hand.bond._mode!="pet": push_error("Langsames Streichen falsch erkannt")
			await _wait(.0,"rub"+str(i))
	_press(false)
	await _wait(.49,"happy")
	_move(face)
	await _wait(.34)
	print("Ziel am Druck ",_hand.target.get("type"),", Position ",_hand._mouse,", Kopf ",face," Tier ",_c.pos," Kamera ",_cam.node.position)
	_press(true)
	_move(face+Vector2.RIGHT*reach*2.7)
	_press(false)
	if _hand.bond._mode!="slap": push_error("Schneller Wisch nicht erkannt")
	await _wait(.076,"wind")
	await _wait(.073,"impact")
	await _wait(.141,"flinch")
	await _wait(.43,"shy")
	await _wait(.93)
	_move(face)
	await _wait(.22)
	_key(KEY_T)
	await _wait(1.1,"menu")
	if Omg.args.has("calm"):
		for button in _life.menu._list.get_children():
			if button is Button and button.text==OmgLoc.t("life.orders.lead"):
				button.pressed.emit()
				break
		if _hand.bond.leading!=_c.id: push_error("Anleinen im Menü fehlgeschlagen")
		_key(KEY_K)
		if _hand.bond.leading!=0: push_error("Ableinen fehlgeschlagen")
	else:
		_life.menu.close()
	_key(KEY_K)
	await _wait(.25,"collar")
	_view(Vector3(4.2,5.1,-11.2),Vector3(-2.2,1.26,-1.7))
	var to := _here+Vector3(-6.43,0,-3.39)*_c.size()
	_move(_cam.node.unproject_position(to))
	await _wait(.51,"held")
	await _wait(.8,"lead")
	print("Ziel ",_hand.spot," Hover ",get_viewport().gui_get_hovered_control()," Zeit ",_hand.bond._lead_age)
	if _hand.bond.leading!=_c.id or _c.pos.distance_to(_here)<.1: push_error("Führen fehlgeschlagen")
	print("Leine ",_hand.bond.leading,", Tat ",_c.act,", Strecke ",_c.pos.distance_to(_here))
	if Omg.args.has("post"):
		_move(_cam.node.unproject_position(to+Vector3(-1.32,0,-1.58)))
		await _wait(.23)
		_key(KEY_K,true)
		await _wait(.14,"stake_in")
		await _wait(.64,"tied")
		_move(_cam.node.unproject_position(to+Vector3(-1.79,0,2.1)))
		await _wait(.5,"ring")
		if not _c.lead.get("tied",false): push_error("Anbinden fehlgeschlagen")
		Omg.actions.request("leash_off",{"id":_c.id})
		await _wait(.12,"stake_out")
		await _wait(.54,"free")
		if not _c.lead.is_empty() or not _life.tethers._ropes.is_empty(): push_error("Pflock blieb stehen")
		# Für den nächsten Auftrag eine freie Stelle neben dem Tier wählen.
		_view(Vector3(-3.2,5.1,-13.7),Vector3(-6.47,1.24,-3.3))
		to = Omg.mod("terrain").on(_here.x-10.31*_c.size(),_here.z-3.78*_c.size())
		_move(_cam.node.unproject_position(to))
		_hand.bond.toggle(_c.id)
		await _wait(.72)
	_life.menu.open({"at":to,"type":"ground","id":0},_previous)
	for button in _life.menu._list.get_children():
		if button is Button and button.text==OmgLoc.t("life.order.guard"):
			button.pressed.emit()
			break
	await _wait(.31,"point")
	await _wait(.52,"look")
	await _wait(.71,"after")
	if _hand.bond.leading!=0 or _c.orders.is_empty(): push_error("Auftrag fehlgeschlagen")
	print("Abschluss ",Engine.get_frames_drawn(),", Leine ",_hand.bond.leading,", Aufträge ",_c.orders.size())


## Beide Schalen laufen durch den Brutpfad. Danach nur den Bildtakt anhalten,
## damit die drei Begegnungen für die Fotos reproduzierbar bleiben.
func _nursery() -> void:
	Omg.speed = 0.
	_hand.enabled = false
	_c.node.hide()
	var eggs := []
	var at := _here
	for i in 2:
		var g := OmgGenome.wild(OmgRng.new(37+i),["brumm","ringel"][i])
		var t: OmgThing = _life.lay(g,at+Vector3((i-.5)*2.21,0,0))
		t.freeze = true
		t.position.y -= .19
		eggs.append(t)
	_cam.node.global_position = at+Vector3(.0,1.67,-5.24)
	_cam.node.look_at(at+Vector3.UP*.87)
	await _wait(.91,"eggs")
	for t in eggs: t.data.warm = .964
	await _wait(.61,"crack")
	for t in eggs: t.data.warm = 1.
	var n: int = _life.list.size()
	_cam.node.global_position = at+Vector3(.0,2.1,-6.)
	_cam.node.look_at(at+Vector3.UP*1.)
	_life._brood()
	assert(_life.list.size()==n+2)
	var young: Array = _life.list.values().slice(n)
	for c: OmgCreature in young:
		c.yaw = .25 if c.genome.kind=="ringel" else -.23
		c.yaw_was = c.yaw
		_life._show_at(c,1.)
		c.node.plant_feet()
	await _wait(.26,"pop")
	await _wait(1.48,"young")
	_c.pos += Vector3.RIGHT*42.
	_c.was = _c.pos
	var b: OmgCreature = young[0]
	var r: OmgCreature = young[1]
	for age in [.11,2.,5.]:
		var scale0: float = .0
		for c: OmgCreature in young:
			c.age = age
			_life.refit(c)
			scale0 += c.size()*.5
		for c: OmgCreature in young:
			c.pos = at+Vector3((-1.925 if c==b else 1.925)*scale0,0.,0.)
			c.was = c.pos
			c.yaw = -1.15 if c==b else 1.12
			c.yaw_was = c.yaw
			_life._show_at(c,1.)
			c.node.plant_feet()
		_cam.node.global_position = at+Vector3(.0,2.5,-8.4)*scale0
		_cam.node.look_at(at+Vector3.UP*1.41*scale0)
		await _wait(.62,"size"+str(int(age)))
		assert(b.node.acting._peer.is_finite())
		if age<1.:
			_life.set_process(false)
			for i in 3:
				for c: OmgCreature in young: c.node.acting._shared = i*4.4+.41
				await _wait(.67,["play","spar","wash"][i])
			_life.set_process(true)
			for c: OmgCreature in young:
				c.phase = "do"
				c.act = "sleep"
				c.left = 40.
				c.goal = {"kind":"self","pos":c.pos,"ref":0}
			await _wait(1.1,"nap")
			for c: OmgCreature in young:
				c.phase = "think"
				c.act = ""
		print("Alter ",age," Kopf ",b.node.body.skeleton.get_bone_pose_scale(b.node.body.bone.head)," Bein ",b.node._leg_length)

func _pasture() -> void:
	Omg.speed = .0
	_hand.enabled = false
	var ground := Omg.mod("terrain")
	var origin := _here
	_c.age = .19
	_c.pos = origin+Vector3(-1.88,0,1.05)
	_c.was = _c.pos
	_life.refit(_c)
	_life._show_at(_c,1.)
	_c.node.plant_feet()
	var list := []
	for kind in ["cow","sheep","dog","cat"]:
		var pen := preload("res://modules/fx/fauna.gd").new()
		add_child(pen)
		pen.setup(kind,3)
		list.append(pen)
		var d: Vector2 = {"cow":Vector2(.42,.34),"sheep":Vector2(1.6,-1.23),"dog":Vector2(3.21,-.44),"cat":Vector2(2.68,-1.28)}[kind]
		for i in 3:
			var p: Vector3 = ground.on(origin.x+d.x-i*3.47,origin.z+d.y+3.46*i)
			var xf := Transform3D(Basis(Vector3.UP,.97-i*.71).scaled(Vector3.ONE*(1.-.18*i)),p)
			pen.pose(i,xf,0 if i==0 else 3,i*.13)
		pen.multimesh.visible_instance_count = 3
	for item in [["pasture6",6.,.12],["pasture28",28.,.39],["calf",3.42,.51],["lamb",2.4,.15],["pets",2.63,-.43]]:
		var target := origin+Vector3(0,.94,0)
		if item[0]=="lamb": target = list[1].multimesh.get_instance_transform(0).origin+Vector3.UP*.47
		if item[0]=="pets": target = list[2].multimesh.get_instance_transform(0).origin+Vector3(.0,.32,-.49)
		if item[0]=="calf": target = list[0].multimesh.get_instance_transform(0).origin+Vector3.UP*.96
		var offset := Vector3(sin(item[2]),.24 if item[1]<10. else .71,-cos(item[2])).normalized()
		_cam.node.global_position = target+offset*item[1]
		_cam.node.look_at(target)
		await _wait(.75,item[0])
	var cow: Object = list[0]
	cow.pose(0,cow.multimesh.get_instance_transform(0),3,.25,.0)
	_cam.node.global_position = origin+Vector3(-.2,1.5,-4.)
	_cam.node.look_at(origin+Vector3.UP*.67)
	await _wait(.8,"grazing")


func _study() -> void:
	Omg.speed = .0
	_hand.enabled = false
	_c.age = 4.
	_life.refit(_c)
	_life._show_at(_c,1.)
	_c.node.plant_feet()
	var fruit: OmgThing = Omg.mod("things").make("plant",{"kind":"rock_s","size":.332,"burn":.0},Transform3D(Basis.IDENTITY,_here))
	fruit.freeze = true
	fruit.hide()
	_c.load_ = fruit
	var cut := preload("res://modules/fx/chisel.gd").new()
	cut.bead(Vector3.ZERO,Vector3(.106,.098,.107),Color("f64b09"))
	cut.curve([Vector3.UP*.062,Vector3(.018,.138,0)],[.012,.007],Color("602f11"))
	cut.bead(Vector3(.047,.112,0),Vector3(.049,.021,.027),Color("7eab36"),.59)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	var apple := cut.mount(self,mat)
	apple.scale = Vector3.ONE*_c.size()
	_cam.node.fov = 34.
	_view(Vector3(6.46,2.04,-6.76),Vector3(.63,1.97,.436))
	for i in 117:
		await get_tree().process_frame
		apple.global_position = _c.node.carry
		_c.node.look_at_ = apple.global_position
		if i==32: print("Apfel ",_c.node.to_local(apple.global_position))
		if i==54: await _wait(.0,"study")
		if i==55: _view(Vector3(1.34,2.94,-3.49),Vector3(.29,2.88,-.471))
		if i==92: await _wait(.0,"smirk")
		if i==93: _view(Vector3(4.,2.15,-6.),Vector3(.0,1.86,.284))
	await _wait(.0,"turn")
	_c.load_ = null
	fruit.queue_free()


func _supper() -> void:
	Omg.speed = .0
	_hand.enabled = false
	var ground := Omg.mod("terrain")
	var best := INF
	var hub := _here
	for i in 152:
		var site: Vector3 = ground.on(hub.x+sin(2.4*i)*i*.732,hub.z+cos(2.4*i)*i*.732)
		if site.y<5. or not Omg.mod("structures").near(site,17.).is_empty(): continue
		var slope := .0
		for x in [-12.,-8.,0.,8.,12.]:
			for z in [-9.,-4.,3.]:
				slope = maxf(slope,absf(ground.height(site.x+x,site.z+z)-site.y))
		if slope<best:
			best = slope
			_here = site
	Omg.mod("discovery").reveal(_here,410.)
	_c.pos = _here
	_c.was = _here
	_c.age = 2.8 if Omg.args.has("pelt") else 6.
	_life.refit(_c)
	_life._show_at(_c,1.)
	_c.node.plant_feet()
	if Omg.args.has("quirks"):
		await _quirks()
		return
	if Omg.args.has("pelt"):
		await _pelt()
		return
	_view(Vector3(4.,3.,-7.),Vector3(0,1.56,-.83))
	for action in ["ask_meal","eat_tree","eat_cattle"]:
		_c.goal = {"kind":"self","pos":_here,"ref":0}
		_c.act = action
		_c.phase = "do"
		_c.left = float(OmgMind.acts[action].time)
		await _wait(1.46,action)
		if action=="eat_tree": await _wait(1.99,"pick")
		if action=="eat_cattle":
			await _wait(1.39)
			_c.node.acting.satisfied(action)
			_c.phase = "think"
			await _wait(.44,"bell")
	_c.phase = "carry"
	_c.act = "heave"
	_c.goal = {"kind":"tree","home":true,"pos":_here+Vector3.RIGHT*18.,"ref":-1}
	_view(Vector3(4.,3.8,-9.),Vector3(0,2.16,-.58))
	for spec in [["rock_m",.98],["oak",.79]]:
		var obj: OmgThing = Omg.mod("things").make("plant",{"kind":spec[0],"size":spec[1],"burn":.0},Transform3D(Basis.IDENTITY,_here))
		obj.freeze = true
		_c.load_ = obj
		for i in 158:
			await get_tree().process_frame
			obj.global_position = _c.node.carry
		await _wait(.24,spec[0])
		assert(_c.node.acting.press>.99 and _c.node._props._load)
		var skull: Vector3 = _c.node.body.skeleton.get_bone_global_pose(_c.node.body.bone.head).origin
		var lift: float = _c.node.to_local(_c.node._props._load.global_position).y-skull.y
		print("Abstand zum Kopf ",lift)
		assert(lift>.72)
		_c.load_ = null
		obj.queue_free()
		await _wait(.21)
	_c.phase = "think"
	_c.act = ""
	_c.node.hide()
	for i in 3:
		var n: OmgPuppet = OmgPuppetRingel.new() if _c.genome.kind=="ringel" else OmgPuppet.new()
		n.ground = _c.node.ground
		add_child(n)
		n.setup(_c.genome)
		n.size = 2.
		n.acting.age = 6.
		n.global_transform = Transform3D(Basis(Vector3.UP,-.48).scaled(Vector3.ONE*2.),_here+Vector3.RIGHT*(1-i)*10.)
		n.position.y = n.ground.call(n.position.x,n.position.z)
		n.plant_feet()
		n.build([-1.,1.,.0][i],1. if i==2 else .0)
		n.detail(30.)
	_cam.node.fov = 46.
	_cam.node.global_position = _here+Vector3(0,6.,-sqrt(864.))
	_cam.node.look_at(_here+Vector3.UP*2.7)
	await _wait(1.73,"trio")


func _pelt() -> void:
	var sky := Omg.mod("sky")
	sky.hour = 11.6
	sky.set_weather("clear",true)
	var shade := MeshInstance3D.new()
	shade.mesh = BoxMesh.new()
	shade.scale = Vector3(15,1,16)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shade)
	await _wait(.56)
	shade.global_position = _here+sky.sun_dir*16.
	var target := _here+Vector3(0,2.09,-1.16)*_c.size()
	_c.phase = "go"
	_c.goal = {"kind":"place","pos":_here+Vector3(2.,.57,-13.),"ref":0}
	_life.set_process(false)
	_c.node.pose = "stand"
	_c.node.look_at_ = target+Vector3(2.,0,-14.)
	_c.node.acting.act = "study"
	print("Größe ",_c.size())
	_cam.node.fov = 52.
	for deep in [false,true]:
		shade.visible = deep
		for tone in [0,1,-1]:
			Omg.mod("alignment").set_look(float(tone),true)
			for d in [10,30]:
				_cam.node.global_position = target+Vector3(.357,.16,-1.).normalized()*d
				_cam.node.look_at(target)
				_c.node.detail(d)
				await _wait(.82,("shade" if deep else "sun")+str(tone)+"_"+str(d))
	shade.hide()
	sky.hour = 23.2
	for tone in [-1,1]:
		Omg.mod("alignment").set_look(float(tone),true)
		_cam.node.global_position = target+Vector3(2.2,1.27,-9.)
		_cam.node.look_at(target+Vector3.UP*.43)
		await _wait(.84,"night"+str(tone))

func _quirks() -> void:
	_view(Vector3(4.,3.,-7.),Vector3(0,1.56,-.83))
	var actor:=_c.node
	_life.set_process(false)
	if Omg.args.has("traits"):
		_c.phase="do"
		_c.speed=.0
		_c.soul.friends["p13"]=[.79,"Test"]
		_c.goal={"kind":"person","ref":13,"pos":_here-Vector3.BACK*2.}
		for pair in [["greet","greet_friend"],["stash","hide"],["cower","startle"],["bathe","fuss"],["bathe","bathe"],["rest","refuse"]]:
			_c.act=pair[0]
			_c.left=2.24
			_c.soul.dread.water=.87 if pair[1]=="fuss" else .0
			actor.acting._again=.0
			if pair[1]=="refuse":
				Omg.events.send("order_refused",{"id":_c.id,"kind":"go","why":"stubborn"})
			actor.acting.sample(_c)
			await _wait(.82,pair[1])
			assert(actor.acting.act==pair[1],str(pair))
		_life.set_process(true)
		return
	for action in actor.acting.QUIRKS:
		actor.acting._again=.0
		actor.acting.act=action
		actor.acting._left=1.94
		await _wait(1.37 if action in ["sulk","hide","refuse","startle","greet_friend"] else .83,action)
		assert(actor.acting.story>.05 and actor.acting.act==action,action)
		assert(actor.carry.is_finite())
	_life.set_process(true)
