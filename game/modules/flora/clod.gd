class_name OmgClod
extends RefCounted
## Wurzelballen eines ausgerissenen Baums und die Narbe, die er im Boden lässt.
## Reines Bild: Kollision, Masse, Spielstand und Netz wissen davon nichts.

const SCARS := 24                       ## ältere Narben verschwinden zuerst
const HEAL := 240.0                     ## Sekunden, bis eine Narbe zugewachsen ist

static var _ball: ArrayMesh
static var _rim: ArrayMesh
static var _crumb: BoxMesh


## Ballen mit Radius `r`, hängt unter dem Stammfuß; anfangs rieselt Erde herab.
static func ball(r: float) -> Node3D:
	if _ball == null:
		_ball = _make_ball()
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = _ball
	m.scale = Vector3.ONE * r
	n.add_child(m)
	n.add_child(_crumbs(r))
	return n


## Aufgeworfene Erde an der Stelle, wo der Baum stand.
static func scar(root: Node3D, at: Vector3, up: Vector3, r: float) -> void:
	if _rim == null:
		_rim = _make_rim()
	var old := root.get_tree().get_nodes_in_group("omg_scar")
	if old.size() >= SCARS:
		old[0].queue_free()
	var m := MeshInstance3D.new()
	m.mesh = _rim
	m.add_to_group("omg_scar")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 220.0
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * r), at)
	root.add_child(m)
	var t := m.create_tween()
	t.tween_interval(HEAL * 0.6)
	t.tween_property(m, "position", at - up * r * 0.5, HEAL * 0.4)
	t.tween_callback(m.queue_free)


static func _crumbs(r: float) -> GPUParticles3D:
	if _crumb == null:
		_crumb = BoxMesh.new()
		_crumb.size = Vector3(1.0, 0.7, 0.8)
		var skin := StandardMaterial3D.new()
		skin.albedo_texture = OmgMaterials.tex("dirt_a")
		skin.albedo_color = Color(0.62, 0.55, 0.50)
		skin.roughness = 1.0
		_crumb.material = skin
	var p := GPUParticles3D.new()
	p.amount = 46
	p.lifetime = 1.5
	p.draw_pass_1 = _crumb
	p.position = Vector3.DOWN * r * 0.6
	p.visibility_aabb = AABB(Vector3(-8, -24, -8), Vector3(16, 32, 16))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = r * 0.75
	m.direction = Vector3.DOWN
	m.spread = 60.0
	m.initial_velocity_min = 0.2
	m.initial_velocity_max = 1.3
	m.gravity = Vector3.DOWN * 9.8
	m.angle_max = 360.0
	m.particle_flag_rotate_y = true
	m.scale_min = 0.035 * r
	m.scale_max = 0.15 * r
	p.process_material = m
	p.tree_entered.connect(func() -> void:
		var t := p.create_tween()
		t.tween_interval(1.6)
		t.tween_property(p, "amount_ratio", 0.10, 2.5)
		t.tween_interval(5.0)
		t.tween_callback(func() -> void: p.emitting = false), CONNECT_ONE_SHOT)
	return p


static func _noise(p: Vector3, f: float) -> float:
	return sin(p.x * f + sin(p.y * f * 1.7) * 1.3) * cos(p.z * f * 1.1 + p.y * f * 0.6 + 0.7)


## Klumpen mit Beulen, oben Grasnarbe mit überhängenden Halmen, unten dicke und feine Wurzeln.
static func _make_ball() -> ArrayMesh:
	var r := OmgRng.new(5)
	var soil := _tool()
	var turf := _tool()
	var root := _tool()
	const U := 26
	const V := 15
	var pts: Array = []
	for j in V + 1:
		for i in U:
			var a := TAU * i / U
			var b := PI * j / V
			var d := Vector3(cos(a) * sin(b), cos(b), sin(a) * sin(b))
			var k := 1.0 + _noise(d, 3.1) * 0.17 + _noise(d, 7.3) * 0.10 + _noise(d, 15.0) * 0.05
			var low := maxf(-d.y, 0.0)
			var wide := 1.12 - 0.30 * low
			pts.append(Vector3(d.x * wide, d.y * (0.26 if d.y > 0.0 else 0.92 + 0.30 * _noise(d, 5.1)), d.z * wide) * k + Vector3.DOWN * 0.26)
	for j in V:
		for i in U:
			var q := [j * U + i, j * U + (i + 1) % U, (j + 1) * U + (i + 1) % U, (j + 1) * U + i]
			var top := j < V * 0.36
			for k in [0, 2, 1, 0, 3, 2]:
				var p: Vector3 = pts[q[k]]
				var st := turf if top else soil
				var deep := clampf(1.15 + (p.y + 0.3) * 0.40, 0.72, 1.15) * (0.86 + 0.28 * _noise(p, 9.0))
				st.set_color(Color(0.72, 0.78, 0.55, 1.0) if top else Color(deep, deep * 0.94, deep * 0.86, 1.0))
				st.set_uv(Vector2(float(i if k in [0, 3, 5] else i + 1) / U * 4.0, p.y * 1.4))
				st.add_vertex(p)
	for i in 150:
		var a := r.f() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * r.between(0.018, 0.034)
		var foot := out * r.between(0.72, 1.14) + Vector3.UP * r.between(-0.22, -0.06)
		var tip := foot + out * r.between(0.10, 0.30) + Vector3.UP * r.between(-0.22, 0.26) + side * r.between(-3.0, 3.0)
		for q in [foot - side, tip, foot + side, foot + side, tip, foot - side]:
			turf.set_color(Color(0.80, 0.95, 0.50, 1.0))
			turf.set_uv(Vector2(q.x, q.z))
			turf.add_vertex(q)
	for i in 13:
		var a := i * 2.4 + r.between(-0.3, 0.3)
		var low := r.between(0.15, 1.0)
		var out := Vector3(cos(a), 0, sin(a))
		_root(root, r, out * r.between(0.15, 0.5) + Vector3.DOWN * r.between(0.2, 0.7), out * (1.25 - low * 0.75) + Vector3.DOWN * (0.25 + low), r.between(0.75, 1.5), r.between(0.060, 0.120), 6, 7)
	for i in 64:
		var a := r.f() * TAU
		var out := Vector3(cos(a), r.between(-1.6, -0.1), sin(a)).normalized()
		_root(root, r, out * 0.72 + Vector3.DOWN * 0.3, out + Vector3.DOWN * 0.5, r.between(0.35, 0.95), r.between(0.012, 0.030), 3, 5)
	var m := ArrayMesh.new()
	for s in [[soil, "soil"], [turf, "moss"], [root, "soil"]]:
		s[0].index()
		s[0].generate_normals()
		s[0].generate_tangents()
		s[0].commit(m)
		m.surface_set_material(m.get_surface_count() - 1, OmgMaterials.named(s[1]))
	return m


