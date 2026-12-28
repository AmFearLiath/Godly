class_name OmgTrim
extends RefCounted
## Zierrat und Gebrauchsspuren an Bauteilen: Feldsteinsockel, Eckquader, Stufen, Banner, Efeu, Blumenkästen, Vorräte.
## Reines Bild: hängt am Bauteil und verschwindet mit ihm; Bauplan, Spielstand und Netz kennen es nicht.

const Joinery = preload("res://modules/structures/joinery.gd")
static var _meshes: Dictionary = {}


## Was an einem Teil hängt: [[Netzname, Lage im Teil], ...]. `y` Höhe im Haus, `corner` Wandende an einer Hausecke.
static func of(type: String, y: float, corner: bool, home: bool, seed_value: int) -> Array:
	var style := type.get_slice("_", 0)
	var part := type.get_slice("_", 1) if type.contains("_") else ""
	var r := OmgRng.new(seed_value)
	var out: Array = []
	var bay := false
	if type=="decor_bannerpole":
		out.append(["trim_flag",Transform3D(Basis.from_scale(Vector3(1.05,1.77,1.)),Vector3(.6,4.95,.044))])
	elif type=="decor_well":
		out.append(["trim_spring",Transform3D.IDENTITY])
	elif type=="decor_planter":
		out.append(["trim_posy_"+str(seed_value%3),Transform3D.IDENTITY])
	elif type=="decor_stall":
		out.append(["trim_fair",Transform3D.IDENTITY])
	if part == "beam" and home and style in ["marble", "stone", "mist", "pearl", "thorn"] and (y>3.5 or r.f()<.5):
		out.append(["trim_flag",Transform3D(Basis.from_scale(Vector3(1.34,1.29,1.)),Vector3(0,-.02,0))])
	if style in ["mist","pearl","thorn"]:
		if part=="gable": out.append(["trim_verge",Transform3D.IDENTITY])
		if part=="door":
			out.append(["trim_lamp",Transform3D(Basis.from_scale(Vector3(1,1,.84)),Vector3(.803,0,.0))])
			out.append(["trim_stoop",Transform3D(Basis.from_scale(Vector3(1,1,.67)),Vector3.ZERO)])
		if part=="slope":
			out.append(["trim_icicles",Transform3D.IDENTITY])
		if part in ["window","bigwin"] and y<.1:
			out.append(["trim_box_"+str(seed_value%3),Transform3D.IDENTITY])
		return out
	if home and style in ["timber","wood"]:
		if part=="chimney" and r.f()<.67:
			out.append(["trim_stack",Transform3D(Basis.from_scale(Vector3(1 if r.f()<.5 else -1,1,1)),Vector3.ZERO)])
		if part=="slope" and absf(y-snappedf(y,3.))<.01:
			out.append(["trim_eaves",Transform3D.IDENTITY])
			out.append(["trim_icicles",Transform3D.IDENTITY])
			if r.f()<.36:
				# Die Dachzelle beginnt einen Meter hinter der Fassade.
				var size := Vector3(r.between(.76,1.),r.between(.87,1.14),r.between(.89,1.075))
				out.append(["trim_dormer",Transform3D(Basis.from_scale(size),Vector3.ZERO)])
		if part=="gable":
			out.append(["trim_verge",Transform3D.IDENTITY])
		if part in ["window","bigwin"] and r.f()<(.24 if y<.1 else .41):
			bay = true
			out.append(["trim_bay",Transform3D.IDENTITY])
		elif part in ["window","bigwin"]:
			out.append(["trim_casement_%d" % int(part=="bigwin"),Transform3D.IDENTITY])
		if part=="door":
			out.append(["trim_entrance",Transform3D.IDENTITY])
		if part in ["wall","window","door"]:
			out.append(["trim_frame", Transform3D.IDENTITY])
		if (part=="wall" and corner and y<.1) or part=="door":
			out.append(["trim_lamp", Transform3D(Basis.IDENTITY, Vector3(.877,0,.184))])
	if not part in ["wall", "window", "bigwin", "door"]:
		return out
	var low := y < 0.1
	if low and part=="door":
		out.append(["trim_clear",Transform3D.IDENTITY])
	if low and style in ["wood", "timber"]:
		if part != "door":
			out.append(["trim_plinth_%d" % r.below(3),Transform3D.IDENTITY])
		elif home and r.f()<.52:
			out.append(["trim_stoop",Transform3D.IDENTITY])
		else:
			out.append(["trim_step",Transform3D(Basis.from_scale(Vector3(1,1,.87)),Vector3.ZERO)])
		if corner:
			out.append(["trim_corner_%d" % r.below(2), Transform3D(Basis.IDENTITY, Vector3(1, 0, 0))])
	if bay: return out
	if home and low and style in ["timber","wood"]:
		if part=="wall" and not corner and r.f()<.26:
			out.append(["trim_annex",Transform3D.IDENTITY])
			return out
		if part == "door" and r.f()<.55:
			out.append(["trim_canopy_%d" % r.below(3), Transform3D(Basis.from_scale(Vector3(1,1,.46)),Vector3.ZERO)])
		elif part == "window" or (part == "wall" and not corner):
			out.append(["trim_garden_%d" % r.below(3),Transform3D(Basis.from_scale(Vector3(1,1,.54)),Vector3.ZERO)])
	var luck := r.f()
	if part in ["window","bigwin"] and style != "marble" and luck < 0.95:
		out.append(["trim_box_%d" % r.below(3), Transform3D.IDENTITY])
	elif part == "wall" and home:
		if not low and luck < 0.37 or low and luck > 0.92:
			out.append(["trim_banner", Transform3D(Basis.IDENTITY, Vector3(0, 0.05 if low else 0.0, 0))])
		elif low and luck < 0.32:
			out.append(["trim_ivy_%d" % r.below(2), Transform3D(Basis.from_scale(Vector3(1 if r.f() < 0.5 else -1, 1, 1)), Vector3.ZERO)])
		elif low and luck < 0.49 and (corner or not style in ["timber","wood"]):
			var what: String = ["decor_woodpile", "decor_barrel", "decor_crate"][r.below(3)]
			var size := 0.74 if what == "decor_woodpile" else 0.66
			out.append([what, Transform3D(Basis(Vector3.UP, r.between(-0.12, 0.12)).scaled(Vector3.ONE * size), Vector3(r.between(-0.35, 0.35), -0.22, 0.513))])
	return out


