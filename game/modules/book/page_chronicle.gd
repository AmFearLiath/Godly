extends Control
## Halle der Erinnerung: das aufgeschlagene Buch der Welt. Links stehen die Ereignisse nach Jahren, rechts das
## gewählte in beiden Fassungen: was geschah und was man sich davon erzählt. Jede Kreatur hat eigene Seiten.

const INK := Color("33200f")
const PALE := Color("6d5233")
const RED := Color("8e2a1c")
const GILT := Color("95600f")
const LINE := 45.0                      ## Höhe einer Zeile
const HEAD := 104.0                     ## Platz für die Lesezeichen
const FOOT := 40.0

var book: OmgBook
var hall: OmgHall
var _mod: OmgModule
var _left: Control
var _right: Control
var _tabs: HBoxContainer
var _rows: VBoxContainer
var _leaf: Label
var _back: Button
var _next: Button
var _view := "world"                    ## „world“, „sagas“ oder die Nummer einer Kreatur
var _page := 0
var _pages: Array = [[]]                ## Seiten aus Einträgen und Jahreszahlen
var _pick := 0
var _state := -1
var _due := 0.0
var _ink := 1.0                         ## 0..1, so weit ist die rechte Seite geschrieben
var _fresh: Array = []                  ## Beschriftungen, die gerade erscheinen
var _serif: Font = preload("res://assets/fonts/CrimsonText.ttf")
var _bold: Font = preload("res://assets/fonts/Inter-fett.ttf")


