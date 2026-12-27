class_name OmgGrass
extends Node3D
## Wiese um die Kamera: gleiche Halmgruppen wandern mit, Höhe und Dichte holt der Shader aus den Karten.

const CELL := 12.0

var _cells: Array = []
var _mats: Array[ShaderMaterial] = []
var _last := Vector2i(9999, 9999)


func build(quality: int) -> void:
	for c in get_children():
		c.queue_free()
	_cells.clear()
	_mats.clear()
	_last = Vector2i(9999, 9999)
	if quality <= 0:
		return
	var rad: int = [0, 4, 6, 8][quality]
	var count: int = [0, 900, 1900, 2700][quality]
	var grass := _material(false, rad)
	var bloom := _material(true, rad)
	var near := _group(_blade(3), count, 0.62, 0.25)
	var far := _group(_blade(1), count / 2, 0.66, 0.42)
	var flowers := _group(_flower(), [0, 26, 52, 80][quality], 0.92, 0.28)
	var rubble := _group(_stones(), [0, 16, 36, 52][quality], 0.50, 0.70)
	var fronds := _group(_frond(), [0, 10, 24, 34][quality], 1.25, 0.40)
	var stony := _clutter("rubble", rad)
	var leafy := _clutter("frond", rad)
	for z in range(-rad, rad + 1):
		for x in range(-rad, rad + 1):
			var d := Vector2(x, z).length()
			if d <= rad + 0.5:
				_cells.append([_node(near if d <= 2 else far, grass), Vector2i(x, z)])
				if d < rad * 0.75:
					_cells.append([_node(flowers, bloom), Vector2i(x, z)])
					_cells.append([_node(rubble, stony), Vector2i(x, z)])
					_cells.append([_node(fronds, leafy), Vector2i(x, z)])


func view(cam: Vector3) -> void:
	for m in _mats:
		m.set_shader_parameter("cam", cam)
	visible = cam.y < 260.0
	var c := Vector2i(roundi(cam.x / CELL), roundi(cam.z / CELL))
	if c == _last:
		return
	_last = c
	for e in _cells:
		var p: Vector2i = e[1] + c
		e[0].position = Vector3(p.x * CELL, 0, p.y * CELL)


func _node(group: MultiMesh, mat: Material) -> MultiMeshInstance3D:
	var i := MultiMeshInstance3D.new()
	i.multimesh = group
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-7, -60, -7), Vector3(14, 420, 14))
	i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(i)
	return i


func _material(flower: bool, rad: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grass.gdshader")
	m.set_shader_parameter("flower", flower)
	m.set_shader_parameter("radius", rad * CELL)
	m.set_shader_parameter("leaves", OmgMaterials.tex("leaves"))
	_mats.append(m)
	return m


## Geröll und hohe Stauden im Nahbereich; wo sie stehen, liest der Shader aus Höhe, Feuchte und Bewuchs.
func _clutter(shader: String, rad: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	m.set_shader_parameter("radius", rad * CELL * 0.75)
	m.set_shader_parameter("tex_a", OmgMaterials.tex("leaves" if shader == "frond" else "rock_a"))
	_mats.append(m)
	return m


func _group(mesh: Mesh, count: int, tall: float, vary: float) -> MultiMesh:
	var r := OmgRng.new(7)
	var g := MultiMesh.new()
	g.transform_format = MultiMesh.TRANSFORM_3D
	g.mesh = mesh
	g.instance_count = count
	for i in count:
		var s := tall * r.between(1.0 - vary, 1.0 + vary)
		g.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.f() * TAU).scaled(Vector3.ONE * s), Vector3(r.between(-6, 6), 0, r.between(-6, 6))))
	return g