## Pflanzen lesen die Zusatzwerte je Stück anders als feste Teile.
static func leafy(name: String) -> bool:
	return name.begins_with("trim_posy") or name.begins_with("trim_garden") or name.begins_with("trim_ivy") or name.begins_with("trim_box")


static func mesh(name: String) -> Mesh:
	if not _meshes.has(name):
		var n := int(name.get_slice("_", 2)) if name.get_slice_count("_") > 2 else 0
		var m: ArrayMesh
		var tag := name.trim_prefix("trim_").trim_prefix("decor_").get_slice("_",0)
		match tag:
			"icicles","clear": m = _winter(tag=="clear")
			"spring": m = _spring()
			"fair": m = _fair()
			"posy": m = _posy(n)
			"plinth": m = _plinth(n, false)
			"step": m = _plinth(7, true)
			"corner": m = _corner(n)
			"ivy": m = _ivy(n)
			"casement": m = _casement(n==1)
			"entrance": m = _entrance()
			"eaves": m = _eaves()
			"verge": m = _verge()
			"dormer": m = _dormer()
			"bay": m = _bay()
			"annex": m = _annex()
			"stack": m = _stack()
			"stoop": m = _stoop()
			"frame": m = _frame()
			"lamp": m = _lamp()
			"garden": m = _garden(n)
			"canopy": m = _canopy(n)
			"box": m = _box(n)
			"banner": m = _banner(true)
			"flag": m = _banner(false)
		# Bei 1080p verschwinden schmale Zierleisten lange vor dem Dachfirst.
		if tag in ["bay","annex","stack","stoop","canopy","dormer"]:
			m.set_meta("detail_m",56.)
		elif tag in ["lamp","box","posy","garden","icicles","clear","ivy","corner","plinth","step"]:
			m.set_meta("detail_m",73.)
		elif tag in ["casement","eaves","entrance","frame","verge"]:
			m.set_meta("detail_m",114.)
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
		var material: Material
		match p[1]:
			"beam": material = Joinery.finish(Joinery.Surface.BEAM)
			"goldglass": material = Joinery.finish(Joinery.Surface.GLASS)
			"ashlar","stone": material = Joinery.finish(Joinery.Surface.STONE)
			"wood": material = Joinery.finish(Joinery.Surface.OAK)
			_: material = p[1] if p[1] is Material else OmgMaterials.named(p[1])
		m.surface_set_material(m.get_surface_count()-1,material)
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
		var v := r.between(0.12, 0.35)
		_card(st, at, turn.x * s * 0.8, turn.y * s, IVY, Color(v * 0.72, v, v * 0.42, lerpf(0.6, 1.0, t)))
	return _done([[st, "leaf"]])


