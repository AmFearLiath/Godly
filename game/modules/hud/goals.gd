class_name OmgGoals
extends VBoxContainer
## Aufgabenleiste: genau eine Karte mit dem, was jetzt zu tun ist. Was nebenbei wartet (Begebenheiten,
## Fragen des Rivalen), steht als kleines rundes Zeichen darunter. Alles Weitere zeigt das Götterbuch.

const Art = preload("res://modules/hud/ornament.gd")

var _card: Button
var _medal: OmgKit.Medal
const Miniature=preload("res://modules/book/miniature.gd")
var _painting: Control
var _title: Label
var _text: Label
var _line: HBoxContainer
var _bar: OmgKit.Ray
var _count: Label
var _duel: Array = []
var _tip: Label
var _calls: HBoxContainer
var _small: Dictionary = {}
var _now: Dictionary = {}
var _last := ""


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_card = Button.new()
	_card.theme_type_variation = "Goal"
	Art.inlay(_card)
	_card.focus_mode = Control.FOCUS_NONE
	_card.custom_minimum_size.x = 420
	_card.pressed.connect(_go)
	add_child(_card)
	var h := OmgKit.box(false, 14)
	h.name = "H"
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	h.offset_left = 26
	h.offset_right = -30
	_card.add_child(h)
	_medal = OmgKit.medal("star", 54)
	_medal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(_medal)
	var v := OmgKit.box(true, 5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_title = OmgKit.text(v, "", "Heading")
	_text = OmgKit.text(v, "")
	_text.add_theme_font_size_override("font_size", 17)
	_line = OmgKit.box(false, 10)
	v.add_child(_line)
	_bar = OmgKit.ray(_line, OmgKit.GOLD, 18.0)
	_count = OmgKit.text(_line, "", "Strong", {}, false)
	for i in 2:
		var row := OmgKit.box(false, 8)
		v.add_child(row)
		row.add_child(OmgKit.medal("sun" if i == 0 else "horns", 24, OmgKit.GOLD if i == 0 else OmgKit.EMBER))
		_duel.append([row, OmgKit.ray(row, OmgKit.GOLD if i == 0 else OmgKit.EMBER, 18.0)])
	_tip = OmgKit.text(v, "", "Small")
	_tip.modulate.a = 0.8
	h.minimum_size_changed.connect(func() -> void: _card.custom_minimum_size.y = h.get_combined_minimum_size().y + 28)
	_calls = OmgKit.box(false, 10)
	_calls.alignment = BoxContainer.ALIGNMENT_END
	add_child(_calls)


## Die eine Aufgabe: aus der Geschichte, sonst das Wachstum des Volks.
func current() -> Dictionary:
	var q := Omg.mod("quests")
	if q != null and q.go and not q.open.is_empty():
		return q.view()[0]
	var up := Omg.mod("ascent")
	if up != null and (q == null or not Omg.world.get("story", false) or q.go and q.upcoming() == ""):
		var all: Array = up.view()
		return all[0] if not all.is_empty() else {}
	return {}


func refresh() -> void:
	_now = current()
	_card.visible = not _now.is_empty()
	if _card.visible:
		_fill()
	_side_calls()


func _fill() -> void:
	var g := _now
	if g.id != _last:
		_last = g.id
		if is_instance_valid(_painting):
			_painting.hide()
			_painting.queue_free()
		_medal.visible=not Miniature.QUESTS.has(g.id)
		if not _medal.visible:
			_painting=Miniature.new(g.id,54.)
			_painting.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
			_medal.get_parent().add_child(_painting)
			_medal.get_parent().move_child(_painting,0)
		_medal.sign_ = g.get("sign", "star")
		_medal.tint = OmgKit.SKY if g.side else OmgKit.GOLD
		if not Omg.config.get_value("access/reduced_motion"):
			_card.create_tween().tween_property(_card, "modulate:a", 1.0, 0.5).from(0.0)
	_put(_title, OmgLoc.t(g.title, g.get("args", {})))
	_put(_text, OmgLoc.t(g.text, g.get("args", {})))
	_line.visible = (g.count or g.bar) and not g.has("duel")
	_bar.value = clampf(g.have / maxf(g.need, 0.001), 0.0, 1.0)
	_put(_count, "%d / %d" % [mini(int(g.have), int(g.need)), int(g.need)] if g.count else "%d %%" % roundi(_bar.value * 100.0))
	for i in 2:
		_duel[i][0].visible = g.has("duel")
		if g.has("duel"):
			_duel[i][1].value = g.duel[i]
	var tip := ""
	if g.get("open", "") is String and g.get("open", "") != "":
		tip = OmgLoc.t("hud.goal." + g.open)
	elif g.get("way", false):
		tip = OmgLoc.t("hud.goal.way")
	_put(_tip, tip)
	_tip.visible = tip != ""


func _put(l: Label, words: String) -> void:
	if l.text != words:
		l.text = words


## Klick: Karte, Bauplan oder Land öffnen, sonst zum Ort fliegen.
func _go() -> void:
	if _now.get("open") is Callable:
		return _now.open.call()
	match _now.get("open", ""):
		"map": return Omg.mod("book").open("map")
		"build": return Omg.mod("hud").open_plans(true)
		"land": return Omg.mod("land").bar.open(true)
	var at: Vector3 = Omg.mod("quests").way(_now.id)
	if at.is_finite():
		Omg.mod("camera").visit(at)
	elif Omg.mod("book") != null:
		Omg.mod("book").open("tasks")


func _side_calls() -> void:
	var now: Array = []
	if Omg.mod("tales") != null:
		now.append_array(Omg.mod("tales").view())
	if Omg.mod("faith") != null:
		now.append_array(Omg.mod("faith").parley.view())
	for id in _small.keys():
		if not now.any(func(g: Dictionary) -> bool: return g.id == id):
			_small[id].queue_free()
			_small.erase(id)
	for g: Dictionary in now:
		if not _small.has(g.id):
			_small[g.id] = _call(g)
			_calls.add_child(_small[g.id])
		var b: Button = _small[g.id]
		b.tooltip_text = "%s\n%s" % [OmgLoc.t(g.title, g.get("args", {})), OmgLoc.t(g.text, g.get("args", {}))]
		b.set_meta("left", clampf(g.have / maxf(g.need, 0.001), 0.0, 1.0))
		(b.get_child(1) as Control).queue_redraw()


## Rundes Zeichen; der Ring läuft ab, solange noch Zeit für eine Antwort ist.
func _call(g: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(56, 56)
	b.focus_mode = Control.FOCUS_NONE
	Art.socket(b, "star")
	var icon := OmgGlyph.make(g.sign, 28, Color("ffe2a4"))
	icon.position = Vector2(14, 14)
	icon.size = Vector2(28, 28)
	b.add_child(icon)
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.size = Vector2(56, 56)
	ring.draw.connect(func() -> void: ring.draw_arc(Vector2(28, 28), 27.0, -PI * 0.5, -PI * 0.5 + TAU * float(b.get_meta("left", 1.0)), 48, OmgKit.SKY, 3.0, true))
	b.add_child(ring)
	b.pressed.connect(func() -> void:
		if g.has("tale"):
			Omg.mod("tales").open(g.tale)
		else:
			g.open.call())
	return b
