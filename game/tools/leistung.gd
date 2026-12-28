extends Node
## Leistungsmessung im laufenden Spiel: jede Qualitätsstufe an mehreren Orten.
## Aufruf: sh tools/leistung.sh [stufen=0,1,2,3] [orte=village:85,creature:16,storm:85,...] ; schreibt eine Tabelle.
## Mit wunder=1 misst sie stattdessen das längste Bild nach jedem Wunder, beim ersten und beim zweiten Mal.
## Mit jahr=1 vergleicht sie die vier Jahreszeiten reihum in einem Lauf; das verträgt auch Störungen von außen.
## Mit teile=1 schaltet sie reihum Module und Effekte ab und zeigt, wie viel GPU-Zeit jeder Teil kostet;
## teile=2 nur=structures,hand schlüsselt einzelne Module nach ihren Unterknoten auf, teile=3 nach Bauteilen.
## spitzen=1 ergänzt den Aufruf, die Ressourcenbilanz und den Zeitpunkt des langsamsten Bildes.


var _before_draw := 0
var _after_draw := 0
var _physics := 0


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
	if a.has("season"):
		print("Jahreszeit ",Omg.tools.run("season "+str(a.season)))
	await get_tree().create_timer(float(a.get("warm", "3"))).timeout
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var size := get_viewport().get_visible_rect().size
	print("Auflösung %d x %d, %s, Bewohner %d" % [size.x, size.y, RenderingServer.get_video_adapter_name(), Omg.mod("settlement").people.count()])
	if a.has("wunder"):
		await _miracles()
		shell.quit()
		return
	if a.has("teile"):
		await _parts(rid)
		shell.quit()
		return
	if a.has("jahr"):
		await _seasons(rid)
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



## Kosten je Teil: abwechselnd mit und ohne, der Median der Unterschiede zählt.
func _parts(rid: RID) -> void:
	var sky := Omg.mod("sky")
	var q := int(Omg.args.get("stufe", "2"))
	Omg.config.set_value("graphics/quality", q)
	Omg.config.set_value("graphics/grass", q)
	var env: Environment = sky.env
	var view := get_viewport()
	for o in str(Omg.args.get("orte", "village:85")).split(","):
		var p := o.split(":")
		Omg.mod("camera").jump(Omg.mod("terrain").place(p[0]), float(p[1]), 0.4)
		await get_tree().create_timer(1.5).timeout
		var tests: Array = [
			["Schatten", func(on: bool) -> void: sky.sun.shadow_enabled = on],
			["Umgebungsverdeckung", func(on: bool) -> void: env.ssao_enabled = on],
			["Dunst im Raum", func(on: bool) -> void: env.volumetric_fog_enabled = on],
			["Leuchten", func(on: bool) -> void: env.glow_enabled = on],
			["Kantenglättung", func(on: bool) -> void: view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if on else Viewport.SCREEN_SPACE_AA_DISABLED],
			["halbe Pixelzahl", func(on: bool) -> void: view.scaling_3d_scale = 1.0 if on else 0.707]]
		var only: PackedStringArray = str(Omg.args.get("nur", "")).split(",", false)
		if not only.is_empty():
			tests.clear()
		for m: Node in Omg.get_children():
			if not only.is_empty() and not str(m.name) in only:
				continue
			var groups := {}
			for n: Node in m.find_children("*", "GeometryInstance3D", true, false):
				if n.visible:
					var top: Node = n
					while top.get_parent() != m and top.get_parent().get_parent() != m and Omg.args.teile != "1":
						top = top.get_parent()
					var key: String = str(m.name) + ("" if Omg.args.teile == "1" else "/" + str(top.name) + (top.get_script().resource_path.get_file() if top.get_script() else ""))
					if Omg.args.teile == "3" and n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
						key = str(n.multimesh.mesh.resource_path.get_file().get_slice(".", 0).get_slice("_", 1)) if n.multimesh.mesh.resource_path != "" else "Zierrat"
					if not groups.has(key):
						groups[key] = []
					groups[key].append(n)
			for key: String in groups:
				tests.append([key, func(on: bool) -> void:
					for n in groups[key]:
						if is_instance_valid(n):
							n.visible = on])
		var got: Array = tests.map(func(_t: Array) -> Array: return [])
		var base: Array[float] = []
		for turn in int(Omg.args.get("runden", "3")):
			for i in tests.size():
				var with: float = await _gpu(rid)
				base.append(with)
				tests[i][1].call(false)
				got[i].append(with - await _gpu(rid))
				tests[i][1].call(true)
		base.sort()
		print("| %s | gesamt %.1f ms |" % [o, base[base.size() / 2]])
		if Omg.args.has("netze"):
			_meshes(only)
		var rows: Array = []
		for i in tests.size():
			got[i].sort()
			rows.append([got[i][got[i].size() / 2], tests[i][0]])
		rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		for row in rows:
			if absf(row[0]) > 0.04:
				print("| %s | %.2f ms |" % [row[1], row[0]])


