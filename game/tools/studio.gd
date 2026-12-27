extends Node3D
## Fotostudio für Körper: rendert ein Modell in mehreren Ansichten und speichert ein Bild.
## Aufruf: sh tools/bild.sh studio <name> body=hand look=divine|mortal|infernal

var cam := Camera3D.new()


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.30, 0.36, 0.43)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.74, 0.92)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment.tonemap_exposure = 1.15
	env.environment.ssao_enabled = true
	env.environment.glow_enabled = true
	add_child(env)
	_light(Vector3(-42, float(Omg.args.get("sun", "38")), 0), Color(1.0, 0.93, 0.82), 2.2)
	_light(Vector3(-12, -150, 0), Color(0.62, 0.78, 1.0), 0.9)
	add_child(cam)
	cam.fov = 32
	cam.make_current()
	var a: Dictionary = Omg.args
	Omg.look.aim(1.0 if a.get("look") == "divine" else 0.0, 1.0 if a.get("look") == "infernal" else 0.0, true)
	var maker: GDScript = load("res://tools/studio_%s.gd" % a.get("body", "hand"))
	var shots: Array = maker.build(self)
	var pics: Array[Image] = []
	for s in shots:
		s[0].call()
		cam.position = s[1]
		cam.look_at(s[2])
		for i in int(a.get("frames", "14")):
			await get_tree().process_frame
		pics.append(get_viewport().get_texture().get_image())
	var w := pics[0].get_width()
	var h := pics[0].get_height()
	var cols := mini(int(a.get("cols", "2")), pics.size())
	var sheet := Image.create(w * cols, h * ceili(float(pics.size()) / cols), false, pics[0].get_format())
	for i in pics.size():
		sheet.blit_rect(pics[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	var width := int(a.get("w", "1400"))
	sheet.resize(width, sheet.get_height() * width / sheet.get_width(), Image.INTERPOLATE_LANCZOS)
	sheet.save_png(str(a.out))
	get_tree().quit()


func _light(rot: Vector3, color: Color, energy: float) -> void:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = rot
	l.light_color = color
	l.light_energy = energy
	l.shadow_enabled = true
	add_child(l)
