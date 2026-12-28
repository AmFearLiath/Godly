class_name OmgKit
extends RefCounted
## Bausteine der Buchseiten. Regel: erst das Zeichen, dann die Zahl, dann höchstens ein kurzer Satz.

const Art = preload("res://modules/hud/ornament.gd")
const GOLD := Color("e9b44c")
const EMBER := Color("e2552d")
const LEAF := Color("6fc46a")
const SKY := Color("62c8f2")


const IVORY := Color("fff3d8")
static var _night: Theme


## Helle Schrift für dunkle Flächen; alles andere kommt weiter aus dem gemeinsamen Aussehen.
static func night() -> Theme:
	if _night == null:
		_night = Theme.new()
		for kind in ["Label", "Small", "Strong", "Title", "Heading", "Big", "Huge"]:
			_night.set_color("font_color", kind, IVORY)
		for state in ["", "hover_", "pressed_", "focus_", "hover_pressed_", "disabled_"]:
			_night.set_color("font_%scolor" % state, "Tab", IVORY)
	return _night


static var _sky: Theme


## Schrift des Göttersaals: Titel in Gold und Antiqua, Text in Elfenbein, nirgends ein Kasten.
static func sky() -> Theme:
	if _sky != null:
		return _sky
	_sky = Theme.new()
	var serif: Font = load("res://assets/fonts/CrimsonText.ttf")
	var bold: Font = load("res://assets/fonts/Inter-fett.ttf")
	var wide := FontVariation.new()
	wide.base_font = bold
	wide.spacing_glyph = 4
	for e: Array in [["Label", null, 20, IVORY], ["Small", null, 17, Color("cfcadb")], ["Strong", bold, 19, IVORY], ["Caption", wide, 15, Color("f0c876")],
			["Heading", serif, 29, Color("ffedc4")], ["Big", serif, 40, Color("ffe3a6")], ["Huge", serif, 62, Color("ffe3a6")]]:
		if e[0] != "Label":
			_sky.set_type_variation(e[0], "Label")
		if e[1] != null:
			_sky.set_font("font", e[0], e[1])
		_sky.set_font_size("font_size", e[0], e[2])
		_sky.set_color("font_color", e[0], e[3])
		_sky.set_color("font_outline_color", e[0], Color(0.02, 0.02, 0.07, 0.91))
		_sky.set_constant("outline_size", e[0], 7)
		_sky.set_constant("line_spacing", e[0], -6 if e[1] == serif else 3)
	var gold := Color(0.95, 0.78, 0.44)
	var none := StyleBoxEmpty.new()
	none.set_content_margin_all(6)
	_sky.set_type_variation("Rune", "Button")
	_sky.set_type_variation("Row", "Button")
	for kind in ["Rune", "Row"]:
		_sky.set_font("font", kind, serif)
		_sky.set_font_size("font_size", kind, 26)
		for state in ["", "hover_", "pressed_", "focus_", "hover_pressed_"]:
			_sky.set_color("font_%scolor" % state, kind, Color("fff6df") if "hover" in state else Color("ffe3a6"))
		_sky.set_color("font_outline_color", kind, Color(0.02, 0.02, 0.07, 0.91))
		_sky.set_constant("outline_size", kind, 6)
		_sky.set_stylebox("focus", kind, StyleBoxEmpty.new())
	var pad := Vector2(44, 10)
	_sky.set_stylebox("normal", "Rune", OmgBand.make(Color(0.10, 0.09, 0.20, 0.66), Color(gold, 0.8), 60, 60, pad, 3, true))
	for state in ["hover", "pressed", "hover_pressed"]:
		_sky.set_stylebox(state, "Rune", OmgBand.make(Color(0.52, 0.36, 0.12, 0.62), Color(1.0, 0.92, 0.68, 1.0), 60, 60, pad, 3, true))
	_sky.set_stylebox("disabled", "Rune", none)
	_sky.set_stylebox("normal", "Row", none)
	_sky.set_stylebox("disabled", "Row", none)
	_sky.set_stylebox("hover", "Row", OmgBand.make(Color(1.0, 0.82, 0.45, 0.16), Color(gold, 0.55), 10, 120, Vector2(6, 6)))
	for state in ["pressed", "hover_pressed"]:
		_sky.set_stylebox(state, "Row", OmgBand.make(Color(1.0, 0.82, 0.45, 0.22), Color(gold, 0.9), 10, 120, Vector2(6, 6)))
	return _sky


