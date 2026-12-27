class_name OmgForge
extends VBoxContainer
## Wunderwerkstatt: baut aus Bausteinen eigene Wunder, zeigt Preis und Ruf und legt sie auf
## einen der drei Plätze der Leiste. Neue Bausteine erscheinen hier von selbst.
## Fertige Wunder merkt sich eine Sammlung im Datenordner, auch für andere Welten.

signal closed

const FILE := "miracles.json"
const KEEP := 40

var def: Dictionary = {}
var slot := 1
var _m: OmgModule
var _slots: Array[Button] = []
var _name: LineEdit
var _signs: Dictionary = {}
var _tints: Dictionary = {}
var _radius: HSlider
var _radius_text: Label
var _list: VBoxContainer
var _more: OptionButton
var _price: Label
var _about: Label
var _note: Label
var _shelf: OptionButton
var _kept: Array = []


func _init() -> void:
	_m = Omg.mod("miracles")
	_kept = _load()
	add_theme_constant_override("separation", 10)


func _ready() -> void:
	var head := HBoxContainer.new()
	add_child(head)
	var title := OmgStyle.label("miracles.forge", "Title")
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(title)
	for i in range(1, _m.SLOTS + 1):
		var b := _button("", func() -> void: choose(i))
		b.toggle_mode = true
		b.custom_minimum_size.x = 172
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_slots.append(b)
		head.add_child(b)
	head.add_child(_button("miracles.forge.close", func() -> void: closed.emit()))
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 28)
	add_child(both)
	both.add_child(_looks())
	both.add_child(_effects())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	add_child(foot)
	var make := _button("miracles.forge.make", create)
	foot.add_child(make)
	foot.add_child(_button("miracles.forge.remove", clear))
	foot.add_child(_button("miracles.forge.copy", func() -> void:
		DisplayServer.clipboard_set(_m.blocks.to_code(def))
		_say("miracles.forge.copied")))
	foot.add_child(_button("miracles.forge.paste", func() -> void:
		var got: Dictionary = _m.blocks.from_code(DisplayServer.clipboard_get())
		if got.is_empty():
			return _say("miracles.forge.bad")
		def = got
		_fill()
		_say("miracles.forge.pasted")))
	_shelf = OptionButton.new()
	_shelf.focus_mode = FOCUS_NONE
	_shelf.item_selected.connect(func(i: int) -> void:
		if i > 0:
			def = _kept[i - 1].duplicate(true)
			_fill()
		_shelf.select(0))
	foot.add_child(_shelf)
	_note = OmgStyle.label("", "Small")
	_note.size_flags_horizontal = SIZE_EXPAND_FILL
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(_note)
	Omg.events.on("miracles_changed", _on_change)
	choose(slot)


## Links: Name, Zeichen, Farbe, Reichweite.
func _looks() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	v.custom_minimum_size.x = 330
	_name = LineEdit.new()
	_name.max_length = 22
	OmgLoc.bind(_name, "placeholder_text", "miracles.unnamed")
	_name.text_changed.connect(func(t: String) -> void: def.name = t)
	_name.text_submitted.connect(func(_t: String) -> void: _name.release_focus())
	v.add_child(_name)
	var grid := GridContainer.new()
	grid.columns = 8
	v.add_child(grid)
	for s: String in OmgBlocks.SIGNS:
		var b := _button("", func() -> void:
			def.sign = s
			_mark())
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(38, 38)
		var g := OmgGlyph.make(s, 26)
		g.follow_ink = true
		g.position = Vector2(6, 6)
		g.size = Vector2(26, 26)
		b.add_child(g)
		grid.add_child(b)
		_signs[s] = b
	var row := HBoxContainer.new()
	v.add_child(row)
	for t: String in OmgBlocks.TINTS:
		var b := _button("", func() -> void:
			def.tint = t
			_mark())
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(38, 30)
		b.draw.connect(func() -> void: b.draw_rect(Rect2(6, 6, b.size.x - 12, b.size.y - 12), Color(t)))
		row.add_child(b)
		_tints[t] = b
	var far := HBoxContainer.new()
	v.add_child(far)
	_radius_text = OmgStyle.label("")
	_radius_text.custom_minimum_size.x = 170
	far.add_child(_radius_text)
	_radius = _slider(OmgBlocks.RADIUS, func(x: float) -> void:
		def.radius = x
		_count())
	far.add_child(_radius)
	_price = OmgStyle.label("", "Strong")
	v.add_child(_price)
	_about = OmgStyle.label("", "Small")
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(330, 84)
	v.add_child(_about)
	return v


## Rechts: die Bausteine.
func _effects() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	v.custom_minimum_size = Vector2(520, 320)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 9)
	v.add_child(_list)
	_more = OptionButton.new()
	_more.focus_mode = FOCUS_NONE
	_more.item_selected.connect(func(i: int) -> void:
		if i > 0:
			def.effects.append(_m.blocks.fresh(_m.blocks.specs.keys()[i - 1]))
			_fill())
	v.add_child(_more)
	return v


