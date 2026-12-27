class_name OmgPlanBar
extends VBoxContainer
## Bauleiste: eine Reihe Gebäude je Gruppe, darunter die Gruppen. Gesperrtes bleibt sichtbar
## und sagt beim Zeigen, was noch fehlt. Bewusst schlicht; die Gestaltung liegt bei der Oberfläche.

const GROUPS := ["home", "faith", "craft", "life", "guard", "beast"]
var tip: Callable                       ## zeigt einen Hinweis: tip(Knopf, Text), leerer Text blendet aus
var tiles: Dictionary = {}
var _rows: Dictionary = {}
var _tabs: Dictionary = {}
var _thumbs := OmgThumbs.new()


func _ready() -> void:
	add_child(_thumbs)
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 6)
	var plans := Omg.mod("plans")
	for g in GROUPS:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		row.visible = false
		add_child(row)
		_rows[g] = row
	for k in plans.info:
		_rows[plans.info[k].get("group", "home")].add_child(_tile(k))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(tabs)
	for g in GROUPS:
		if _rows[g].get_child_count() == 0:
			continue
		var b := OmgStyle.button("plans.group." + g, func() -> void: show_group(g))
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		tabs.add_child(b)
		_tabs[g] = b
	visibility_changed.connect(func() -> void:
		if visible:
			_check())


func show_group(which: String) -> void:
	for g in _tabs:
		_rows[g].visible = g == which
		_tabs[g].set_pressed_no_signal(g == which)
	for t in _rows[which].get_children():
		var pic: TextureRect = t.get_child(0)
		if pic.texture == null:
			_thumbs.want(t.get_meta("kind"), pic)
	_check()


func _tile(k: String) -> Button:
	var plans := Omg.mod("plans")
	var b := Button.new()
	b.custom_minimum_size = Vector2(66, 66)
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.set_meta("kind", k)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	b.pressed.connect(func() -> void:
		if _lack(k).is_empty():
			plans.arm(k)
		else:
			b.set_pressed_no_signal(false))
	b.mouse_entered.connect(func() -> void:
		var c: Array = plans.cost(k)
		var parts: Array[String] = []
		for i in 3:
			if c[i] > 0.0:
				parts.append("%d %s" % [ceili(c[i]), OmgLoc.t("hud.res.%d" % i)])
		var text := "%s\n%s" % [OmgLoc.t("structures.kind." + k) if k != "field" else OmgLoc.t("plans.field"), ", ".join(parts)]
		if Omg.mod("works") != null and Omg.mod("works").info.has(k):
			text += "\n" + OmgLoc.t("works.about." + k)
		var lack := _lack(k)
		text += "\n" + (OmgLoc.t(lack[0], lack[1]) if not lack.is_empty() else OmgLoc.t("plans.hint"))
		tip.call(b, text))
	b.mouse_exited.connect(func() -> void: tip.call(b, ""))
	tiles[k] = b
	return b


func _lack(k: String) -> Array:
	return Omg.mod("works").missing(k, 0) if Omg.mod("works") != null else []


func _check() -> void:
	for k in tiles:
		if tiles[k].is_visible_in_tree():
			tiles[k].get_child(0).modulate = Color.WHITE if _lack(k).is_empty() else Color(0.25, 0.25, 0.3, 0.55)


func _process(_delta: float) -> void:
	if visible and Engine.get_process_frames() % 30 == 0:
		_check()
	for k in tiles:
		tiles[k].set_pressed_no_signal(Omg.mod("plans").kind == k)
