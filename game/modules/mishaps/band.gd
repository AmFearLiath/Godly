extends CanvasLayer
## Band unten in der Mitte: erzählt den Vorfall, neben dem man gerade steht. Es fragt nichts und
## fängt keine Klicks; wer weiterfliegt, sieht es nicht mehr.

const WIDE := 680.0
const NEAR := 62.0                      ## so nah muss der Blick am Schauplatz sein
const HIGH := 95.0

var mishaps: OmgMishaps
var _box: PanelContainer
var _title: Label
var _what: Label
var _so: Label
var _foot: Label
var _told := ""                         ## was gerade dasteht: "nummer:stand"
var _alpha := 0.0


func _ready() -> void:
	layer = 6
	var skin := preload("res://modules/hud/ornament.gd")
	_box = PanelContainer.new()
	_box.theme = skin.skin()
	_box.theme_type_variation = "Card"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.visible = false
	add_child(_box)
	_box.add_to_group("omg_skin")
	skin.inlay(_box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.custom_minimum_size.x = WIDE
	v.add_theme_constant_override("separation", 5)
	_box.add_child(v)
	_title = _row(v, "Title")
	_what = _row(v, "")
	_so = _row(v, "")
	_foot = _row(v, "Small")
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_bottom = -104.0
	Omg.loc.language_changed.connect(_forget)


func _exit_tree() -> void:
	Omg.loc.language_changed.disconnect(_forget)


func _forget() -> void:
	_told = ""


func _row(into: Control, kind: String) -> Label:
	var l := OmgStyle.label("", kind)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(l)
	return l


func _process(delta: float) -> void:
	var on := _near()
	_alpha = move_toward(_alpha, 1.0 if on else 0.0, delta * 3.0)
	_box.visible = _alpha > 0.0
	_box.modulate.a = _alpha
	if not on:
		return
	var a: Dictionary = mishaps.now.args
	var key := "%d:%s" % [mishaps.now.no, mishaps.now.step]
	if key == _told:
		return
	_told = key
	_title.text = mishaps.line(a, "title")
	var over: bool = a.end != "start"
	_what.text = "" if over else mishaps.line(a, "deed")
	_so.text = mishaps.line(a, a.end)
	_foot.text = mishaps.gain(a) if over else OmgLoc.t("mishaps.hint", mishaps.words(a))
	_what.visible = not over
	_foot.visible = _foot.text != ""
	_box.reset_size()
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_box.offset_bottom = -104.0


## Steht man gerade daneben, und hat niemand anders das Wort?
func _near() -> bool:
	if mishaps.now.is_empty():
		return false
	var cam := Omg.mod("camera")
	var hud := Omg.mod("hud")
	var tales := Omg.mod("tales")
	if cam == null or not cam.enabled or cam.dist > HIGH or hud == null or hud.root == null or not hud.root.visible or tales != null and tales._window != null:
		return false
	return Vector2(cam.focus.x - mishaps.now.pos.x, cam.focus.z - mishaps.now.pos.z).length() < NEAR
