extends Node
## Grundriss einer Welt von oben, ohne Grafikkarte: Höhen, Wasser, Wege, Bauten, Pflanzen und Felder.
## Aufruf: sh tools/godot.sh --headless res://tools/grundriss.tscn -- out=<datei.png> map=random seed=77 people=200 span=240 [at=village|bridge|…]
## `span` ist die Breite des Ausschnitts in Metern, 0 zeigt die ganze Insel.

const PX := 900


func _ready() -> void:
	var a: Dictionary = Omg.args
	var more := {"people": int(a.get("people", "200")), "hour": 9.0, "story": false}
	var p: Dictionary = Omg.mod("worlds").params({"map": str(a.get("map", "random")), "seed": str(a.get("seed", "77")), "people": more.people}, more)
	if a.has("v") and p.has("gen"):
		p.gen.v = int(a.v)
	Omg.begin_world(p)
	var g := Omg.mod("terrain")
	var mid := Vector3.ZERO
	if str(a.get("at", "")) == "bridge":
		var e: Array = g.info.bridge
		mid = Vector3(e[0] + e[2], 0, e[1] + e[3]) * 0.5
	else:
		mid = g.place(str(a.get("at", "village")))
	var span := float(a.get("span", "240"))
	if span <= 0.0:
		span = g.half * 2.0
		mid = Vector3.ZERO
	var img := Image.create(PX, PX, false, Image.FORMAT_RGB8)
	var m := span / PX
	var corner := Vector2(mid.x, mid.z) - Vector2.ONE * span * 0.5
	for j in PX:
		for i in PX:
			var x := corner.x + i * m
			var z := corner.y + j * m
			if not g.inside(x, z):
				continue
			var h: float = g.height(x, z)
			var c := Color(0.42, 0.52, 0.30).lerp(Color(0.75, 0.72, 0.66), clampf(h / 90.0, 0.0, 1.0)) * (0.62 + 0.4 * (g.normal(x, z) as Vector3).dot(Vector3(-0.5, 0.75, -0.43)))
			if g.water(x, z) > h + 0.05:
				c = Color(0.2, 0.4, 0.62)
			else:
				c = c.lerp(Color(0.93, 0.80, 0.55), clampf(g.ground_at("splat", x, z).g * 1.15, 0.0, 1.0))
				c = c.lerp(Color(0.52, 0.36, 0.2), g.ground_at("cover", x, z).b)
			img.set_pixel(i, j, c)
	var dot := func(at: Vector2, r: float, c: Color) -> void:
		var q := (at - corner) / m
		var n := maxi(int(r / m), 0)
		for y in range(-n, n + 1):
			for x in range(-n, n + 1):
				var u := Vector2i(int(q.x) + x, int(q.y) + y)
				if Vector2(x, y).length() <= n + 0.3 and Rect2i(0, 0, PX, PX).has_point(u):
					img.set_pixelv(u, c)
	var flora := Omg.mod("flora")
	for id: int in flora.around(mid, span * 0.71):
		var f: Dictionary = flora.props(id)
		var tree: bool = f.has("wood")
		dot.call(Vector2(flora.pos[id].x, flora.pos[id].z), 1.1 if tree or f.has("stone") else 0.4, Color(0.1, 0.32, 0.12) if tree else (Color(0.45, 0.45, 0.48) if f.has("stone") else Color(0.25, 0.45, 0.18)))
	var build := Omg.mod("structures")
	for b: Object in build.list.values():
		var k: Dictionary = build.info[b.kind]
		var w: float = k.get("w", 0.6)
		var d: float = k.get("d", 0.6)
		var c := Color(0.62, 0.16, 0.12) if k.has("cap") or w > 2.0 else Color(0.95, 0.35, 0.85)
		for s in range(-10, 11):
			for t in range(-10, 11):
				var q: Vector3 = b.at * Vector3(s * 0.1 * w, 0, t * 0.1 * d)
				dot.call(Vector2(q.x, q.z), 0.15, c if t < 8 else Color(1, 0.85, 0.3))
	# Treppen: helle Punkte auf den Wegen
	var steps := 0
	var most := 0
	var longest := mid
	for w: Array in Omg.mod("settlement").all_ways():
		var made := OmgStairs.plan(w[0], w[1], g.height, Omg.mod("settlement").steppable)
		steps += made.steps.size()
		if made.steps.size() > most:
			most = made.steps.size()
			longest = made.steps[most / 2].origin
		for t: Transform3D in made.steps:
			for o in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				dot.call(Vector2(t.origin.x, t.origin.z) + Vector2(t.basis.x.x, t.basis.x.z) * o, 0.15, Color(1, 0.1, 0.9))
	var home: Vector3 = g.place("village")
	print("Grundriss: %d Treppenstufen, der längste Aufgang bei village%+d%+d" % [steps, longest.x - home.x, longest.z - home.z])
	img.save_png(str(a.out))
	print("Grundriss: ", build.list.size(), " Bauten")
	if a.has("paths"):
		var steep := [0, 0, 0, 0, 0, 0, 0, 0]
		for w: Array in g.info.paths:
			for i in w.size() - 1:
				var from := Vector2(w[i][0], w[i][1])
				var to := Vector2(w[i + 1][0], w[i + 1][1])
				var up := absf(g.height(from.x, from.y) - g.height(to.x, to.y)) / maxf(from.distance_to(to), 0.1)
				steep[mini(int(up * 10.0), 7)] += 1
		print("Grundriss: Wegstücke nach Steigung in Zehnteln ", steep)
	get_tree().quit()
