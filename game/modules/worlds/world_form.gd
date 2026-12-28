class_name OmgWorldForm
extends VBoxContainer
## Eingabe für eine neue Welt: Startwert, Vorschau, Vorgaben und alle Einstellungen aus
## settings.json. Neue Einstellungen erscheinen hier von selbst. Bewusst schlicht; die
## Gestaltung liegt bei der Oberfläche.

var choice: Dictionary = {}
var worlds: OmgModule
var _seed: LineEdit
var _view: TextureRect
var _note: Label
var _fields: Dictionary = {}
var _group: Dictionary = {}
var _due := -1.0
var _current := 0


func _init(from: Dictionary = {}) -> void:
	worlds = Omg.mod("worlds")
	choice = worlds.clean(from)


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var kind := OptionButton.new()
	for k in ["random", "genesis"]:
		kind.add_item(OmgLoc.t("worlds.map." + k))
	kind.select(1 if choice.map == "genesis" else 0)
	kind.item_selected.connect(func(i: int) -> void:
		choice.map = ["random", "genesis"][i]
		_show())
	add_child(_line("worlds.map", kind))
	var row := HBoxContainer.new()
	_seed = LineEdit.new()
	_seed.text = choice.seed
	_seed.max_length = 40
	_seed.custom_minimum_size.x = 190
	OmgLoc.bind(_seed, "placeholder_text", "worlds.seed.any")
	_seed.text_changed.connect(func(t: String) -> void:
		choice.seed = t
		_later())
	row.add_child(_seed)
	row.add_child(OmgStyle.button("worlds.seed.roll", func() -> void:
		_seed.text = str(randi() % 1000000)
		choice.seed = _seed.text
		_later(0.0)))
	add_child(_line("worlds.seed", row))
	_view = TextureRect.new()
	_view.custom_minimum_size = Vector2(300, 300)
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_view)
	_note = OmgStyle.label("", "Small")
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_note)
	var pre := OptionButton.new()
	for k in worlds.presets:
		pre.add_item(OmgLoc.t("worlds.preset." + k))
	pre.item_selected.connect(func(i: int) -> void:
		var keep := {"map": choice.map, "seed": choice.seed, "people": choice.people}
		choice = worlds.clean((worlds.presets.values()[i] as Dictionary).merged(keep))
		_fill()
		_later())
	add_child(_line("worlds.preset", pre))
	for g in ["start", "land", "rules"]:
		var open := CheckButton.new()
		OmgLoc.bind(open, "text", "worlds.group." + g)
		add_child(open)
		var box := VBoxContainer.new()
		box.visible = g == "start"
		open.button_pressed = box.visible
		open.toggled.connect(func(on: bool) -> void: box.visible = on)
		add_child(box)
		_group[g] = [open, box]
		for k in worlds.info:
			if worlds.info[k].group == g:
				box.add_child(_field(k))
	var share := HBoxContainer.new()
	share.add_child(OmgStyle.button("worlds.copy", func() -> void:
		if choice.seed == "":
			choice.seed = str(_current)
			_seed.text = choice.seed
		DisplayServer.clipboard_set(worlds.to_code(choice))
		_note.text = OmgLoc.t("worlds.copied")))
	share.add_child(OmgStyle.button("worlds.paste", func() -> void:
		var got: Dictionary = worlds.from_code(DisplayServer.clipboard_get())
		if got.is_empty():
			_note.text = OmgLoc.t("worlds.paste.bad")
			return
		choice = got
		_seed.text = got.seed
		kind.select(1 if got.map == "genesis" else 0)
		_fill()
		_show()
		_later(0.0)))
	add_child(share)
	worlds.previewed.connect(_on_preview)
	_fill()
	_show()
	_later(0.0)


func _exit_tree() -> void:
	worlds.previewed.disconnect(_on_preview)


## Weltangaben mit festem Startwert, damit genau die gezeigte Welt entsteht.
func params(more: Dictionary = {}) -> Dictionary:
	var c := choice.duplicate()
	if c.map == "random" and str(c.seed).strip_edges() == "" and _current != 0:
		c.seed = str(_current)
	return worlds.params(c, more)


func _line(key: String, field: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := OmgStyle.label(key)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(l)
	h.add_child(field)
	return h


func _field(k: String) -> HBoxContainer:
	var s: Dictionary = worlds.info[k]
	var out: Control
	if s.std is bool:
		var b := CheckButton.new()
		b.toggled.connect(func(on: bool) -> void: _put(k, on))
		out = b
	elif s.has("of"):
		var o := OptionButton.new()
		for v in s.of:
			o.add_item(OmgLoc.t("worlds.%s.%s" % [k, v if v is String else str(int(v))]) if v is String or k == "points" else str(int(v)))
		o.item_selected.connect(func(i: int) -> void: _put(k, i if s.of[0] is String else int(s.of[i])))
		out = o
	else:
		var h := HSlider.new()
		h.min_value = s.from
		h.max_value = s.to
		h.step = s.get("step", 0.05)
		h.custom_minimum_size.x = 190
		h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.value_changed.connect(func(v: float) -> void: _put(k, v))
		out = h
	_fields[k] = out
	var line := _line("worlds." + k, out)
	OmgLoc.bind(line.get_child(0), "tooltip_text", "worlds.%s.tip" % k)
	if out is HSlider:
		var n := OmgStyle.label("", "Small")
		n.custom_minimum_size.x = 48
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(n)
	return line


func _put(k: String, v: Variant) -> void:
	choice[k] = v
	_label(k)
	if worlds.info[k].get("gen", false):
		_later()


func _label(k: String) -> void:
	if _fields[k] is HSlider:
		var s: Dictionary = worlds.info[k]
		var v := float(choice[k])
		_fields[k].get_parent().get_child(2).text = str(int(v)) if s.get("step", 0.05) >= 1 else "%d %%" % roundi(v * 100.0)


func _fill() -> void:
	for k in _fields:
		var f: Control = _fields[k]
		if f is CheckButton:
			f.set_pressed_no_signal(choice[k])
		elif f is OptionButton:
			var of: Array = worlds.info[k].of
			f.select(int(choice[k]) if of[0] is String else maxi(of.map(func(v: float) -> int: return int(v)).find(int(choice[k])), 0))
		else:
			f.set_value_no_signal(float(choice[k]))
			_label(k)


func _show() -> void:
	var random: bool = choice.map == "random"
	_view.visible = random
	_seed.get_parent().get_parent().visible = random
	_group.land[0].visible = random
	_group.land[1].visible = random and _group.land[0].button_pressed
	_note.text = "" if random else OmgLoc.t("worlds.map.genesis.about")
	if random:
		_later(0.0)


func _later(wait := 0.35) -> void:
	_due = wait


func _process(delta: float) -> void:
	if _due < 0.0 or choice.map != "random":
		return
	_due -= delta
	if _due < 0.0:
		_current = worlds.seed_of(choice.seed)
		_view.modulate.a = 0.45
		_note.text = OmgLoc.t("worlds.working")
		worlds.preview(choice, _current)


func _on_preview(r: Dictionary) -> void:
	if choice.map != "random":
		return
	_view.modulate.a = 1.0
	_view.texture = ImageTexture.create_from_image(r.picture)
	if r.tries == 0:
		_note.text = OmgLoc.t("worlds.bad")
		return
	_note.text = OmgLoc.t("worlds.about", {"seed": r.seed, "name": r.towns[0].name, "towns": r.towns.size(), "land": roundi(r.report[7]), "top": roundi(r.report[8])})