func _row(i: int) -> Control:
	var e: Dictionary = def.effects[i]
	var args: Dictionary = _m.blocks.specs[e["do"]].args
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var what := OmgStyle.label("miracles.block." + e["do"], "Strong")
	what.custom_minimum_size.x = 140
	h.add_child(what)
	for a: String in args:
		if args[a][0] is String:
			var o := OptionButton.new()
			o.focus_mode = FOCUS_NONE
			for x in args[a]:
				o.add_item(OmgLoc.t("miracles.pick." + x))
			o.select(args[a].find(e[a]))
			o.item_selected.connect(func(n: int) -> void: e[a] = args[a][n])
			h.add_child(o)
			continue
		var value := OmgStyle.label("", "Small")
		value.text = _m.blocks.show(e["do"], a, e[a])
		value.custom_minimum_size.x = 52
		var s := _slider(args[a], func(x: float) -> void:
			e[a] = x
			value.text = _m.blocks.show(e["do"], a, x)
			_count())
		s.set_value_no_signal(e[a])
		h.add_child(s)
		h.add_child(value)
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(gap)
	var off := _button("", func() -> void:
		def.effects.remove_at(i)
		_fill())
	off.custom_minimum_size = Vector2(36, 36)
	OmgLoc.bind(off, "tooltip_text", "miracles.forge.drop")
	var g := OmgGlyph.make("cross", 20)
	g.follow_ink = true
	g.position = Vector2(8, 8)
	g.size = Vector2(20, 20)
	off.add_child(g)
	h.add_child(off)
	return h


# ---------------------------------------------------------------- Ablauf

func choose(i: int) -> void:
	slot = i
	var there: Variant = Omg.world.get("miracles", {}).get(i)
	def = there.duplicate(true) if there is Dictionary else {"name": "", "sign": OmgBlocks.SIGNS[(i - 1) * 2], "tint": OmgBlocks.TINTS[i - 1], "radius": 14.0, "effects": [_m.blocks.fresh("heal")]}
	_fill()


## Legt das Wunder auf den gewählten Platz und in die Sammlung.
func create() -> void:
	_name.release_focus()
	var own: Dictionary = _m.blocks.clean(def)
	if own.is_empty():
		return _say("miracles.forge.empty")
	Omg.actions.request("miracle_make", {"slot": slot, "def": own})
	_kept = _kept.filter(func(o: Dictionary) -> bool: return o.name != own.name)
	_kept.push_front(own)
	_kept = _kept.slice(0, KEEP)
	_store()
	_fill()
	_say("miracles.forge.made", {"key": 6 + slot})


func clear() -> void:
	Omg.actions.request("miracle_make", {"slot": slot, "def": {}})
	choose(slot)


func _on_change(_e: Dictionary) -> void:
	if is_inside_tree():
		_head()


func _fill() -> void:
	_name.text = def.name
	_radius.set_value_no_signal(def.radius)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in def.effects.size():
		_list.add_child(_row(i))
	_more.clear()
	_more.add_item(OmgLoc.t("miracles.forge.add"))
	for k in _m.blocks.specs:
		_more.add_item(OmgLoc.t("miracles.block." + k))
	_more.visible = def.effects.size() < OmgBlocks.MOST
	_shelf.clear()
	_shelf.add_item(OmgLoc.t("miracles.forge.shelf"))
	for o in _kept:
		_shelf.add_item(o.name if o.name != "" else OmgLoc.t("miracles.unnamed"))
	_shelf.visible = not _kept.is_empty()
	_note.text = ""
	_head()
	_mark()
	_count()


func _head() -> void:
	for i in _slots.size():
		var there: Dictionary = Omg.world.get("miracles", {}).get(i + 1, {})
		_slots[i].text = "%d  %s" % [7 + i, OmgLoc.t("miracles.kind.own%d" % (i + 1)) if not there.is_empty() else OmgLoc.t("miracles.forge.free")]
		_slots[i].set_pressed_no_signal(slot == i + 1)


func _mark() -> void:
	for s in _signs:
		_signs[s].set_pressed_no_signal(def.sign == s)
	for t in _tints:
		_tints[t].set_pressed_no_signal(def.tint == t)


## Preis, Ruf und Verbindung nennen, sobald sich etwas ändert.
func _count() -> void:
	_radius_text.text = OmgLoc.t("miracles.forge.radius", {"n": int(def.radius)})
	if def.effects.is_empty():
		_price.text = ""
		_about.text = OmgLoc.t("miracles.forge.empty")
		return
	var e: Dictionary = _m.blocks.entry(def)
	_price.text = OmgLoc.t("miracles.forge.price", {"n": e.cost})
	var text := OmgLoc.t("miracles.forge.kind" if e.deed[1] > 0.0 else "miracles.forge.cruel")
	text += " " + OmgLoc.t("miracles.forge.as", {"what": OmgLoc.t("miracles.kind." + e.element)})
	if e.cost > _m.limit():
		text += " " + OmgLoc.t("miracles.forge.dear", {"n": int(_m.limit())})
	_about.text = text


func _say(key: String, args: Dictionary = {}) -> void:
	_note.text = OmgLoc.t(key, args)


# ---------------------------------------------------------------- Sammlung

func _load() -> Array:
	var path := Omg.data_dir().path_join(FILE)
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return (got as Array).map(_m.blocks.clean).filter(func(o: Dictionary) -> bool: return not o.is_empty()) if got is Array else []


func _store() -> void:
	var f := FileAccess.open(Omg.data_dir().path_join(FILE), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_kept, "\t"))


# ---------------------------------------------------------------- Bausteine der Anzeige

func _button(key: String, fn: Callable) -> Button:
	var b := OmgStyle.button(key, fn) if key != "" else Button.new()
	if key == "":
		b.pressed.connect(fn)
	b.focus_mode = FOCUS_NONE
	return b


func _slider(span: Array, fn: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = span[0]
	s.max_value = span[1]
	s.step = span[3]
	s.custom_minimum_size.x = 150
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	s.focus_mode = FOCUS_NONE
	s.value_changed.connect(fn)
	return s
