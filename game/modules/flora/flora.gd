extends OmgModule
## Bäume, Büsche und Felsen. Jede Pflanze ist einzeln ansprechbar: sie lässt sich
## ausreißen, einpflanzen, verbrennen und wächst nach. Gezeichnet wird blockweise.

signal removed(id: int)

const KIND_FILE := "res://modules/flora/kinds.json"
const BLOCKS: Array[float] = [48.0, 96.0, 384.0]
const HASH := 16.0

var kinds: Array = []                   ## Artnamen, Reihenfolge der Karte
var info: Dictionary = {}               ## Art -> Eigenschaften
var kind := PackedInt32Array()
var pos := PackedVector3Array()
var size := PackedFloat32Array()        ## heutige Größe
var full := PackedFloat32Array()        ## ausgewachsen
var yaw := PackedFloat32Array()
var burn := PackedFloat32Array()        ## 0 frisch, 1 verkohlt
var alive := PackedByteArray()
var fires: Dictionary = {}              ## id -> Restbrennzeit in Sekunden

var _ground: OmgModule
var _root: Node3D
var _hash: Dictionary = {}
var _bodies: Dictionary = {}            ## id -> RID
var _owner: Dictionary = {}             ## RID-Kennung -> id
var _shapes: Dictionary = {}
var _slots: Dictionary = {}             ## id -> [[MultiMesh, Nummer, Ursprung], ...]
var _single: Dictionary = {}            ## nachträglich gepflanzt: id -> Array[MeshInstance3D]
var _meshes: Dictionary = {}
var _growing: Dictionary = {}
var _rng := OmgRng.new()
var _base := 0                          ## Zahl der Pflanzen aus Karte und Felsplan
## Wahr, wenn der geladene Spielstand die Felsgruppen noch nicht kannte. Das Dorf räumt dann einmal auf.
var fresh_rocks := false


func setup() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string(KIND_FILE))
	Omg.events.define("tree_fell", {"id": TYPE_INT, "kind": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("fire", {"pos": TYPE_VECTOR3})


func world_begin(params: Dictionary) -> void:
	_ground = Omg.mod("terrain")
	Omg.mod("things").makers.plant = _loose
	_rng = OmgRng.new(int(params.seed) + 5)
	if not _ground.changed.is_connected(_on_ground):
		_ground.changed.connect(_on_ground)
	kinds = _ground.info.kinds
	var count := int(_ground.info.plants)
	var raw: PackedFloat32Array = _ground.plants
	for a in [kind, pos, size, full, yaw, burn, alive]:
		a.clear()
	for i in count:
		_append(int(raw[i * 5]), _ground.on(raw[i * 5 + 1], raw[i * 5 + 2]), raw[i * 5 + 3], raw[i * 5 + 4])
	for e in OmgOutcrops.plan(_ground, int(params.seed)):
		_append(kinds.find(e[0]), e[1], e[2], e[3])
	count = kind.size()
	_base = count
	fresh_rocks = false
	_root = Node3D.new()
	_root.name = "Flora"
	add_child(_root)
	for i in count:
		_solid(i)
	if not Omg.is_headless():
		_draw()
	make_room()


## Was mitten in einem großen Felsen stünde, weicht.
func make_room() -> void:
	for b in boulders():
		for id in around(b[1], b[2] * 0.95):
			if id != b[0] and not props(id).has("stone"):
				take(id)


func world_end() -> void:
	if _root != null:
		_root.queue_free()
		_root = null
	for id in _bodies:
		PhysicsServer3D.free_rid(_bodies[id])
	for k in _shapes:
		PhysicsServer3D.free_rid(_shapes[k])
	for d in [_bodies, _owner, _shapes, _slots, _single, _hash, fires, _growing]:
		d.clear()


## Der Boden hat sich bewegt: Alles, was darauf wächst oder liegt, geht mit.
func _on_ground(area: Rect2) -> void:
	if _root == null:
		return
	for cz in range(floori(area.position.y / HASH), floori(area.end.y / HASH) + 1):
		for cx in range(floori(area.position.x / HASH), floori(area.end.x / HASH) + 1):
			for id in _hash.get(Vector2i(cx, cz), PackedInt32Array()):
				var y: float = _ground.height(pos[id].x, pos[id].z)
				if not alive[id] or absf(y - pos[id].y) < 0.0005:
					continue
				pos[id].y = y
				if _bodies.has(id):
					PhysicsServer3D.body_set_state(_bodies[id], PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, pos[id]))
				_refresh(id)


func _append(k: int, p: Vector3, s: float, turn: float) -> int:
	var id := kind.size()
	kind.append(k)
	pos.append(p)
	size.append(s)
	full.append(s)
	yaw.append(turn)
	burn.append(0.0)
	alive.append(1)
	var c := Vector2i(floori(p.x / HASH), floori(p.z / HASH))
	if not _hash.has(c):
		_hash[c] = PackedInt32Array()
	_hash[c].append(id)
	return id


func props(id: int) -> Dictionary:
	return info[kinds[kind[id]]]


func xform(id: int) -> Transform3D:
	var up := Vector3.UP
	var at := pos[id]
	var p := props(id)
	if p.get("lean", 0.0) > 0.0:
		var n: Vector3 = _ground.normal(at.x, at.z)
		up = up.lerp(n, p.lean).normalized()
		# Was sich nicht ganz an den Hang legt, sinkt so weit ein, dass die Talseite aufliegt.
		at -= n * tan(up.angle_to(n)) * float(p.get("solid", 0.0)) * size[id] * 0.8
	var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, yaw[id])
	return Transform3D(b.scaled(Vector3.ONE * size[id]), at)