## Blumenkasten unter dem Fenster.
static func _box(n: int) -> ArrayMesh:
	var r := OmgRng.new(110 + n)
	var wood := _tool()
	_stone(wood, r, Vector3(-0.63, 0.72, 0.19), Vector3(0.63, 0.95, 0.57), Color(0.55, 0.38, 0.26), "-z,")
	var st := _tool()
	for i in 9:
		var x := lerpf(-0.42, 0.42, i / 8.0)
		var turn := Basis(Vector3.UP, r.between(-0.8, 0.8)) * Basis(Vector3.RIGHT, r.between(-0.2, 0.7))
		var v := r.between(0.45, 0.75)
		_card(st, Vector3(x, 1.02 + r.between(-0.02, 0.05), 0.30), turn.x * 0.28, turn.y * 0.31, TUFT, Color(v * 0.6, v, v * 0.35, 0.9), 0.5)
	var hue: Array = [[Color(.79,.014,.047), Color(.65,.044,.23)], [Color(1.,.32,.015), Color(.99,.74,.19)], [Color(.24,.044,.86),Color(.88,.07,.45)]][n]
	for i in 15:
		var turn := Basis(Vector3.UP, r.between(-0.7, 0.7)) * Basis(Vector3.RIGHT, r.between(-1.0, 0.1))
		var s := r.between(0.115, 0.195)
		_card(st, Vector3(r.between(-0.575, 0.575), 1.09 + r.between(-0.06, 0.13), 0.52 + r.between(-0.03, 0.10)), turn.x * s, turn.y * s, BLOOM, hue[i % 2])
	for side: float in [-1.,1.]:
		_beam(wood,Vector3(side*.43,.46,.17),Vector3(side*.43,.76,.53),.063,.068,Color(.39,.21,.115))
		for j in 4:
			var size := r.between(.156,.266)
			var pos := Vector3(side*(.49+r.between(-.1,.14)),.965-.092*j,.602+j*.022)
			var turn := Basis(Vector3.BACK,side*(.35*j-.42))
			_card(st,pos,turn.x*size,turn.y*size,IVY,Color(.093,.228,.027))
			if j%2==0:
				_card(st,pos+Vector3.BACK*.056,turn.x*.12,turn.y*.113,BLOOM,hue[0])
	return _done([[wood,"beam"],[st,"leaf"]])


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
	return _done([[st,"beam"]])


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
	return _done([[st,"beam"],[glass,"goldglass"]])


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


## Segmentbogen. Die Deckplatte jedes Keilsteins ist leicht zurückgesetzt.
static func _arch(st: SurfaceTool, center: Vector3, radius: float, width: float, depth: float, stone: bool) -> void:
	var pieces := 11 if stone else 12
	for i in pieces:
		var step := PI/pieces
		var left := step*(i+.034)
		var right := step*(i+.966)
		var mid := (left+right)*.5
		var keystone := stone and i==5
		var w := width*(1.21 if keystone else 1.)
		var tone := Color(.61,.51,.36) if stone else Color(.45,.24,.125)
		tone *= .91+.18*cos(float(i)*4.6)
		var lift := .062 if keystone else .016*sin(i*3.71)
		var front := center+Vector3.BACK*(lift+depth)
		var a := Vector3(cos(left),sin(left),0)
		var b := Vector3(cos(right),sin(right),0)
		var corners := [a*radius,a*(radius+w),b*(radius+w),b*radius]
		var inside := Vector3(cos(mid),sin(mid),0)*(radius+w*.5)
		for j in 4:
			var start: Vector3 = corners[j]
			var end: Vector3 = corners[(j+1)%4]
			var n := (end-start).cross(Vector3.BACK).normalized()
			var low := start.lerp(inside,.13)+Vector3.BACK*.024
			var high := end.lerp(inside,.13)+Vector3.BACK*.024
			for q in [start,low,end,end,low,high]:
				st.set_color(tone)
				st.set_normal((Vector3.BACK+n*.59).normalized())
				st.set_uv(Vector2(q.x,q.y))
				st.add_vertex(front+q)
			for q in [high,low,inside+Vector3.BACK*.024]:
				st.set_color(tone)
				st.set_normal(Vector3.BACK)
				st.set_uv(Vector2(q.x,q.y))
				st.add_vertex(front+q)
			for q in [start,end,start-Vector3.BACK*depth,end,end-Vector3.BACK*depth,start-Vector3.BACK*depth]:
				st.set_color(tone.darkened(.21))
				st.set_normal(n)
				st.set_uv(Vector2(q.x+q.z,q.y))
				st.add_vertex(front+q)


