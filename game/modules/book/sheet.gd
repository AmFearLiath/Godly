class_name OmgBookSheet
extends CanvasLayer
## Das Fenster des Götterbuchs: abgedunkelte Welt, Reiter oben, darunter die Seite.

const Art = preload("res://modules/hud/ornament.gd")

var book: OmgBook
var _root: Control
var _box: PanelContainer
var _page: Control
var _hold: MarginContainer
var _tabs: Dictionary = {}


func _ready() -> void:
	layer = 7
	_root = Control.new()
	_root.theme = Art.skin()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_to_group("omg_skin")
	add_child(_root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.material = ShaderMaterial.new()
	dim.material.shader = preload("res://modules/book/veil.gdshader")
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			dim.accept_event()
			book.close())
	_root.add_child(dim)
	_box = PanelContainer.new()
	_box.theme_type_variation = "Sheet"
	_root.add_child(_box)
	Art.inlay(_box)
	var v := OmgKit.box(true, 18)
	_box.add_child(v)
	var band := PanelContainer.new()
	band.theme_type_variation = "Plaque"
	v.add_child(band)
	OmgKit.darken(band)
	var head := OmgKit.box(false, 12)
	band.add_child(head)
	for k: String in book.pages():
		head.add_child(_tab(k))
	OmgKit.gap(head)
	var shut := Button.new()
	shut.custom_minimum_size = Vector2(52, 52)
	shut.focus_mode = Control.FOCUS_NONE
	shut.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Art.socket(shut, "cross")
	var x := OmgGlyph.make("cross", 24, Color("ffe9c4"))
	x.position = Vector2(14, 14)
	x.size = Vector2(24, 24)
	shut.add_child(x)
	OmgLoc.bind(shut, "tooltip_text", "book.close")
	shut.pressed.connect(book.close)
	head.add_child(shut)
	_hold = MarginContainer.new()
	_hold.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_hold)
	_root.resized.connect(_fit)
	_fit()
	Art.arrival(_root)
	_sound("page")


func _tab(k: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = "Tab"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(218, 58)
	b.pressed.connect(func() -> void:
		b.set_pressed_no_signal(true)
		book.open(k))
	var h := OmgKit.box(false, 12)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	b.add_child(h)
	h.add_child(OmgKit.medal(book.PAGES[k][0], 40))
	var l := OmgKit.text(h, "book.page." + k, "Heading")
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if book.PAGES[k][1] != 0:
		var key := OmgStyle.label("", "Small")
		key.text = OS.get_keycode_string(book.PAGES[k][1])
		key.modulate.a = 0.75
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(key)
	_tabs[k] = b
	return b


func _fit() -> void:
	var room := _root.size
	var want := Vector2(minf(room.x - 120.0, 1640.0), minf(room.y - 90.0, 960.0))
	_box.custom_minimum_size = want
	_box.size = want
	_box.position = ((room - want) * 0.5).round()


func turn(k: String) -> void:
	for id in _tabs:
		_tabs[id].set_pressed_no_signal(id == k)
	if _page != null:
		_page.queue_free()
		_sound("tick")
	_page = book.PAGES[k][2].new()
	_page.book = book
	_hold.add_child(_page)
	Art.arrival(_page)


func _sound(kind: String) -> void:
	if Omg.mod("fx") != null:
		Omg.mod("fx").ui(kind, -14.0)


## Blendet aus und nimmt dabei schon keine Eingaben mehr an.
func fade() -> void:
	if Omg.config.get_value("access/reduced_motion") or not is_inside_tree():
		queue_free()
		return
	_root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	var t := create_tween()
	t.tween_property(_root, "modulate:a", 0.0, 0.13)
	t.tween_callback(queue_free)
