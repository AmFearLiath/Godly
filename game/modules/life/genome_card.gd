class_name OmgGenomeCard
extends CanvasLayer
## Erbgut und Herkunft einer Kreatur, gelesen am Genomheiligtum. Der Balken zeigt, was man sieht;
## der helle Strich zeigt die verdeckte Anlage, die in Enkeln wieder hervorkommen kann.

const GROUPS := {
	"life.genes.body": ["size", "heavy", "growth", "fur", "horn", "immunity", "fertility", "longevity"],
	"life.genes.mind": ["curiosity", "courage", "affection", "aggression", "playful", "calm", "learning", "memory"],
	"life.genes.magic": ["water", "nature", "fire", "storm"],
}

var _box: PanelContainer
var _all: Array = []
var _at := 0


func _ready() -> void:
	layer = 7
	_box = PanelContainer.new()
	_box.theme = preload("res://modules/hud/ornament.gd").skin()
	_box.theme_type_variation = "Card"
	_box.visible = false
	add_child(_box)


## Öffnet die Karte des Tiers, das dem Ort am nächsten ist.
func open(at: Vector3) -> void:
	var life := Omg.mod("life")
	if life.list.is_empty():
		return
	_all = life.list.keys()
	_at = maxi(_all.find(life.closest(at).id), 0)
	_fill()


func close() -> void:
	_box.visible = false


func _fill() -> void:
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.get(_all[_at])
	for n in _box.get_children():
		_box.remove_child(n)
		n.queue_free()
	if c == null:
		return close()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_box.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := _text(c.name, "Title")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if _all.size() > 1:
		head.add_child(_button("life.genes.next", func() -> void:
			_at = (_at + 1) % _all.size()
			_fill()))
	head.add_child(_button("life.genes.close", close))
	var kin := func(id: int) -> String: return str(life.book[id].name) if life.book.has(id) else OmgLoc.t("life.genes.unknown")
	v.add_child(_text(OmgLoc.t("life.species." + c.genome.kind) + " · " + OmgLoc.t("life.genes.female" if c.female else "life.genes.male") + " · " + OmgKin.line(c) + "   " + OmgLoc.t("life.genes.parents", {"a": kin.call(c.mother), "b": kin.call(c.father)}), "Small"))
	var young: Array = life.book.values().filter(func(b: Dictionary) -> bool: return c.id in [b.mother, b.father]).map(func(b: Dictionary) -> String: return str(b.name))
	if not young.is_empty():
		v.add_child(_text(OmgLoc.t("life.genes.young", {"names": ", ".join(PackedStringArray(young))}), "Small"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	v.add_child(row)
	for g: String in GROUPS:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		row.add_child(col)
		col.add_child(_text(OmgLoc.t(g), "Strong"))
		for n: String in GROUPS[g]:
			col.add_child(_gene(c, n))
		if g == "life.genes.magic":
			col.add_child(_text(OmgLoc.t("life.genes.craft"), "Strong"))
			for n: String in OmgMagic.ELEMENTS:
				col.add_child(_line(OmgLoc.t("miracles.kind." + OmgMagic.SPELL[n]), c.craft[n], OmgMagic.READY))
	var d := c.genome.diversity()
	v.add_child(_text(OmgLoc.t("life.genes.mixed", {"n": int(d * 100.0)}) + "  " + OmgLoc.t("life.genes.mixed_low" if d < 0.3 else "life.genes.mixed_good"), "Small"))
	if life.blessing != "":
		v.add_child(_text(OmgLoc.t("works.blessing." + life.blessing), "Small"))
	v.add_child(_text(OmgLoc.t("life.genes.legend"), "Small"))
	_box.visible = true
	_box.reset_size()
	_box.position = ((get_viewport().get_visible_rect().size - _box.get_combined_minimum_size()) * 0.5).max(Vector2(8, 8))


func _gene(c: OmgCreature, n: String) -> Control:
	var t: Dictionary = OmgGenome.table[n]
	return _line(OmgLoc.t("life.gene." + n), inverse_lerp(t.min, t.max, c.genome.get_(n)), inverse_lerp(t.min, t.max, c.genome.hidden(n)))


func _line(name_: String, value: float, mark: float) -> Control:
	var h := HBoxContainer.new()
	var l := _text(name_, "Small")
	l.custom_minimum_size.x = 118
	h.add_child(l)
	var b := Control.new()
	b.custom_minimum_size = Vector2(110, 14)
	b.draw.connect(func() -> void:
		b.draw_rect(Rect2(0, 3, 110, 8), Color(1, 1, 1, 0.14))
		b.draw_rect(Rect2(0, 3, 110 * clampf(value, 0.02, 1.0), 8), Omg.look.color("metal"))
		b.draw_rect(Rect2(clampf(110 * mark, 0, 108), 0, 2, 14), Color(1, 1, 1, 0.9)))
	h.add_child(b)
	return h


func _text(t: String, kind := "") -> Label:
	var l := OmgStyle.label("", kind)
	l.text = t
	return l


func _button(key: String, fn: Callable) -> Button:
	var b := OmgStyle.button(key, fn)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _unhandled_input(e: InputEvent) -> void:
	if _box.visible and (Omg.world.is_empty() or e.is_action_pressed("ui_cancel")):
		close()
		if not Omg.world.is_empty():
			get_viewport().set_input_as_handled()