## Dreiecke je Netz, wie oft es gezeichnet wird und ob es Schatten wirft.
func _meshes(only: PackedStringArray) -> void:
	var rows: Array = []
	for m: Node in Omg.get_children():
		if not only.is_empty() and not str(m.name) in only:
			continue
		var sum := {}
		for n: Node in m.find_children("*", "GeometryInstance3D", true, false):
			var mesh: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh != null else (n.mesh if n is MeshInstance3D else null)
			if mesh == null or not n.is_visible_in_tree():
				continue
			var count: int = 1 if n is MeshInstance3D else (n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count)
			var tris := 0
			for k in mesh.get_surface_count():
				tris += (mesh.surface_get_array_index_len(k) if mesh.surface_get_array_index_len(k) > 0 else mesh.surface_get_array_len(k)) / 3 if mesh is ArrayMesh else 0
			var key: String = "%s %s r%d%s" % [m.name, mesh.resource_path.get_file() if mesh.resource_path != "" else str(mesh.get_meta("ornament", mesh.resource_name)), int(n.visibility_range_end), " Schatten" if n.cast_shadow != 0 else ""]
			var row: Array = sum.get(key, [0, 0, tris, mesh.get_surface_count()])
			sum[key] = [row[0] + count, row[1] + count * tris, tris, mesh.get_surface_count()]
		for key in sum:
			rows.append([key] + sum[key])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[2] > y[2])
	for row in rows.slice(0, 40):
		print("| %s | %d mal | %d Dreiecke | je %d | %d Flächen |" % row)


func _gpu(rid: RID) -> float:
	for i in 8:
		await get_tree().process_frame
	var sum: Array[float] = []
	for i in 14:
		await get_tree().process_frame
		sum.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	sum.sort()
	return sum[7]


## Reihum statt nacheinander: Erwärmung und fremde Last treffen so alle Jahreszeiten gleich.
func _seasons(rid: RID) -> void:
	print("| Ort | Frühling | Sommer | Herbst | Winter | (Mittlere GPU-Zeit in ms, Median aus sechs Runden) |")
	for o in str(Omg.args.get("orte", "village:85,clearing:70")).split(","):
		var p := o.split(":")
		Omg.mod("camera").jump(Omg.mod("terrain").place(p[0]), float(p[1]), 0.4)
		var got: Array = [[], [], [], []]
		for turn in 6:
			for s in 4:
				Omg.tools.run("season %d" % s)
				await get_tree().create_timer(0.35).timeout
				var sum := 0.0
				var n := 0
				var t0 := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t0 < 500:
					await get_tree().process_frame
					sum += RenderingServer.viewport_get_measured_render_time_gpu(rid)
					n += 1
				got[s].append(sum / n)
		for g in got:
			g.sort()
		print("| %s | %.1f | %.1f | %.1f | %.1f |" % [o, (got[0][2] + got[0][3]) / 2.0, (got[1][2] + got[1][3]) / 2.0, (got[2][2] + got[2][3]) / 2.0, (got[3][2] + got[3][3]) / 2.0])


