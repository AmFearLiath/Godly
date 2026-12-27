class_name OmgTrim
extends RefCounted
## Zierrat und Gebrauchsspuren an Bauteilen: Feldsteinsockel, Eckquader, Stufen, Banner, Efeu, Blumenkästen, Vorräte.
## Reines Bild: hängt am Bauteil und verschwindet mit ihm; Bauplan, Spielstand und Netz kennen es nicht.

static var _meshes: Dictionary = {}


## Was an einem Teil hängt: [[Netzname, Lage im Teil], ...]. `y` Höhe im Haus, `corner` Wandende an einer Hausecke.
static func of(type: String, y: float, corner: bool, home: bool, seed_value: int) -> Array:
	var style := type.get_slice("_", 0)
	var part := type.get_slice("_", 1)
	var r := OmgRng.new(seed_value)
	var out: Array = []
	if part == "beam" and home and style in ["marble", "stone"] and r.f() < 0.5:
		out.append(["trim_flag", Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0))])
	if home and style in ["timber","wood"]:
		if part=="slope" and r.f()<.33:
			out.append(["trim_dormer", Transform3D.IDENTITY])
		if part in ["wall","window","door"]:
			out.append(["trim_frame", Transform3D.IDENTITY])
		if (part=="wall" and corner and y<.1) or part=="door":
			out.append(["trim_lamp", Transform3D(Basis.IDENTITY, Vector3(.84,0,0))])
	if not part in ["wall", "window", "bigwin", "door"]:
		return out
	var low := y < 0.1
	if low and style in ["wood", "timber"]:
		out.append(["trim_plinth_%d" % r.below(3) if part != "door" else "trim_step", Transform3D.IDENTITY])
		if corner:
			out.append(["trim_corner_%d" % r.below(2), Transform3D(Basis.IDENTITY, Vector3(1, 0, 0))])
	if home and low and style in ["timber","wood"]:
		if part == "door":
			out.append(["trim_canopy_%d" % r.below(3), Transform3D.IDENTITY])
		elif part == "window" or (part == "wall" and not corner):
			out.append(["trim_garden_%d" % r.below(3), Transform3D.IDENTITY])
	var luck := r.f()
	if part == "window" and style != "marble" and luck < 0.88:
		out.append(["trim_box_%d" % r.below(3), Transform3D.IDENTITY])
	elif part == "wall" and home:
		if not low and luck < 0.37 or low and luck > 0.92:
			out.append(["trim_banner", Transform3D(Basis.IDENTITY, Vector3(0, 0.05 if low else 0.0, 0))])
		elif low and luck < 0.32:
			out.append(["trim_ivy_%d" % r.below(2), Transform3D(Basis.from_scale(Vector3(1 if r.f() < 0.5 else -1, 1, 1)), Vector3.ZERO)])
		elif low and luck < 0.49 and (corner or not style in ["timber","wood"]):
			var what: String = ["decor_woodpile", "decor_barrel", "decor_crate"][r.below(3)]
			var size := 0.8 if what == "decor_woodpile" else 0.85
			out.append([what, Transform3D(Basis(Vector3.UP, r.between(-0.12, 0.12)).scaled(Vector3.ONE * size), Vector3(r.between(-0.35, 0.35), -0.22, 0.72))])
	return out


## Pflanzen lesen die Zusatzwerte je Stück anders als feste Teile.
static func leafy(name: String) -> bool:
	return name.begins_with("trim_garden") or name.begins_with("trim_ivy") or name.begins_with("trim_box")


static func mesh(name: String) -> Mesh:
	if not _meshes.has(name):
		var n := int(name.get_slice("_", 2)) if name.get_slice_count("_") > 2 else 0
		var m: ArrayMesh
		match name.get_slice("_", 1):
			"plinth": m = _plinth(n, false)
			"step": m = _plinth(7, true)
			"corner": m = _corner(n)
			"ivy": m = _ivy(n)
			"dormer": m = _dormer()
			"frame": m = _frame()
			"lamp": m = _lamp()
			"garden": m = _garden(n)
			"canopy": m = _canopy(n)
			"box": m = _box(n)
			"banner": m = _banner(true)
			"flag": m = _banner(false)
		_meshes[name] = m
	return _meshes[name]


# ---------------------------------------------------------------- Bausteine

