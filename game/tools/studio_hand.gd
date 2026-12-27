extends RefCounted


static func build(root: Node3D) -> Array:
	var h := OmgBody.make("res://assets/bodies/hand.res")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/skin.gdshader")
	m.set_shader_parameter("skin_n", load("res://assets/tex/skin_n.webp"))
	m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.webp"))
	h.view.material_override = m
	root.add_child(h)
	var p := OmgHandPose.new(h)
	var pose := func(n): return func(): p.toward(n, 1.0)
	return [
		[pose.call("rest"), Vector3(-1.6, 3.6, -3.4), Vector3(0, 0, 0.1)],
		[pose.call("grab"), Vector3(-3.6, 1.6, -3.4), Vector3(0, -0.1, 0)],
		[pose.call("open"), Vector3(0.6, -4.2, -2.6), Vector3(0, 0, 0.1)],
		[pose.call("point"), Vector3(3.4, 2.4, -3.2), Vector3(0, 0, -0.1)]]
