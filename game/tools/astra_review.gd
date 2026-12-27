extends Node
## Vergleich der Titelbühne und der Berater im identischen Licht.
func _ready() -> void:
	if OS.get_environment("OMG_DATA").is_empty():
		get_tree().quit(2)
		return
	var menu := Omg.mod("shell")
	Omg.args.menu = "1"
	await menu.open()
	var stage: OmgStage = menu.stage
	if Omg.args.has("movie"):
		await get_tree().create_timer(8.).timeout
		await menu.quit()
		return
	await get_tree().create_timer(2.4).timeout
	await _photo("menu")
	await get_tree().create_timer(1.35).timeout
	await _photo("later")
	menu.root.hide()
	stage.corner = 0.
	stage.bad.hide()
	stage.good.hide()
	await get_tree().create_timer(.25).timeout
	await _photo("seal")
	stage.hide()
	var cam: Camera3D = menu._scene
	for who in ["engel","kobold"]:
		var actor := OmgAdvisor.make(who,9)
		cam.add_child(actor)
		actor.position = Vector3(0,-1.23,-2.62)
		actor.rotation.y = PI-.26
		actor.flying = false
		await get_tree().create_timer(.48).timeout
		await _photo(who)
		actor.play("laugh")
		actor.say(2.)
		await get_tree().create_timer(.42).timeout
		await _photo(who+"laugh")
		actor.queue_free()
	await menu.quit()


func _photo(id: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print(id," ",img.get_size())
	img.save_png(Omg.data_dir().path_join(id+".png"))