static func _tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _done(parts: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for p in parts:
		p[0].index()
		p[0].generate_tangents()
		p[0].commit(m)
		m.surface_set_material(m.get_surface_count() - 1, p[1] if p[1] is Material else OmgMaterials.named(p[1]))
	return m


## Rundlich behauener Stein; `open` nennt Seiten, die nie zu sehen sind.
static func _stone(st: SurfaceTool, r: OmgRng, from: Vector3, to: Vector3, tone: Color, open := "") -> void:
	var c := (from + to) * 0.5
	var h := (to - from) * 0.5
	var e := minf(minf(h.x, h.y), h.z) * 0.42
	var p: Array = []
	for i in 8:
		var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		p.append([c + s * h + Vector3(r.between(-1, 1), r.between(-1, 1), r.between(-1, 1)) * e * 0.55, s])
	var shift := Vector2(r.f(), r.f()) * 3.0
	var hidden := open.split(",", false)
	for f in [["x", Vector3.RIGHT, [1, 3, 7, 5]], ["-x", Vector3.LEFT, [0, 4, 6, 2]], ["y", Vector3.UP, [2, 6, 7, 3]], ["-y", Vector3.DOWN, [0, 1, 5, 4]], ["z", Vector3.BACK, [4, 5, 7, 6]], ["-z", Vector3.FORWARD, [0, 2, 3, 1]]]:
		if f[0] in hidden:
			continue
		var n: Vector3 = f[1]
		var side := Vector3(n.y + n.z, n.x, 0) if absf(n.z) + absf(n.y) > 0.5 else Vector3(0, 0, 1)
		var over := n.cross(side)
		var mid := Vector3.ZERO
		for k in f[2]:
			mid += p[k][0] * 0.25
		var inner: Array = []
		for k in f[2]:
			var q: Vector3 = p[k][0]
			inner.append(q.lerp(mid, 0.24) + n * e * 0.55)
		var put := func(q: Vector3, nn: Vector3, ao: float) -> void:
			st.set_color(Color(tone.r, tone.g, tone.b, ao))
			st.set_normal(nn.normalized())
			st.set_uv(Vector2(q.dot(side), q.dot(over)) * 0.55 + shift)
			st.add_vertex(q)
		for t in [[0, 2, 1], [0, 3, 2]]:
			for k in t:
				put.call(inner[k], n + p[f[2][k]][1] * 0.18, 1.0)
		for k in 4:
			var a: int = k
			var b: int = (k + 1) % 4
			var na: Vector3 = p[f[2][a]][1]
			var nb: Vector3 = p[f[2][b]][1]
			put.call(p[f[2][a]][0], n + na * 0.8, 0.45)
			put.call(inner[a], n + na * 0.18, 1.0)
			put.call(inner[b], n + nb * 0.18, 1.0)
			put.call(p[f[2][a]][0], n + na * 0.8, 0.45)
			put.call(inner[b], n + nb * 0.18, 1.0)
			put.call(p[f[2][b]][0], n + nb * 0.8, 0.45)


static func _tone(r: OmgRng) -> Color:
	var v := r.between(0.40, 0.66)
	return Color(v * r.between(1.00, 1.14), v, v * r.between(0.78, 0.94))


## Sockel aus drei Lagen Feldstein, 2 m lang; mit `door` bleibt die Öffnung frei und bekommt Stufen.
static func _plinth(n: int, door: bool) -> ArrayMesh:
	var r := OmgRng.new(40 + n)
	var st := _tool()
	var rows := [-0.62, -0.20, 0.20, 0.56]
	for j in 3:
		var x := -1.04 - r.f() * 0.10
		while x < 0.98:
			var w := r.between(0.26, 0.58)
			var to := x + w if x + w < 0.82 else 1.04 + r.f() * 0.10
			var high: float = rows[j + 1] + (r.between(-0.05, 0.09) if j == 2 else r.between(-0.02, 0.02))
			if not door or to < -0.52 or x > 0.52 or to - x > 1.2:
				_stone(st, r, Vector3(x + 0.012, rows[j] + 0.012, 0.02), Vector3(to - 0.012, high - 0.012, 0.20 + r.between(0.0, 0.07) + (2 - j) * 0.025), _tone(r), "-z,-y,")
			x = to
	if door:
		for s in [[-0.68, 0.0, 0.42, -0.42], [-0.86, -0.17, 0.78, -0.55]]:
			var cut := r.between(-0.2, 0.2)
			var t := _tone(r)
			_stone(st, r, Vector3(s[0], s[3], 0.05), Vector3(cut - 0.01, s[1] + 0.02, s[2]), t, "-z,-y,")
			_stone(st, r, Vector3(cut + 0.01, s[3], 0.05), Vector3(-s[0], s[1], s[2] + 0.04), _tone(r), "-z,-y,")
	else:
		# Mörtel hinter den Fugen
		for q in [Vector3(-1, -0.6, 0.15), Vector3(1, 0.5, 0.15), Vector3(1, -0.6, 0.15), Vector3(-1, -0.6, 0.15), Vector3(-1, 0.5, 0.15), Vector3(1, 0.5, 0.15)]:
			st.set_color(Color(0.20, 0.17, 0.14, 0.6))
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(q.x, q.y) * 0.5)
			st.add_vertex(q)
	return _done([[st, "stone"]])