## Brettläden, versenkte Scheibe und strahlenförmige Sprossen. Die Außenseite
## liegt in lokaler Richtung +Z, unabhängig von der Montage am Haus.
static func _casement(wide: bool) -> ArrayMesh:
	var wood := _tool()
	var glass := _tool()
	var r := .561 if wide else .453
	var y := 1.857
	var c := Vector3(0,y,.259)
	var oak := Color(.47,.258,.133)
	var dark := Color(.19,.084,.032)
	# Die dunkle Nische deckt die rechteckige Grundöffnung ab.
	_card(wood,Vector3(0,1.498 if wide else 1.661,.201),Vector3.RIGHT*(r+.128),Vector3.UP*(.846 if wide else .681),Rect2(0,0,.62,.8),dark)
	_card(glass,c-Vector3.UP*.406,Vector3.RIGHT*r,Vector3.UP*.417,Rect2(0,0,.7,.7),Color.WHITE)
	for j in 14:
		for i in [-1,j+1,j]:
			var p := Vector3.ZERO if i<0 else Vector3(cos(i*PI/14.),sin(i*PI/14.),0)*r
			glass.set_color(Color.WHITE)
			glass.set_uv(Vector2(.5+p.x,.5-p.y))
			glass.set_normal(Vector3.BACK)
			glass.add_vertex(c+p)
	_arch(wood,Vector3(0,y,.124),r-.012,.134,.217,false)
	_beam(wood,Vector3(-r-.19,.988,.293),Vector3(r+.19,.988,.293),.084,.19,oak)
	for s: float in [-1.,1.]:
		var x := s*(r+.053)
		_beam(wood,Vector3(x,1.,.254),Vector3(x,y+.012,.254),.071,.102,oak)
		var side := s*(r+.244)
		for j in 2:
			var a := side+s*(j-.5)*.136
			_beam(wood,Vector3(a,1.07,.26),Vector3(a,y+.23,.26),.068,.068,oak*(.62+.3*j))
		for h in [1.18,1.96]:
			_beam(wood,Vector3(side-.148,h,.331),Vector3(side+.148,h,.331),.043,.037,dark)
	for j in 3:
		var a := (j+1)*PI*.25
		_beam(wood,c+Vector3.BACK*.034,c+Vector3(cos(a)*r,sin(a)*r,.034),.027,.023,dark)
	_beam(wood,Vector3(0,1.018,.296),Vector3(0,y,.296),.038,.033,dark)
	for h in [1.418,y]:
		_beam(wood,Vector3(-r,h,.305),Vector3(r,h,.305),.034,.03,dark)
	return _done([[wood,"beam"],[glass,"goldglass"]])


