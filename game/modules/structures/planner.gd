class_name OmgPlanner
extends RefCounted
## Grundrisse und Dächer aus Bausatzteilen (Raster 2 m, Wandhöhe 3 m, Dach 45 Grad).
## Ein Plan ist eine Liste aus {k: Teil, p: Ort, y: Drehung in Grad}.

const D4 := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]


static func pc(k: String, p: Vector3, y := 0.0, _c := 0, _t := 0.0) -> Dictionary:
	return {"k": k, "p": p, "y": fposmod(y, 360.0)}


static func moved(plan: Array, at: Vector3, yaw := 0.0) -> Array:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var o := []
	for r in plan:
		o.append({"k": r.k, "p": at + b * r.p, "y": fposmod(r.y + yaw, 360.0)})
	return o


static func rect(w: int, d: int) -> Dictionary:
	var o := {}; for z in d: for x in w: o[Vector2i(x, z)] = true
	return o
static func pos(c: Vector2i, y := 0.0) -> Vector3: return Vector3(c.x * 2.0, y, c.y * 2.0)

## ---------- Dach-Assistent: Walmdach auf beliebigem Grundriss ----------
static func roof(cells: Dictionary, y: float, st: String, kind := "hip", c := 0) -> Array:
	var o := []; if cells.is_empty() or kind == "none": return o
	if kind == "gable": var g := _gable(cells, y, st, c); if g.size(): return g
	if kind == "flat": for q in cells: o.append(pc(st + "_rflat", pos(q, y), 0, c))
	if kind == "battle":
		for q in cells: o.append(pc(st + "_floor", pos(q, y)))
		for q in cells: for i in 4: if not cells.has(q + D4[i]): o.append(pc(st + "_battle", pos(q, y) + Vector3(D4[i].x, 0, D4[i].y), i * 90.0))
	if kind in ["flat", "battle"]: return o
	# Eckpunkte: Abstand zum Rand
	var H := {}; var todo := []
	for q in cells: for e in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var p: Vector2i = q + e; if H.has(p): continue
		var inn := cells.has(p) and cells.has(p - Vector2i(1, 0)) and cells.has(p - Vector2i(0, 1)) and cells.has(p - Vector2i(1, 1)); H[p] = 99 if inn else 0; if not inn: todo.append(p)
	var i := 0
	while i < todo.size():
		var p: Vector2i = todo[i]; i += 1
		for dz in range(-1, 2): for dx in range(-1, 2): var n := p + Vector2i(dx, dz); if H.get(n, -1) > H[p] + 1: H[n] = H[p] + 1; todo.append(n)
	var flat := {}
	for q in cells:
		# Ecken: a(-x,-z) b(+x,-z) c(-x,+z) d(+x,+z)
		var a: int = H[q]; var b: int = H[q + Vector2i(1, 0)]; var e: int = H[q + Vector2i(0, 1)]; var d: int = H[q + Vector2i(1, 1)]; var m := mini(mini(a, b), mini(e, d)); var s := [a > m, b > m, e > m, d > m]; var n := s.count(true); var P := pos(q, y + m * 2.0)
		if n == 0: flat[q] = m
		elif n == 1: o.append(pc(st + "_rout", P, {1: 0.0, 0: 90.0, 2: 180.0, 3: 270.0}[s.find(true)], c))
		elif n == 3: o.append(pc(st + "_rin", P, {2: 0.0, 3: 90.0, 1: 180.0, 0: 270.0}[s.find(false)], c))
		elif s[0] and s[1]: o.append(pc(st + "_slope", P, 0, c))
		elif s[0] and s[2]: o.append(pc(st + "_slope", P, 90, c))
		elif s[2] and s[3]: o.append(pc(st + "_slope", P, 180, c))
		elif s[1] and s[3]: o.append(pc(st + "_slope", P, 270, c))
		else: o.append(pc(st + "_rflat", P, 0, c))
	for q in flat:
		var N := []; for k in 4: N.append(flat.get(q + D4[k], -1) == flat[q])
		var P := pos(q, y + flat[q] * 2.0); var x: bool = N[1] or N[3]; var z: bool = N[0] or N[2]
		if x and z: o.append(pc(st + "_rflat", P, 0, c))
		elif N[1] and N[3]: o.append(pc(st + "_top", P, 0, c))
		elif N[0] and N[2]: o.append(pc(st + "_top", P, 90, c))
		elif N[1]: o.append(pc(st + "_rend", P, 0, c))
		elif N[2]: o.append(pc(st + "_rend", P, 90, c))
		elif N[3]: o.append(pc(st + "_rend", P, 180, c))
		elif N[0]: o.append(pc(st + "_rend", P, 270, c))
		else: o.append(pc(st + "_peak", P, 0, c))
	# Firste zwischen zwei Schraegen
	for p in H:
		if H[p] <= 0: continue
		for v in [Vector2i(1, 0), Vector2i(0, 1)]:
			if H.get(p + v, -1) != H[p]: continue
			var w := Vector2i(v.y, v.x); if H.get(p + w, 99) < H[p] and H.get(p - w, 99) < H[p] and H.get(p + v + w, 99) < H[p] and H.get(p + v - w, 99) < H[p]: o.append(pc(st + "_ridge", Vector3(p.x * 2.0 - 1.0 + v.x, y + H[p] * 2.0, p.y * 2.0 - 1.0 + v.y), 0.0 if v.x else 90.0, c))
	return o