## Eckquader, abwechselnd lang und kurz.
static func _corner(n: int) -> ArrayMesh:
	var r := OmgRng.new(70 + n)
	var st := _tool()
	var y := -0.62
	for j in 4:
		var h := r.between(0.32, 0.40)
		var a := 0.30 if (j + n) % 2 == 0 else 0.14
		_stone(st, r, Vector3(-a, y, -0.44 + a), Vector3(0.28, y + h - 0.02, 0.28), _tone(r), "-y," if j == 0 else "")
		y += h
	return _done([[st, "stone"]])


static func _card(st: SurfaceTool, at: Vector3, right: Vector3, up: Vector3, uv: Rect2, tone: Color, low := 1.0) -> void:
	var n := right.cross(up).normalized()
	for q in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
		st.set_color(Color(tone.r, tone.g, tone.b, tone.a * (low if q[1] < 0 else 1.0)))
		st.set_normal((n + Vector3.UP * 0.25 + right * q[0] * 0.3).normalized())
		st.set_uv(uv.position + uv.size * Vector2((q[0] + 1) * 0.5, (1 - q[1]) * 0.5))
		st.add_vertex(at + right * q[0] + up * q[1])


const IVY := Rect2(0.755, 0.505, 0.235, 0.485)
const TUFT := Rect2(0.255, 0.01, 0.235, 0.48)
const BLOOM := Rect2(0.262, 0.53, 0.226, 0.44)


## Efeu, der von einer Ecke aus die Wand hochklettert.
static func _ivy(n: int) -> ArrayMesh:
	var r := OmgRng.new(90 + n)
	var st := _tool()
	for i in 15:
		var t := i / 14.0
		var wide := lerpf(0.75, 0.30, t)
		var at := Vector3(-0.35 + r.between(-wide, wide), lerpf(-0.05, 2.75, t) + r.between(-0.1, 0.1), 0.20 + r.between(0.0, 0.10))
		var s := r.between(0.34, 0.52) * lerpf(1.1, 0.75, t)
		var turn := Basis(Vector3.BACK, r.between(-0.9, 0.9)) * Basis(Vector3.UP, r.between(-0.35, 0.35)) * Basis(Vector3.RIGHT, r.between(-0.25, 0.10))
		var v := r.between(0.34, 0.62)
		_card(st, at, turn.x * s * 0.8, turn.y * s, IVY, Color(v * 0.72, v, v * 0.42, lerpf(0.6, 1.0, t)))
	return _done([[st, "leaf"]])


## Blumenkasten unter dem Fenster.
static func _box(n: int) -> ArrayMesh:
	var r := OmgRng.new(110 + n)
	var wood := _tool()
	_stone(wood, r, Vector3(-0.50, 0.74, 0.17), Vector3(0.50, 0.95, 0.42), Color(0.55, 0.38, 0.26), "-z,")
	var st := _tool()
	for i in 9:
		var x := lerpf(-0.42, 0.42, i / 8.0)
		var turn := Basis(Vector3.UP, r.between(-0.8, 0.8)) * Basis(Vector3.RIGHT, r.between(-0.2, 0.7))
		var v := r.between(0.45, 0.75)
		_card(st, Vector3(x, 1.02 + r.between(-0.02, 0.05), 0.30), turn.x * 0.13, turn.y * 0.17, TUFT, Color(v * 0.6, v, v * 0.35, 0.9), 0.5)
	var hue: Array = [[Color(1.0, 0.25, 0.28), Color(1.0, 0.86, 0.90)], [Color(1.0, 0.72, 0.20), Color(1.0, 0.95, 0.80)], [Color(0.62, 0.45, 1.0), Color(1.0, 0.62, 0.86)]][n]
	for i in 11:
		var turn := Basis(Vector3.UP, r.between(-0.7, 0.7)) * Basis(Vector3.RIGHT, r.between(-1.0, 0.1))
		var s := r.between(0.085, 0.123)
		_card(st, Vector3(r.between(-0.46, 0.46), 1.08 + r.between(-0.06, 0.13), 0.36 + r.between(-0.03, 0.10)), turn.x * s, turn.y * s, BLOOM, hue[i % 2])
	return _done([[wood, "wood"], [st, "leaf"]])