## Büschel aus gebogenen Halmen mit `seg` Abschnitten.
func _blade(seg: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in (5 if seg > 1 else 4):
		var a := b * 2.4 + 0.4
		var foot := Vector3(cos(a * 3.0), 0, sin(a * 3.0)) * (0.05 + 0.035 * b)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var w := 0.021 if seg > 1 else 0.036
		var tall: float = [0.95, 0.70, 1.10, 0.58, 0.82][b]
		var row := []
		for i in seg + 1:
			var t := float(i) / seg
			var c := foot + dir * 0.24 * tall * t * t + Vector3.UP * tall * (t - 0.12 * t * t)
			row.append([c - side * w * (1.0 - t * 0.96), c + side * w * (1.0 - t * 0.96), t])
		for i in seg:
			var quad := [[i, 0], [i, 1], [i + 1, 1], [i, 0], [i + 1, 1], [i + 1, 0]] if i < seg - 1 else [[i, 0], [i, 1], [i + 1, 0]]
			for q in quad:
				st.set_normal((dir + Vector3.UP * 0.4).normalized())
				st.set_uv(Vector2(q[1], 1.0 - row[q[0]][2]))
				st.add_vertex(row[q[0]][q[1]])
	return st.commit()


func _flower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in [[Vector3(0, 0.60, 0), 0.100, 0.55], [Vector3(0.17, 0.46, 0.10), 0.078, -0.40], [Vector3(-0.12, 0.52, 0.16), 0.066, 0.30]]:
		var b := Basis(Vector3(1, 0, 0.4).normalized(), k[2])
		for t in [[-1, -1, 0, 1], [1, -1, 1, 1], [1, 1, 1, 0], [-1, -1, 0, 1], [1, 1, 1, 0], [-1, 1, 0, 0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.25 + t[2] * 0.25, 0.5 + t[3] * 0.5))
			st.add_vertex(k[0] + b * Vector3(t[0] * k[1], 0, t[1] * k[1]))
		for t in [[-0.008, 0], [0.008, 0], [0, 1]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(2, 1.0 - t[1]))
			st.add_vertex(Vector3(k[0].x * (0.35 + 0.65 * t[1]) + t[0], k[0].y * t[1], k[0].z * (0.35 + 0.65 * t[1])))
	return st.commit()


## Drei kantige Brocken nebeneinander, je aus einem verbeulten Zwanzigflächner.
func _stones() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := OmgRng.new(31)
	var g := 1.618
	var pts := [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	var tri := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for k in [[Vector3.ZERO, 0.50], [Vector3(0.78, 0, 0.30), 0.27], [Vector3(-0.35, 0, 0.72), 0.19]]:
		var wide := Vector3(r.between(0.8, 1.25), r.between(0.55, 0.85), r.between(0.8, 1.2))
		var p: Array = []
		for q in pts:
			p.append(k[0] + q.normalized() * wide * float(k[1]) * r.between(0.78, 1.12) + Vector3(0, float(k[1]) * 0.22, 0))
		for i in range(0, tri.size(), 3):
			var a: Vector3 = p[tri[i]]
			var b: Vector3 = p[tri[i + 1]]
			var c: Vector3 = p[tri[i + 2]]
			var n := (b - a).cross(c - a).normalized()
			if n.y < -0.55:
				continue
			for q in [a, c, b]:
				st.set_normal((n * 0.8 + (q - k[0]).normalized() * 0.35).normalized())
				st.set_uv(Vector2(q.x + n.x * q.y, q.z + n.z * q.y) * 0.5)
				st.add_vertex(q)
	return st.commit()


## Farnbüschel: sieben überhängende Wedel; UV.y läuft von der Wurzel (1) zur Spitze (0).
func _frond() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 7:
		var a := b * 2.4
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x)
		var tall: float = [1.0, 0.72, 0.88, 0.62, 0.95, 0.70, 0.80][b]
		var row := []
		for i in 5:
			var t := i / 4.0
			row.append([dir * (0.05 + 0.62 * tall * t * (0.45 + 0.55 * t)) + Vector3.UP * tall * (0.95 * t - 0.50 * t * t), t])
		for i in 4:
			for q in [[i, -1], [i, 1], [i + 1, 1], [i, -1], [i + 1, 1], [i + 1, -1]]:
				var t: float = row[q[0]][1]
				st.set_normal((Vector3.UP + dir * (t - 0.3) + side * q[1] * 0.25).normalized())
				st.set_uv(Vector2(q[1], 1.0 - t))
				st.add_vertex(row[q[0]][0] + side * q[1] * 0.17 * tall + Vector3.DOWN * 0.04 * tall * absf(q[1]))
	return st.commit()
