class_name OmgGoals
extends VBoxContainer
## Aufgabenleiste: Titel, ein Satz, Fortschritt. Ein Klick fliegt zum Ziel.

var _rows: Dictionary = {}


func refresh() -> void:
	var q := Omg.mod("quests")
	var now: Array = Omg.mod("ascent").view() if Omg.mod("ascent") != null else []
	if q != null and q.go:
		now.append_array(q.view())
	if Omg.mod("tales") != null:
		now.append_array(Omg.mod("tales").view())
	if Omg.mod("faith") != null:
		now.append_array(Omg.mod("faith").parley.view())
	for id in _rows.keys():
		if not now.any(func(g: Dictionary) -> bool: return g.id == id):
			_rows[id].queue_free()
			_rows.erase(id)
	for i in now.size():
		var g: Dictionary = now[i]
		if not _rows.has(g.id):
			_rows[g.id] = _make(g)
			add_child(_rows[g.id])
		move_child(_rows[g.id], i)
		_fill(_rows[g.id], g)


func _make(g: Dictionary) -> Button:
	var b := Button.new()
	b.theme_type_variation = "Goal"
	preload("res://modules/hud/ornament.gd").inlay(b)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.x = 312
	b.pressed.connect(func() -> void:
		if g.has("open"):
			return g.open.call()
		if g.has("tale"):
			return Omg.mod("tales").open(g.tale)
		var at: Vector3 = Omg.mod("quests").mark(g.id)
		if at.is_finite():
			Omg.mod("camera").fly(Omg.mod("terrain").on(at.x, at.z), 60.0, 1.4))
	var v := VBoxContainer.new()
	v.name = "V"
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	var emblem := OmgGlyph.make(g.get("sign", "star" if not g.side else "leaf"),23)
	emblem.follow_ink = true
	top.add_child(emblem)
	Omg.look.changed.connect(emblem.queue_redraw)
	var t := OmgStyle.label("", "Strong")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var counter := OmgStyle.label("", "Strong")

	top.add_child(counter)
	var l := OmgStyle.label("", "Small")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 288
	v.add_child(l)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.custom_minimum_size.y = 8
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bar)
	v.minimum_size_changed.connect(func() -> void: b.custom_minimum_size.y = v.get_combined_minimum_size().y + 24)
	return b


func _fill(b: Button, g: Dictionary) -> void:
	var v := b.get_node("V")
	(v.get_child(0).get_child(1) as Label).text = OmgLoc.t(g.title, g.get("args", {}))
	(v.get_child(0).get_child(2) as Label).text = "%d/%d" % [mini(int(g.have), int(g.need)), int(g.need)] if g.count else ""
	(v.get_child(1) as Label).text = OmgLoc.t(g.text, g.get("args", {}))
	var bar := v.get_child(2) as ProgressBar
	bar.visible = g.count or g.bar or g.has("duel")
	bar.value = maxf(g.duel[0], g.duel[1]) if g.has("duel") else clampf(g.have / g.need, 0.0, 1.0)
	b.custom_minimum_size.y = v.get_combined_minimum_size().y + 24
