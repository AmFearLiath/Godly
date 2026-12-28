extends OmgModule
## Gelände der Insel: Höhen, Bodenarten, Wasserstände, Kollision und Darstellung.
## Das Gelände ist zur Laufzeit verformbar; Änderungen landen im Spielstand.

## Ein Rechteck (Welt, xz) hat Höhe oder Bodenart gewechselt.
signal changed(area: Rect2)

const CHUNK := 64
const RINGS := 4

var info: Dictionary = {}
var n := 0
var cell := 1.0
var half := 0.0
var heights := PackedFloat32Array()
var levels := PackedFloat32Array()          ## Wasserstand je Punkt, 0 = Meer
var tide := 0                               ## zählt hoch, sobald sich `levels` ändert
var splat: Image                            ## R Wald, G Weg, B Sand, A Asche
var cover: Image                            ## R Grasdichte, G Trockenheit, B Acker, A Brand
var plants := PackedFloat32Array()          ## Bewuchs der Karte: Art, x, z, Größe, Drehung
var root: Node3D

var ponds: Array = []                        ## von Götterhand angelegt: [x, Spiegel, z, Halbmesser x, z]
var _original := PackedFloat32Array()
var _pools: Array[MeshInstance3D] = []
var _sea_mat: ShaderMaterial
var _damp: Image
var _tex_d: ImageTexture
var _tex_h: ImageTexture
var _tex_s: ImageTexture
var _tex_c: ImageTexture
var _rings: Array[MeshInstance3D] = []
var _sea: Array[MeshInstance3D] = []
var _mat: ShaderMaterial
var _grass: OmgGrass
var _body := RID()
var _shapes: Array[RID] = []
var _stale: Dictionary = {}                 ## Kollisionsblöcke, die neu gebaut werden müssen
var _dirty_h := false
var _dirty_s := false
var _dirty_c := false
var _wait := 0.0


func setup() -> void:
	var noise := OmgMaterials.tex("noise")
	for k in ["omg_height", "omg_splat", "omg_cover", "omg_noise", "omg_damp"]:
		Omg.shader_global(k, noise)
	Omg.shader_global("omg_map", Vector4(768, 1.5, 1025, 120))
	Omg.shader_global("omg_center", Vector4(0, 0, 0, 0))
	Omg.shader_global("omg_hand", Vector4(0, -999, 0, 0))
	Omg.config.define("graphics/grass", 2, {"min": 0, "max": 3, "group": "graphics", "label": "terrain.option.grass"})


func world_begin(params: Dictionary) -> void:
	var map: Dictionary = Omg.mod("worlds").map(params)
	info = map.info
	plants = map.plants
	n = int(info.n)
	cell = info.cell
	half = (n - 1) * cell * 0.5
	heights = map.height.duplicate()
	_original = heights.duplicate()
	splat = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, map.splat)
	cover = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, map.cover)
	_build_levels()
	root = Node3D.new()
	root.name = "Terrain"
	add_child(root)
	_build_collision()
	if not Omg.is_headless():
		_build_view()


func world_end() -> void:
	if root != null:
		root.queue_free()
		root = null
	for s in _shapes:
		PhysicsServer3D.free_rid(s)
	_shapes.clear()
	if _body.is_valid():
		PhysicsServer3D.free_rid(_body)
		_body = RID()
	_rings.clear()
	_sea.clear()
	_pools.clear()
	ponds.clear()
	_sea_mat = null
	_grass = null


# ---------------------------------------------------------------- Abfragen

func height(x: float, z: float) -> float:
	var u := clampf((x + half) / cell, 0.0, n - 1.001)
	var v := clampf((z + half) / cell, 0.0, n - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * n + i
	var a := lerpf(heights[k], heights[k + 1], u - i)
	return lerpf(a, lerpf(heights[k + n], heights[k + n + 1], u - i), v - j)


func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - 1, z) - height(x + 1, z), 2, height(x, z - 1) - height(x, z + 1)).normalized()


## Punkt auf dem Boden, um `up` angehoben.
func on(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, height(x, z) + up, z)


## Wasserspiegel an dieser Stelle; liegt er unter dem Boden, ist es trocken.
func water(x: float, z: float) -> float:
	var p := _index(x, z)
	return levels[p.y * n + p.x]


