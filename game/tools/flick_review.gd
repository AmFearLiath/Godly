extends Node
## Kontaktbogen beider Schnipser mit dem echten Skelett der Titelhand.
func _ready() -> void:
	if OS.get_environment("OMG_DATA").is_empty():
		get_tree().quit(2)
		return
	var menu := Omg.mod("shell")
	Omg.args.intro = "1"
	await menu.open()
	var film: OmgIntro = menu._intro
	film.preview = true
	film.set_process(false)
	await get_tree().create_timer(1.3).timeout
	var sheet := Image.create_empty(1920,1080,false,Image.FORMAT_RGB8)
	var i := 0
	for time in [32.43,32.78,32.92,33.02,33.23,33.79,34.14,34.28,34.39]:
		while film._t < time-.000001:
			film._process(minf(.05 if film._t<31. else .01,time-film._t))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(640,360,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img,Rect2i(0,0,640,360),Vector2i(i%3,floori(i/3.))*Vector2i(640,360))
		var tip := film.stage.logo.hand.transform*film._tip()
		if i in [2,7] and tip.distance_to(film._contact)>.005:
			push_error("Finger verfehlt den Kontakt bei "+str(time))
		if film._spin.size()!=(0 if i<2 else 1 if i<7 else 2):
			push_error("Falscher Abflugzeitpunkt bei "+str(time))
		print(time," Abstand ",tip.distance_to(film._contact)," Abflüge ",film._spin.size())
		i += 1
	sheet.save_png(Omg.data_dir().path_join("flick.png"))
	film.skip()
	await menu.quit()
