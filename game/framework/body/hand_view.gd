class_name OmgHandView
## Sichtbare Hand eines anderen Gottes: Mitspieler oder Rivale.


## `dark` von 0 bis 1 färbt sie unabhängig von der eigenen Gesinnung ins Finstere.
static func make(title: String, color: Color, dark := 0.0) -> Node3D:
	var n := Node3D.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var b := OmgBody.make("res://assets/bodies/hand.res")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/skin.gdshader")
	m.set_shader_parameter("skin_n", OmgMaterials.tex("skin_n"))
	m.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	m.set_shader_parameter("dark", dark)
	b.view.material_override = m
	n.add_child(b)
	n.set_meta("pose", OmgHandPose.new(b))
	if title != "":
		var l := Label3D.new()
		l.text = title
		l.modulate = color
		l.outline_size = 10
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.no_depth_test = true
		l.render_priority = 5
		l.outline_render_priority = 4
		l.font_size = 40
		l.pixel_size = 0.0009
		l.position = Vector3(0, 1.0, 0)
		n.add_child(l)
	return n
