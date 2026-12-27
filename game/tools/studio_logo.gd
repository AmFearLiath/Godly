extends RefCounted


static func build(root: Node3D) -> Array:
	var l := OmgLogo.new()
	root.add_child(l)
	var go := func() -> void: pass
	return [[go, Vector3(0, 1.3, -15.5), Vector3(0, 1.3, 0)], [go, Vector3(-5.0, 3.4, -9.0), Vector3(0, 1.4, 0)]]