## Alle lebenden Pflanzen im Umkreis, wahlweise nur mit einer Eigenschaft (z. B. "wood").
func around(at: Vector3, r: float, need := "") -> PackedInt32Array:
	var out := PackedInt32Array()
	for cz in range(floori((at.z - r) / HASH), floori((at.z + r) / HASH) + 1):
		for cx in range(floori((at.x - r) / HASH), floori((at.x + r) / HASH) + 1):
			for id in _hash.get(Vector2i(cx, cz), PackedInt32Array()):
				if alive[id] and Vector2(pos[id].x - at.x, pos[id].z - at.z).length_squared() < r * r and (need == "" or props(id).has(need)):
					out.append(id)
	return out


## Pflanze zu einem Körper der Kollisionsabfrage, sonst -1.
func of_body(rid: RID) -> int:
	return _owner.get(rid.get_id(), -1)


## Modellnetz einer Art; `lod` 0 nah, 1 fern, 2 sehr fern.
func mesh(k: int, lod: int) -> Mesh:
	var key := k * 4 + lod
	if not _meshes.has(key):
		var nm := str(kinds[k])
		var parts := OmgMaterials.meshes("res://assets/models/flora/%s.glb" % nm)
		_meshes[k * 4] = parts.get(nm + "_0")
		_meshes[k * 4 + 1] = parts.get(nm + "_1", parts.get(nm + "_0"))
		_meshes[k * 4 + 2] = _thin(_meshes[k * 4 + 1], int(info[nm].get("cards", 0)))
	return _meshes[key]


## Fernbild eines Baums: wenige, dafür größere Laubkarten.
func _thin(from: Mesh, cards: int) -> Mesh:
	if cards == 0:
		return null
	for s in from.get_surface_count():
		if from.surface_get_material(s).resource_name != "leaf":
			continue
		var a := from.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var total := v.size() / 4
		var keep := mini(cards, total)
		var grow := sqrt(float(total) / keep) * 0.92
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		var nv := PackedVector3Array()
		var nn := PackedVector3Array()
		var nu := PackedVector2Array()
		var nc := PackedColorArray()
		var ni := PackedInt32Array()
		for q in keep:
			var b := int(float(q) / keep * total) * 4
			var mid := (v[b] + v[b + 1] + v[b + 2] + v[b + 3]) * 0.25
			for c in 4:
				nv.append(mid + (v[b + c] - mid) * grow)
				nn.append(a[Mesh.ARRAY_NORMAL][b + c])
				nu.append(a[Mesh.ARRAY_TEX_UV][b + c])
				nc.append(a[Mesh.ARRAY_COLOR][b + c])
			ni.append_array([q * 4, q * 4 + 1, q * 4 + 2, q * 4, q * 4 + 2, q * 4 + 3])
		out[Mesh.ARRAY_VERTEX] = nv
		out[Mesh.ARRAY_NORMAL] = nn
		out[Mesh.ARRAY_TEX_UV] = nu
		out[Mesh.ARRAY_COLOR] = nc
		out[Mesh.ARRAY_INDEX] = ni
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		m.surface_set_material(0, from.surface_get_material(s))
		return m
	return null


