extends Node
## Leistungsmessung im laufenden Spiel: jede Qualitätsstufe an mehreren Orten.
## Aufruf: sh tools/leistung.sh [stufen=0,1,2,3] [orte=village:85,creature:16,storm:85,...] ; schreibt eine Tabelle.
## Mit wunder=1 misst sie stattdessen das längste Bild nach jedem Wunder, beim ersten und beim zweiten Mal.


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
	if a.has("wunder"):
		await _miracles()
		shell.quit()
		return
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


func _miracles() -> void:
	var town := Omg.mod("settlement")
	var at: Vector3 = Omg.mod("terrain").place("village")
	Omg.mod("camera").jump(at, 60.0, 0.6)
	await get_tree().create_timer(2.0).timeout
	print("| Wunder | Mal | Mittel ms | längstes Bild ms | bei ihrer Aufgabe vorher | danach |")
	for turn in 2:
		for k in ["", "heal", "rain", "food", "forest", "fireball", "lightning"]:
			var before := _busy_people(town)
			Omg.mod("miracles").power = 300.0
			if k == "fireball":
				Omg.mod("miracles")._strike(at + Vector3(38, 0, 20), 30.0, 5.0)
			elif k != "":
				Omg.mod("miracles").cast(k, at + Vector3(22, 0, 14))
			var times: Array[float] = []
			var last := Time.get_ticks_usec()
			var t0 := last
			var after := 0
			while last - t0 < 1800000:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				times.append((now - last) / 1000.0)
				last = now
				if after == 0 and now - t0 > 1200000:
					after = _busy_people(town)
			print("| %s | %d | %.1f | %.1f | %d | %d |" % [k if k != "" else "nichts", turn + 1, (last - t0) / 1000.0 / times.size(), times.max(), before, after])


## So viele Bewohner des eigenen Dorfs gehen gerade einer Tätigkeit nach, statt herumzustehen oder zu fliehen.
func _busy_people(town: OmgModule) -> int:
	var n := 0
	for id in town.people.ids():
		var i: PackedInt32Array = town.people.info_i(id)
		n += int(i[10] == 0 and i[4] != 0 and i[4] != 6)
	return n
