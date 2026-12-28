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
	for k in ["antlers","hiderack","smoker"]:
		var m := MeshInstance3D.new()
		m.mesh = OmgTrim.mesh(k)
		add_child(m)
		m.position = spot+Vector3({"antlers":-.94,"hiderack":-.94,"smoker":1.}[k],2.42 if k=="antlers" else 0.,0.)
		if k=="smoker": m.position.y=ground.height(m.position.x,m.position.z)-.04
	_close(cam,spot,Vector3(.68,1.94,5.3),1.27)
	await _photo("hunter")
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
