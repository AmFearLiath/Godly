class_name OmgWeatherBar
extends HBoxContainer
## Wetterleiste: Sonne, Wolken, Nebel, Regen oder Gewitter über die ganze Insel rufen, oder die Natur lassen.

const SIGNS := {"": "leaf", "clear": "sun", "cloudy": "cloud", "fog": "fog", "rain": "rain", "storm": "thunder"}
const HUES := {"": "8ce36e", "clear": "ffd76a", "cloudy": "d5e2f2", "fog": "b9c9d6", "rain": "69d6ff", "storm": "c2abff"}
const Art = preload("res://modules/hud/ornament.gd")

var tip: Callable                       ## zeigt einen Hinweis: tip(Knopf, Text), leerer Text blendet aus
var tiles: Dictionary = {}
var _focus := " "
var _current := " "


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 11)
	for k in ["clear", "cloudy", "fog", "rain", "storm", ""]:
		add_child(_tile(k))


## Zeichen des herrschenden Wetters; im Winter fällt Schnee statt Regen.
static func sign_of(kind: String) -> String:
	return "snow" if kind == "rain" and Omg.mod("sky").snow_cover > 0.5 else SIGNS[kind]


func _tile(k: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(82, 82)
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	Art.socket(b, SIGNS[k])
	b.material.set_shader_parameter("hue", Color(HUES[k]))
	b.material.set_shader_parameter("numbered", false)
	var g := OmgGlyph.make(SIGNS[k], 40, Color(HUES[k]))
	g.position = Vector2(21, 14 if k != "" else 21)
	g.size = Vector2(40, 40)
	b.add_child(g)
	b.mouse_entered.connect(func() -> void: _highlight(k,b))
	b.mouse_exited.connect(func() -> void: _highlight(" ",b))
	b.pressed.connect(func() -> void: Omg.actions.request("weather", {"kind": k}))
	tiles[k] = b
	if k == "":
		return b                             # die Natur kostet nichts
	var l := OmgStyle.label("", "Small")
	l.add_theme_color_override("font_color", Omg.look.color("light_text"))
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -20
	l.offset_bottom = 0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(l)
	return b


static func about(k: String) -> String:
	var name_ := "natural" if k == "" else "snow" if sign_of(k) == "snow" else k
	return "%s\n%s" % [OmgLoc.t("sky.weather." + name_), OmgLoc.t("sky.call." + name_)]


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var sky := Omg.mod("sky")
	if _current!=sky.called or (not _focus.begins_with(" ") and sign_of(_focus) != tiles[_focus].get_child(0).kind):
		_current = sky.called
		queue_redraw()
	var m := Omg.mod("miracles")
	var need: int = m.asleep("weather")
	for k: String in tiles:
		var b: Button = tiles[k]
		b.disabled = need>0
		preload("res://modules/hud/awakening.gd").mark(b,need)
		b.set_pressed_no_signal(k == sky.called)
		var g: OmgGlyph = b.get_child(0)
		if g.kind != sign_of(k):
			g.kind = sign_of(k)
			g.queue_redraw()
		if k == "":
			continue
		var price: float = m.weather_cost(k)
		var rest := int(sky.held())
		(b.get_child(1) as Label).text = OmgLoc.t("hud.sleeps",{"n":need}) if need>0 else "%d:%02d" % [rest / 60, rest % 60] if k == sky.called else str(int(price))
		g.modulate.a = 1.0 if m.power >= price else 0.4


func _highlight(k: String, tile: Button) -> void:
	_focus = k
	tip.call(tile,about(k) if k!=" " else "")
	queue_redraw()


func _draw() -> void:
	var which := _current if _focus==" " else _focus
	if which==" ": which = ""
	var hue := Color(HUES[which])
	var lip: Color = Omg.look.color("metal_edge")
	var brass := Color("bd853e").lerp(lip,.42)
	var deep := Color("101829f8")
	var half := size.x*.5
	var mid := Vector2(half,size.y*.5)
	var plaque := StyleBoxFlat.new()
	plaque.bg_color = deep
	plaque.border_color = brass
	plaque.set_corner_radius_all(41)
	plaque.set_border_width_all(2)
	plaque.shadow_size = 8
	plaque.shadow_color = Color(0,0,0,.49)
	draw_style_box(plaque,Rect2(Vector2(-17,-9),size+Vector2(34,18)))
	var title := about(which).get_slice("\n",0)
	var font := get_theme_default_font()
	var w := maxf(78.,font.get_string_size(title,HORIZONTAL_ALIGNMENT_CENTER,-1,18).x*.5+22.)
	var top := Vector2(half,-21.)
	plaque.set_corner_radius_all(17)
	plaque.shadow_size = 2
	draw_style_box(plaque,Rect2(top-Vector2(w,17.),Vector2(w*2.,33.)))
	draw_string(font,top+Vector2(-w,6.),title,HORIZONTAL_ALIGNMENT_CENTER,w*2.,18,hue.lightened(.38))
	for side: int in [-1,1]:
		var start := top+Vector2(w*side,.0)
		for j in 3:
			var a := mid+Vector2(side*(half+8-j*4),-12.+13.*j)
			var b := a+Vector2(side*(39-j*7),-25.+6.*j)
			var d := a+Vector2(side*(27-j*6),3.)
			draw_colored_polygon(PackedVector2Array([a,b,d,a+Vector2(0,16)]),brass.darkened(.34))
			draw_line(a,b,lip,2.,true)
			draw_line(start+Vector2(side*8.,j*3.),start+Vector2(side*(59.-j*14.),j*3.),brass,1.4,true)
		var cen := mid+Vector2(side*(half+16),0.)
		draw_circle(cen,8.,brass,true,-1,true)
		draw_circle(cen,5.,hue,true,-1,true)
		draw_circle(cen-Vector2(1,2),1.75,Color.WHITE,true,-1,true)
