extends RefCounted
## Lokale Spieloberfläche. Verzierungen sind Teil der nativen Schaltflächen.
const HUES := {
	"heal":"78ffaf", "rain":"69d6ff", "food":"ffca60", "forest":"8ce36e",
	"fireball":"ff6b39", "lightning":"c2abff", "build":"ffcb89",
	"land":"9fd67a", "people":"78d4fd", "stone":"c1cde0", "mood":"ffdf80", "wood":"efa16a"
}


static func hue(kind: String) -> Color:
	return Color(HUES.get(kind,"f6d290"))


const Patina = preload("res://modules/hud/patina.gd")


static func skin() -> Theme:
	return Patina.skin()


static func inlay(p: Control) -> void:
	Patina.frame(p)


static func arrival(view: Control) -> void:
	if not Omg.config.get_value("access/reduced_motion"):
		if view.has_meta("unfold"):
			view.get_meta("unfold").kill()
		var t := view.create_tween()
		view.set_meta("unfold",t)
		t.tween_property(view,"modulate:a",1.,.165).from(.0)
	else:
		view.modulate.a = 1.


## Beim Schließen wird die Eingabe sofort freigegeben. Ein zweiter Tastendruck
## während der Blende kann sie jederzeit umkehren.
static func showing(view: Control) -> bool:
	return view.visible and not view.get_meta("folding",false)


static func fold(view: Control, on: bool) -> void:
	if showing(view)==on:
		return
	view.set_meta("folding",not on)
	view.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if on else Control.MOUSE_BEHAVIOR_DISABLED
	view.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if on else Control.FOCUS_BEHAVIOR_DISABLED
	if view.has_meta("unfold"):
		view.get_meta("unfold").kill()
	if Omg.config.get_value("access/reduced_motion"):
		view.visible = on
		view.modulate.a = 1.
		return
	if not view.visible:
		view.modulate.a = 0.
		view.show()
	var t := view.create_tween()
	view.set_meta("unfold",t)
	t.tween_property(view,"modulate:a",1. if on else 0.,.16 if on else .115).set_trans(Tween.TRANS_SINE)
	if not on:
		t.tween_callback(view.hide)


static func socket(b: Button, kind: String) -> void:
	var blank := StyleBoxEmpty.new()
	for state in ["normal","hover","hover_pressed","pressed","disabled","focus"]:
		b.add_theme_stylebox_override(state,blank)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/socket.gdshader")
	mat.set_shader_parameter("hue",hue(kind))
	b.material = mat
	b.draw.connect(_paint.bind(b,mat))
	Omg.look.changed.connect(b.queue_redraw)
	b.mouse_entered.connect(_lift.bind(b,true))
	b.mouse_exited.connect(_lift.bind(b,false))


static func _lift(b: Button, up: bool) -> void:
	if Omg.config.get_value("access/reduced_motion"):
		return
	var prior: Tween = b.get_meta("lift",null) if b.has_meta("lift") else null
	if prior:
		prior.kill()
	b.pivot_offset = b.size*.5
	var motion := b.create_tween()
	b.set_meta("lift",motion)
	motion.tween_property(b,"scale",Vector2.ONE*(1.09 if up else 1.),.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


static func _paint(b: Button, mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
	mat.set_shader_parameter("base",Omg.look.color("seal"))
	mat.set_shader_parameter("radius",b.size.x*.5)
	mat.set_shader_parameter("cost",b.get_child_count()>1)
	mat.set_shader_parameter("locked",b.disabled)
	mat.set_shader_parameter("hover",b.is_hovered())
	mat.set_shader_parameter("active",b.button_pressed)
	b.draw_rect(Rect2(Vector2.ZERO,b.size).grow(11.),Color.WHITE)
	for child in b.get_children():
		child.modulate = Color("a8a4aa") if b.disabled else Color.WHITE


## Die Piktogramme nutzen den Platz vor der Beschriftung. Die jeweils
## vorhandene Taste behält Fokus, Übersetzung und ihre Aktion.
static func badge(b: Button, key: String) -> void:
	var types := {"home":"house","craft":"build","faith":"sun","life":"leaf","beast":"paw",
		"douse":"rain","greet":"people","show":"star","patrol":"watch","plant":"forest",
		"feed":"food","eat":"food","attack":"sword","smash":"sword","scare":"fireball",
		"tribute":"star","rest":"moon","cheer":"mood","train":"sword","clear":"cross"}
	var icon := OmgGlyph.make(types.get(key,key),23.,Patina.ink())
	icon.size = Vector2.ONE*23.
	icon.position = Vector2(9.,-11.5)
	icon.set_anchor(SIDE_TOP,.5,false)
	icon.set_anchor(SIDE_BOTTOM,.5,false)
	b.add_child(icon)
	b.add_theme_constant_override("h_separation",0)
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Das Symbol sitzt in der linken Innenkante, außerhalb des Textsatzes.
	var names := ["normal","hover","pressed","hover_pressed","focus","disabled"]
	for style in names:
		var slot := StyleBoxFlat.new()
		slot.content_margin_left = 38
		slot.content_margin_right = 13
		slot.content_margin_top = 8
		slot.content_margin_bottom = 8
		b.add_theme_stylebox_override(style,slot)
	var recolor := func() -> void:
		icon.tint = Patina.ink()
		for state in names:
			var src: StyleBoxFlat = skin().get_stylebox(state,"Button")
			var dst: StyleBoxFlat = b.get_theme_stylebox(state)
			dst.bg_color = src.bg_color
			dst.border_color = src.border_color
			dst.set_border_width_all(src.border_width_top)
			dst.set_corner_radius_all(src.corner_radius_top_left)
	recolor.call()
	b.theme_changed.connect(icon.queue_redraw)
	Omg.look.changed.connect(recolor)
	b.tree_exiting.connect(func() -> void: Omg.look.changed.disconnect(recolor))


static func plans(bar: OmgPlanBar) -> void:
	for key in bar._tabs:
		badge(bar._tabs[key],key)
	for tile: Button in bar.tiles.values():
		tile.custom_minimum_size = Vector2(82.,82.)


static func crest(p: TextureRect) -> void:
	Omg.look.changed.connect(p.queue_redraw)
	p.draw.connect(func() -> void:
		var l := Omg.look
		var m := l.color("metal_edge")
		var center := p.size*.5
		var div := l.weights.x
		var evil := l.weights.z
		for i in 12:
			var dir := Vector2.from_angle(i*TAU/12.)
			p.draw_line(center+dir*25.,center+dir*(26.+5.*div),m,2.,true)
		if div>.02:
			p.draw_arc(center+Vector2(0,-22.),10.,0.,TAU,32,l.color("jewel"),div*3.,true)
		if evil>.02:
			for side: float in [-1.,1.]:
				var foot := center+Vector2(side*16,-12.)
				p.draw_colored_polygon(PackedVector2Array([foot,foot+Vector2(side*11,-19)*evil,foot+Vector2(side*8,-3)*evil]),m))


static func stat_color(icon: OmgGlyph, key: String) -> void:
	var repaint := func() -> void:
		icon.tint = hue(key).lerp(Patina.ink(),.55 if Patina.ink().get_luminance()<.5 else .12)
	repaint.call()
	Omg.look.changed.connect(repaint)
	icon.tree_exiting.connect(func() -> void: Omg.look.changed.disconnect(repaint))
