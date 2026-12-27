class_name OmgTaleWindow
extends CanvasLayer
## Fenster einer Begebenheit: Bild oder Zeichen, Text, die Meinung der Berater und die Antworten.
## Ein Bild liegt unter `assets/ui/tales/<name>.png`; fehlt es, steht dort das Zeichen.

const WIDE := 600.0

var _tales: OmgTales
var _id := ""
var _step := ""
var _left: Label
var _picks: Dictionary = {}


func setup(tales: OmgTales, id: String) -> void:
	_tales = tales
	_id = id
	_step = tales._entry(id).step
	layer = 7


func _ready() -> void:
	var skin := preload("res://modules/hud/ornament.gd")
	var box := PanelContainer.new()
	box.theme = skin.skin()
	box.theme_type_variation = "Card"
	add_child(box)
	box.add_to_group("omg_skin")
	skin.inlay(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size.x = WIDE
	box.add_child(v)
	var args := _tales.words(_id)
	var picture := "res://assets/ui/tales/%s.png" % _id
	if ResourceLoader.exists(picture):
		var r := TextureRect.new()
		r.texture = load(picture)
		r.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		r.custom_minimum_size = Vector2(WIDE, WIDE * 0.375)
		v.add_child(r)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	var sign_ := OmgGlyph.make(_tales.info[_id].sign, 40)
	sign_.follow_ink = true
	head.add_child(sign_)
	var title := OmgStyle.label("tales.%s.title" % _id, "Title", args)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_text(v, "tales.%s.%s" % [_id, _step], "", args)
	if _step == "start" and Omg.mod("advisors") != null:
		for who in ["good", "bad"]:
			var l := _text(v, "", "Small", {})
			l.text = "%s: %s" % [OmgLoc.t("advisors." + who), OmgLoc.t("tales.%s.%s" % [_id, who], args)]
	for c in _tales.choices(_id):
		var b := OmgStyle.button("", func() -> void:
			Omg.actions.request("tale_pick", {"tale": _id, "step": _step, "choice": c})
			_tales.close())
		b.text = OmgLoc.t("tales.%s.%s.%s" % [_id, _step, c], args)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(b)
		_picks[c] = b
		var price := _tales.price(_id, c)
		if price != "":
			var l := _text(v, "", "Small", {})
			l.text = "    " + price
	var foot := HBoxContainer.new()
	v.add_child(foot)
	_left = OmgStyle.label("", "Small")
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_left)
	var later := OmgStyle.button("tales.later", _tales.close)
	later.focus_mode = Control.FOCUS_NONE
	foot.add_child(later)
	# Unten in der Mitte, damit der Schauplatz darüber sichtbar bleibt.
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = -104.0
	skin.arrival(box)
	_process(0.0)


func _text(into: Control, key: String, kind: String, args: Dictionary) -> Label:
	var l := OmgStyle.label(key, kind, args)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDE
	into.add_child(l)
	return l


func _process(_delta: float) -> void:
	var e := _tales._entry(_id)
	if e.is_empty() or not e.asked or e.step != _step:
		return _tales.close()
	_left.text = OmgLoc.t("tales.left", {"n": maxi(ceili((e.until - Omg.tick) / Omg.SIM_HZ), 0)})
	for c in _picks:
		_picks[c].disabled = not _tales.affordable(_id, c)
