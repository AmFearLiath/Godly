extends Node
## Wandelt `art/out/*.omgm` (siehe art/sdf.py) in Godot-Netze um.
## Aufruf: sh tools/godot.sh --headless res://tools/mesh_import.tscn -- in=<ordner> only=hand


func _ready() -> void:
	var dir := str(Omg.args.get("in", ""))
	DirAccess.make_dir_recursive_absolute("res://assets/bodies")
	for f in DirAccess.get_files_at(dir):
		var name := f.get_basename()
		if f.get_extension() != "omgm" or (Omg.args.has("only") and not name in str(Omg.args.only).split(",")):
			continue
		_convert(dir.path_join(f), name)
	get_tree().quit()


func _convert(path: String, name: String) -> void:
	var d := read(path)
	var names := FileAccess.get_file_as_string(path.get_basename() + ".names").split("\n", false)
	var im := ImporterMesh.new()
	for i in range(1, 32):
		if d.has("blend%d" % i):
			im.add_blend_shape("b%d" % i)
	im.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_RELATIVE)
	# Mehrere Flächen (etwa Körper, Augen, Krallen) tragen den Vorsatz "s1_", "s2_", ...
	var s := 0
	while true:
		var pre := "" if s == 0 else "s%d_" % s
		if not d.has(pre + "vertex"):
			break
		_surface(im, d, pre, "s%d" % s)
		s += 1
	if not d.has("lod1"):
		im.generate_lods(60.0, 25.0, [])
	var mesh := im.get_mesh()
	mesh.set_meta("joints", names)
	if d.has("joint_pos"):
		mesh.set_meta("joint_pos", _v3(d.joint_pos.data))
		mesh.set_meta("joint_parent", d.joint_parent.data)
	for k in d:
		if k.begins_with("meta_"):
			mesh.set_meta(k.trim_prefix("meta_"), d[k].data)
	var out := "res://assets/bodies/%s.res" % name
	ResourceSaver.save(mesh, out, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d Flächen, %d Knochen, %d kB" % [out, s, names.size(), FileAccess.get_file_as_bytes(out).size() / 1024])


func _surface(im: ImporterMesh, d: Dictionary, pre: String, name: String) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := _v3(d[pre + "vertex"].data)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = _v3(d[pre + "normal"].data)
	a[Mesh.ARRAY_INDEX] = d[pre + "index"].data
	if d.has(pre + "color"):
		var c := PackedColorArray()
		var q: PackedFloat32Array = d[pre + "color"].data
		c.resize(v.size())
		for i in v.size():
			c[i] = Color(q[i * 4], q[i * 4 + 1], q[i * 4 + 2], q[i * 4 + 3])
		a[Mesh.ARRAY_COLOR] = c
	if d.has(pre + "uv"):
		var u := PackedVector2Array()
		var q: PackedFloat32Array = d[pre + "uv"].data
		u.resize(v.size())
		for i in v.size():
			u[i] = Vector2(q[i * 2], q[i * 2 + 1])
		a[Mesh.ARRAY_TEX_UV] = u
	if d.has(pre + "tangent"):
		a[Mesh.ARRAY_TANGENT] = d[pre + "tangent"].data
	if d.has(pre + "bones"):
		a[Mesh.ARRAY_BONES] = d[pre + "bones"].data
		a[Mesh.ARRAY_WEIGHTS] = d[pre + "weights"].data
	var flags := 0
	# custom0: Ruhelage und Schalenanteil, custom1: Zonen, custom2: Strichrichtung in Ruhelage
	for k in 3:
		if d.has(pre + "custom%d" % k):
			a[Mesh.ARRAY_CUSTOM0 + k] = d[pre + "custom%d" % k].data
			flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var blends := []
	for i in range(1, 32):
		if not d.has("blend%d" % i):
			continue
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		var key := pre + "blend%d" % i
		b[Mesh.ARRAY_VERTEX] = _v3(d[key].data) if d.has(key) else _zero(v.size())
		b[Mesh.ARRAY_NORMAL] = _v3(d[key + "n"].data) if d.has(key + "n") else _zero(v.size())
		blends.append(b)
	# Eigene Detailstufen: lod1, lod2 ... als Indexlisten, die Abweichung in Metern steht in meta_lod1 ...
	var lods := {}
	for i in range(1, 8):
		if d.has(pre + "lod%d" % i):
			lods[d["meta_lod%d" % i].data[0]] = d[pre + "lod%d" % i].data
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, blends, lods, null, name, flags)


static func _zero(n: int) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(n)
	return o


static func _v3(q: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(q.size() / 3)
	for i in o.size():
		o[i] = Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2])
	return o


static func read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var out := {}
	if f == null or f.get_buffer(4).get_string_from_ascii() != "OMGM":
		push_error("Keine OMGM-Datei: " + path)
		return out
	for i in f.get_32():
		var n := f.get_32()
		var is_float := f.get_32() == 1
		var name := f.get_buffer(n).get_string_from_utf8()
		var rows := f.get_32()
		var cols := f.get_32()
		var raw := f.get_buffer(rows * cols * 4)
		out[name] = {"data": raw.to_float32_array() if is_float else raw.to_int32_array(), "cols": cols}
	return out