static func _entrance() -> ArrayMesh:
	var stone := _tool()
	var wood := _tool()
	var r := OmgRng.new(874)
	_arch(stone,Vector3(0,1.786,.11),.592,.276,.266,true)
	for s: float in [-1.,1.]:
		var x := s*.722
		for i in 5:
			var w := .152 if i%2 else .176
			_stone(stone,r,Vector3(x-w,i*.358,.089),Vector3(x+w,(i+1)*.358-.011,.38),_tone(r),"-z")
		_beam(wood,Vector3(s*.571,.016,.208),Vector3(s*.571,1.819,.208),.061,.071,Color(.255,.12,.052))
		# Aufgeschlagene Türflügel mit geschmiedeten Bändern und Griffen.
		var rot := Basis(Vector3.UP,-s*1.18)
		var pin := Vector3(s*.53,0.,.37)
		for j in 4:
			var offset := (j+.5)*.131
			var plank := pin+rot.x*(s*offset)
			var h := 1.76+sqrt(.51*.51-pow(.51-offset,2.))
			var stain := Color(Color(.49,.25,.102)*r.between(.76,1.08),.33)
			_beam(wood,plank+Vector3.UP*.022,plank+Vector3.UP*h,.065,.044,stain)
		for h: float in [.272,1.596]:
			var rail := pin+Vector3.UP*h+rot.z*.05
			_beam(wood,rail,rail+rot.x*(s*.462),.048,.024,Color(.062,.04,.031,.18))
			for j in 3:
				var stud := rail+rot.x*(s*(.064+.169*j))+rot.z*.025
				_beam(wood,stud,stud+rot.z*.025,.021,.022,Color(.63,.291,.041,.18))
		var handle := pin+rot.x*(s*.425)+rot.z*.054+Vector3.UP*1.004
		_beam(wood,handle,handle+rot.z*.063,.05,.05,Color(.63,.291,.041,.18))
	_arch(wood,Vector3(0,1.788,.09),.51,.092,.153,false)
	return _done([[stone,"ashlar"],[wood,"beam"]])


static func _eaves() -> ArrayMesh:
	var st := _tool()
	var oak := Color(.435,.24,.117)
	_beam(st,Vector3(-1.,-.37,1.347),Vector3(1.,-.37,1.347),.085,.09,oak)
	for x in [-.71,0.,.71]:
		_beam(st,Vector3(x,-.867,1.102),Vector3(x,-.393,1.384),.081,.089,oak)
		_beam(st,Vector3(x,-.394,.91),Vector3(x,-.394,1.5),.103,.108,oak)
	return _done([[st,"beam"]])


static func _verge() -> ArrayMesh:
	var st := _tool()
	# Beide Giebelseiten des Grundbaus benutzen dasselbe Bauteil.
	for z in [-.168,.168]:
		_beam(st,Vector3(-1.37,-.315,z),Vector3(-.21,.74,z),.126,.133,Color(.67,.415,.212))
		_beam(st,Vector3(-.26,.702,z),Vector3(1.057,2.104,z),.132,.133,Color(.67,.415,.212))
		_beam(st,Vector3(-.49,.08,z),Vector3(.874,1.127,z),.095,.071,Color(.38,.244,.16))
	return _done([[st,"beam"]])


## Gedrechselte und getriebene Formen für den Markt.
static func _bulb(st: SurfaceTool, at: Vector3, size: Vector3, tone: Color, tilt := 0., sides := 10) -> void:
	var turn := Basis(Vector3.RIGHT,tilt)
	for j in 6:
		for i in sides:
			for k in [0,2,1,1,2,3]:
				var u := float(i+k%2)/sides
				var v := float(j+(k>>1))/6.
				var a := u*TAU
				var b := v*PI-PI*.5
				var d := Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
				st.set_color(Color(tone,.54+v*.45))
				st.set_normal((turn*(d/size)).normalized())
				st.set_uv(Vector2(u,v))
				st.add_vertex(at+turn*(d*size))


