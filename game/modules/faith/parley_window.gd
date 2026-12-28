extends CanvasLayer
## Gespräch mit Grollmar: oben seine Büste mit dem letzten Satz, darunter Stand der Dinge und Antworten.

const WIDE := 520.0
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
	v.add_theme_constant_override("separation", 5)
	v.custom_minimum_size.x = WIDE
	_box.add_child(v)
	_stage = preload("res://modules/hud/grollmar.gd").new()
	_stage.custom_minimum_size = Vector2(WIDE, 150)
	v.add_child(_stage)
	_state = _text(v, "Small")
	_pact = _text(v, "Small")
	_ask = _text(v, "Strong")
	for k in ["yes", "no"] + OmgParley.WAYS:
		var b := OmgStyle.button("faith.talk.do." + k, func() -> void: Omg.actions.request("parley", {"what": k}))
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(b)
		skin.badge(b, SIGNS[k])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_picks[k] = b
		_notes[k] = _text(v, "Small")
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
	_stage._life = maxf(_stage._life, 0.02)      # bleibt stehen, solange das Gespräch dauert
	_refresh()


func _refresh() -> void:
	var d := parley.deal()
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
		_picks[k].visible = answer == asked
		_notes[k].visible = _picks[k].visible and not answer
		var fault := parley.fault(k)
		_picks[k].disabled = fault != ""
		if not answer:
			_notes[k].text = "    " + OmgLoc.t(fault if fault != "" else "faith.talk.about." + k, {"n": int(OmgParley.GIFT), "stake": int(OmgParley.STAKE)})
	# Umgebrochene Zeilen melden ihre Höhe erst nach dem ersten Bild; der Kasten schrumpft dann nach unten.
	if _box.size.y > _box.get_combined_minimum_size().y + 1.0:
		_box.offset_top = _box.offset_bottom