func _miracles() -> void:
	var trace := Omg.args.has("spitzen")
	var skin := [0,0]
	if trace:
		RenderingServer.frame_pre_draw.connect(func() -> void: _before_draw = Time.get_ticks_usec())
		RenderingServer.frame_post_draw.connect(func() -> void: _after_draw = Time.get_ticks_usec())
		get_tree().physics_frame.connect(func() -> void:
			if _physics==0: _physics = Time.get_ticks_usec())
		Omg.look.changed.connect(func() -> void:
			skin[0] = Engine.get_process_frames()
			skin[1] += 1)
	var rid := get_viewport().get_viewport_rid()
	var town := Omg.mod("settlement")
	var at: Vector3 = Omg.mod("terrain").place("village")
	Omg.mod("camera").jump(at, 60.0, 0.6)
	await get_tree().create_timer(2.0).timeout
	print("| Wunder | Mal | Mittel ms | längstes Bild ms | bei ihrer Aufgabe vorher | danach |")
	for turn in 2:
		for k in ["", "heal", "rain", "food", "forest", "fireball", "lightning"]:
			var before := _busy_people(town)
			var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) if trace else 0
			var objects := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)) if trace else 0
			var pipes := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)) if trace else 0
			var longest := .0
			var detail := ""
			var start := Time.get_ticks_usec()
			Omg.mod("miracles").power = 300.0
			if k == "fireball":
				Omg.mod("miracles").strike(at + Vector3(38, 0, 20), 30.0, 5.0)
			elif k != "":
				Omg.mod("miracles").cast(k, at + Vector3(22, 0, 14))
			var times: Array[float] = []
			var last := Time.get_ticks_usec()
			var t0 := last
			var call_ms := (last-start)*.001
			var after := 0
			_physics = 0
			var tick := Omg.tick
			while last - t0 < 1800000:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				times.append((now - last) / 1000.0)
				if trace and times[-1]>25.:
					var costly := {}
					if tick!=Omg.tick:
						for id in Omg.sim_cost:
							if Omg.sim_cost[id]>1000: costly[id] = Omg.sim_cost[id]
					var draw := clampi(_before_draw,last,now)
					var done := clampi(_after_draw,draw,now)
					var physics := clampi(_physics if _physics>0 else now,done,now)
					var stages := Vector4(draw-last,done-draw,physics-done,now-physics)*.001
					print("Spitze ",k," ",times[-1]," ms bei ",Omg.tick,", vor Rendern / Rendern / bis Physik / ab Physik (ms) ",stages,", Module über 1000 µs ",costly)
				_physics = 0
				tick = Omg.tick
				if trace and times[-1]>longest:
					longest = times[-1]
					detail = "Bild %d nach %.0f ms, GPU %.1f ms, Render-CPU %.1f ms, Physik %.1f ms, Knoten %+d, Ressourcen %+d, Pipelines %+d" % [times.size(),(now-t0)*.001,RenderingServer.viewport_get_measured_render_time_gpu(rid),RenderingServer.viewport_get_measured_render_time_cpu(rid),Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.,int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))-nodes,int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))-objects,int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))-pipes]
					detail += ", Gesinnung vor %d Bildern (%d)" % [Engine.get_process_frames()-skin[0],skin[1]]
				last = now
				if after == 0 and now - t0 > 1200000:
					after = _busy_people(town)
			if trace:
				var compiled := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))-pipes
				print("Messung %s, Aufruf %.2f ms, %s, neue Pipelines gesamt %d" % [k,call_ms,detail,compiled])
			print("| %s | %d | %.1f | %.1f | %d | %d |" % [k if k != "" else "nichts", turn + 1, (last - t0) / 1000.0 / times.size(), times.max(), before, after])


## So viele Bewohner des eigenen Dorfs gehen gerade einer Tätigkeit nach, statt herumzustehen oder zu fliehen.
func _busy_people(town: OmgModule) -> int:
	var n := 0
	for id in town.people.ids():
		var i: PackedInt32Array = town.people.info_i(id)
		n += int(i[10] == 0 and i[4] != 0 and i[4] != 6)
	return n