func is_wet(x: float, z: float) -> bool:
	return height(x, z) < water(x, z) - 0.05


func inside(x: float, z: float) -> bool:
	return absf(x) < half - 2 and absf(z) < half - 2


func place(id: String) -> Vector3:
	var p: Array = info.places[id]
	return on(p[0], p[2])


func _index(x: float, z: float) -> Vector2i:
	return Vector2i(clampi(roundi((x + half) / cell), 0, n - 1), clampi(roundi((z + half) / cell), 0, n - 1))


## Schnittpunkt eines Sehstrahls mit Boden oder Wasser; Vector3.INF, wenn er ins Leere geht.
func ray(from: Vector3, dir: Vector3, reach := 4000.0) -> Vector3:
	var t := 0.0
	var last := 0.0
	while t < reach:
		var p := from + dir * t
		var g := maxf(height(p.x, p.z), water(p.x, p.z)) if inside(p.x, p.z) else 0.0
		if p.y <= g:
			for i in 14:
				var mid := (last + t) * 0.5
				var q := from + dir * mid
				var h := maxf(height(q.x, q.z), water(q.x, q.z)) if inside(q.x, q.z) else 0.0
				if q.y <= h:
					t = mid
				else:
					last = mid
			return from + dir * t
		last = t
		t += clampf((p.y - g) * 0.5, 0.6, 40.0)
	return Vector3.INF


# ---------------------------------------------------------------- Eingriffe

## Hebt (amount > 0) oder senkt den Boden glockenförmig, in Metern in der Mitte.
func sculpt(at: Vector3, radius: float, amount: float) -> void:
	_edit(at, radius, func(h: float, k: float, _x: float, _z: float) -> float: return h + amount * k)


## Zieht den Boden auf Höhe `y`; `soft` ist der Übergangsrand in Metern.
func flatten(at: Vector3, radius: float, y: float, soft := 4.0) -> void:
	_edit(at, radius + soft, func(h: float, _k: float, x: float, z: float) -> float:
		return lerpf(y, h, smoothstep(radius, radius + soft, Vector2(x - at.x, z - at.z).length())))


