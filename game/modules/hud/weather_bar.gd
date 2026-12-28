class_name OmgWeatherBar
extends HBoxContainer
## Wetterleiste: Sonne, Wolken, Nebel, Regen oder Gewitter über die ganze Insel rufen, oder die Natur lassen.

const SIGNS := {"": "leaf", "clear": "sun", "cloudy": "cloud", "fog": "fog", "rain": "rain", "storm": "thunder"}
const HUES := {"": "8ce36e", "clear": "ffd76a", "cloudy": "d5e2f2", "fog": "b9c9d6", "rain": "69d6ff", "storm": "c2abff"}
const Art = preload("res://modules/hud/ornament.gd")

var tip: Callable                       ## zeigt einen Hinweis: tip(Knopf, Text), leerer Text blendet aus
var tiles: Dictionary = {}


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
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
	b.mouse_entered.connect(func() -> void: tip.call(b, about(k)))
	b.mouse_exited.connect(func() -> void: tip.call(b, ""))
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
	var m := Omg.mod("miracles")
	for k: String in tiles:
		var b: Button = tiles[k]
		b.set_pressed_no_signal(k == sky.called)
		var g: OmgGlyph = b.get_child(0)
		if g.kind != sign_of(k):
			g.kind = sign_of(k)
			g.queue_redraw()
		if k == "":
			continue
		var price: float = m.weather_cost(k)
		var rest := int(sky.held())
		(b.get_child(1) as Label).text = "%d:%02d" % [rest / 60, rest % 60] if k == sky.called else str(int(price))
		g.modulate.a = 1.0 if m.power >= price else 0.4