func _solid(id: int) -> void:
	var p := props(id)
	if not p.has("solid"):
		return
	var tall: float = p.get("tall", 3.0)
	var r: float = p.solid
	var key := str(kind[id])
	if not _shapes.has(key):
		var s := PhysicsServer3D.sphere_shape_create() if p.get("round", false) else PhysicsServer3D.cylinder_shape_create()
		PhysicsServer3D.shape_set_data(s, r if p.get("round", false) else {"radius": r, "height": tall})
		_shapes[key] = s
	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(b, 2)
	PhysicsServer3D.body_set_collision_mask(b, 0)
	PhysicsServer3D.body_attach_object_instance_id(b, get_instance_id())
	var up := 0.35 * r if p.get("round", false) else tall * 0.5
	PhysicsServer3D.body_add_shape(b, _shapes[key], Transform3D(Basis.from_scale(Vector3.ONE * size[id]), Vector3(0, up * size[id], 0)))
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, pos[id]))
	PhysicsServer3D.body_set_space(b, get_viewport().world_3d.space)
	_bodies[id] = b
	_owner[b.get_id()] = id


func _draw() -> void:
	for lod in 3:
		var groups: Dictionary = {}
		var b: float = BLOCKS[lod]
		for id in kind.size():
			if mesh(kind[id], lod) != null:
				var g := Vector3i(kind[id], floori(pos[id].x / b), floori(pos[id].z / b))
				if not groups.has(g):
					groups[g] = PackedInt32Array()
				groups[g].append(id)
		for g in groups:
			var ids: PackedInt32Array = groups[g]
			var p: Dictionary = info[kinds[g.x]]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.mesh = mesh(g.x, lod)
			mm.instance_count = ids.size()
			var org := Vector3((g.y + 0.5) * b, 0, (g.z + 0.5) * b)
			for i in ids.size():
				if not _slots.has(ids[i]):
					_slots[ids[i]] = []
				_slots[ids[i]].append([mm, i, org])
				var x := xform(ids[i])
				x.origin -= org
				mm.set_instance_transform(i, x)
				mm.set_instance_custom_data(i, Color(0, 0, fposmod(yaw[ids[i]] * 3.7, 1.0), 0))
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.position = org
			node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			_range(node, p, lod)
			_root.add_child(node)


func _range(node: GeometryInstance3D, p: Dictionary, lod: int) -> void:
	var near: float = p.get("near", 55.0)
	var far: float = p.get("far", 140.0)
	var last := int(p.get("cards", 0)) > 0
	if lod == 0:
		node.visibility_range_end = near + 34.0
	elif lod == 1:
		node.visibility_range_begin = near + 34.0
		node.visibility_range_end = far + 68.0
	else:
		node.visibility_range_begin = far + 68.0
	var tall := int(p.get("cards", 0)) > 0 or p.has("solid")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tall else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if last and lod == 2:
		node.lod_bias = 1.0


func _refresh(id: int) -> void:
	var x := xform(id) if alive[id] else Transform3D(Basis.from_scale(Vector3.ZERO), pos[id])
	var c := Color(burn[id], 0, fposmod(yaw[id] * 3.7, 1.0), 0)
	for s in _slots.get(id, []):
		var y := x
		y.origin -= s[2]
		s[0].set_instance_transform(s[1], y)
		s[0].set_instance_custom_data(s[1], c)
	for m in _single.get(id, []):
		m.visible = alive[id] == 1
		m.transform = x


# ---------------------------------------------------------------- Eingriffe

## Nimmt eine Pflanze aus der Welt; liefert, was ein loser Körper braucht.
func take(id: int) -> Dictionary:
	if id < 0 or id >= alive.size() or not alive[id]:
		return {}
	var out := {"kind": kinds[kind[id]], "xform": xform(id), "mesh": mesh(kind[id], 0) if not Omg.is_headless() else null, "size": size[id], "burn": burn[id], "props": props(id)}
	alive[id] = 0
	fires.erase(id)
	_growing.erase(id)
	if _bodies.has(id):
		_owner.erase(_bodies[id].get_id())
		PhysicsServer3D.free_rid(_bodies[id])
		_bodies.erase(id)
	_refresh(id)
	removed.emit(id)
	return out