## Legt den Boden entlang einer Linie quer zur Laufrichtung eben, wie bei einem richtig gebauten Weg.
func grade(line: PackedVector3Array, half_width: float, soft := 1.8) -> void:
	var near := {}
	var r := half_width + soft
	var lo := Vector2i(n, n)
	var hi := Vector2i(-1, -1)
	for i in line.size() - 1:
		var from := Vector2(line[i].x, line[i].z)
		var way := Vector2(line[i + 1].x, line[i + 1].z) - from
		var a := _index(minf(from.x, from.x + way.x) - r, minf(from.y, from.y + way.y) - r)
		var b := _index(maxf(from.x, from.x + way.x) + r, maxf(from.y, from.y + way.y) + r)
		lo = lo.min(a)
		hi = hi.max(b)
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				var q := Vector2(x * cell - half, y * cell - half) - from
				var t := clampf(q.dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
				var d := q.distance_to(way * t)
				var k := y * n + x
				if d < r and (not near.has(k) or d < near[k].x):
					near[k] = Vector2(d, lerpf(line[i].y, line[i + 1].y, t))
	if near.is_empty():
		return
	for k in near:
		heights[k] = lerpf(near[k].y, heights[k], smoothstep(half_width, r, near[k].x))
	_touched(lo, hi)
	_dirty_h = true


func _edit(at: Vector3, radius: float, fn: Callable) -> void:
	var a := _index(at.x - radius, at.z - radius)
	var b := _index(at.x + radius, at.z + radius)
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			var x := i * cell - half
			var z := j * cell - half
			var d := Vector2(x - at.x, z - at.z).length() / radius
			if d < 1.0:
				var k := j * n + i
				heights[k] = clampf(fn.call(heights[k], pow(1.0 - d * d, 2.0), x, z), -60.0, 420.0)
	_touched(a, b)
	_dirty_h = true


func _touched(a: Vector2i, b: Vector2i) -> void:
	for cz in range(maxi(a.y - 1, 0) / CHUNK, mini(b.y, n - 2) / CHUNK + 1):
		for cx in range(maxi(a.x - 1, 0) / CHUNK, mini(b.x, n - 2) / CHUNK + 1):
			_stale[cz * ((n - 1) / CHUNK) + cx] = true
	changed.emit(Rect2(a.x * cell - half, a.y * cell - half, (b.x - a.x) * cell, (b.y - a.y) * cell))


## Setzt einzelne Punkte: {Punkt: Höhe} und {Punkt: [Boden, Bewuchs]}.
func put(h: Dictionary, soils: Dictionary) -> void:
	var lo := Vector2i(n, n)
	var hi := Vector2i(-1, -1)
	for k in h:
		heights[k] = h[k]
		var p := Vector2i(k % n, k / n)
		lo = lo.min(p)
		hi = hi.max(p)
	for k in soils:
		splat.set_pixel(k % n, k / n, soils[k][0])
		cover.set_pixel(k % n, k / n, soils[k][1])
	if soils.size() > 0:
		_dirty_s = true
		_dirty_c = true
	if hi.x >= 0:
		_touched(lo, hi)
		_dirty_h = true


## Boden und Bewuchs an einem Punkt.
func soil(k: int) -> Array:
	return [splat.get_pixel(k % n, k / n), cover.get_pixel(k % n, k / n)]


## Ursprüngliche Höhe eines Punktes.
func origin(k: int) -> float:
	return _original[k]


func add_pond(l: Array) -> void:
	ponds.append(l)
	_fill_level(l)
	_show_ponds()


func drop_pond(l: Array) -> void:
	ponds.erase(l)
	_build_levels()
	_show_ponds()


func _show_ponds() -> void:
	if _sea_mat == null:
		return
	for m in _pools:
		m.queue_free()
	_pools.clear()
	for l in ponds:
		_pools.append(_still(l, _sea_mat))
		_damp_spot([l[0], l[2], l[3], l[4]])
	_tex_d.update(_damp)


## Malt einen Kanal weich ein. `map` ist "splat" oder "cover", `channel` 0..3.
func paint(map: String, channel: int, at: Vector3, radius: float, value: float, soft := 0.35) -> void:
	var img := splat if map == "splat" else cover
	var a := _index(at.x - radius, at.z - radius)
	var b := _index(at.x + radius, at.z + radius)
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			var d := Vector2(i * cell - half - at.x, j * cell - half - at.z).length() / radius
			if d < 1.0:
				var c := img.get_pixel(i, j)
				c[channel] = lerpf(c[channel], value, smoothstep(1.0, 1.0 - soft, d))
				img.set_pixel(i, j, c)
	if map == "splat":
		_dirty_s = true
	else:
		_dirty_c = true


func ground_at(map: String, x: float, z: float) -> Color:
	return (splat if map == "splat" else cover).get_pixelv(_index(x, z))


# ---------------------------------------------------------------- Aufbau

func _build_levels() -> void:
	tide += 1
	levels.resize(n * n)
	levels.fill(0.0)
	for p in info.river:
		var a := _index(p[0] - p[3] * 1.25, p[1] - p[3] * 1.25)
		var b := _index(p[0] + p[3] * 1.25, p[1] + p[3] * 1.25)
		for j in range(a.y, b.y + 1):
			for i in range(a.x, b.x + 1):
				if Vector2(i * cell - half - p[0], j * cell - half - p[1]).length() < p[3] * 1.25:
					levels[j * n + i] = p[2]
	if info.lake.size() > 0:
		_fill_level(info.lake)
	for l in ponds:
		_fill_level(l)


func _fill_level(l: Array) -> void:
	tide += 1
	var a := _index(l[0] - l[3] * 1.1, l[2] - l[4] * 1.1)
	var b := _index(l[0] + l[3] * 1.1, l[2] + l[4] * 1.1)
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			if Vector2((i * cell - half - l[0]) / l[3], (j * cell - half - l[2]) / l[4]).length() < 1.05:
				levels[j * n + i] = l[1]


func _build_collision() -> void:
	_body = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(_body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(_body, 1)
	PhysicsServer3D.body_set_collision_mask(_body, 0)
	PhysicsServer3D.body_attach_object_instance_id(_body, get_instance_id())
	PhysicsServer3D.body_set_param(_body, PhysicsServer3D.BODY_PARAM_FRICTION, 0.9)
	var count := (n - 1) / CHUNK
	for cz in count:
		for cx in count:
			var s := PhysicsServer3D.heightmap_shape_create()
			_shapes.append(s)
			_fill(s, cx, cz)
			var at := Vector3((cx + 0.5) * CHUNK * cell - half, 0, (cz + 0.5) * CHUNK * cell - half)
			PhysicsServer3D.body_add_shape(_body, s, Transform3D(Basis.from_scale(Vector3.ONE * cell), at))
	PhysicsServer3D.body_set_space(_body, get_viewport().world_3d.space)


func _fill(shape: RID, cx: int, cz: int) -> void:
	var out := PackedFloat32Array()
	for j in CHUNK + 1:
		var k := (cz * CHUNK + j) * n + cx * CHUNK
		out.append_array(heights.slice(k, k + CHUNK + 1))
	for i in out.size():
		out[i] /= cell
	PhysicsServer3D.shape_set_data(shape, {"width": CHUNK + 1, "depth": CHUNK + 1, "heights": out, "min_height": -60.0 / cell, "max_height": 420.0 / cell})


func _build_view() -> void:
	_tex_h = ImageTexture.create_from_image(_height_image())
	_tex_s = ImageTexture.create_from_image(splat)
	_tex_c = ImageTexture.create_from_image(cover)
	Omg.shader_global("omg_height", _tex_h)
	Omg.shader_global("omg_splat", _tex_s)
	Omg.shader_global("omg_cover", _tex_c)
	Omg.shader_global("omg_map", Vector4(half, cell, n, info.get("snow", 122.0)))
	_tex_d = ImageTexture.create_from_image(_damp_image())
	Omg.shader_global("omg_damp", _tex_d)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/terrain.gdshader")
	_mat.set_shader_parameter("tex_a", OmgMaterials.tex("ground_a"))
	_mat.set_shader_parameter("tex_n", OmgMaterials.tex("ground_n"))
	_mat.set_shader_parameter("waves", OmgMaterials.tex("waves"))
	var full := _grid(256, 0)
	var ring := _grid(256, 62)
	for l in RINGS:
		var m := _patch(full if l == 0 else ring, _mat, cell * (1 << l), 256)
		m.set_instance_shader_parameter("cell", cell * (1 << l))
		m.set_instance_shader_parameter("half_size", 128.0 * cell * (1 << l))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if l < 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rings.append(m)
	var sea := _water(false)
	_sea_mat = sea
	var wide := _grid(96, 0)
	var hole := _grid(96, 11)
	for l in 4:
		var m := _patch(wide if l == 0 else hole, sea, 4.0 * pow(4, l), 96)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sea.append(m)
	if info.lake.size() > 0:
		_still(info.lake, sea)
	if info.river.size() > 1:
		_river()
	_grass = OmgGrass.new()
	root.add_child(_grass)
	_grass.build(int(Omg.config.get_value("graphics/grass", 2)))


func _height_image() -> Image:
	return Image.create_from_data(n, n, false, Image.FORMAT_RF, heights.to_byte_array())


## Nähe zu Bach und See, nur für das Bild: 1 im Bett, zum Ufer hin auslaufend. Daraus entstehen Kies, Nässe und Moos.
func _damp_image() -> Image:
	_damp = Image.create(512, 512, false, Image.FORMAT_R8)
	for p in info.river:
		_damp_spot([p[0], p[1], p[3], p[3]])
	for l in ([info.lake] if info.lake.size() > 0 else []) + ponds:
		_damp_spot([l[0], l[2], l[3], l[4]])
	return _damp


func _damp_spot(p: Array) -> void:
	const SHORE := 11.0
	var size := _damp.get_width()
	var step := half * 2.0 / size
	var rx: float = p[2] + SHORE
	var rz: float = p[3] + SHORE
	for j in range(maxi(int((p[1] - rz + half) / step), 0), mini(int((p[1] + rz + half) / step) + 1, size - 1) + 1):
		for i in range(maxi(int((p[0] - rx + half) / step), 0), mini(int((p[0] + rx + half) / step) + 1, size - 1) + 1):
			var d := Vector2((i + 0.5) * step - half - p[0], (j + 0.5) * step - half - p[1])
			var out: float = d.length() * (1.0 - 1.0 / maxf((d / Vector2(p[2], p[3])).length(), 1.0))
			_damp.set_pixel(i, j, Color(maxf(_damp.get_pixel(i, j).r, clampf(1.0 - out / SHORE, 0.0, 1.0)), 0, 0))


func _patch(mesh: Mesh, mat: Material, size: float, cells: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.scale = Vector3(size, 1, size)
	m.custom_aabb = AABB(Vector3(-cells / 2, -70, -cells / 2), Vector3(cells, 480, cells))
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(m)
	return m


func _grid(count: int, hole: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var h := count / 2
	for z in count + 1:
		for x in count + 1:
			v.append(Vector3(x - h, 0, z - h))
	for z in count:
		for x in count:
			if hole > 0 and absf(x + 0.5 - h) < hole and absf(z + 0.5 - h) < hole:
				continue
			var a := z * (count + 1) + x
			var c := a + count + 1
			if (x + z) % 2 == 0:
				idx.append_array([a, a + 1, c + 1, a, c + 1, c])
			else:
				idx.append_array([a, a + 1, c, a + 1, c + 1, c])
	return _mesh({Mesh.ARRAY_VERTEX: v, Mesh.ARRAY_INDEX: idx})


func _mesh(parts: Dictionary) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	for k in parts:
		arr[k] = parts[k]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _water(river: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("waves", OmgMaterials.tex("waves"))
	m.set_shader_parameter("river", river)
	m.render_priority = 1 if river else 0
	return m


func _still(l: Array, mat: Material) -> MeshInstance3D:
	var v := PackedVector3Array([Vector3.ZERO])
	var idx := PackedInt32Array()
	for i in 48:
		v.append(Vector3(cos(TAU * i / 48) * l[3] * 1.05, 0, sin(TAU * i / 48) * l[4] * 1.05))
		idx.append_array([0, 1 + i, 1 + (i + 1) % 48])
	var normals := PackedVector3Array()
	normals.resize(v.size())
	normals.fill(Vector3.UP)
	var m := MeshInstance3D.new()
	m.mesh = _mesh({Mesh.ARRAY_VERTEX: v, Mesh.ARRAY_NORMAL: normals, Mesh.ARRAY_INDEX: idx})
	m.material_override = mat
	m.position = Vector3(l[0], l[1] - 0.05, l[2])
	root.add_child(m)
	return m


## Flussband entlang des Laufs; an Gefällestrecken dichter unterteilt.
func _river() -> void:
	var curve := Curve3D.new()
	var widths := PackedFloat32Array()
	for p in info.river:
		curve.add_point(Vector3(p[0], p[2], p[1]))
		widths.append(p[3])
	var v := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var run := 0.0
	var rows := 0
	var boil := 0.0
	var feet: Array = []            # Fußpunkte der Wasserfälle: [Ort, Breite]
	var last := 0.0
	for i in widths.size() - 1:
		var a := curve.get_point_position(i)
		var b := curve.get_point_position(i + 1)
		var steps := clampi(ceili(a.distance_to(b) / 1.6), 1, 16)
		for s in steps:
			var t := float(s) / steps
			var p := a.lerp(b, t)
			var before := curve.get_point_position(maxi(i - 1, 0)).lerp(a, t)
			var after := b.lerp(curve.get_point_position(mini(i + 2, widths.size() - 1)), t)
			var dir := (after - before).normalized()
			var flat := Vector3(dir.x, 0, dir.z).normalized()
			var side := Vector3(-flat.z, 0, flat.x)
			var fall := smoothstep(0.06, 0.75, -dir.y)
			var w := lerpf(widths[i], widths[i + 1], t) * 1.16
			boil = maxf(fall, boil - a.distance_to(b) / steps / 16.0)
			if last > 0.5 and fall <= 0.5:
				feet.append([p + flat * 6.0, w])
			last = fall
			for c in 9:
				var u := c / 4.0 - 1.0
				v.append(p + side * w * u + (Vector3.UP * 0.5 + flat * 2.6) * (1.0 - u * u * 0.5) * fall)
				normals.append(side.cross(dir).normalized() * (1.0 if side.cross(dir).y > 0 else -1.0))
				uv.append(Vector2(u, run))
				col.append(Color(fall, boil, 0))
			run += a.distance_to(b) / steps
			rows += 1
	for r in rows - 1:
		for c in 8:
			var a := r * 9 + c
			idx.append_array([a, a + 1, a + 10, a, a + 10, a + 9])
	var m := MeshInstance3D.new()
	m.mesh = _mesh({Mesh.ARRAY_VERTEX: v, Mesh.ARRAY_NORMAL: normals, Mesh.ARRAY_TEX_UV: uv, Mesh.ARRAY_COLOR: col, Mesh.ARRAY_INDEX: idx})
	m.material_override = _water(true)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	for f in feet:
		root.add_child(_spray(f[0], f[1]))


## Gischtwolke am Fuß eines Wasserfalls.
func _spray(at: Vector3, w: float) -> GPUParticles3D:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.9))
	ramp.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = ramp
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.02)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.albedo_texture = dot
	mat.vertex_color_use_as_albedo = true
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 2.0
	var quad := QuadMesh.new()
	quad.material = mat
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0)])
	var tone := GradientTexture1D.new()
	tone.gradient = fade
	var how := ParticleProcessMaterial.new()
	how.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	how.emission_box_extents = Vector3(w, 0.4, 2.0)
	how.direction = Vector3.UP
	how.spread = 55.0
	how.initial_velocity_min = 1.0
	how.initial_velocity_max = 4.0
	how.gravity = Vector3(0, -0.5, 0)
	how.scale_min = 2.5
	how.scale_max = 7.0
	how.color_ramp = tone
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 3.2
	p.preprocess = 3.0
	p.process_material = how
	p.draw_pass_1 = quad
	p.position = at + Vector3.UP * 1.0
	p.visibility_range_end = 420.0
	p.visibility_aabb = AABB(Vector3(-20, -4, -20), Vector3(40, 24, 40))
	return p