static func bounds(cells: Dictionary) -> Rect2i:
	var a := Vector2i(9999, 9999); var b := Vector2i(-9999, -9999); for q in cells: a = Vector2i(mini(a.x, q.x), mini(a.y, q.y)); b = Vector2i(maxi(b.x, q.x), maxi(b.y, q.y))
	return Rect2i(a, b - a + Vector2i.ONE)
## Satteldach fuer rechteckige Grundrisse samt Giebelwand
static func _gable(cells: Dictionary, y: float, st: String, c: int) -> Array:
	var r := bounds(cells); if r.size.x * r.size.y != cells.size(): return []
	var o := []; var turn := r.size.y > r.size.x; var W := r.size.x if not turn else r.size.y; var T := r.size.y if not turn else r.size.x      # First entlang W, Schraegen ueber T
	var org := pos(r.position, y); var half := T / 2
	for i in W:
		for j in half: o.append(pc(st + "_slope", Vector3(i * 2, j * 2, j * 2), 180, c)); o.append(pc(st + "_slope", Vector3(i * 2, j * 2, (T - 1 - j) * 2), 0, c))
		if T % 2: o.append(pc(st + "_top", Vector3(i * 2, half * 2, half * 2), 0, c))
		else: o.append(pc(st + "_ridge", Vector3(i * 2, half * 2, half * 2 - 1), 0, c))
	for sd in [0, 1]:
		var x := -1.0 if sd == 0 else W * 2.0 - 1.0; var yaw := 270.0 if sd == 0 else 90.0
		for j in half:
			for k in j: for z in [j, T - 1 - j]: o.append(pc(st + "_wall2", Vector3(x, k * 2, z * 2), yaw))
			# Giebel: niedrige Seite liegt lokal bei -X. Drehung 270: -X zeigt nach -Z, Drehung 90: nach +Z
			o.append(pc(st + "_gable", Vector3(x, j * 2, j * 2), 270)); o.append(pc(st + "_gable", Vector3(x, j * 2, (T - 1 - j) * 2), 90))
		if T % 2:
			for k in half: o.append(pc(st + "_wall2" if k != half - 1 or half < 1 else st + "_wall2", Vector3(x, k * 2, half * 2), yaw))
			o.append(pc(st + "_gabletop", Vector3(x, half * 2, half * 2), yaw))
	if not turn: return moved(o, org)
	# gedreht: First entlang Z
	var q := moved(o, Vector3.ZERO, 90.0); return moved(q, org + Vector3(0, 0, (W - 1) * 2.0))


## Wohn- oder Nutzhaus. `o`: style, storeys, roof (hip, gable, flat), seed, win (0..1), up (Stil oben)
static func house(cells: Dictionary, o: Dictionary) -> Array:
	var st: String = o.get("style", "timber")
	var up: String = o.get("up", st)
	var n: int = o.get("storeys", 1)
	var g := OmgRng.new(int(o.get("seed", 1)))
	var out := []
	var edges := []
	for q in cells:
		for i in 4:
			if not cells.has(q + D4[i]):
				edges.append([q, i])
	# Tür an der Vorderseite (+Z), möglichst mittig
	var door: Array = edges[0]
	var best := -1e9
	for e in edges:
		var v: float = (10.0 if e[1] == 0 else 0.0) + e[0].y * 2.0 - absf(e[0].x + 0.5 - bounds(cells).get_center().x) + 0.01 * e[0].x
		if v > best:
			best = v
			door = e
	for s in n:
		var kit := st if s == 0 else up
		var y := s * 3.0
		for q in cells:
			out.append(pc(kit + ("_found" if s == 0 else "_floor"), pos(q, y)))
		for e in edges:
			var d: Vector2i = D4[e[1]]
			var at := pos(e[0], y) + Vector3(d.x, 0, d.y)
			var part := "_wall"
			if s == 0 and e == door:
				part = "_door"
			elif g.f() < o.get("win", 0.45):
				part = "_bigwin" if g.f() < 0.12 else "_window"
			out.append(pc(kit + part, at, e[1] * 90.0))
	out.append_array(roof(cells, n * 3.0, up, o.get("roof", "gable")))
	if o.get("chimney", true):
		var r := bounds(cells)
		out.append(pc(up + "_chimney", Vector3(r.position.x * 2.0 + 0.2, n * 3.0 + 0.6, r.position.y * 2.0 + 0.3)))
	return out


