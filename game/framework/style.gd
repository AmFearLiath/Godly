class_name OmgStyle
extends RefCounted
## Gestaltung der Oberfläche. Farben, Ecken und Ränder folgen der Gesinnung;
## Schriftgrößen und Kontrast bleiben in jedem Zustand gut lesbar.

static var theme: Theme
static var _boxes: Dictionary = {}
static var _bound := false


static func get_theme() -> Theme:
	if theme == null:
		theme = Theme.new()
		theme.default_font = load("res://assets/fonts/Inter-mittel.ttf")
		theme.default_font_size = 18
		for k in ["panel", "card", "normal", "hover", "pressed", "disabled", "focus", "bar", "fill", "field", "bubble", "hover_row"]:
			_boxes[k] = StyleBoxFlat.new()
			_boxes[k].anti_aliasing_size = 0.8
		theme.set_stylebox("panel", "PanelContainer", _boxes.panel)
		theme.set_stylebox("panel", "PopupMenu", _boxes.panel)
		theme.set_type_variation("Card", "PanelContainer")
		theme.set_stylebox("panel", "Card", _boxes.card)
		theme.set_type_variation("Bubble", "PanelContainer")
		theme.set_stylebox("panel", "Bubble", _boxes.bubble)
		for t in ["Button", "OptionButton", "CheckButton"]:
			for s in ["normal", "hover", "pressed", "disabled", "focus"]:
				theme.set_stylebox(s, t, _boxes[s])
			theme.set_stylebox("hover_pressed", t, _boxes.pressed)
		for s in ["normal", "focus"]:
			theme.set_stylebox(s, "LineEdit", _boxes.field)
			theme.set_stylebox(s, "RichTextLabel", StyleBoxEmpty.new())
		theme.set_stylebox("background", "ProgressBar", _boxes.bar)
		theme.set_stylebox("fill", "ProgressBar", _boxes.fill)
		theme.set_stylebox("slider", "HSlider", _boxes.bar)
		theme.set_stylebox("grabber_area", "HSlider", _boxes.fill)
		theme.set_stylebox("grabber_area_highlight", "HSlider", _boxes.fill)
		for t in ["TabContainer", "TabBar"]:
			theme.set_stylebox("tab_selected", t, _boxes.pressed)
			theme.set_stylebox("tab_unselected", t, _boxes.normal)
			theme.set_stylebox("tab_hovered", t, _boxes.hover)
			theme.set_stylebox("tab_focus", t, StyleBoxEmpty.new())
			theme.set_font_size("font_size", t, 15)
		theme.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
		theme.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
		theme.set_stylebox("panel", "ItemList", _boxes.field)
		theme.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
		theme.set_stylebox("selected", "ItemList", _boxes.pressed)
		theme.set_stylebox("selected_focus", "ItemList", _boxes.pressed)
		theme.set_stylebox("hovered", "ItemList", _boxes.hover_row)
		theme.set_stylebox("hover", "PopupMenu", _boxes.hover_row)
		theme.set_type_variation("Goal", "Button")
		for s in ["normal", "pressed", "disabled", "focus"]:
			theme.set_stylebox(s, "Goal", _boxes.card)
		theme.set_stylebox("hover", "Goal", _boxes.hover)
		theme.set_type_variation("Title", "Label")
		theme.set_font("font", "Title", load("res://assets/fonts/Inter-schwer.ttf"))
		theme.set_font_size("font_size", "Title", 26)
		theme.set_type_variation("Strong", "Label")
		theme.set_font("font", "Strong", load("res://assets/fonts/Inter-fett.ttf"))
		theme.set_type_variation("Small", "Label")
		theme.set_font_size("font_size", "Small", 15)
	if not _bound:
		_bound = true
		Omg.look.changed.connect(refresh)
	refresh()
	return theme


static func contrast(a: Color, b: Color) -> float:
	var x := a.srgb_to_linear().get_luminance()
	var y := b.srgb_to_linear().get_luminance()
	return (maxf(x,y)+.05)/(minf(x,y)+.05)


static func ink() -> Color:
	var ground := Omg.look.color("panel")
	var dark := Omg.look.color("dark_text")
	var bright := Omg.look.color("light_text")
	return dark if contrast(ground,dark)>contrast(ground,bright) else bright


## Reserve für Glas, Wolken und Marmorlicht. Die Suche findet die kleinste
## Aufhellung oder Abdunklung für alle Zwischenfarben, auch direkt am Wechsel.
static func readable(base: Color, text: Color) -> Color:
	if contrast(base,text)>=6.55: return base
	var target := Color.WHITE if text.get_luminance()<.5 else Color.BLACK
	var lo := .0
	var hi := 1.
	for i in 9:
		var step := (lo+hi)*.5
		if contrast(base.lerp(target,step),text)<6.55: lo=step
		else: hi=step
	return base.lerp(target,hi)


