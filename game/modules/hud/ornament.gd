extends RefCounted
## Lokale Spieloberfläche. Verzierungen sind Teil der nativen Schaltflächen.
const Gold = preload("res://modules/shell/regalia.gd")
const HUES := {
	"heal":"78ffaf", "rain":"69d6ff", "food":"ffca60", "forest":"8ce36e",
	"fireball":"ff6b39", "lightning":"c2abff", "build":"ffcb89",
	"land":"9fd67a", "people":"78d4fd", "stone":"c1cde0", "mood":"ffdf80", "wood":"efa16a"
}


static func hue(kind: String) -> Color:
	return Color(HUES.get(kind,"f6d290"))


static func _box(color: Color, edge: Color, pad: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = edge
	b.set_border_width_all(1)
	b.set_corner_radius_all(7)
	b.shadow_color = Color("03091787")
	b.shadow_size = 8
	b.content_margin_top = pad
	b.content_margin_bottom = pad
	b.content_margin_left = 14
	b.content_margin_right = 14
	return b


static func skin() -> Theme:
	var t := OmgStyle.get_theme().duplicate(true) as Theme
	var box := _box(Color("0b1528f0"),Color("c99854"),11)
	var hot := _box(Color("1d3249f5"),Color("ffda8b"),11)
	for key in ["Card","Bubble","PanelContainer"]:
		t.set_stylebox("panel",key,box)
	for key in ["normal","pressed","disabled","focus","hover","hover_pressed"]:
		for kind in ["Button","Goal"]:
			t.set_stylebox(key,kind,hot if key in ["hover","pressed","focus","hover_pressed"] else box)
	for kind in ["Label","Button","Strong","Title","Small"]:
		t.set_color("font_color",kind,Gold.GOLD if kind in ["Title","Strong"] else Gold.IVORY)
	t.set_color("font_hover_color","Button",Gold.CYAN)
	for key in ["font_pressed_color","font_hover_pressed_color"]:
		t.set_color(key,"Button",Gold.GOLD)
	t.set_color("font_disabled_color","Button",Color("8d93a5"))
	# Kacheln der Bauleiste: heller Grund, damit sich die Vorschaubilder abheben.
	t.set_type_variation("Tile","Button")
	for key in ["normal","pressed","disabled","focus","hover","hover_pressed"]:
		var on: bool = key in ["pressed","hover_pressed"]
		var tile := _box(Color("5f7d9ef5") if on or key=="hover" else Color("40587af2"),Color("ffe6a6") if on else Color("c99854"),4)
		tile.set_border_width_all(3 if on else 1)
		t.set_stylebox(key,"Tile",tile)
	var empty := StyleBoxFlat.new()
	empty.bg_color = Color("364660")
	empty.set_corner_radius_all(5)
	var full := empty.duplicate() as StyleBoxFlat
	full.bg_color = Gold.CYAN
	t.set_stylebox("background","ProgressBar",empty)
	t.set_stylebox("fill","ProgressBar",full)
	return t


static func inlay(p: Control) -> void:
	p.draw.connect(func() -> void:
		var w := p.size.x
		for y in [2.,p.size.y-2.]:
			p.draw_line(Vector2(15,y),Vector2(w-15,y),Color("ebcc8940"))
		for x in [1.,w-1.]:
			Gold._diamond(p,Vector2(x,p.size.y*.5),4.,9.,Gold.GOLD)
			Gold._diamond(p,Vector2(x,p.size.y*.5),2.,5.,Gold.CYAN))


static func socket(b: Button, kind: String) -> void:
	var blank := StyleBoxEmpty.new()
	for state in ["normal","hover","hover_pressed","pressed","disabled","focus"]:
		b.add_theme_stylebox_override(state,blank)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/socket.gdshader")
	mat.set_shader_parameter("hue",hue(kind))
	b.material = mat
	b.draw.connect(_paint.bind(b,mat))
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
	mat.set_shader_parameter("radius",b.size.x*.5)
	mat.set_shader_parameter("cost",b.get_child_count()>1)
	mat.set_shader_parameter("locked",b.disabled)
	mat.set_shader_parameter("hover",b.is_hovered())
	mat.set_shader_parameter("active",b.button_pressed)
	b.draw_rect(Rect2(Vector2.ZERO,b.size).grow(11.),Color.WHITE)
	for child in b.get_children():
		child.modulate = Color("a8a4aa") if b.disabled else Color.WHITE