## Reißt eine Pflanze oder einen Fels aus und liefert den losen Körper.
func uproot(id: int) -> OmgThing:
	var d := take(id)
	if d.is_empty():
		return null
	if _rooted(d.props) and not Omg.is_headless():
		OmgClod.scar(_root, pos[id], _ground.normal(pos[id].x, pos[id].z), _clod_size(d.props, d.size))
	return Omg.mod("things").make("plant", {"kind": d.kind, "size": d.size, "burn": d.burn}, d.xform)


## Stehende Bäume haben einen Wurzelballen; Stämme, Stümpfe, Büsche und Felsen nicht.
func _rooted(p: Dictionary) -> bool:
	return p.has("wood") and p.has("solid") and not p.has("round")


func _clod_size(p: Dictionary, s: float) -> float:
	return clampf(float(p.solid) * s * 3.9, 0.35, 2.8)


func _loose(d: Dictionary) -> Dictionary:
	var p: Dictionary = info[d.kind]
	var s: float = d.size
	var r: float = p.get("solid", 0.4)
	var out := {"mesh": mesh(kinds.find(d.kind), 0) if not Omg.is_headless() else null, "scale": s, "mass": p.get("mass", 25.0) * s * s * s}
	if p.has("stone"):
		var ball := SphereShape3D.new()
		ball.radius = r * s
		out.merge({"shapes": [[ball, Transform3D(Basis.IDENTITY, Vector3(0, r * s * 0.35, 0))]], "volume": out.mass / 2600.0, "hard": 0.9})
	else:
		var tall: float = p.get("tall", 1.2)
		var stem := CapsuleShape3D.new()
		stem.radius = clampf(r * s * 0.8, 0.12, 0.6)
		stem.height = maxf(tall * s, stem.radius * 2.0 + 0.1)
		var crown := SphereShape3D.new()
		crown.radius = 0.22 * tall * s + 0.1
		out.merge({"shapes": [[stem, Transform3D(Basis.IDENTITY, Vector3(0, tall * s * 0.5, 0))], [crown, Transform3D(Basis.IDENTITY, Vector3(0, tall * s * 0.95, 0))]], "volume": out.mass / 550.0, "hard": 0.6, "center": Vector3(0, tall * s * 0.55, 0)})
		if _rooted(p) and not Omg.is_headless():
			out.view = OmgClod.ball(_clod_size(p, s))
	return out


## Pflanzt neu ein. `grown` 0..1 ist der Anteil der vollen Größe.
func plant(kind_name: String, at: Vector3, big: float, grown := 1.0, turn := 0.0) -> int:
	var k := kinds.find(kind_name)
	if k < 0:
		return -1
	var id := _append(k, _ground.on(at.x, at.z), big, turn)
	size[id] = maxf(big * grown, 0.06)
	if grown < 1.0:
		_growing[id] = true
	_solid(id)
	if not Omg.is_headless():
		var list: Array = []
		for lod in 3:
			var m := mesh(k, lod)
			if m != null:
				var node := MeshInstance3D.new()
				node.mesh = m
				node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
				_range(node, props(id), lod)
				_root.add_child(node)
				list.append(node)
		_single[id] = list
		_refresh(id)
	return id


func ignite(id: int) -> void:
	if alive[id] and props(id).has("wood") and burn[id] < 0.5 and not fires.has(id):
		fires[id] = 14.0 + size[id] * 9.0
		Omg.events.send("fire", {"pos": pos[id]})


func douse(at: Vector3, r: float) -> void:
	for id in fires.keys():
		if pos[id].distance_to(at) < r:
			fires.erase(id)


func sim_tick(dt: float) -> void:
	var wet := 0.0
	var sky := Omg.mod("sky")
	if sky != null:
		wet = sky.rain
	for id in fires.keys():
		fires[id] -= dt * (1.0 + wet * 3.0)
		burn[id] = minf(burn[id] + dt * 0.05, 1.0)
		if Omg.tick % 5 == 0:
			_refresh(id)
		if wet < 0.3 and _rng.chance(dt * 0.10):
			var near := around(pos[id], 7.5, "wood")
			if near.size() > 0:
				ignite(_rng.pick(Array(near)))
		if fires[id] <= 0.0:
			fires.erase(id)
			burn[id] = maxf(burn[id], 0.8)
			_refresh(id)
	if Omg.tick % 20 == 0:
		var pace: float = sky.along(sky.GROWTH) if sky != null else 1.0
		for id in _growing.keys():
			size[id] = minf(size[id] + full[id] * (0.0045 + wet * 0.004) * pace, full[id])
			_refresh(id)
			if size[id] >= full[id]:
				_growing.erase(id)