## Tuch mit dem Zeichen des Gottes, an einer Stange vor der Wand oder frei am Balken.
static func _banner(wall: bool) -> ArrayMesh:
	var st := _tool()
	var z := 0.36 if wall else 0.0
	var top := 2.72 if wall else 0.0
	const W := 6
	const H := 12
	var p := func(i: int, j: int) -> Vector3: return Vector3((float(i) / W - 0.5) * 0.92, top - float(j) / H * 1.95, z)
	for j in H:
		for i in W:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_normal(Vector3.BACK)
				st.set_color(Color.WHITE)
				st.set_uv(Vector2(float(i + q[0]) / W, float(j + q[1]) / H))
				st.add_vertex(p.call(i + q[0], j + q[1]))
	var cloth := ShaderMaterial.new()
	cloth.shader = load("res://shaders/banner.gdshader")
	cloth.set_shader_parameter("cloth_a", OmgMaterials.tex("cloth_a"))
	cloth.set_shader_parameter("cloth_n", OmgMaterials.tex("cloth_n"))
	var parts := [[st, cloth]]
	if wall:
		var r := OmgRng.new(3)
		var wood := _tool()
		_stone(wood, r, Vector3(-0.60, top - 0.03, z - 0.035), Vector3(0.60, top + 0.04, z + 0.035), Color(0.50, 0.34, 0.22))
		for x in [-0.38, 0.38]:
			_stone(wood, r, Vector3(x - 0.03, top - 0.02, 0.06), Vector3(x + 0.03, top + 0.05, z), Color(0.45, 0.30, 0.20))
		parts.append([wood, "wood"])
	return _done(parts)


## Niedrige Stauden vor dem Sockel. Pflanzen bewegen sich mit dem vorhandenen Blattshader.
static func _garden(n: int) -> ArrayMesh:
	var r := OmgRng.new(311+n)
	var st := _tool()
	var hue: Color = [Color("c278ff"),Color("ff4549"),Color("ffb930")][n]
	for i in 13:
		var at := Vector3(r.between(-.82,.82), .14, r.between(.54,.91))
		var size := r.between(.38,.72)
		var rot := Basis(Vector3.UP,r.between(-1.3,1.3))*Basis(Vector3.RIGHT,-.4)
		var tone := Color(.34,.62,.18).darkened(r.between(0.,.42))
		_card(st,at,rot.x*size,rot.y*size,TUFT,tone,.25)
		_card(st,at,rot.z*size,rot.y*size,TUFT,tone,.25)
		for j in 3:
			var q := at + Vector3(r.between(-.18,.18), size*(.72-.17*j), r.between(-.15,.15))
			var bloom := hue.lightened(r.between(0.,.36)) if i%4 else Color("fff3bc")
			_card(st,q,rot.x*.16,rot.y*.17,BLOOM,bloom)
	return _done([[st,"leaf"]])


## Gestreiftes Leinentuch mit durchhängender Bahn und Bogenkante.
static func _canopy(n: int) -> ArrayMesh:
	var cloth := _tool()
	var wood := _tool()
	var r := OmgRng.new(74)
	var hue: Color = [Color("257ac1"),Color("bc3135"),Color("079690")][n]
	for i in 9:
		var tone := hue if i%2==0 else Color("ffecb3")
		var x := (i-4)*.22
		for j in 4:
			var slope := -0.62+j*.145
			var axis := Vector3(0,slope,1)*.177
			var pos := Vector3(x,2.77-.22*j+.0255*j*(j-1),.16+j*.354)
			_card(cloth,pos+axis,Vector3.RIGHT*.11,-axis,Rect2(0,0,.2,.3),tone)
		_card(cloth,Vector3(x,2.055,1.575),Vector3.RIGHT*.11,Vector3.UP*.15,Rect2(0,0,.2,.3),tone)
		_card(cloth,Vector3(x,1.93,1.575),Vector3.RIGHT*.076,Vector3.UP*.066,Rect2(0,0,.2,.1),tone)
	for x in [-.91,.91]:
		_stone(wood,r,Vector3(x-.045,2.12,.1),Vector3(x+.045,2.2,1.64),Color(.51,.32,.14))
	return _done([[cloth,"cloth"],[wood,"wood"]])


