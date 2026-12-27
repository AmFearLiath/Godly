class_name OmgInstances
extends Node3D
## Zeichnet beliebig viele gleiche Netze blockweise, ohne je Stück einen Knoten zu
## brauchen. Stücke lassen sich einzeln setzen, bewegen und entfernen.

var block := 48.0
var far := 0.0                          ## Sichtweite je Block, 0 = unbegrenzt
var shadow := true
var _groups: Dictionary = {}            ## [Netzname, Block] -> Gruppe
var _mesh_of: Callable                  ## (Name) -> Mesh
var _next := 1
var _at: Dictionary = {}                ## Griff -> [Gruppe, Platz]


class Group:
	var node: MultiMeshInstance3D
	var org: Vector3
	var xf: Array[Transform3D] = []
	var data: Array[Color] = []
	var ids: PackedInt32Array = []


func _init(mesh_of: Callable = Callable()) -> void:
	_mesh_of = mesh_of


func add(name_: String, x: Transform3D, data := Color(0, 0, 0, 0)) -> int:
	var key := [name_, Vector2i(floori(x.origin.x / block), floori(x.origin.z / block))]
	var g: Group = _groups.get(key)
	if g == null:
		var m: Mesh = _mesh_of.call(name_)
		if m == null:
			return 0
		g = Group.new()
		g.org = Vector3((key[1].x + 0.5) * block, x.origin.y, (key[1].y + 0.5) * block)
		g.node = MultiMeshInstance3D.new()
		g.node.position = g.org
		g.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		g.node.visibility_range_end = far
		if not shadow:
			g.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = m
		g.node.multimesh = mm
		add_child(g.node)
		_groups[key] = g
	var id := _next
	_next += 1
	g.xf.append(x)
	g.data.append(data)
	g.ids.append(id)
	_at[id] = [g, g.ids.size() - 1]
	var mm := g.node.multimesh
	if mm.instance_count < g.ids.size():
		mm.instance_count = maxi(8, g.ids.size() * 2)
		for i in g.ids.size():
			_write(g, i)
	else:
		_write(g, g.ids.size() - 1)
	mm.visible_instance_count = g.ids.size()
	return id


func _write(g: Group, i: int) -> void:
	var x := g.xf[i]
	x.origin -= g.org
	g.node.multimesh.set_instance_transform(i, x)
	g.node.multimesh.set_instance_custom_data(i, g.data[i])


func set_data(id: int, data: Color) -> void:
	var a: Array = _at.get(id, [])
	if a.size() > 0:
		a[0].data[a[1]] = data
		_write(a[0], a[1])


func set_xform(id: int, x: Transform3D) -> void:
	var a: Array = _at.get(id, [])
	if a.size() > 0:
		a[0].xf[a[1]] = x
		_write(a[0], a[1])


func remove(id: int) -> void:
	var a: Array = _at.get(id, [])
	if a.is_empty():
		return
	var g: Group = a[0]
	var last := g.ids.size() - 1
	if a[1] != last:
		g.xf[a[1]] = g.xf[last]
		g.data[a[1]] = g.data[last]
		g.ids[a[1]] = g.ids[last]
		_at[g.ids[a[1]]][1] = a[1]
		_write(g, a[1])
	g.xf.pop_back()
	g.data.pop_back()
	g.ids.remove_at(last)
	_at.erase(id)
	g.node.multimesh.visible_instance_count = g.ids.size()


## Sichtweite nachträglich ändern, z. B. mit der Grafikstufe.
func reach(d: float) -> void:
	far = d
	for g: Group in _groups.values():
		g.node.visibility_range_end = d


func count() -> int:
	return _at.size()
