extends Node
## Übersicht erzeugter Welten: sh tools/godot.sh --headless res://tools/welten.tscn -- out=… seeds=1,2,3 set=shape:1,relief:0.8 size=360
## Rechnet jede Welt einmal, druckt Prüfbericht und Zeit und legt alle Bilder nebeneinander.

const KEYS := ["points", "shape", "land", "relief", "volcano", "river", "climate", "forest", "rich", "towns", "apart"]


func _ready() -> void:
	var o := {"out": "", "seeds": "1,2,3,4,5,6", "set": "", "size": "360", "cols": "3"}
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		if p.size() == 2:
			o[p[0]] = p[1]
	var size := int(o.size)
	var jobs: Array = []
	# set=a:1,b:2;c:3 – mehrere Einstellungen je Startwert, mit Strichpunkt getrennt
	for s in str(o.set).split(";"):
		for seed_ in str(o.seeds).split(","):
			jobs.append([int(seed_), s])
	var cols := int(o.cols)
	var sheet := Image.create(cols * size, ceili(float(jobs.size()) / cols) * size, false, Image.FORMAT_RGB8)
	for i in jobs.size():
		var set_ := PackedFloat32Array([1025, 0, 0.5, 0.5, 1, 1, 0, 0.5, 0.5, 3, 0.5])
		for e in str(jobs[i][1]).split(",", false):
			var p := e.split(":")
			set_[KEYS.find(p[0])] = float(p[1])
		var g: Object = ClassDB.instantiate("OmgWorldgen")
		var t := Time.get_ticks_msec()
		var tries: int = g.build(jobs[i][0], set_)
		t = Time.get_ticks_msec() - t
		var r: PackedFloat32Array = g.report()
		print("%s %s: %s, %d ms, Prüfsumme %x, %s" % [jobs[i][0], jobs[i][1], "Versuch %d" % tries if tries else "UNBRAUCHBAR", t, hash(g.heights().to_byte_array()), Array(r).map(func(v: float) -> String: return "%.0f" % v)])
		var pic := Image.create_from_data(size, size, false, Image.FORMAT_RGB8, g.picture(size))
		var places: PackedFloat32Array = g.places()
		var half := (int(g.points()) - 1) * 0.75
		for k in range(0, places.size(), 5):
			var at := Vector2i(int((places[k + 1] + half) / half / 2.0 * size), int((places[k + 3] + half) / half / 2.0 * size))
			var c: Color = [Color.RED, Color.MAGENTA, Color.GRAY, Color.CYAN, Color.YELLOW, Color.ORANGE, Color.ORANGE, Color.WHITE, Color.BLACK, Color.ORANGE, Color.ORANGE, Color.ORANGE][int(places[k])]
			pic.fill_rect(Rect2i(at - Vector2i(3, 3), Vector2i(6, 6)), c)
		sheet.blit_rect(pic, Rect2i(0, 0, size, size), Vector2i(i % cols, i / cols) * size)
	if o.out != "":
		sheet.save_png(o.out)
	get_tree().quit()
