extends RefCounted


static func build(root: Node3D) -> Array:
	var a := OmgAdvisor.make("engel", 22)
	var b := OmgAdvisor.make("kobold", 22)
	a.position.x = -0.95
	b.position.x = 0.95
	root.add_child(a)
	root.add_child(b)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(30, 30)
	ground.position.y = -0.3
	ground.material_override = StandardMaterial3D.new()
	ground.material_override.albedo_color = Color(0.25, 0.29, 0.2)
	root.add_child(ground)
	var set_ := func(x: String, y: String, fly: bool, talk: float) -> Callable: return func() -> void:
		a.play(x)
		b.play(y)
		a.flying = fly
		b.flying = fly
		a.say(talk)
		b.say(talk)
	return [
		[set_.call("idle", "idle", true, 0.0), Vector3(0.0, 1.5, -5.0), Vector3(0, 1.05, 0)],
		[set_.call("polish", "torch", true, 0.0), Vector3(-2.6, 1.6, -4.4), Vector3(0, 1.05, 0)],
		[set_.call("facepalm", "laugh", false, 3.0), Vector3(0.0, 1.5, -4.6), Vector3(0, 1.05, 0)],
		[set_.call("scold", "shrug", true, 5.0), Vector3(3.6, 1.8, 3.6), Vector3(0, 1.05, 0)]]
