extends Node
## Leistungsmessung im laufenden Spiel: jede Qualitätsstufe an mehreren Orten.
## Aufruf: sh tools/leistung.sh [stufen=0,1,2,3] [orte=village:85,creature:16,storm:85,...] ; schreibt eine Tabelle.


func _ready() -> void:
	var a: Dictionary = Omg.args
	Omg.args["menu"] = "1"
	get_window().move_to_center()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var shell := Omg.mod("shell")
	await get_tree().process_frame
	shell.open()
	while shell.state != "menu":
		await get_tree().process_frame
	Omg.config.set_value("graphics/vsync", false)
	shell._new.people = int(a.get("people", "200"))
	shell.play({"guide": false, "seed": 7})
	while shell.state != "game" or shell._busy:
		await get_tree().process_frame
	await get_tree().create_timer(float(a.get("warm", "3"))).timeout
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var size := get_viewport().get_visible_rect().size
	print("Auflösung %d x %d, %s, Bewohner %d" % [size.x, size.y, RenderingServer.get_video_adapter_name(), Omg.mod("settlement").people.count()])
	print("| Stufe | Ort | Bilder/s | Mittel ms | 99 % ms | schlechtestes ms | GPU ms | Aufrufe | Mio. Dreiecke | Grafikspeicher MB |")
	for q in str(a.get("stufen", "0,1,2,3")).split(","):
		Omg.config.set_value("graphics/quality", int(q))
		Omg.config.set_value("graphics/grass", int(q))
		await get_tree().create_timer(0.6).timeout
		for o in str(a.get("orte", "village:85,village:28,clearing:70,creature:16,storm:85")).split(","):
			var p := o.split(":")
			if p[0] == "storm":
				Omg.mod("sky").set_weather("storm", true)
			var at: Vector3
			if p[0] == "creature":
				# ausgewachsen und formatfüllend: der teuerste Anblick
				var c: OmgCreature = Omg.mod("life").list.values()[0]
				c.age = 20.0
				at = c.pos + Vector3.UP * 1.3 * c.size()
			else:
				at = Omg.mod("terrain").place("village" if p[0] == "storm" else p[0])
			Omg.mod("camera").jump(at, float(p[1]), 0.4)
			await get_tree().create_timer(0.7).timeout
			var times: Array[float] = []
			var gpu := 0.0
			var t0 := Time.get_ticks_usec()
			var last := t0
			while last - t0 < 1700000:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				times.append((now - last) / 1000.0)
				last = now
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			var mean := (last - t0) / 1000.0 / times.size()
			times.sort()
			print("| %s | %s | %.0f | %.1f | %.1f | %.1f | %.1f | %d | %.1f | %.0f |" % [q, o, 1000.0 / mean, mean, times[int(times.size() * 0.99)], times[-1], gpu / times.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
			if p[0] == "storm":
				Omg.mod("sky").set_weather("clear", true)
	shell.quit()