func _ready() -> void:
	_mod = Omg.mod("chronicle")
	if hall.story > 0:
		_view = str(hall.story)
		hall.story = 0
	_left = _sheet()
	_right = _sheet()
	_tabs = OmgKit.box(false, 4)
	_left.add_child(_tabs)
	_rows = OmgKit.box(true, 0)
	_left.add_child(_rows)
	_back = _word(_left, "‹", func() -> void: _turn(-1), 34)
	_next = _word(_left, "›", func() -> void: _turn(1), 34)
	_leaf = _write(_left, "", 19, PALE)
	_leaf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_turn(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
	_place()
	_refresh()


func _sheet() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(c)
	return c


## Beide Seiten liegen auf dem Papier, auch während die Kamera fährt.
func _place() -> void:
	for e: Array in [[_left, -2.42, -0.24], [_right, 0.30, 2.42]]:
		var a := hall.on_screen(hall.leaf(e[1], 1.52))
		var b := hall.on_screen(hall.leaf(e[2], -1.52))
		e[0].position = a.round()
		e[0].size = (b - a).max(Vector2(200, 200)).round()
	var w := _left.size.x
	var h := _left.size.y
	_tabs.position = Vector2(0, 6)
	_tabs.size = Vector2(w, 40)
	_rows.position = Vector2(0, HEAD - 38.0)
	_rows.size = Vector2(w, h - HEAD - FOOT + 38.0)
	_leaf.position = Vector2(w * 0.5 - 60.0, h - 32.0)
	_leaf.size = Vector2(120, 28)
	_back.position = Vector2(w * 0.5 - 100.0, h - 46.0)
	_next.position = Vector2(w * 0.5 + 60.0, h - 46.0)


func _process(delta: float) -> void:
	var tall := _left.size.y
	_place()
	_due -= delta
	if _due <= 0.0 or absf(tall - _left.size.y) > 1.0:
		_due = 0.5
		_refresh(absf(tall - _left.size.y) > 1.0)
	if _ink < 1.0:
		_ink = minf(_ink + delta / 1.1, 1.0)
		for i in _fresh.size():
			if is_instance_valid(_fresh[i]):
				_fresh[i].visible_ratio = clampf(_ink * _fresh.size() - i, 0.0, 1.0)
		hall.quill(_ink)


func _refresh(again := false) -> void:
	var now := hash([_mod.list.size(), _mod._no, _mod.parties.size(), _mod.today(), Omg.loc.language, _mod.list.reduce(func(sum: int, e: Dictionary) -> int: return sum + e.told * 7 + e.fest * 31 + e.count + e.mark * 3, 0), _pets().size()])
	if now == _state and not again:
		return
	_state = now
	_sort()
	_draw_tabs()
	_fill()
	if _mod.entry(_pick).is_empty() or again:
		_pick = _pages[_page].filter(func(e: Variant) -> bool: return e is Dictionary)[0].n if not _mod.list.is_empty() and _pages[_page].any(func(e: Variant) -> bool: return e is Dictionary) and _mod.entry(_pick).is_empty() else _pick
	_tell()


func _pets() -> Array:
	var life := Omg.mod("life")
	if life == null:
		return []
	# Dein Tier zuerst, dann die übrigen; ein aufgeschlagener Lebenslauf bekommt sein eigenes Lesezeichen.
	var out: Array = life.list.keys()
	if life.own() != null:
		out.erase(life.own().id)
		out.push_front(life.own().id)
	var open_ := int(_view) if _view.is_valid_int() else 0
	out = out.slice(0, 3)
	if open_ > 0 and not open_ in out:
		out = out.slice(0, 2) + [open_]
	return out


# ---------------------------------------------------------------- Linke Seite

func _draw_tabs() -> void:
	OmgKit.clear(_tabs)
	var all := [["world", OmgLoc.t("book.chronicle.world")], ["sagas", OmgLoc.t("book.chronicle.sagas")]]
	for id in _pets():
		all.append([str(id), Omg.mod("life").label(id)])
	for t: Array in all:
		var on: bool = t[0] == _view
		var b := _word(_tabs, t[1], func() -> void: _open(t[0]), 26, RED if on else PALE)
		if on:
			b.draw.connect(func() -> void: b.draw_line(Vector2(6, b.size.y - 3), Vector2(b.size.x - 6, b.size.y - 3), RED, 2.0, true))


func _open(which: String) -> void:
	_view = which
	_page = 0
	_pick = 0
	_state = -1
	hall._sound("page")
	_refresh()


func _turn(by: int) -> void:
	var to := clampi(_page + by, 0, _pages.size() - 1)
	if to != _page:
		_page = to
		hall._sound("page")
		_fill()
		hall.gallery.remember(_pages[_page], _mod.entry(_pick))


## Verteilt die Einträge auf Seiten; ein neues Jahr bekommt eine eigene Zeile.
func _sort() -> void:
	var list: Array = _mod.book(int(_view) if _view.is_valid_int() else 0, _view == "sagas")
	var fit := maxi(int((_left.size.y - HEAD - FOOT + 20.0) / LINE), 4)
	_pages = [[]]
	var year := -1
	for e: Dictionary in list:
		var y: int = _mod.date(e.day)[0]
		var need := 1 if y == year else 2
		if _pages[-1].size() + need > fit:
			_pages.append([])
			need = 2
		if need == 2:
			_pages[-1].append(y)
		year = y
		_pages[-1].append(e)
	_page = mini(_page, _pages.size() - 1)
	if _mod.entry(_pick).is_empty():
		_pick = list[0].n if not list.is_empty() else 0


func _fill() -> void:
	OmgKit.clear(_rows)
	_back.visible = _page > 0
	_next.visible = _page < _pages.size() - 1
	_leaf.text = "%d / %d" % [_page + 1, _pages.size()] if _pages.size() > 1 else ""
	if _pages[0].is_empty():
		_write(_rows, OmgLoc.t("book.chronicle.none"), 25, PALE, true)
		return
	for e: Variant in _pages[_page]:
		if e is int:
			var y := _write(_rows, OmgLoc.t("book.chronicle.year", {"n": e}), 27, RED)
			y.custom_minimum_size.y = LINE
			y.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			y.draw.connect(func() -> void: y.draw_line(Vector2(0, LINE - 2.0), Vector2(y.size.x, LINE - 2.0), Color(GILT, 0.6), 1.5, true))
		else:
			_row(e)


func _row(e: Dictionary) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = LINE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void:
		if _pick != e.n:
			_pick = e.n
			hall._sound("tick")
			_tell()
			for o in _rows.get_children():
				o.queue_redraw())
	b.draw.connect(func() -> void:
		var on: bool = _pick == e.n
		if on or b.is_hovered():
			OmgBand.strip(b.get_canvas_item(), Rect2(-6, 3, b.size.x + 12, b.size.y - 6), Color(GILT, 0.30 if on else 0.15), 8.0, b.size.x * 0.6)
		var private_: bool = _mod.rules[e.kind].get("private", false)
		var words: String = _mod.truth(e) if private_ else _mod.title(e)
		if e.count > 1:
			words += "  · " + OmgLoc.t("book.chronicle.times", {"n": e.count})
		var day := str(_mod.date(e.day)[1])
		var tint := INK if e.told == 0 else RED if e.tone < 0 else Color("7a4d08")
		b.draw_string(_serif, Vector2(40, 31), words, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 78.0, 25, tint, TextServer.JUSTIFICATION_NONE)
		b.draw_string(_serif, Vector2(b.size.x - 34.0, 31), day, HORIZONTAL_ALIGNMENT_RIGHT, 30, 22, PALE))
	var g := OmgGlyph.make(_mod.rules[e.kind].sign, 24, RED if e.tone < 0 else GILT if e.told > 0 else PALE)
	g.position = Vector2(4, 10)
	g.size = Vector2.ONE * 24
	b.add_child(g)
	_rows.add_child(b)


