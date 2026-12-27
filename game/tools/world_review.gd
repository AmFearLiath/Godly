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
	cam.jump(town,85.,.35)
	await _photo("town")
	cam.jump(town,36.,.78,.26)
	await _photo("low")
	cam.jump(town,23.,-2.2,.27)
	hud.open_plans(true)
	await _photo("build")
	hud.open_plans(false)
	cam.jump(town,50.,.48,.47)
	magic.arm("heal")
	magic.cast("heal",town,true)
	await _photo("cast",.38)
	magic.disarm()
	if Omg.args.has("more"):
		Omg.config.set_value("access/text",1.4)
		hud.open_plans(true)
		var key := InputEventKey.new()
		key.keycode = KEY_M
		key.pressed = true
		get_viewport().push_input(key,true)
		await get_tree().process_frame
		print("Karte per M ",hud._atlas.visible)
		await _photo("large")
		var here: Vector3 = cam.focus
		var click := InputEventMouseButton.new()
		click.pressed = true
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = hud._atlas.global_position+hud._atlas.size*.56
		get_viewport().push_input(click,true)
		var release := click.duplicate() as InputEventMouseButton
		release.pressed = false
		get_viewport().push_input(release,true)
		await get_tree().create_timer(1.25).timeout
		print("Kartenflug ",cam.focus.distance_to(here))
		if hud._atlas.visible:
			hud._toggle_map()
		cam.jump(town,50.,.48,.47)
		hud.open_plans(false)
		Omg.config.set_value("access/text",1.)
		Omg.look.aim(1.,0.,true)
		sky.hour = 18.8
		await _photo("dusk")
		Omg.look.aim(0.,1.,true)
		sky.hour = 22.
		await _photo("night")
		sky.hour = 12.
		sky.set_weather("storm",true)
		await _photo("storm")
	if Omg.args.has("cast"):
		sky.hour = 9.
		sky.set_weather("clear",true)
		Omg.look.aim(0.,0.,true)
		hud.shown = false
		var guides := Omg.mod("advisors")
		if guides:
			guides.set_process(false)
			for guide in guides.figures.values():
				guide.visible = false
		cam.set_process(false)
		var flocks: Array = Omg.mod("fx")._hens
		if not flocks.is_empty():
			var first: MultiMeshInstance3D = flocks[0]
			var chicken := first.global_position+first.multimesh.get_instance_transform(0).origin
			chicken.y = ground.height(chicken.x,chicken.z)
			cam.node.global_position = chicken+Vector3(.1,1.05,3.8)
			cam.node.look_at(chicken+Vector3.UP*.66)
			await _photo("peck",.45)
			first.startle(chicken)
			await _photo("chicken",.41)
		cam.node.global_position = ground.on(town.x,town.z+15.,1.97)
		cam.node.look_at(town+Vector3.UP*2.)
		await _photo("street")
		var spot := town+Vector3(0,0,4)
		spot.y = ground.height(spot.x,spot.z)
		cam.node.global_position = spot+Vector3(0,1.33,4.15)
		cam.node.look_at(spot+Vector3.UP)
		for i in 6:
			var who: int = [0,1,2,0,1,0][i]
			var actor := OmgCrowd.single(who,Color(0.,i*.27,.128+i*.147,[1.,4.,7.,5.5,6.,2.][i]),.73 if who==2 else 1.)
			add_child(actor)
			actor.position = spot+Vector3((i-2.5)*1.06,0.,0.)
			actor.position.y = ground.height(actor.position.x,actor.position.z)
		await _photo("actors")
		for i in [1,3,4]:
			var focus := spot+Vector3((i-2.5)*1.06,0,0)
			focus.y = ground.height(focus.x,focus.z)+1.29
			cam.node.global_position = focus+Vector3(.21,.024,1.15)
			cam.node.look_at(focus)
			await _photo("face"+str(i),.085)
	await menu.quit()

func _photo(id: String, delay := .65) -> void:
	await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print(id," ",img.get_size())
	img.save_png(Omg.data_dir().path_join(id+".png"))