# ---------------------------------------------------------------- Laufend

func _process(delta: float) -> void:
	if root == null or _rings.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	_mat.set_shader_parameter("cam", at)
	for l in RINGS:
		var s := cell * (2 << l)
		_rings[l].position = Vector3(snappedf(at.x, s), 0, snappedf(at.z, s))
	for l in _sea.size():
		var s := 8.0 * pow(4, l)
		_sea[l].position = Vector3(snappedf(at.x, s), 0, snappedf(at.z, s))
	_grass.view(at)
	_wait -= delta
	if _wait <= 0.0 and (_dirty_h or _dirty_s or _dirty_c):
		_wait = 0.12
		if _dirty_h:
			_tex_h.update(_height_image())
		if _dirty_s:
			_tex_s.update(splat)
		if _dirty_c:
			_tex_c.update(cover)
		_dirty_h = false
		_dirty_s = false
		_dirty_c = false


func _physics_process(_delta: float) -> void:
	var left := 3
	for k in _stale.keys():
		if left == 0 or _shapes.is_empty():
			return
		_fill(_shapes[k], k % ((n - 1) / CHUNK), k / ((n - 1) / CHUNK))
		_stale.erase(k)
		left -= 1


func save_state_empty() -> bool:
	return false


func sync_hash() -> int:
	return hash([ponds, hash(heights.to_byte_array()), hash(splat.get_data()), hash(cover.get_data())])


func save_state() -> Dictionary:
	var at := PackedInt32Array()
	var to := PackedFloat32Array()
	for i in heights.size():
		if heights[i] != _original[i]:
			at.append(i)
			to.append(heights[i])
	return {"ponds": ponds, "at": at, "to": to, "splat": splat.get_data(), "cover": cover.get_data()}


func load_state(s: Dictionary) -> void:
	ponds = s.get("ponds", []).duplicate(true)
	_build_levels()
	_show_ponds()
	heights = _original.duplicate()
	for i in s.at.size():
		heights[s.at[i]] = s.to[i]
	splat = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, s.splat)
	cover = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, s.cover)
	_dirty_h = true
	_dirty_s = true
	_dirty_c = true
	_touched(Vector2i.ZERO, Vector2i(n - 1, n - 1))
