extends Node
## Gleicher Kamerapfad für Vergleichsaufnahmen, nur mit Testdaten ausführen.
func _ready() -> void:
	if OS.get_environment("OMG_DATA").is_empty():
		get_tree().quit(2)
		return
	var menu := Omg.mod("shell")
	Omg.args.menu = "1"
	await menu.open()
	await menu.play({"guide":false, "seed":7})
	var sky := Omg.mod("sky")
	var cam := Omg.mod("camera")
	var ground := Omg.mod("terrain")
	var hud := Omg.mod("hud")
	var magic := Omg.mod("miracles")
	sky.frozen = true
	await get_tree().create_timer(3.5).timeout
	var town: Vector3 = ground.place("village")
	hud.shown = false
	sky.hour = 10.1
	var guide := Omg.mod("advisors")
	guide.set_process(false)
	for actor in guide.figures.values(): actor.hide()
	var map := Omg.mod("discovery")
	map.reveal(town,490.)
	cam.set_process(false)
	Omg.mod("hand").enabled = false
	var spot: Vector3 = ground.on(town.x+95.,town.z+50.)
	if Omg.args.has("lodge"):
		var number: int = Omg.mod("works").place("lodge",Omg.mod("settlement").towns[0])
		if number==0:
			push_error("Kein Bauplatz für die Jagdhütte")
			await menu.quit()
			return
		var b: Object = Omg.mod("structures").list[number]
		cam.jump(b.at.origin,14.,.1,.35)
		for edge in [0,-1,1]:
			cam.node.global_position = b.at*Vector3(3.2 if edge==0 else edge*4.8,4.87 if edge==0 else 1.81,14.4 if edge==0 else 6.8)
			cam.node.look_at(b.at*Vector3(edge*4.7,2.1 if edge==0 else 1.37,.64))
			await _photo("lodge"+str(edge),1.2)
		cam.node.global_position = b.at*Vector3(.38,2.1,4.96)
		cam.node.look_at(b.at*Vector3(0,2.67,2.14))
		await _photo("trophy")
		if Omg.args.has("throw"):
			_close(cam,spot,Vector3(2.84,1.48,2.57),1.1)
			Omg.speed = 0.
			var actor := OmgCrowd.single(0,Color(.0,.11,.21,9.))
			add_child(actor)
			actor.global_position = spot
			await _photo("walk")
			actor.multimesh.set_instance_custom_data(0,Color(20.,.11,.21,9.))
			var view: Node3D = Omg.mod("wild")._view
			Omg.events.send("spear",{"from":spot+Vector3.UP*1.5,"to":spot+Vector3(.0,.73,15.),"hit":true})
			view.set_process(false)
			for sec in [.23,.356,.435,.46,.54,.79,1.29]:
				view._spears[-1][3] = sec-.45
				view._fly(.0)
				if view._spears[-1][0].visible!=(sec>=.45):
					push_error("Abwurfzeit und Flug stimmen nicht überein")
				await _photo("wurf"+str(roundi(sec*100)),.24)
			view.set_process(true)
		await menu.quit()
		return
	if Omg.args.has("herd"):
		var wild: OmgWild = Omg.mod("wild")
		Omg.speed = 0.
		var at := Vector2(spot.x,spot.z)
		var group: Dictionary = wild.herds[wild.settle("deer",at,0)]
		for i in 4:
			var id := wild.add(group,at+Vector2((i-1.5)*1.61,(-.71 if i%2 else .06)),i==0,7. if i<2 else 1.94)
			wild.beasts[id].yaw = .55+.22*i
			wild.beasts[id].act = 3
		_close(cam,spot,Vector3(1.7,2.1,-7.72),1.1)
		await _photo("quiet",2.4)
		var t: OmgThing = wild.lift(group.ids[-1])
		t.freeze = true
		t.held = true
		t.global_position += Vector3.UP*1.41
		await _photo("alert",.42)
		var clip := t.get_children().filter(func(child): return "_one" in child)
		if clip.size()!=1 or int(clip[0]._one.multimesh.get_instance_custom_data(0).r)!=9:
			push_error("Das Kitz zappelt nicht")
		if not wild._view._startle.has(group.id): push_error("Warnung fehlt")
		t.data.dead = true
		t.global_position = ground.on(t.position.x,t.position.z)
		await _photo("down",.31)
		if clip.size()!=1 or int(clip[0]._one.multimesh.get_instance_custom_data(0).r)!=7:
			push_error("Ruhepose fehlt")
		Omg.speed = 1.
		await _photo("flee",1.24)
		await menu.quit()
		return
	if Omg.args.has("rocks"):
		var bluff = Omg.mod("fx")._root.get_node("Bluff")
		print("Vorsprünge ",bluff.ledges.size())
		for i in mini(bluff.ledges.size(),3):
			var p: Vector3 = bluff.ledges[i]
			map.reveal(p,98.)
			_close(cam,p,ground.normal(p.x,p.z)*17.,0.)
			await _photo("rock"+str(i),1.4)
		await menu.quit()
		return
	if Omg.args.has("magic"):
		magic.open_forge()
		await _photo("forge")
		var form: OmgForge = magic._window.get_child(0).get_child(0)
		form._more.show_popup()
		await _photo("menu")
		form._more.get_popup().hide()
		magic.close_forge()
		var field: Vector3 = Omg.mod("settlement").fields[0].at
		for k in ["rain","heal","food","lightning"]:
			var at := field if k=="rain" else town
			_close(cam,at,Vector3(11,21,32),1.)
			magic.cast(k,at,true)
			await _photo("wonder"+k,.84)
			await get_tree().create_timer(1.63).timeout
		var seals: OmgSeals = Omg.mod("fx")._seals
		for i in 4:
			var parts := Vector4(4*i,4*i+1,4*i+2,4*i+3)
			seals.mark(town,16.,Color("ffd771"),1,.58,16+4*i,parts)
			await _photo("runes"+str(i),.75)
			await get_tree().create_timer(1.).timeout
		await menu.quit()
		return
	print(Omg.tools.run("season 3"))
	var houses := Omg.mod("structures")
	var count := 0
	for b in houses.list.values():
		if b.town!=0 or b.style!="timber" or not b.kind in ["manor","house","hut","workshop"]: continue
		for p in b.pieces:
			if p.type=="timber_door":
				cam.node.global_position = p.xf*Vector3(3.2,2.4,8.35)
				cam.node.look_at(p.xf*Vector3(0,2.,-2.))
				await _photo("icehouse"+str(count),.68)
				count+=1
				break
		if count>=2: break
	var tracks = preload("res://modules/fx/tracks.gd").active
	if tracks:
		for i in 4:
			for j in 6:
				tracks.press(ground.on(spot.x-1.42+i*.82+.123*(j%2),spot.z+2.7+j*.65),.0,i,.43 if i<3 else .79)
		_close(cam,ground.on(spot.x,spot.z+4.4),Vector3(-.69,4.2,2.71),.0)
		await _photo("prints",.36)
	if ground.info.lake.size()>0:
		var l: Array = ground.info.lake
		var lake := Vector3(l[0],l[1],l[2])
		map.reveal(lake,180.)
		_close(cam,lake,Vector3(11,28,44),.0)
		await _photo("lake",.85)
		print(Omg.tools.run("season 3.42"))
		await _photo("thaw")
	print(Omg.tools.run("season 3"))
	for j in [2,5,8]:
		if ground.info.river.size()<=j: break
		var p = ground.info.river[j]
		var at := Vector3(p[0],p[2],p[1])
		map.reveal(at,98.)
		_close(cam,at,Vector3(4.,12.,16.),.0)
		await _photo("river"+str(j))
	get_tree().quit()

func _close(cam: OmgModule, center: Vector3, offset: Vector3, lift: float) -> void:
	cam.jump(center,offset.length(),.1,.35)
	cam.node.global_position = center+offset
	cam.node.look_at(center+Vector3.UP*lift)


func _photo(id: String, delay := .65) -> void:
	await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print(id," ",img.get_size())
	img.save_png(Omg.data_dir().path_join(id+".png"))