static func refresh() -> void:
	if theme == null:
		return
	# Jede einzelne Änderung würde die ganze Oberfläche neu aufbauen; gemeldet wird erst am Ende.
	theme.set_block_signals(true)
	for k in _boxes:
		_boxes[k].set_block_signals(true)
	var l := Omg.look
	var ink := OmgStyle.ink()
	var panel := l.color("panel")
	var metal := l.color("metal")
	var round_ := int(l.value("corner"))
	var accent := l.color("accent")
	var set_ := func(k: String, bg: Color, border: Color, width: int, r: int, pad: Vector2) -> void:
		var b: StyleBoxFlat = _boxes[k]
		b.bg_color = bg if k in ["focus","bar","fill"] else readable(Color(bg,1.),ink)
		b.border_color = border
		b.set_border_width_all(width)
		b.set_corner_radius_all(r)
		b.corner_detail = 8 if r > 5 else 1
		b.content_margin_left = pad.x
		b.content_margin_right = pad.x
		b.content_margin_top = pad.y
		b.content_margin_bottom = pad.y
	set_.call("panel", Color(panel, 0.95), metal, 2, round_, Vector2(18, 14))
	set_.call("card", Color(panel, 0.90), Color(metal, 0.8), 2, mini(round_, 16), Vector2(14, 10))
	set_.call("bubble", Color(panel, 0.97), metal, 2, maxi(round_, 8), Vector2(18, 12))
	set_.call("normal", Color(l.color("panel_deep"), 0.95), Color(metal, 0.7), 2, mini(round_, 14), Vector2(16, 9))
	set_.call("hover", l.color("panel_deep").lerp(accent, 0.28), metal, 2, mini(round_, 14), Vector2(16, 9))
	set_.call("pressed", l.color("panel_deep").lerp(accent, 0.55), metal, 2, mini(round_, 14), Vector2(16, 9))
	set_.call("disabled", Color(l.color("panel_deep"), 0.45), Color(metal, 0.3), 2, mini(round_, 14), Vector2(16, 9))
	set_.call("focus", Color(0, 0, 0, 0), accent, 3, mini(round_, 14), Vector2(16, 9))
	set_.call("field", l.color("panel_deep"), Color(metal, 0.7), 1, mini(round_, 8), Vector2(10, 6))
	set_.call("hover_row", l.color("panel_deep").lerp(accent, 0.28), accent, 0, 4, Vector2(4, 2))
	set_.call("bar", Color(l.color("panel_deep").darkened(0.25), 0.9), Color(metal, 0.5), 1, 5, Vector2(0, 5))
	set_.call("fill", accent, accent, 0, 5, Vector2(0, 5))
	_boxes.panel.shadow_color = Color(0, 0, 0, 0.35)
	_boxes.panel.shadow_size = 10
	_boxes.bubble.shadow_color = Color(0, 0, 0, 0.3)
	_boxes.bubble.shadow_size = 6
	for t in ["Label", "RichTextLabel", "Title", "Strong", "Small"]:
		theme.set_color("font_color" if t != "RichTextLabel" else "default_color", t, ink)
	theme.set_color("font_color", "Small", ink)
	for t in ["TabContainer", "TabBar"]:
		for c in ["font_selected_color", "font_unselected_color", "font_hovered_color"]:
			theme.set_color(c, t, ink)
	theme.set_color("font_placeholder_color", "LineEdit", ink)
	theme.set_color("caret_color", "LineEdit", ink)
	for t in ["Button", "OptionButton", "CheckButton", "LineEdit", "ItemList", "PopupMenu"]:
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_hovered_color", "font_selected_color", "font_hovered_selected_color"]:
			theme.set_color(c, t, ink)
		theme.set_color("font_disabled_color", t, ink)
	for k in _boxes:
		_boxes[k].set_block_signals(false)
	theme.set_block_signals(false)
	theme.emit_changed()


static func label(text_key: String, kind := "", args: Dictionary = {}) -> Label:
	var l := Label.new()
	l.theme_type_variation = kind
	if text_key != "":
		OmgLoc.bind(l, "text", text_key, args)
	return l


static func button(text_key: String, fn: Callable) -> Button:
	var b := Button.new()
	OmgLoc.bind(b, "text", text_key)
	b.pressed.connect(fn)
	b.focus_mode = Control.FOCUS_ALL
	return b