## Balken zwischen zwei Punkten mit Fasen und quer zur Länge laufender Maserung.
static func _beam(st: SurfaceTool, start: Vector3, end: Vector3, w: float, depth: float, color: Color) -> void:
	var axis := (end-start).normalized()
	var back := Vector3.BACK if absf(axis.z)<.95 else Vector3.UP
	var x := axis.cross(back).normalized()
	var z := x.cross(axis)
	var profile := [Vector2(-.8,-1.),Vector2(.8,-1.),Vector2(1.,-.8),Vector2(1.,.8),Vector2(.8,1.),Vector2(-.8,1.),Vector2(-1.,.8),Vector2(-1.,-.8)]
	for i in 8:
		var u: Vector2 = profile[i]
		var v: Vector2 = profile[(i+1)%8]
		var normal := (x*(u.x+v.x)+z*(u.y+v.y)).normalized()
		for q in [0,1,3,0,3,2]:
			var p := u if q%2==0 else v
			st.set_color(color)
			st.set_normal(normal)
			st.set_uv(Vector2(.17*(q%2),0. if q<2 else start.distance_to(end)*.74))
			st.add_vertex((start if q<2 else end)+x*w*p.x+z*depth*p.y)
		for point in [start,end]:
			var sign_ := 1. if point==end else -1.
			for p in [Vector2.ZERO,u,v] if sign_>0. else [Vector2.ZERO,v,u]:
				st.set_color(color.darkened(.28))
				st.set_normal(axis*sign_)
				st.set_uv(p*.14)
				st.add_vertex(point+x*w*p.x+z*depth*p.y)


static func _frame() -> ArrayMesh:
	var st := _tool()
	var oak := Color(.42,.255,.135)
	_beam(st,Vector3(-1,2.88,.16),Vector3(1,2.88,.16),.116,.114,oak)
	for side in [-1.,1.]:
		_beam(st,Vector3(side*.96,1.94,.165),Vector3(side*.28,2.84,.165),.087,.072,oak)
	_beam(st,Vector3(.945,0.,.122),Vector3(.945,2.88,.122),.094,.109,oak)
	return _done([[st,"wood"]])


## Eine vorstehende Gaube samt Kehlbalken und beleuchtetem Sprossenfenster.
static func _dormer() -> ArrayMesh:
	var st := _tool()
	var glass := _tool()
	var oak := Color(.54,.30,.15)
	var r := OmgRng.new(37)
	_stone(st,r,Vector3(-.69,.13,-.39),Vector3(.69,1.19,.826),oak,"-y,-z")
	_stone(glass,r,Vector3(-.46,.36,.95),Vector3(.46,1.115,1.04),Color(1.,.76,.29),"-z")
	for x in [-.47,0.,.47]:
		_beam(st,Vector3(x,.3,1.066),Vector3(x,1.19,1.066),.04,.04,oak)
	for y in [.34,.75,1.13]:
		_beam(st,Vector3(-.53,y,1.065),Vector3(.53,y,1.065),.046,.043,oak)
	for side in [-1.,1.]:
		var a := Vector3(0,1.84,.46)
		var b := Vector3(side*.87,1.02,.46)
		_beam(st,a,b,.105,.87,Color(.49,.144,.065))
		_beam(st,a+Vector3.BACK*.9,b+Vector3.BACK*.9,.12,.099,oak)
	_beam(st,Vector3(-.54,1.2,.72),Vector3(.54,1.2,.72),.102,.288,oak)
	_beam(st,Vector3(-.29,1.38,.72),Vector3(.29,1.38,.72),.1,.288,oak)
	_beam(st,Vector3(0,1.12,.96),Vector3(0,1.74,.96),.11,.095,oak)
	_beam(st,Vector3(-.76,.26,1.),Vector3(.76,.26,1.),.092,.18,oak)
	return _done([[st,"wood"],[glass,"pane"]])


static func _lamp() -> ArrayMesh:
	var st := _tool()
	var light := _tool()
	var bronze := Color(.31,.17,.061)
	var r := OmgRng.new(39)
	_beam(st,Vector3(0,2.39,.12),Vector3(0,2.39,.84),.058,.061,bronze)
	_beam(st,Vector3(0,2.4,.70),Vector3(0,2.05,.70),.028,.028,bronze)
	_stone(light,r,Vector3(-.145,1.68,.555),Vector3(.145,2.08,.845),Color(1.,.57,.14))
	for y in [1.67,2.08]:
		_beam(st,Vector3(-.205,y,.70),Vector3(.205,y,.70),.051,.20,bronze)
	for x in [-.14,.14]:
		_beam(st,Vector3(x,1.67,.85),Vector3(x,2.09,.85),.022,.021,bronze)
	return _done([[st,"metal"],[light,"glowing"]])