## Lässt Pflanzen im Umkreis wachsen und heilt Brandschäden.
func bless(at: Vector3, r: float, amount: float) -> void:
	for id in around(at, r):
		burn[id] = maxf(burn[id] - amount, 0.0)
		if _growing.has(id):
			size[id] = minf(size[id] + full[id] * amount, full[id])
		_refresh(id)


func save_state() -> Dictionary:
	var gone := PackedInt32Array()
	var burnt: Dictionary = {}
	for i in _base:
		if not alive[i]:
			gone.append(i)
		elif burn[i] > 0.0:
			burnt[i] = burn[i]
	# Auch leere Plätze zählen mit, damit jede Pflanze ihre Nummer behält.
	var extra: Array = []
	for i in range(_base, kind.size()):
		extra.append([kinds[kind[i]], pos[i], full[i], size[i], yaw[i], burn[i]] if alive[i] else [])
	return {"base": _base, "gone": gone, "burnt": burnt, "extra": extra, "fires": fires, "growing": PackedInt32Array(_growing.keys()), "rng": _rng.state}


## Gleicht nur Unterschiede an und lässt sich beliebig oft wiederholen.
func load_state(s: Dictionary) -> void:
	if int(s.get("base", 0)) != _base:
		s = _shifted(s)
	var gone: Dictionary = {}
	for i in s.gone:
		gone[i] = true
	for i in _base:
		if alive[i] and gone.has(i):
			take(i)
		elif not alive[i] and not gone.has(i):
			alive[i] = 1
			_solid(i)
			_refresh(i)
		var b: float = s.burnt.get(i, 0.0)
		if alive[i] and burn[i] != b:
			burn[i] = b
			_refresh(i)
	if not _same_extra(s.extra):
		_cut()
		for e in s.extra:
			if e.is_empty():
				alive[_append(0, Vector3.ZERO, 1.0, 0.0)] = 0
			else:
				pos[plant(e[0], e[1], e[2], 1.0, e[4])] = e[1]
	for i in range(_base, kind.size()):
		var e: Array = s.extra[i - _base]
		if alive[i] and (size[i] != e[3] or burn[i] != e[5]):
			size[i] = e[3]
			burn[i] = e[5]
			_refresh(i)
	_growing.clear()
	for i in s.growing:
		_growing[i] = true
	fires = s.fires.duplicate()
	_rng.state = s.rng


## Spielstände von früher zählen das nachträglich Gepflanzte ab der alten Kartengröße.
func _shifted(s: Dictionary) -> Dictionary:
	var old := int(s.get("base", _ground.info.plants))
	var out := s.duplicate()
	out.fires = {}
	for id in s.fires:
		out.fires[id if id < old else id + _base - old] = s.fires[id]
	out.growing = PackedInt32Array()
	for id in s.growing:
		out.growing.append(id if id < old else id + _base - old)
	fresh_rocks = true
	return out


## Große Felsen, um die man herumgehen muss: [Nummer, Ort, Radius].
func boulders() -> Array:
	var out: Array = []
	var k := kinds.find("rock_l")
	for id in _base:
		if kind[id] == k and alive[id] and size[id] > 0.45:
			out.append([id, pos[id], 2.7 * size[id]])
	return out


## Nummern der geplanten Felsgruppen.
func planned() -> Array:
	return range(int(_ground.info.plants), _base)


func _same_extra(extra: Array) -> bool:
	if extra.size() != kind.size() - _base:
		return false
	for i in range(_base, kind.size()):
		var e: Array = extra[i - _base]
		if e.is_empty() != (alive[i] == 0) or not e.is_empty() and (kinds[kind[i]] != e[0] or pos[i] != e[1] or full[i] != e[2] or yaw[i] != e[4]):
			return false
	return true


## Entfernt alles nachträglich Gepflanzte samt Nummern.
func _cut() -> void:
	for i in range(_base, kind.size()):
		take(i)
		for m in _single.get(i, []):
			m.queue_free()
		_single.erase(i)
	for c in _hash:
		var keep := PackedInt32Array()
		for i in _hash[c]:
			if i < _base:
				keep.append(i)
		_hash[c] = keep
	kind.resize(_base)
	pos.resize(_base)
	size.resize(_base)
	full.resize(_base)
	yaw.resize(_base)
	burn.resize(_base)
	alive.resize(_base)