## Auf dem Dorfbrunnen wacht ein vergoldeter Wetterhahn mit viel zu großer Krone.
static func _spring() -> ArrayMesh:
	var bronze := _tool()
	var wood := _tool()
	var tiles := _tool()
	var water := _tool()
	var brass := Color(.78,.365,.059)
	var dark := Color(.089,.043,.018)
	var copper := Color(.479,.086,.036)
	var green := Color(.042,.174,.15)
	_bulb(bronze,Vector3(0,2.446,0),Vector3(.229,.08,.137),dark)
	_bulb(bronze,Vector3(0,2.687,-.023),Vector3(.196,.213,.266),brass,-.1,14)
	_bulb(bronze,Vector3(0,2.85,.137),Vector3(.133,.192,.13),brass,.23)
	_bulb(bronze,Vector3(0,2.968,.165),Vector3(.14,.143,.141),brass,0.,14)
	_bulb(bronze,Vector3(0,2.958,.307),Vector3(.074,.05,.106),copper,.14)
	_bulb(bronze,Vector3(0,2.867,.273),Vector3(.05,.085,.044),copper)
	for j in 3:
		_bulb(bronze,Vector3(0,3.124,.068+j*.088),Vector3(.043,.106 if j!=1 else .141,.047),copper,-.19)
		_bulb(bronze,Vector3(0,2.795+j*.066,-.281-.066*j),Vector3(.072,.207,.063),green,-.82+j*.17)
	var oak := Color(.56,.36,.19)
	_beam(wood,Vector3(-.875,2.428,0.),Vector3(.875,2.428,0.),.069,.081,oak)
	for s: float in [-1.,1.]:
		for j in 4:
			for i in 9:
				var x := (i-4.)*.18
				var offset := .012*sin(i*1.52+j*3.1)
				var cover := Vector3(x,2.438+offset,s*.004)
				var slope := Vector3(0.,-.12,.155*s)
				var clay := Color(.33+.081*cos(i*7.+j*3.5),.074,.039)
				_beam(tiles,cover+slope*j,cover+slope*(j+1.23),.089,.042,clay)
		for edge: float in [-.805,.805]:
			_beam(wood,Vector3(edge,2.44,0),Vector3(edge,1.868,s*.742),.068,.068,oak)
		_beam(wood,Vector3(s*.61,1.55,0),Vector3(s*.61,1.98,.49),.054,.058,oak)
		_beam(wood,Vector3(s*.61,1.55,0),Vector3(s*.61,1.98,-.49),.054,.058,oak)
		_bulb(bronze,Vector3(.173*s,2.703,-.088),Vector3(.065,.13,.186),copper,.34)
		_bulb(bronze,Vector3(.103*s,2.995,.248),Vector3.ONE*.033,dark)
		# Messingspeier, aus denen das Wasser in ballistischen Bögen läuft.
		_beam(bronze,Vector3(s*.619,1.173,.064),Vector3(s*.494,1.187,.232),.046,.048,brass)
		_bulb(bronze,Vector3(s*.494,1.187,.232),Vector3(.073,.064,.071),green)
		for j in 13:
			for i in 7:
				for k in [0,2,1,1,2,3]:
					var u := float(i+k%2)/7.
					var t := float(j+(k>>1))/13.
					var p := Vector3(s*(.495-.402*t),1.187+.42*t-1.071*t*t,.232)
					var across := Vector3(2.142*t-.42,-s*.402,0.).normalized()
					var n := across*cos(u*TAU)+Vector3.BACK*sin(u*TAU)
					water.set_color(Color.WHITE)
					water.set_normal(n)
					water.set_uv(Vector2(u,t))
					water.add_vertex(p+n*(.037-.013*t))
	return _done([[bronze,"metal"],[wood,"beam"],[tiles,Joinery.finish(Joinery.Surface.TILE)],[water,Joinery.finish(Joinery.Surface.WATER)]])


## Schrägstützen, Kränze aus Knoblauch, Obst und zwei Körbe.
static func _fair() -> ArrayMesh:
	var wood := _tool()
	var cloth := _tool()
	var r := OmgRng.new(519)
	var oak := Color(.41,.21,.103)
	_beam(wood,Vector3(-1.121,2.018,.682),Vector3(1.121,2.018,.682),.045,.049,oak)
	for s: float in [-1.,1.]:
		_beam(wood,Vector3(s*.936,1.58,.371),Vector3(s*.936,2.031,.714),.046,.044,oak)
		_beam(wood,Vector3(s*.936,1.744,.36),Vector3(s*.654,2.088,.36),.042,.042,oak)
		var center := Vector3(s*.835,.18,.658)
		for j in 4:
			_bulb(wood,center+Vector3.UP*(.064*j-.095),Vector3(.204+.011*j,.069,.203+.011*j),oak.lightened(.059*j))
		for j in 19:
			var a := j*2.39
			var d := sqrt(float(j)/19.)*.193
			var fruit := center+Vector3(d*cos(a),.292-.006*j,d*sin(a))
			_bulb(cloth,fruit,Vector3(.055,.058,.056),Color(.55,.026,.008) if s<0. else Color(.882,.43,.031),r.between(-.39,.39),7)
	# Kleine Zehen an geflochtenen Strängen unter dem Vordach.
	for i in 3:
		var x := -.803+i*.137
		var bottom := 1.324+.075*sin(i*1.66)
		_beam(wood,Vector3(x,2.066,.59),Vector3(x,bottom,.59),.013,.014,oak)
		for j in 5:
			var size := .069-.006*j
			var pos := Vector3(x+.031*sin(j*2.39),bottom+j*.064,.59+.031*cos(j*2.39))
			_bulb(cloth,pos,Vector3(size,size*1.21,size),Color(.82,.625,.36),0.,7)
	# Die dunkle Theke fasst eine geschnitzte Messingsonne ein.
	var gold := Color(.62,.304,.062)
	_beam(wood,Vector3(-1.,.876,.453),Vector3(1.,.876,.453),.058,.051,oak)
	_beam(wood,Vector3(-1.,.14,.453),Vector3(1.,.14,.453),.055,.046,oak)
	for x: float in [-.943,-.41,.41,.943]:
		_beam(wood,Vector3(x,.098,.472),Vector3(x,.93,.472),.057,.042,oak)
	var center := Vector3(0,.52,.497)
	_bulb(cloth,center,Vector3(.128,.128,.045),gold)
	for i in 10:
		var ray := Vector3(sin(i*TAU/10.),cos(i*TAU/10.),0.)
		_beam(cloth,center+ray*.15,center+ray*(.267 if i%2 else .216),.024,.018,gold)
	return _done([[wood,"beam"],[cloth,"cloth"]])