## Offene Halle auf Säulen, z. B. Tempel. `top` ist die Dachform, "none" lässt sie offen.
static func hall(w: int, d: int, st: String, steps := 2, top := "gable") -> Array:
	var out := []
	for k in steps:
		var m := steps - 1 - k
		for z in range(-m, d + m):
			for x in range(-m, w + m):
				if k == steps - 1 or x < 0 or z < 0 or x >= w or z >= d or true:
					out.append(pc(st + "_found", pos(Vector2i(x, z), k * 0.5)))
	var y := steps * 0.5 - 0.5
	for z in d + 1:
		for x in w + 1:
			if x in [0, w] or z in [0, d]:
				out.append(pc(st + "_pillar", Vector3(x * 2.0 - 1.0, y, z * 2.0 - 1.0)))
	for z in d + 1:
		for x in w:
			if z in [0, d]:
				out.append(pc(st + "_beam", Vector3(x * 2.0, y + 3.0, z * 2.0 - 1.0)))
	for x in w + 1:
		for z in d:
			if x in [0, w]:
				out.append(pc(st + "_beam", Vector3(x * 2.0 - 1.0, y + 3.0, z * 2.0), 90.0))
	out.append_array(moved(roof(rect(w, d), 0.0, st, top), Vector3(0, y + 3.0, 0)))
	return out


## Gepflasterter Hof, wahlweise mit vier Ecksäulen und Balken.
static func court(w: int, d: int, st: String, pillars := false) -> Array:
	var out := []
	for q in rect(w, d):
		out.append(pc(st + "_found", pos(q)))
	if pillars:
		for x in [0, w]:
			for z in [0, d]:
				out.append(pc(st + "_pillar", Vector3(x * 2.0 - 1.0, 0, z * 2.0 - 1.0)))
		for x in w:
			out.append(pc(st + "_beam", Vector3(x * 2.0, 3.0, -1.0)))
		for z in d:
			for x in [0, w]:
				out.append(pc(st + "_beam", Vector3(x * 2.0 - 1.0, 3.0, z * 2.0), 90.0))
	return out


## Langhaus mit Turm an der Rückseite, z. B. Kathedrale oder Rathaus.
static func church(w: int, d: int, o: Dictionary) -> Array:
	var st: String = o.get("style", "stone")
	var out := house(rect(w, d), {"style": st, "storeys": o.get("storeys", 2), "roof": "gable", "seed": o.get("seed", 1), "win": o.get("win", 0.7), "chimney": false})
	var up := int(o.get("tower", 4))
	out.append_array(moved(house(rect(2, 2), {"style": st, "storeys": up, "roof": "hip", "seed": int(o.get("seed", 1)) + 7, "win": 0.5, "chimney": false}), Vector3(w - 2.0, 0, -4.0)))
	return out


## Rundweg aus Bögen um einen offenen Kampfplatz.
static func arena(w: int, d: int, st: String) -> Array:
	var out := []
	var all := rect(w, d)
	for q in all:
		var rim: bool = q.x == 0 or q.y == 0 or q.x == w - 1 or q.y == d - 1
		if not rim:
			continue
		out.append(pc(st + "_found", pos(q)))
		out.append(pc(st + "_floor", pos(q, 3.0)))
		for i in 4:
			var n: Vector2i = q + D4[i]
			var side := Vector3(D4[i].x, 0, D4[i].y)
			if not all.has(n):
				out.append(pc(st + "_arch", pos(q) + side, i * 90.0))
				out.append(pc(st + "_battle", pos(q, 3.0) + side, i * 90.0))
			elif n.x > 0 and n.y > 0 and n.x < w - 1 and n.y < d - 1:
				out.append(pc(st + "_arch", pos(q) + side, i * 90.0))
	return out


## Bogenreihe mit Wasserrinne entlang X.
static func aqueduct(w: int, st: String) -> Array:
	var out := []
	for x in w:
		out.append(pc(st + "_found", Vector3(x * 2.0, 0, 0)))
		for z in [-0.6, 0.6]:
			out.append(pc(st + "_arch", Vector3(x * 2.0, 0, z), 0.0 if z > 0.0 else 180.0))
		out.append(pc("decor_channel", Vector3(x * 2.0, 3.0, 0)))
	return out


## Brücke entlang +X, `cells` Felder lang.
static func bridge(cells: int, st: String, deep: float) -> Array:
	var out := []
	for x in cells:
		var arch := sin(PI * (x + 0.5) / cells) * 0.0
		for z in 2:
			out.append(pc(st + "_floor", Vector3(x * 2.0, arch, z * 2.0 - 1.0)))
			out.append(pc(st + "_rail", Vector3(x * 2.0, arch, 1.92 if z == 1 else -1.92), 0.0 if z == 1 else 180.0))
		if x % 2 == 0:
			var h := 0.0
			while h < deep:
				h += 3.0
				for z in [-1.5, 1.5]:
					out.append(pc("stone_pillar", Vector3(x * 2.0, arch - h - 0.05, z)))
	return out
