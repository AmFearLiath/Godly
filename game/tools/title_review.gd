extends Node
## Auflösungs-, Sprach- und Zustandstest mit echten Renderzielen und Eingabefokus.
## Ausschließlich mit separatem OMG_DATA ausführen.

func _ready() -> void:
	if not OS.has_environment("OMG_DATA") or OS.get_environment("OMG_DATA").is_empty():
		get_tree().quit(2)
		return
	var shell := Omg.mod("shell")
	var dir := Omg.data_dir()
	Omg.config.set_value("access/text",1.)
	Omg.config.set_value("access/reduced_motion",false)
	Omg.args.menu = "1"
	await shell.open()
	await get_tree().create_timer(2.).timeout
	var win := get_window()
	for size in [Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160),Vector2i(3440,1440)]:
		win.size = size
		await get_tree().create_timer(.6).timeout
		var samples := PackedFloat64Array()
		var t := Time.get_ticks_usec()
		for i in 60:
			await RenderingServer.frame_post_draw
			var stamp := Time.get_ticks_usec()
			samples.append((stamp-t)*.001)
			t=stamp
		samples.sort()
		var img := win.get_texture().get_image()
		print("REVIEW ",size," -> ",img.get_size()," fps=%.1f p95=%.2f ms gpu=%.1f MiB draw=%d" % [
			60000./_sum(samples),samples[56],Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		if img.get_size()!=size or img.save_png(dir.path_join("%d.png" % size.x))!=OK:
			get_tree().quit(3)
			return
		if shell._menu.get_global_rect().end.y>shell.root.size.y:
			get_tree().quit(4)
			return
	win.size=Vector2i(1600,900)
	Omg.config.set_value("access/text",1.4)
	Omg.config.set_value("access/reduced_motion",true)
	shell._switch_language()
	for b: Button in shell._menu.get_children():
		if b.text.is_empty() or b.size.x<1.:
			get_tree().quit(7)
			return
	for item in ["settings","new","multi","credits"]:
		shell._open_page(item)
		await get_tree().create_timer(.25).timeout
		if shell._page.get_global_rect().position.y<0.:
			get_tree().quit(5)
			return
		await RenderingServer.frame_post_draw
		win.get_texture().get_image().save_png(dir.path_join(item+".png"))
		shell._close_page()
	shell._start_intro()
	await get_tree().create_timer(.5).timeout
	shell._intro.skip()
	await get_tree().create_timer(.6).timeout
	if shell.state!="menu" or not Omg.loc.missing.is_empty() or not Omg.world.is_empty():
		get_tree().quit(6)
		return
	for tone in [Vector2.RIGHT,Vector2(.44,.56),Vector2.DOWN]:
		Omg.look.aim(tone.x,tone.y,true)
		await get_tree().create_timer(.55).timeout
		await RenderingServer.frame_post_draw
		win.get_texture().get_image().save_png(dir.path_join("look-%d.png" % roundi(tone.x*100.)))
	print("REVIEW OK")
	await shell.quit()

func _sum(values: PackedFloat64Array) -> float:
	var total := 0.
	for value in values:
		total += value
	return total
