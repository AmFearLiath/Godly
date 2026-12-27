extends RefCounted


static func build(root: Node3D) -> Array:
	var b := OmgBody.make("res://assets/bodies/kreatur.res")
	OmgFur.dress(b.view, int(Omg.args.get("shells", "22")))
	root.add_child(b)
	b.skeleton.set_bone_pose_scale(b.bone.head, Vector3.ONE * 1.14)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(30, 30)
	ground.material_override = StandardMaterial3D.new()
	ground.material_override.albedo_color = Color(0.25, 0.29, 0.2)
	root.add_child(ground)
	var face := func(jaw: float, blends: Dictionary): return func():
		b.turn("jaw", Quaternion(Vector3.RIGHT, -jaw))
		for i in 8:
			b.view.set_blend_shape_value(i, blends.get(i, 0.0))
	return [
		[face.call(0.0, {}), Vector3(-6.2, 2.9, -6.6), Vector3(0, 1.45, 0.1)],
		[face.call(0.42, {1: 1.0}), Vector3(-1.9, 2.55, -5.2), Vector3(0, 2.15, -1.6)],
		[face.call(0.0, {3: 1.0}), Vector3(0.7, 2.5, -5.4), Vector3(0, 2.2, -1.6)],
		[face.call(0.0, {}), Vector3(8.4, 2.6, 0.6), Vector3(0, 1.5, 0.2)]]
