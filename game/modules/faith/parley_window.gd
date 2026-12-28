extends CanvasLayer
## Gespräch mit Grollmar: oben seine Büste mit dem letzten Satz, darunter Stand der Dinge und Antworten.

const WIDE := 834.0
const SIGNS := {"gift": "food", "truce": "faith", "tribute": "sword", "bet": "star", "mock": "mood", "yes": "heal", "no": "cross"}

var parley: OmgParley
var _stage: Control
var _state: Label
var _pact: Label
var _ask: Label
var _box: PanelContainer
var _picks: Dictionary = {}
var _notes: Dictionary = {}


func _ready() -> void:
	layer = 7
	var skin := preload("res://modules/hud/ornament.gd")
	_box = PanelContainer.new()
	_box.theme = skin.skin()
	_box.theme_type_variation = "Card"
	add_child(_box)
	_box.add_to_group("omg_skin")
	skin.inlay(_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size.x = WIDE
	_box.add_child(v)
	_stage = preload("res://modules/hud/grollmar.gd").new()
	_stage.audience = true
	_stage.custom_minimum_size = Vector2(WIDE, 228)
	v.add_child(_stage)
	_state = _text(v, "Small")
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_state.add_theme_font_size_override("font_size",19)
	_pact = _text(v, "Small")
	_pact.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ask = _text(v, "Strong")
	for k in ["yes", "no"] + OmgParley.WAYS:
		var b := OmgStyle.button("faith.talk.do." + k, func() -> void: Omg.actions.request("parley", {"what": k}))
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",16)
		v.add_child(row)
		row.add_child(b)
		b.custom_minimum_size = Vector2(322,57)
		skin.badge(b, SIGNS[k])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_gild(b)
		_picks[k] = b
		_notes[k] = _text(row, "Small")
		_notes[k].custom_minimum_size.x = 448.
		_notes[k].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_notes[k].add_theme_font_size_override("font_size",17)
	var bye := OmgStyle.button("faith.talk.bye", parley.close)
	bye.focus_mode = Control.FOCUS_NONE
	bye.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(bye)
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_bottom = -104.0
	parley.w.spoke.connect(_hear)
	skin.arrival(_box)
	_refresh()
	var d := parley.deal()
	_speak("faith.say.ask_%s.1" % d.ask.kind if not d.ask.is_empty() and d.ask.kind != "price" else "faith.say.talk.%s" % parley.mood())


func _text(into: Control, kind: String) -> Label:
	var l := OmgStyle.label("", kind)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDE
	into.add_child(l)
	return l


func _hear(key: String) -> void:
	_speak(key)


func _speak(key: String) -> void:
	_stage.speak(OmgLoc.t(key), preload("res://modules/hud/hud.gd").mood_of(key))


func _process(_delta: float) -> void:
	if not parley.open_():
		return parley.close()
	if Engine.get_process_frames()%6==0: _refresh()


func _refresh() -> void:
	var d := parley.deal()
	_stage.lighting(parley.mood())
	var lead := parley.lead()
	_state.text = OmgLoc.t("faith.talk.state", {"mood": OmgLoc.t("faith.mood." + parley.mood()), "lead": OmgLoc.t("faith.lead." + ("up" if lead > 0.15 else "down" if lead < -0.15 else "even"))})
	_pact.visible = parley.peace() > 0
	_pact.text = OmgLoc.t("faith.talk.pact", {"n": ceili(parley.peace() / float(Omg.SIM_HZ) / 60.0)})
	var asked: bool = not d.ask.is_empty()
	_ask.visible = asked
	if asked:
		_ask.text = OmgLoc.t("faith.ask." + d.ask.kind, {"n": int(d.ask.n), "stake": int(OmgParley.STAKE)})
	for k: String in _picks:
		var answer := k in ["yes", "no"]
		_picks[k].get_parent().visible = answer == asked
		_picks[k].visible = answer == asked
		var fault := parley.fault(k)
		_notes[k].visible = _picks[k].visible and (not answer or fault!="")
		_picks[k].disabled = fault != ""
		if _notes[k].visible:
			_notes[k].text = OmgLoc.t(fault if fault != "" else "faith.talk.about." + k, {"n": int(OmgParley.GIFT), "stake": int(OmgParley.STAKE)})
	# Umgebrochene Zeilen melden ihre Höhe erst nach dem ersten Bild; der Kasten schrumpft dann nach unten.
	if _box.size.y > _box.get_combined_minimum_size().y + 1.0:
		_box.offset_top = _box.offset_bottom


func _gild(b: Button) -> void:
	for which in ["normal","pressed","hover","disabled"]:
		var plate := StyleBoxFlat.new()
		plate.bg_color = {"normal":Color("352548"),"pressed":Color("6c4a8f"),"hover":Color("533367"),"disabled":Color("50495b")}[which]
		plate.border_color = Color("fbd079" if which!="disabled" else "aca3b6")
		plate.set_border_width_all(2)
		plate.set_corner_radius_all(9)
		plate.content_margin_left = 48.
		plate.content_margin_right = 13.
		b.add_theme_stylebox_override(which,plate)
		b.add_theme_color_override("font_"+which+"_color" if which!="normal" else "font_color",Color("fff0d9" if which!="disabled" else "cbc1d0"))
	var glyph: OmgGlyph = b.get_child(0)
	glyph.follow_ink = false
	glyph.tint = Color("ffd27c")
	glyph.position.x = 14.
