class_name OmgEpilogue
extends CanvasLayer
## Ende eines Kapitels: Die Anzeigen treten zurück, der Blick kreist um das Dorf, und die Insel erzählt,
## was aus ihr geworden ist. Danach geht es zum nächsten Kapitel, zurück auf die Insel oder zum Sternenpfad.
##
## Astra gestaltet Rahmen, Licht und Feier frei; `picked` und die Texte bleiben.

signal picked(what: String)             ## next, stay, path

const TURN := 0.035                     ## Umdrehung der Kamera je Sekunde, im Bogenmaß

var _root: Control
var _calm := false
var _age := 0.0
var _burst := 0.0
var _mood := 0.0
var _center := Vector3.ZERO
var _yaw := 0.0


func _init() -> void:
	layer = 26


func open(id: String, r: Dictionary) -> void:
	var camp := Omg.mod("campaign")
	_calm = Omg.config.get_value("access/reduced_motion")
	_mood = {"good": 1.0, "bad": -1.0}.get(r.end, 0.0)
	_center = Omg.mod("settlement").town(0).center
	_yaw = Omg.mod("camera").yaw
	Omg.mod("camera").fly(_center, 190.0, 0.01 if _calm else 5.0, _yaw, 0.36)
	if Omg.mod("alignment") != null and _mood != 0.0:
		Omg.mod("alignment").envision(_mood, 3.0)
	if Omg.mod("fx") != null:
		Omg.mod("fx").ui("gong", -5.0)
	_root = Control.new()
	_root.theme = OmgKit.sky()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var dim := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.02, 0.02, 0.09, 0.0))
	g.gradient.set_color(1, Color(0.02, 0.02, 0.09, 0.93))
	g.gradient.add_point(0.45, Color(0.02, 0.02, 0.09, 0.66))
	g.fill_from = Vector2(0, 0.36)
	g.fill_to = Vector2(0, 0.92)
	dim.texture = g
	dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)
	var v := OmgKit.box(true, 8)
	v.alignment = BoxContainer.ALIGNMENT_END
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -46.0
	_root.add_child(v)
	var seal := OmgKit.medal({"good": "sun", "bad": "horns"}.get(r.end, "star"), 84, OmgStarPath.tint(r.end))
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(seal)
	var key := "campaign.%s.end.%s" % [id, r.end]
	if r.how != "":
		key = "campaign.%s.end.%s.%s" % [id, "shared" if r.how == "good" else "alone", r.end]
	var n: int = camp.order.find(id) + 1
	for e: Array in [["campaign.end.head", "Caption", {"n": n}], ["campaign.%s.title" % id, "Huge", {}], ["", "", {}], [key, "Heading", {}], ["campaign.end.facts", "Small", r]]:
		if e[0] == "":
			OmgKit.thread(v, true)
			continue
		var l := OmgKit.text(v, e[0], e[1], e[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		l.custom_minimum_size.x = 980.0
	OmgKit.gap(v, 6.0)
	var foot := OmgKit.box(false, 22)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(foot)
	var wide := 280.0
	if Omg.authority:
		OmgKit.rune(foot, "campaign.end.path", picked.emit.bind("path"), wide)
	OmgKit.rune(foot, "campaign.end.stay", picked.emit.bind("stay"), wide)
	if Omg.authority and camp.after(id) != "":
		OmgKit.rune(foot, "campaign.end.next", picked.emit.bind("next"), wide)
	if not _calm:
		_root.modulate.a = 0.0
		create_tween().tween_property(_root, "modulate:a", 1.0, 1.6).set_delay(1.2)


func _unhandled_input(e: InputEvent) -> void:
	if _age > 1.5 and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		picked.emit("stay")


func _process(delta: float) -> void:
	_age += delta
	if _calm:
		return
	if _age > 5.2:
		_yaw += delta * TURN
		Omg.mod("camera").jump(_center, 190.0, _yaw, 0.36)
	_burst -= delta
	if _burst <= 0.0 and Omg.mod("fx") != null:
		# Gutes Ende: goldene Funken über den Dächern, schreckliches: Glut.
		_burst = randf_range(0.35, 0.9)
		var p := _center + Vector3(randf_range(-55, 55), 0, randf_range(-55, 55))
		p.y = Omg.mod("terrain").height(p.x, p.z) + randf_range(12.0, 30.0)
		Omg.mod("fx").burst("spark" if _mood < 0.0 else "magic", p, 3.0, Color("ff5a1c") if _mood < 0.0 else Color("ffd873") if _mood > 0.0 else Color("a9c8ff"))