## Gewundene, spitz zulaufende Wurzel.
static func _root(st: SurfaceTool, r: OmgRng, from: Vector3, dir: Vector3, length: float, thick: float, sides: int, steps: int) -> void:
	var at := from
	var way := dir.normalized()
	var ring: Array = []
	for i in steps + 1:
		var t := float(i) / steps
		var side := way.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var over := way.cross(side)
		var row: Array = []
		for k in sides:
			var a := TAU * k / sides
			row.append(at + (side * cos(a) + over * sin(a)) * thick * pow(1.0 - t * 0.96, 0.8))
		ring.append(row)
		at += way * length / steps
		way = (way + Vector3(r.between(-0.45, 0.45), r.between(-0.45, 0.15), r.between(-0.45, 0.45))).normalized()
	for i in steps:
		for k in sides:
			var n := (k + 1) % sides
			for q in [[i, k], [i + 1, k], [i + 1, n], [i, k], [i + 1, n], [i, n]]:
				var shade := 0.74 + 0.26 * float(q[0]) / steps
				st.set_color(Color(shade, shade * 0.88, shade * 0.70, 1.0))
				st.set_uv(Vector2(float(q[1]) / sides, float(q[0]) / steps * length * 1.5))
				st.add_vertex(ring[q[0]][q[1]])


## Flacher Erdkranz mit dunkler Mitte und verstreuten Schollen.
static func _make_rim() -> ArrayMesh:
	var r := OmgRng.new(17)
	var st := _tool()
	const U := 28
	var row := [[0.0, 0.03, 0.34], [0.30, 0.03, 0.38], [0.52, 0.08, 0.72], [0.68, 0.14, 0.95], [0.88, 0.07, 0.95], [1.12, -0.09, 0.85]]
	var pts: Array = []
	for k in row:
		for i in U:
			var a := TAU * i / U
			var d := Vector3(cos(a), 0, sin(a))
			var bump := _noise(d * 1.3 + Vector3.UP * k[0], 4.3)
			pts.append(d * float(k[0]) * (1.0 + bump * 0.14) + Vector3.UP * (float(k[1]) + (0.07 * bump if k[0] > 0.4 and k[0] < 1.0 else 0.0)))
	for j in row.size() - 1:
		for i in U:
			var n := (i + 1) % U
			for q in [[j, i], [j + 1, n], [j, n], [j, i], [j + 1, i], [j + 1, n]]:
				var p: Vector3 = pts[q[0] * U + q[1]]
				var c: float = row[q[0]][2]
				st.set_color(Color(c, c * 0.95, c * 0.9, c))
				st.set_uv(Vector2(p.x, p.z) * 0.9)
				st.add_vertex(p)
	for i in 26:
		var a := r.f() * TAU
		var c := Vector3(cos(a), 0, sin(a)) * r.between(0.6, 1.9)
		var s := r.between(0.05, 0.17)
		var b := Basis(Vector3(r.f(), r.f() + 0.1, r.f()).normalized(), r.f() * TAU)
		# unregelmäßiger Achtflächner, je Achse und Seite anders lang
		var arm: Array = []
		for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			arm.append([axis * -r.between(0.55, 1.0), axis * r.between(0.55, 1.0)])
		for k in 8:
			var x: Vector3 = arm[0][k & 1]
			var y: Vector3 = arm[1][k >> 1 & 1]
			var z: Vector3 = arm[2][k >> 2 & 1]
			var odd := (k & 1) + (k >> 1 & 1) + (k >> 2 & 1) & 1
			for p: Vector3 in ([x, z, y] if odd == 1 else [x, y, z]):
				st.set_color(Color(0.9, 0.86, 0.8, 1.0))
				st.set_uv(Vector2(p.x + p.z, p.y - p.z) * 0.3)
				st.add_vertex(c + b * p * s + Vector3.UP * s * 0.25)
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	m.surface_set_material(0, OmgMaterials.named("soil"))
	return m


static func _tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st
