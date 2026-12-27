extends Node3D
## Fotografiert die laufende Welt. Aufruf: sh tools/bild.sh welt <name> an=village d=90 yaw=0.4 tilt=0.3 hour=10 look=divine
## ding=oak:1.0 zeigt einen losen Baum in der Luft und daneben die Stelle, an der er stand.
## Mehrere Bilder: an=village,temple d=90,40 ... Mit `mess=1` wird zusätzlich die Bildzeit gemessen.


func _ready() -> void:
	var a: Dictionary = Omg.args
	Omg.look.aim(float(a.get("divine", "1" if a.get("look") == "divine" else "0")), float(a.get("infernal", "1" if a.get("look") == "infernal" else "0")), true)
	var t0 := Time.get_ticks_msec()
	Omg.begin_world({"seed": 7, "hour": float(a.get("hour", "10").split(",")[0]), "weather": a.get("weather", "clear"), "scene": a.get("scene", "")})
	print("Aufbau %d ms" % (Time.get_ticks_msec() - t0))
	var cam := Omg.mod("camera")
	var sky := Omg.mod("sky")
	sky.frozen = true
	var pics: Array[Image] = []
	if a.has("bau"):
		var i := 0
		for b in str(a.bau).split(","):
			var at := Omg.mod("terrain").place("clearing") as Vector3 + Vector3((i % 4) * 15.0 - 22.0, 0, (i / 4) * 16.0 - 8.0)
			at.y = Omg.mod("terrain").height(at.x, at.z) + 0.6
			Omg.mod("structures").raise(b.get_slice(":", 0), at, 0.5, {"style": b.get_slice(":", 1) if b.contains(":") else "timber"})
			i += 1
	var spots: PackedStringArray = a.get("an", "village").split(",")
	for i in spots.size():
		var at: Vector3
		var follow: OmgCreature
		if spots[i] == "creature":
			var c: OmgCreature = Omg.mod("life").list.values()[0]
			c.age = float(a.get("alter", "3"))
			if follow == null and i == 0:
				c.pos = Omg.mod("terrain").place("clearing")
				c.was = c.pos
				c.node.plant_feet()
			var act := _pick(a, "tat", i, "")
			var fwd := Vector3(-sin(c.yaw), 0, -cos(c.yaw))
			if act == "walk" or act == "run":
				c.act = "flee" if act == "run" else "explore"
				c.goal = {"act": c.act, "kind": "place", "pos": c.pos + fwd * 60.0, "ref": 0}
				c.phase = "go"
			elif act != "":
				c.act = act
				c.goal = {"act": act, "kind": "place", "pos": c.pos + fwd * 6.0, "ref": 0}
				c.phase = "do"
				c.left = 999.0
			follow = c
			at = c.pos + Vector3.UP * 1.3 * c.size()
		elif spots[i].contains(":"):
			var c := spots[i].split_floats(":")
			at = Omg.mod("terrain").on(c[0], c[1], c[2] if c.size() > 2 else 0.0)
		else:
			at = Omg.mod("terrain").place(spots[i])
		sky.hour = float(_pick(a, "hour", i, "10"))
		cam.jump(at, float(_pick(a, "d", i, "90")), float(_pick(a, "yaw", i, "0.4")), float(_pick(a, "tilt", i, "-1")))
		var wonder := _pick(a, "wunder", i, "")
		if wonder == "fireball":
			Omg.mod("things").make("fireball", {"radius": 7.0}, Transform3D(Basis.IDENTITY, at + Vector3(0, 14, 0)), Vector3.DOWN * 22.0)
		elif wonder != "" and wonder != "-":
			Omg.mod("miracles").cast(wonder, at, true)
		if a.has("ding"):
			# ding=oak:1.0 hält ein loses Gewächs reglos in die Luft
			var what := _pick(a, "ding", i, "oak:1.0").split(":")
			var held := Omg.mod("things").make("plant", {"kind": what[0], "size": float(what[1]), "burn": 0.0}, Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), 0.22), at)) as OmgThing
			held.freeze = true
			Omg.mod("things").remove(Omg.mod("flora").uproot(Omg.mod("flora").plant(what[0], Omg.mod("terrain").on(at.x + 4.5, at.z + 1.5), float(what[1]))))
		if a.has("wurf"):
			_throw(at, float(_pick(a, "yaw", i, "0.4")))
			await get_tree().create_timer(float(_pick(a, "wurf", i, "1"))).timeout
		for f in int(_pick(a, "frames", i, "40")):
			if follow != null:
				at = follow.pos + Vector3.UP * 1.3 * follow.size()
				cam.jump(at, float(_pick(a, "d", i, "90")), float(_pick(a, "yaw", i, "0.4")), float(_pick(a, "tilt", i, "-1")))
			await get_tree().process_frame
		pics.append(get_viewport().get_texture().get_image())
		if a.has("mess"):
			var rid := get_viewport().get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(rid, true)
			var gpu := 0.0
			var cpu := 0.0
			var t := Time.get_ticks_usec()
			for f in 60:
				await get_tree().process_frame
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
			print("%s d=%s: Bild %.1f ms, GPU %.1f ms, CPU-Render %.1f ms, %d Aufrufe, %.1f Mio. Dreiecke, %.0f MB" % [spots[i], _pick(a, "d", i, "90"), (Time.get_ticks_usec() - t) / 60000.0, gpu / 60, cpu / 60, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	var w := pics[0].get_width()
	var h := pics[0].get_height()
	var cols := mini(int(a.get("cols", "2")), pics.size())
	var sheet := Image.create(w * cols, h * ceili(float(pics.size()) / cols), false, pics[0].get_format())
	for i in pics.size():
		sheet.blit_rect(pics[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	var width := int(a.get("w", "1400"))
	sheet.resize(width, sheet.get_height() * width / sheet.get_width(), Image.INTERPOLATE_LANCZOS)
	sheet.save_png(str(a.out))
	get_tree().quit()


## Wirft einen Felsbrocken aus Richtung der Kamera auf den Zielort.
func _throw(at: Vector3, yaw: float) -> void:
	var from := at + Vector3(sin(yaw + 0.6), 0.45, cos(yaw + 0.6)) * 34.0
	Omg.mod("things").make("plant", {"kind": "rock_m", "size": 1.3, "burn": 0.0}, Transform3D(Basis.IDENTITY, from), (at + Vector3.UP * 2.2 - from).normalized() * 42.0 + Vector3.UP * 3.0)


func _pick(a: Dictionary, key: String, i: int, base: String) -> String:
	var l: PackedStringArray = a.get(key, base).split(",")
	return l[mini(i, l.size() - 1)]