## Ein halbes Fass voll Ringelblumen und Anemonen.
static func _posy(n: int) -> ArrayMesh:
	var st := _tool()
	var hue := [Color(1.,.112,.084),Color(1.,.62,.056),Color(.61,.237,1.),Color(.92,.9,.89)]
	for i in 19:
		var rot := Basis(Vector3.UP,i*2.4+n)
		var dist := .091*sqrt(i+.4)
		var at := rot.z*dist+Vector3.UP*(.88-dist*.64+.049*sin(i*1.91))
		var tilt := rot*Basis(Vector3.RIGHT,-.49+dist)
		_card(st,at-Vector3.UP*.14,tilt.x*.238,tilt.y*.257,TUFT,Color(.16,.33,.079),.29)
		var face := rot*Basis(Vector3.RIGHT,-.84+.27*cos(2.1*i))
		_card(st,at+rot.z*.094,face.x*.121,face.y*.121,BLOOM,hue[(i%2+n)%4])
	return _done([[st,"leaf"]])

static func _winter(path: bool) -> ArrayMesh:
	var st := _tool()
	var r := OmgRng.new(773)
	if path:
		for i in 6:
			for j in 4:
				for k in [0,1,2,2,1,3]:
					var u := float(j+k%2)*.5-1.
					var v := float(i+(k>>1))/6.
					st.set_uv(Vector2(u,v))
					st.set_normal(Vector3.UP)
					st.set_color(Color.WHITE)
					st.add_vertex(Vector3(u*(.97+.1*v),0,.41+v*3.67))
	else:
		for i in 14:
			var root := Vector3(-.94+i*.14+r.between(-.03,.03),-.36,1.421)
			var tip := root-Vector3.UP*r.between(.17,.61)
			var radius := r.between(.034,.079)
			for j in 5:
				for k in 3:
					var d := Vector3.RIGHT.rotated(Vector3.UP,(j+k)*TAU/5.)
					st.set_color(Color.WHITE*(.38+.54*absf(d.z)))
					st.set_uv(Vector2(k%2,-1.-float(k==2)))
					st.set_normal(d if k<2 else Vector3.DOWN)
					st.add_vertex(root+d*radius if k<2 else tip)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/threshold.gdshader")
	var mesh := _done([[st,mat]])
	mesh.set_meta("winter",true)
	return mesh