## Schaltfläche des Saals: goldene Schrift auf einem auslaufenden Band.
static func rune(into: Control, key: String, fn: Callable, wide := 250.0) -> Button:
	var b := OmgStyle.button(key, fn)
	b.theme_type_variation = "Rune"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(wide, 54)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	into.add_child(b)
	return b


## Textspalte einer Station am linken oder rechten Bildrand, mit Platz für die Sterne unten.
static func column(into: Control, on_left: bool, wide: float, sep := 12) -> VBoxContainer:
	var v: VBoxContainer = box(true, sep)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_preset(Control.PRESET_LEFT_WIDE if on_left else Control.PRESET_RIGHT_WIDE)
	v.offset_left = 76.0 if on_left else -76.0 - wide
	v.offset_right = 76.0 + wide if on_left else -76.0
	v.offset_top = 70.0
	v.offset_bottom = -150.0
	into.add_child(v)
	return v


## Goldener Faden, der sich nach rechts (oder nach beiden Seiten) verliert.
static func thread(into: Control, middle := false) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = 13
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.draw.connect(func() -> void:
		var gold := Color(0.95, 0.78, 0.44, 0.85)
		var x := c.size.x * 0.5 if middle else 7.0
		OmgBand.strip(c.get_canvas_item(), Rect2(0, 5.6, c.size.x, 2.2), gold, c.size.x * 0.5 if middle else 0.0, c.size.x * 0.8)
		c.draw_polygon(PackedVector2Array([Vector2(x - 7, 6.7), Vector2(x, 1.7), Vector2(x + 7, 6.7), Vector2(x, 11.7)]), PackedColorArray([gold, Color.WHITE, gold, gold.darkened(0.4)])))
	into.add_child(c)


static func box(down := true, gap := 14) -> BoxContainer:
	var b: BoxContainer = VBoxContainer.new() if down else HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## Innenfläche mit einer Spalte darin. Zurück kommt die Spalte; die Fläche ist ihr Elternteil.
static func plate(into: Control, strong := false, gap := 10) -> VBoxContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "Plaque" if strong else "Plate"
	into.add_child(p)
	if strong:
		darken(p)
	var v: VBoxContainer = box(true, gap)
	p.add_child(v)
	return v


## Dunkle Hauptfläche mit heller Schrift.
static func darken(p: PanelContainer) -> void:
	p.theme = night()
	p.material = ShaderMaterial.new()
	p.material.shader = preload("res://modules/book/night.gdshader")
	p.material.set_shader_parameter("grain", OmgMaterials.tex("noise"))
	p.draw.connect(func() -> void:
		p.material.set_shader_parameter("extent", p.size)
		p.material.set_shader_parameter("glow", Omg.look.color("jewel")))


## Anklickbare Zeile. Zurück kommt der Kasten für ihren Inhalt; die Zeile ist sein Elternteil.
static func row(into: Control, high: float, fn: Callable, on := false) -> HBoxContainer:
	var b := Button.new()
	b.theme_type_variation = "Row"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = high
	if on:
		b.toggle_mode = true
		b.button_pressed = true
		b.theme = night()
	if fn.is_valid():
		b.pressed.connect(fn)
	if into != null:
		into.add_child(b)
	var h: HBoxContainer = box(false, 12)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	b.add_child(h)
	return h


static func text(into: Control, key: String, kind := "", args := {}, wrap := true) -> Label:
	if key=="campaign.count" and Omg.mod("campaign") and args.has("n"):
		var campaign:=Omg.mod("campaign")
		var id: String=campaign.order[int(args.n)-1]
		var ending: String=campaign.progress.done.get(id,{}).get("end","")
		var hue: Color={"bad":EMBER,"even":SKY}.get(ending,GOLD)
		into.add_child(preload("res://modules/hud/constellation.gd").new(args.n,not campaign.is_open(id),hue))
	if key=="campaign.end.head" and into.get_child_count()>0:
		var seal:=into.get_child(0) as Medal
		if seal:
			seal.custom_minimum_size.y=168.
			seal.add_child(preload("res://modules/hud/coda.gd").new(seal.sign_,seal.tint))
	var l := OmgStyle.label(key, kind, args)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(l)
	return l