# ---------------------------------------------------------------- Rechte Seite

func _tell() -> void:
	OmgKit.clear(_right)
	_fresh.clear()
	var e: Dictionary = _mod.entry(_pick)
	hall.gallery.remember(_pages[_page], e)
	if e.is_empty():
		return
	var r: Dictionary = _mod.rules[e.kind]
	var v := OmgKit.box(true, 6)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_right.add_child(v)
	var seal := Emblem.new()
	seal.saga = int(e.told)
	seal.tint = RED if e.tone < 0 else GILT
	seal.custom_minimum_size.y = 128
	v.add_child(seal)
	var path := "res://assets/ui/chronicle/%s.png" % e.kind
	if ResourceLoader.exists(path):
		seal.ink = load(path)
	else:
		_stamp(seal, r.sign)
	var name_ := _write(v, _mod.title(e), 39, INK, true)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var d: Array = _mod.date(e.day)
	var when := _write(v, OmgLoc.t("book.chronicle.date", {"y": d[0], "d": d[1]}), 21, PALE)
	when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OmgKit.gap(v, 4.0)
	_caption(v, "book.chronicle.true")
	_fresh.append(_write(v, _mod.truth(e), 28, INK, true))
	OmgKit.gap(v, 8.0)
	if r.get("private", false) or not Omg.loc.has("chronicle.%s.told.1" % e.kind):
		_write(v, OmgLoc.t("book.chronicle.plain"), 24, PALE, true)
	else:
		_caption(v, "book.chronicle.told")
		_fresh.append(_write(v, _mod.told(e) if e.told > 0 else OmgLoc.t("book.chronicle.untold"), 28 if e.told > 0 else 24, seal.tint.darkened(0.4) if e.told > 0 else PALE, true))
	OmgKit.gap(v)
	for line in _notes(e):
		_write(v, line, 23, PALE, true)
	var foot := OmgKit.box(false, 10)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(foot)
	_word(foot, OmgLoc.t("book.chronicle.visit"), func() -> void: book.visit(Omg.mod("structures").list[e.mark].at.origin if Omg.mod("structures").list.has(e.mark) else e.pos, 34.0), 27, RED)
	var why: String = _mod.hindrance(e)
	if why == "":
		_word(foot, OmgLoc.t("book.chronicle.mark"), func() -> void: Omg.actions.request("chronicle_mark", {"id": e.n}), 27, RED)
	elif why != "none":
		_write(v, OmgLoc.t(why), 19, PALE, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not Omg.config.get_value("access/reduced_motion"):
		_ink = 0.0
		for l: Label in _fresh:
			l.visible_ratio = 0.0


## Fest und Denkmal in ganzen Sätzen.
func _notes(e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if e.mark > 0:
		out.append(OmgLoc.t("book.chronicle.stands"))
	if e.told == 0 or not e in _mod.holidays(e.town) or not Omg.rule("holidays", true):
		return out
	var day: String = _mod.day_name(e)
	if e.fest > 0:
		out.append(OmgLoc.t("book.chronicle.fest.one" if e.fest == 1 else "book.chronicle.fest", {"day": day, "n": e.fest}))
		return out
	var left: int = _mod.year_length() - (_mod.today() - int(e.day)) % _mod.year_length()
	out.append(OmgLoc.t("book.chronicle.next.one" if left == 1 else "book.chronicle.next", {"day": day, "n": left}))
	return out


func _caption(into: Control, key: String) -> void:
	var l := _write(into, OmgLoc.t(key).to_upper(), 15, RED)
	l.add_theme_font_override("font", _bold)


func _write(into: Control, words: String, px: int, tint: Color, wrap := false) -> Label:
	var l := Label.new()
	l.set("text", words)
	l.add_theme_font_override("font", _serif)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", tint)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_constant_override("line_spacing", -2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	into.add_child(l)
	return l


## Ein Wort zum Anklicken, mit Tinte geschrieben.
func _word(into: Control, words: String, fn: Callable, px: int, tint := RED) -> Button:
	var b := Button.new()
	b.set("text", words)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pad := StyleBoxEmpty.new()
	pad.set_content_margin_all(6)
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(s, pad)
	b.add_theme_font_override("font", _serif)
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_constant_override("outline_size", 0)
	for s in ["font_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(s, tint)
	for s in ["font_hover_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(s, GILT)
	b.pressed.connect(fn)
	into.add_child(b)
	return b


## Für zusätzliche Ereignisse aus Mods bleibt das gezeichnete Siegel erhalten.
func _stamp(seal: Emblem, sign_: String) -> void:
	var g := OmgGlyph.make(sign_, 54, seal.tint)
	g.set_anchors_preset(Control.PRESET_CENTER)
	for side in [SIDE_LEFT, SIDE_TOP]:
		g.set_offset(side, -27.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		g.set_offset(side, 27.0)
	seal.add_child(g)


## Gezeichnetes Siegel über der Geschichte: Je größer die Sage, desto mehr Strahlen.
class Emblem extends Control:
	var ink: Texture2D
	var saga := 0
	var tint := Color.BLACK

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var o := size * 0.5
		if ink != null:
			var extent := Vector2(560, 220) * minf(size.y / 220.0, size.x / 560.0)
			draw_texture_rect(ink, Rect2(o - extent * 0.5, extent), false)
			for side in [-1, 1]:
				var c := o + Vector2(extent.x * 0.50 * side, 0)
				var tail := Vector2(maxf(o.x - extent.x * 0.51, 0.0) * side, 0)
				draw_line(c, c + tail, Color(tint, 0.60), 1.6, true)
				for k in 1 + saga:
					var d := c + tail * (0.19 * k)
					draw_colored_polygon(PackedVector2Array([d + Vector2(-4,0), d + Vector2(0,-7), d + Vector2(4,0), d + Vector2(0,7)]), tint)
			return
		draw_arc(o, 46.0, 0.0, TAU, 64, tint, 2.4, true)
		draw_arc(o, 41.0, 0.0, TAU, 64, Color(tint, 0.5), 1.2, true)
		for k in 8 * saga:
			var d := Vector2.from_angle(k * TAU / (8.0 * saga) - PI * 0.5)
			var far := 60.0 if k % 2 else 55.0
			draw_polygon(PackedVector2Array([o + d * 49.0 + d.orthogonal() * 2.6, o + d * far, o + d * 49.0 - d.orthogonal() * 2.6]), PackedColorArray([tint]))
		for m: float in [-1.0, 1.0]:
			OmgBand.strip(get_canvas_item(), Rect2(o.x + 74.0 if m > 0.0 else 0.0, o.y - 0.8, o.x - 74.0, 1.6), Color(tint, 0.8), 0.0 if m > 0.0 else o.x * 0.7, o.x * 0.7 if m > 0.0 else 0.0)
			var c := o + Vector2(70.0 * m, 0)
			draw_polygon(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5)]), PackedColorArray([tint]))
