extends RefCounted
## Übersicht der Einzelmodelle und Gebäude: sh tools/bild.sh studio teile body=teile of=altar,oven cols=6
## Mit `kinds=shrine,mill` entstehen ganze Gebäude aus Bauteilen, `style` wählt den Baustil.


static func build(host: Node3D) -> Array:
	var a: Dictionary = Omg.args
	var out: Array = []
	var n := 0
	var build_ := Omg.mod("structures")
	for k in str(a.get("of", "")).split(",", false):
		out.append(_shot(host, [{"k": "decor_" + k, "p": Vector3.ZERO, "y": 0.0}], n, build_))
		n += 1
	for k in str(a.get("kinds", "")).split(",", false):
		out.append(_shot(host, build_.plan(k, build_.info[k].get("style", a.get("style", "timber")), 3), n, build_))
		n += 1
	return out


static func _shot(host: Node3D, parts: Array, n: int, build_: OmgModule) -> Array:
	var root := Node3D.new()
	root.position = Vector3(n * 200.0, 0, 0)
	host.add_child(root)
	var whole := AABB()
	for p in parts:
		var m := MeshInstance3D.new()
		m.mesh = build_.mesh(p.k)
		if m.mesh == null:
			printerr("fehlt: ", p.k)
			continue
		m.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(p.y)), p.p)
		root.add_child(m)
		var b := m.transform * m.mesh.get_aabb()
		whole = b if whole.size == Vector3.ZERO else whole.merge(b)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2.ONE * 150
	floor_.position.y = maxf(whole.position.y, -0.02)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.46, 0.25)
	floor_.material_override = mat
	root.add_child(floor_)
	var mid := root.position + Vector3(whole.get_center().x, maxf(whole.end.y, 0.4) * 0.45, whole.get_center().z)
	var r := maxf(whole.size.length() * 0.5, 0.8)
	return [func() -> void: pass, mid + Vector3(0.5, 0.45, 1.0).normalized() * r * 3.7, mid]