## Überschrift einer Fläche: Zeichen und Wort.
static func heading(into: Control, sign_: String, key: String, tint := GOLD, args := {}) -> Label:
	var h := box(false, 10)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(h)
	h.add_child(medal(sign_, 34, tint))
	var l := text(h, key, "Heading", args)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func medal(sign_: String, size_: float, tint := GOLD) -> Medal:
	var m := Medal.new()
	m.sign_ = sign_
	m.tint = tint
	m.custom_minimum_size = Vector2.ONE * size_
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return m


## Kennzahl: Zeichen, große Zahl, Wort darunter. Zurück kommt die Zahl.
static func figure(into: Control, sign_: String, key: String, tint := GOLD) -> Label:
	var v := plate(into, false, 2)
	(v.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := box(false, 12)
	v.add_child(h)
	h.add_child(medal(sign_, 46, tint))
	var c := box(true, 0)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(c)
	var n := text(c, "", "Big", {}, false)
	text(c, key, "Small")
	return n


static func bar(into: Control, tint := GOLD, high := 12.0) -> Gauge:
	var g := Gauge.new()
	g.tint = tint
	g.custom_minimum_size = Vector2(60, high)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	into.add_child(g)
	return g


## Lichtstrahl als Balken: ein Faden, auf dem die Kraft bis zu einem hellen Stern läuft.
static func ray(into: Control, tint := GOLD, high := 22.0) -> Ray:
	var g := Ray.new()
	g.tint = tint
	g.custom_minimum_size = Vector2(80, high)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(g)
	return g


## Kleine Marke mit Zeichen und Wort, etwa für eine Belohnung oder eine Tat.
static func chip(into: Control, sign_: String, words: String, tint := GOLD) -> HBoxContainer:
	var c := Chip.new()
	c.tint = tint
	c.add_theme_constant_override("separation", 6)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(c)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(5, 32)
	c.add_child(pad)
	var g := OmgGlyph.make(sign_, 21, tint)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.add_child(g)
	Art.stat_color(g, sign_) if tint == Color.TRANSPARENT else g.queue_redraw()
	var l := OmgStyle.label("", "Small")
	l.text = words
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_child(l)
	var end := Control.new()
	end.custom_minimum_size.x = 7
	c.add_child(end)
	return c


static func flow(into: Control, gap := 8) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", gap)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(f)
	return f


static func gap(into: Control, high := 0.0) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if high > 0.0:
		c.custom_minimum_size.y = high
	else:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(c)


static func clear(of: Node) -> void:
	for c in of.get_children():
		of.remove_child(c)
		c.queue_free()


## Gefasstes Zeichen auf dunklem Grund: in jeder Gesinnung gleich gut zu lesen.
class Medal extends Control:
	var sign_ := "":
		set(v):
			sign_ = v
			_fit()
	var tint := Color.WHITE:
		set(v):
			tint = v
			_fit()
	var _glyph: OmgGlyph

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glyph = OmgGlyph.make("", 10)
		add_child(_glyph)
		resized.connect(_fit)

	func _fit() -> void:
		if _glyph == null:
			return
		var s := minf(size.x, size.y)
		_glyph.kind = sign_
		_glyph.tint = tint.lerp(Color.WHITE, 0.25)
		_glyph.size = Vector2.ONE * s * 0.56
		_glyph.position = (size - _glyph.size) * 0.5
		_glyph.queue_redraw()
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 1.0
		draw_circle(c, r, Omg.look.color("metal_edge"), true, -1.0, true)
		draw_circle(c, r - maxf(r * 0.07, 1.5), Color("131a30").lerp(tint, 0.16), true, -1.0, true)
		draw_arc(c, r * 0.83, 0.0, TAU, 40, Color(tint, 0.55), 1.2, true)


## Balken mit zwei Werten: `value` jetzt, `most` das Mögliche dahinter.
class Gauge extends Control:
	var tint := Color.WHITE
	var _now := 0.0
	var value := 0.0:
		set(v):
			if not is_equal_approx(v, value):
				value = v
				queue_redraw()
	var most := 0.0:
		set(v):
			if not is_equal_approx(v, most):
				most = v
				queue_redraw()

	func _process(delta: float) -> void:
		if absf(_now - value) > 0.002:
			_now = value if Omg.config.get_value("access/reduced_motion") else lerpf(_now, value, 1.0 - exp(-delta * 7.0))
			queue_redraw()

	func _draw() -> void:
		var r := size.y * 0.5
		var seal := Color("131a30")
		_pill(Rect2(Vector2.ZERO, size), Color(Omg.look.color("metal_edge"), 0.9))
		_pill(Rect2(Vector2.ONE * 1.5, size - Vector2.ONE * 3.0), seal)
		if most > 0.0:
			_pill(Rect2(Vector2.ONE * 3.0, Vector2(maxf((size.x - 6.0) * clampf(most, 0.0, 1.0), size.y - 6.0), size.y - 6.0)), seal.lerp(tint, 0.34))
		if _now > 0.004:
			var w := maxf((size.x - 6.0) * clampf(_now, 0.0, 1.0), size.y - 6.0)
			_pill(Rect2(Vector2.ONE * 3.0, Vector2(w, size.y - 6.0)), tint)
			draw_line(Vector2(r, 3.0 + size.y * 0.16), Vector2(maxf(w - r * 0.4, r), 3.0 + size.y * 0.16), Color(1, 1, 1, 0.42), maxf(size.y * 0.1, 1.0), true)

	func _pill(b: Rect2, c: Color) -> void:
		var r := minf(b.size.y, b.size.x) * 0.5
		draw_rect(Rect2(b.position + Vector2(r, 0), Vector2(maxf(b.size.x - r * 2.0, 0.0), b.size.y)), c)
		draw_circle(b.position + Vector2(r, r), r, c, true, -1.0, true)
		draw_circle(b.position + Vector2(b.size.x - r, r), r, c, true, -1.0, true)


class Ray extends Gauge:
	func _draw() -> void:
		var y := size.y * 0.5
		var gold := Color(0.95, 0.78, 0.44)
		var to := get_canvas_item()
		OmgBand.strip(to, Rect2(0, y - 4.0, size.x, 8.0), Color(0.02, 0.02, 0.07, 0.7), 5.0, 5.0)
		OmgBand.strip(to, Rect2(0, y - 0.6, size.x, 1.2), Color(gold, 0.55), 1.0, 1.0)
		for k in [0.0, 1.0]:
			var c := Vector2(4.0 + (size.x - 8.0) * k, y)
			draw_polygon(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(0, -6), c + Vector2(5, 0), c + Vector2(0, 6)]), PackedColorArray([gold, Color.WHITE, gold, gold.darkened(0.4)]))
		if _now > 0.004:
			var x := 4.0 + (size.x - 8.0) * clampf(_now, 0.0, 1.0)
			OmgBand.strip(to, Rect2(2, y - 8.0, x, 16.0), Color(tint, 0.20), 12.0, 26.0)
			OmgBand.strip(to, Rect2(4, y - 2.6, x - 4.0, 5.2), tint, 0.0, 0.0)
			OmgBand.strip(to, Rect2(4, y - 1.2, x - 4.0, 1.6), Color(1, 1, 1, 0.75), 30.0, 0.0)
			draw_circle(Vector2(x, y), 10.0, Color(tint, 0.28), true, -1.0, true)
			for k in 4:
				var d := Vector2.from_angle(k * PI * 0.5)
				draw_colored_polygon(PackedVector2Array([Vector2(x, y) + d * 11.0, Vector2(x, y) + d.orthogonal() * 2.6, Vector2(x, y) - d.orthogonal() * 2.6]), Color(1.0, 0.98, 0.9))


class Chip extends HBoxContainer:
	var tint := Color.WHITE

	func _draw() -> void:
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(16)
		b.bg_color = Color(tint, 0.14)
		b.border_color = Color(tint, 0.75)
		b.set_border_width_all(1)
		b.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