## Schmaler Straßenraum. Das Dach steht am weitesten vor, die Konsolen
## bleiben im Schatten darunter. Alle Maße beziehen sich auf die Wandmitte.
static func _bay() -> ArrayMesh:
	var oak := _tool()
	var glass := _tool()
	var pine := Color(.57,.285,.106)
	var frame := Color(.279,.136,.078)
	var r := OmgRng.new(151)
	for side: float in [-1.,1.]:
		var x := side*.48
		_beam(oak,Vector3(x,.26,.124),Vector3(x,.84,.59),.078,.073,pine)
		_beam(oak,Vector3(side*.8,.92,.16),Vector3(x,.92,.615),.132,.068,pine)
		_beam(oak,Vector3(side*.78,.99,.175),Vector3(side*.78,2.25,.175),.059,.063,frame)
		_beam(oak,Vector3(x,.93,.6),Vector3(x,2.24,.6),.061,.066,frame)
		for y: float in [1.71,2.188]:
			_beam(oak,Vector3(side*.78,y,.189),Vector3(x,y,.605),.042,.04,pine)
		_beam(glass,Vector3(side*.77,1.58,.15),Vector3(x,1.58,.582),.57,.026,Color("ffb64f"))
	_stone(glass,r,Vector3(-.48,1.,.51),Vector3(.48,2.19,.57),Color("ffda78"),"-z")
	for x: float in [-.166,.166]:
		_beam(oak,Vector3(x,1.,.595),Vector3(x,2.2,.595),.024,.027,pine)
	for y: float in [.92,1.71,2.2]:
		var w := .046 if y>1. else .114
		_beam(oak,Vector3(-.548,y,.61),Vector3(.548,y,.61),w,w,pine)
	_little_roof(oak,2.23)
	return _done([[oak,"beam"],[glass,"goldglass"]])


static func _little_roof(oak: SurfaceTool,y: float) -> void:
	for i in 9:
		var x := (i-4)*.201
		var color := Color("913b25").lightened((i*3%5)*.021)
		_beam(oak,Vector3(x,y+.418,.12),Vector3(x,y,.733),.106,.054,color)
	_beam(oak,Vector3(-.92,y-.024,.696),Vector3(.92,y-.024,.696),.069,.061,Color("643318"))


## Vorratsverschlag mit Doppeltür und zwei eisernen Bändern.
static func _annex() -> ArrayMesh:
	var st := _tool()
	var r := OmgRng.new(706)
	var rim := Color("61301a")
	_stone(st,r,Vector3(-.802,-.31,.04),Vector3(.802,1.775,.509),rim,"-z,-y")
	for i in 8:
		var x := (i-3.5)*.174
		_beam(st,Vector3(x,.026,.562),Vector3(x,1.692,.562),.083,.05,Color("985327").darkened(r.f()*.22))
	for s: float in [-1.,1.]:
		_beam(st,Vector3(s*.758,-.303,.546),Vector3(s*.758,1.85,.546),.074,.095,rim)
		_beam(st,Vector3(s*.685,.24,.625),Vector3(s*.061,1.536,.625),.061,.034,rim)
		for h: float in [.271,1.463]:
			_beam(st,Vector3(s*.785,h,.677),Vector3(s*.353,h,.677),.046,.028,Color("393339"))
		_beam(st,Vector3(s*.115,.78,.62),Vector3(s*.115,.958,.686),.047,.048,Color("ffc452"))
	_little_roof(st,1.826)
	return _done([[st,"beam"]])


static func _stoop() -> ArrayMesh:
	var st := _tool()
	var oak := _tool()
	var r := OmgRng.new(27)
	for j in 3:
		var w := .636+.092*j
		_stone(st,r,Vector3(-w,-.61,.14+j*.18),Vector3(w,.101-j*.153,.345+j*.193),_tone(r),"-y,-z")
	for side: float in [-1.,1.]:
		var x := side*.714
		var pine := Color("864422")
		_beam(oak,Vector3(x,-.48,.623),Vector3(x,.79,.623),.073,.076,pine)
		_beam(oak,Vector3(x,1.,.148),Vector3(x,.677,.664),.066,.054,pine)
		_stone(oak,r,Vector3(x-.105,.731,.547),Vector3(x+.105,.836,.714),Color("db8739"))
	return _done([[oak,"wood"],[st,"stone"]])


## Eine schräge, rußgeschwärzte Esse auf dem vorhandenen Kamin.
static func _stack() -> ArrayMesh:
	var st := _tool()
	var r := OmgRng.new(56)
	for i in 6:
		var w := .318 if i==5 else .248
		var base := Vector3(.009*i*i,2.59+.157*i,0.)
		var tone := Color("b15c39").darkened(.065*i)
		_stone(st,r,base-Vector3(w,0,w),base+Vector3(w,.184,w),tone,"-y")
	_stone(st,r,Vector3(.015,3.535,-.213),Vector3(.429,3.581,.213),Color("1c1615"),"-y")
	return _done([[st,"stone"]])
