extends Node
## Schwebende Inseln der Himmelskarte: rechnet zu jedem Kapitel der Kampagne aus seiner echten Welt ein
## kleines Relief mit Bild und legt beides in `modules/campaign/islands` ab. Nach jeder Änderung an den
## Weltangaben eines Kapitels einmal laufen lassen:
##   sh tools/godot.sh --headless res://tools/inseln.tscn
## Mit `wahl=<kapitel> n=8 out=<datei>` entsteht stattdessen ein Bogen mit Bildern verschiedener Startwerte.

const GRID := 176
const PICTURE := 320


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/campaign/chapters.json"))
	if Omg.args.has("wahl"):
		_sheet(data.chapters[Omg.args.wahl].world, int(Omg.args.get("n", "8")), str(Omg.args.out))
	else:
		for id: String in data.order:
			if str(Omg.args.get("nur", id)) == id:
				_bake(id, data.chapters[id].world)
	get_tree().quit()


func _picture(m: Dictionary) -> Image:
	return Image.create_from_data(384, 384, false, Image.FORMAT_RGB8, m.picture)


func _sheet(world: Dictionary, n: int, out: String) -> void:
	var sheet := Image.create(n / 2 * 260, 520, false, Image.FORMAT_RGB8)
	for i in n:
		var w := Omg.mod("worlds")
		var gen: Dictionary = w.params(world.merged({"seed": "%s%d" % [str(world.seed).rstrip("0123456789"), i + 1]}, true)).gen
		var m: Dictionary = w._make(gen)
		var p := _picture(m)
		p.resize(256, 256)
		p.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(p, Rect2i(0, 0, 256, 256), Vector2i(i % (n / 2) * 260, i / (n / 2) * 260))
		print("%d: %s, %d Dörfer, Bericht %s" % [i + 1, ", ".join(PackedStringArray(m.info.towns.map(func(t: Dictionary) -> String: return "%d %s" % [t.id, t.name]))), m.info.towns.size(), m.info.report.slice(0, 6)])
	sheet.save_png(out)


func _bake(id: String, world: Dictionary) -> void:
	var began := Time.get_ticks_msec()
	var w := Omg.mod("worlds")
	var m: Dictionary = w._make(w.params(world).gen)
	var n: int = m.info.n
	var high: PackedFloat32Array = m.height
	var span := float(m.info.cell) * (n - 1)
	# Ausschnitt, der alles Land umschließt
	var lo := Vector2(n, n)
	var hi := Vector2.ZERO
	for z in range(0, n, 4):
		for x in range(0, n, 4):
			if high[z * n + x] > 0.6:
				lo = lo.min(Vector2(x, z))
				hi = hi.max(Vector2(x, z))
	var side := maxf(hi.x - lo.x, hi.y - lo.y) + 24.0
	var from := (lo + hi) * 0.5 - Vector2.ONE * side * 0.5
	var ground := PackedFloat32Array()
	ground.resize(GRID * GRID)
	for z in GRID:
		for x in GRID:
			var p := from + Vector2(x, z) / (GRID - 1) * side
			var a := Vector2i(clampi(int(p.x), 0, n - 2), clampi(int(p.y), 0, n - 2))
			var f := (p - Vector2(a)).clamp(Vector2.ZERO, Vector2.ONE)
			var i := a.y * n + a.x
			ground[z * GRID + x] = lerpf(lerpf(high[i], high[i + 1], f.x), lerpf(high[i + n], high[i + n + 1], f.x), f.y)
	# Abstand zur Küste: je weiter innen, desto tiefer reicht der Fels nach unten.
	var far := PackedFloat32Array()
	far.resize(GRID * GRID)
	for i in far.size():
		far[i] = 1e6 if ground[i] > 0.6 else 0.0
	for turn in 2:
		for k in GRID * GRID:
			var i := k if turn == 0 else GRID * GRID - 1 - k
			var x := i % GRID
			var s := 1 if turn == 0 else -1
			for e: Array in [[-1, 0, 1.0], [0, -1, 1.0], [-1, -1, 1.414], [1, -1, 1.414]]:
				var j := i + s * (int(e[0]) + int(e[1]) * GRID)
				var jx: int = x + s * int(e[0])
				if jx >= 0 and jx < GRID and j >= 0 and j < far.size():
					far[i] = minf(far[i], far[j] + float(e[2]))
	var rough := FastNoiseLite.new()
	rough.seed = hash(id)
	rough.frequency = 0.045
	var relief := Image.create(GRID, GRID, false, Image.FORMAT_RGF)
	for z in GRID:
		for x in GRID:
			var i := z * GRID + x
			var d := far[i] / GRID
			var deep := (1.0 - exp(-d * 6.5)) * (0.42 + 0.30 * rough.get_noise_2d(x, z)) + 0.05 * absf(rough.get_noise_2d(x * 3.7, z * 3.7)) * minf(d * 40.0, 1.0)
			relief.set_pixel(x, z, Color(ground[i] / (side * float(m.info.cell)), deep if far[i] > 0.0 else 0.0, 0.0))
	var picture := _picture(m)
	picture.convert(Image.FORMAT_RGB8)
	var k := picture.get_width() / float(n)
	var cut := Image.create(PICTURE, PICTURE, false, Image.FORMAT_RGB8)
	for z in PICTURE:
		for x in PICTURE:
			var p := (from + Vector2(x, z) / (PICTURE - 1) * side) * k
			cut.set_pixel(x, z, picture.get_pixel(clampi(int(p.x), 0, picture.get_width() - 1), clampi(int(p.y), 0, picture.get_height() - 1)))
	cut.generate_mipmaps()
	ResourceSaver.save(relief, "res://modules/campaign/islands/%s_form.res" % id, ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(cut, "res://modules/campaign/islands/%s_bild.res" % id, ResourceSaver.FLAG_COMPRESS)
	print("%s: %.0f m Welt, %.0f m Ausschnitt, höchster Punkt %.0f m, %d ms" % [id, span, side * float(m.info.cell), Array(ground).max(), Time.get_ticks_msec() - began])
