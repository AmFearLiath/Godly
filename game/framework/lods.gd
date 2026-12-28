class_name OmgLods
extends RefCounted
## Zwischenstufen für Netze mit harten Kanten. Der Import von Godot springt dort von allen Dreiecken direkt
## auf die Hülle, weil jede Kante eine Naht ist. Hier werden die Nähte zum Vereinfachen verschweißt.
## Punkte, Farben und Oberflächen bleiben unverändert, nur die Dreieckslisten der Stufen kommen dazu.
## Das Rechnen kostet je Netz bis zu 50 ms, deshalb liegt das Ergebnis fertig in `assets/models/lods.res`
## (neu erzeugen: sh tools/stufen.sh). Passt ein Eintrag nicht mehr zum Modell, wird er hier neu gerechnet.

const LEAST := 300                     ## Dreiecke, ab denen es sich lohnt
const ERRORS := [0.008, 0.03, 0.07]    ## zulässige Abweichung je Stufe im Verhältnis zur Größe des Netzes


const STORE := "res://assets/models/lods.res"

static var _table: Dictionary = {}
static var fresh: Dictionary = {}      ## in diesem Lauf gerechnete Einträge, für das Werkzeug


static func refine(mesh: Mesh, name_ := "") -> Mesh:
	if mesh == null:
		return null
	var worth := false
	for i in mesh.get_surface_count():
		worth = worth or _count(mesh, i) > LEAST * 3
	if not worth or mesh.get_blend_shape_count() > 0:
		return mesh
	if _table.is_empty():
		_table = load(STORE).get_meta("table") if ResourceLoader.exists(STORE) else {"": []}
	var sum: Array = []
	for i in mesh.get_surface_count():
		sum.append(mesh.surface_get_array_len(i))
		sum.append(mesh.surface_get_array_index_len(i))
	sum.append(mesh.get_aabb().size.snappedf(0.001))
	var known: Array = _table.get(name_, [])
	if known.is_empty() or known[0] != sum:
		known = [sum, _work(mesh)]
		if name_ != "":
			fresh[name_] = known
			_table[name_] = known
	var out := ArrayMesh.new()
	var depth := ArrayMesh.new()       # für Schatten und Tiefe: gleiche Dreiecke, nur ohne Nähte
	for i in mesh.get_surface_count():
		var row: Array = known[1][i]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i), [], row[0])
		out.surface_set_material(i, mesh.surface_get_material(i))
		out.surface_set_name(i, mesh.surface_get_name(i))
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = row[1]
		b[Mesh.ARRAY_INDEX] = row[2]
		depth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], row[3])
	out.shadow_mesh = depth
	out.resource_name = mesh.resource_name
	for k in mesh.get_meta_list():
		out.set_meta(k, mesh.get_meta(k))
	return out


## Je Oberfläche: Stufen, Punkte ohne Nähte, ihre Dreiecke und deren Stufen.
static func _work(mesh: Mesh) -> Array:
	var size := mesh.get_aabb().get_longest_axis_size()
	var out: Array = []
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var first := {}
		var at := PackedVector3Array()
		var to := PackedInt32Array()
		var twins: Array[PackedInt32Array] = []
		to.resize(v.size())
		for j in v.size():
			var k: int = first.get(v[j], -1)
			if k < 0:
				k = at.size()
				first[v[j]] = k
				at.append(v[j])
				twins.append(PackedInt32Array())
			to[j] = k
			twins[k].append(j)
		var thin := PackedInt32Array()
		thin.resize(idx.size())
		for j in idx.size():
			thin[j] = to[idx[j]]
		var lods := {}
		var dark := {}
		if idx.size() > LEAST * 3:
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			b[Mesh.ARRAY_VERTEX] = at
			b[Mesh.ARRAY_INDEX] = thin
			var st := SurfaceTool.new()
			st.create_from_arrays(b)
			var last := idx.size()
			for e: float in ERRORS:
				var less := st.generate_lod(e, 3)
				if less.size() < 3 or less.size() > last * 0.7:
					continue
				last = less.size()
				dark[e * size] = less
				lods[e * size] = _dress(less, at, twins, n)
		out.append([lods, at, thin, dark])
	return out


static func _count(mesh: Mesh, i: int) -> int:
	return mesh.surface_get_array_index_len(i) if mesh is ArrayMesh else 0


## Je Ecke der Zwilling, dessen Lichtrichtung am besten zur neuen Fläche passt.
static func _dress(idx: PackedInt32Array, at: PackedVector3Array, twins: Array[PackedInt32Array], n: PackedVector3Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(idx.size())
	for t in range(0, idx.size(), 3):
		var face := (at[idx[t + 2]] - at[idx[t]]).cross(at[idx[t + 1]] - at[idx[t]])
		for c in 3:
			var best := -INF
			for j in twins[idx[t + c]]:
				var d := n[j].dot(face)
				if d > best:
					best = d
					out[t + c] = j
	return out
