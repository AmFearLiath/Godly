extends RefCounted
## Leibesformen der Kreatur nebeneinander: gesund, kugelrund, dürr, muskulös.
## Aufruf: sh tools/bild.sh studio figur body=figur


static func build(root: Node3D) -> Array:
	var shapes := [{}, {8: 1.0}, {9: 1.0}, {10: 1.0}]
	for i in 4:
		var b := OmgBody.make("res://assets/bodies/kreatur.res")
		OmgFur.dress(b.view, int(Omg.args.get("shells", "8")))
		root.add_child(b)
		b.add_fell("res://assets/bodies/kreatur_fell.res")
		b.paint("disc", 0.70)
		b.position = Vector3((3 - i) * 4.4, 0, 0)  # die Kamera schaut von vorn, links steht der Gesunde
		b.skeleton.set_bone_pose_scale(b.bone.head, Vector3.ONE * 1.42)
		for k in shapes[i]:
			b.shape(k, shapes[i][k])
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(60, 60)
	ground.material_override = StandardMaterial3D.new()
	ground.material_override.albedo_color = Color(0.25, 0.29, 0.2)
	root.add_child(ground)
	var all := root.get_children().filter(func(n: Node) -> bool: return n is OmgBody)
	var side := func() -> void:
		for b in all:
			b.rotation.y = PI * 0.5
			b.position.x *= 1.3
	# Lange Brennweite, damit alle vier gleich stehen und vergleichbar bleiben.
	var far := func() -> void: root.cam.fov = 6.2
	return [
		[far, Vector3(6.6, 7.0, -62.0), Vector3(6.6, 1.35, 0.0)],
		[side, Vector3(8.6, 7.0, -74.0), Vector3(8.6, 1.35, 0.0)]]
