class_name OmgArrival
extends CanvasLayer
## Startsequenz einer neuen Einzelspielerwelt, gespielt in der echten Welt: Ein Dorf betet, ein Gott
## antwortet. Pip und Grimm erklären, woher seine Macht kommt, was Güte und was Schrecken aus der Welt
## machen, und geben ihm seinen Auftrag.
##
## Ein Klick oder eine Taste führt zum nächsten Bild, Esc überspringt alles. Die Sequenz verändert nichts
## an der Welt: Betende, Lichtsäule und die Ausblicke auf Himmel und Hölle sind nur zu sehen.

signal finished

const BAR := 0.105                      ## Höhe der Kinobalken, Anteil am Bild
const PRAY := 6.0                       ## Bewegung „beten“ in clips.json

## [Mindestdauer in Sekunden, Aufbau des Bildes]
var _scenes: Array = []
var _at := -1
var _t := 0.0
var _show := 0.0
var _leaving := false
var _calm := false
var _root: Control
var _bars: Array[ColorRect] = []
var _shade: ColorRect
var _who: Label
var _line: Label
var _sign: Control
var _omens := .0
var _beat := -1
var _petals: MultiMeshInstance3D
var _prism: ColorRect
var _title: Label
var _small: Label
var _hint: Label
var _card := 0.0                        ## Restzeit der großen Schrift
var _card_age := 0.0
var _stage: Node3D                      ## Schauspieler und Licht, die nur hier zu sehen sind
var _beam: MeshInstance3D
var _beam_mat: ShaderMaterial
var _beam_goal := 0.0
var _motes := 0.0
var _blocked := 0.0                      ## wie verstellt der zuletzt gesuchte Blick ist
var _follow := false                     ## die Kamera bleibt beim Tier
var _mood := 0.0                         ## Ausblick, dem das Licht gerade folgt
var _glory: DirectionalLight3D
var _village: Vector3
var _temple: Vector3
var _shrine: Vector3                    ## Vorplatz, auf dem sie beten
var _front: Vector3                     ## Blickrichtung des Tempels
var _small_place := false               ## kein Tempel, nur ein Schrein
var _pet: OmgCreature
var _vigil := true                      ## das Dorf betet und bekommt Antwort


func _init() -> void:
	layer = 18


func begin() -> void:
	_calm = Omg.config.get_value("access/reduced_motion")
	var town: Dictionary = Omg.mod("settlement").town(0)
	_village = town.center
	var build := Omg.mod("structures")
	var id: int = int(town.get("temple", -1))
	_temple = build.list[id].at.origin if build.list.has(id) else _village
	_front = build.list[id].at.basis.z if build.list.has(id) else Vector3.BACK
	_small_place = build.list.has(id) and build.list[id].kind == "shrine"
	for c in Omg.mod("life").list.values() if Omg.mod("life") != null else []:
		_pet = c
		break
	var a := Omg.mod("advisors")
	a.staged = true
	a.enabled = true
	a.said.connect(_caption)
	a.hushed.connect(_hush)
	Omg.loc.names.pet = _pet.name if _pet != null else ""
	_build()
	_cast()
	_scenes = _script()
	_next()


## Die Bilder der Reihe nach: [Mindestdauer in Sekunden, Aufbau]. Der Vorspann der Kampagne hat eigene.
func _script() -> Array:
	return [
		[6.5, _dawn], [6.5, _prayer], [5.0, _answer], [3.0, _advisors],
		[4.0, _power], [3.0, _creature], [5.0, _good], [5.0, _evil], [3.0, _choice], [6.5, _order]]


# ---------------------------------------------------------------- Bilder

func _dawn() -> void:
	_cam(_village, 560.0, 1.35, 0.24, 0.0)
	_cam(_village, 300.0, 0.85, 0.34, 9.0)
	_sound("gong", -12.0)
	_narrate("ascent.arrival.dawn")


func _prayer() -> void:
	var yaw := _open_side(_shrine, 22.0, _facing(0.45))
	_cam(_shrine, 32.0, yaw + 0.35, 0.36, 0.0)
	_cam(_shrine, 17.0, yaw, 0.24, 8.5)
	_narrate("ascent.arrival.prayer" + (".shrine" if _small_place else ""), {"n": Omg.mod("ascent").followers()})


func _answer() -> void:
	var yaw := _open_side(_shrine, 30.0, _facing(-0.35))
	_cam(_shrine, 24.0, yaw, 0.20, 0.0)
	_cam(_shrine, 58.0, yaw - 0.25, 0.32, 6.0)
	_beam_goal = 1.0
	_sound("bell", -3.0)
	_sound("sigil_belief", -8.0)
	if Omg.mod("camera") != null:
		Omg.mod("camera").shake(0.35)
	for c in _stage.get_children():
		if c is MultiMeshInstance3D and c!=_petals:
			c.multimesh.set_instance_custom_data(0, Color(9.0, 0.0, c.multimesh.get_instance_custom_data(0).b, 6.125))
	_headline("ascent.arrival.answer", "ascent.arrival.answer.small", 5.0)


func _advisors() -> void:
	_cam(_village, 74.0, _facing(-0.8), 0.42, 5.0)
	_talk([["good", "cheer", "ascent.arrival.meet.1"], ["bad", "cross", "ascent.arrival.meet.2"]])


func _power() -> void:
	_motes = 9.0
	_cam(_village, 46.0, _facing(-1.4), 0.36, 9.0)
	_talk([["good", "point", "ascent.arrival.power.1"], ["bad", "talk", "ascent.arrival.power.2"]])


func _creature() -> void:
	if _pet == null:
		return _next()
	var tall := 1.0
	for b in _pet.bulk():
		tall = maxf(tall, b[0].y - _pet.pos.y + b[1])
	var far := 4.0 + tall * 3.6
	var yaw := _open_side(_pet.pos, far, _pet.yaw + 0.55, tall * 0.5)
	# Steht es zwischen Häusern, schaut die Kamera von weiter oben hinein.
	var tilt := 0.17 if _blocked < 4.0 else 0.62
	_cam(_pet.pos, far * 1.15, yaw - 0.08, tilt + 0.06, 0.0)
	_cam(_pet.pos, far, yaw + 0.08, tilt, 6.0)
	_follow = true
	_talk([["good", "talk", "ascent.arrival.pet"]])


func _good() -> void:
	_cam(_village, 118.0, _facing(-0.35), 0.24, 0.0)
	_cam(_village, 88.0, _facing(0.15), 0.30, 10.0)
	_vision(1.0)
	_sound("sigil_bless", -7.0)
	var fx := Omg.mod("fx")
	if fx != null:
		for i in 7:
			var p := _village + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (6.0 + i * 4.0)
			fx.burst("heal", Omg.mod("terrain").on(p.x, p.z) + Vector3.UP * 1.5, 1.6, Color(1.0, 0.95, 0.6))
	_talk([["good", "cheer", "ascent.arrival.good.1"], ["good", "polish", "ascent.arrival.good.2"]])


func _evil() -> void:
	_cam(_village, 88.0, _facing(0.15), 0.30, 0.0)
	_cam(_village, 118.0, _facing(0.70), 0.22, 10.0)
	_vision(-1.0)
	_sound("thunder", -6.0)
	var m := Omg.mod("miracles")
	if m != null:
		var p := _village + Basis(Vector3.UP, _facing(0.4)) * Vector3(26.0, 0, -70.0)
		m.bolt(Omg.mod("terrain").on(p.x, p.z))
	_talk([["bad", "cheer", "ascent.arrival.evil.1"], ["bad", "torch", "ascent.arrival.evil.2"]])


func _choice() -> void:
	_vision(0.0)
	_cam(_village, 70.0, _facing(0.35), 0.40, 6.0)
	_talk([["good", "talk", "ascent.arrival.choice.1"], ["bad", "shrug", "ascent.arrival.choice.2"]])


func _order() -> void:
	_beam_goal = 0.0
	_cam(_village, 85.0, 0.35, -1.0, 5.0)
	_sound("sigil_cheer", -7.0)
	var up := Omg.mod("ascent")
	_headline("ascent.arrival.order", "ascent.arrival.order.small", 6.5, {"n": up.followers()})
	if up.on():
		var goal: Dictionary = up.view()[0]
		_small.text += " " + OmgLoc.t(goal.text, goal.args)


# ---------------------------------------------------------------- Mittel

## Erst springen, dann gleiten: `seconds` 0 setzt den Anfang einer Einstellung.
func _cam(at: Vector3, far: float, yaw: float, tilt: float, seconds: float) -> void:
	var cam := Omg.mod("camera")
	# Unbekanntes Land liegt unter Wolken: Dort darf die Kamera nicht hineingeraten.
	var fog := Omg.mod("discovery")
	for i in 16 if fog != null and tilt >= 0.0 else 0:
		var p := at + Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt)) * far
		if fog.knows(p) or p.y > Omg.mod("terrain").height(p.x, p.z) + 55.0:
			break
		far *= 0.93
		tilt = minf(tilt + 0.02, 0.8)
	if seconds <= 0.0:
		cam.jump(at, far, yaw, tilt)
	else:
		cam.fly(at, far, seconds, yaw, tilt)


## Blickrichtung vom Vorplatz auf den Tempel, um `turn` gedreht.
func _facing(turn: float) -> float:
	return atan2(_front.x, _front.z) + turn


## Die Seite, von der aus nichts im Bild steht, so nah wie möglich an der gewünschten.
func _open_side(at: Vector3, far: float, want: float, wide := 2.0) -> float:
	var build := Omg.mod("structures")
	var flora := Omg.mod("flora")
	var ground := Omg.mod("terrain")
	var space: PhysicsDirectSpaceState3D = Omg.mod("camera").node.get_world_3d().direct_space_state
	var best := want
	var least := INF
	for i in 16:
		var yaw := want + ceilf(i * 0.5) * (1.0 if i % 2 == 1 else -1.0) * PI / 8.0
		var bad := absf(angle_difference(yaw, want)) * 0.5
		for k in 7:
			var p := at + Vector3(sin(yaw), 0, cos(yaw)) * far * (0.25 + 0.15 * k)
			# Büsche stören nicht, Baumkronen schon, und je näher an der Kamera, desto mehr.
			for id in flora.around(p, 5.5) if flora != null else []:
				if flora.props(id).has("wood"):
					bad += 0.6 + 0.5 * k
			for id in build.near(p, 0.5):
				bad += 3.0
			bad += maxf(ground.height(p.x, p.z) - at.y - far * 0.06 * k, 0.0) * 2.0
		if space != null:
			var eye: Vector3 = ground.on(at.x + sin(yaw) * far, at.z + cos(yaw) * far)
			eye.y = maxf(eye.y + 2.0, at.y + far * 0.22)
			for up in [1.0, 3.0]:
				for off in [-wide, 0.0, wide]:
					var ray := PhysicsRayQueryParameters3D.create(eye, at + Vector3(cos(yaw) * off, up, -sin(yaw) * off))
					var hit := space.intersect_ray(ray)
					if not hit.is_empty() and hit.position.distance_to(eye) < far * 0.75:
						bad += 5.0
		if bad < least:
			least = bad
			best = yaw
	_blocked = least
	return best


## Ausblick auf ein Wesen (1 himmlisch, -1 höllisch, 0 wie es ist), samt Licht dazu.
func _vision(side: float) -> void:
	_mood = side
	var a := Omg.mod("alignment")
	if a != null:
		a.envision(side, 0.5 if _calm else 2.2)


func _talk(what: Array) -> void:
	Omg.mod("advisors").tell(what, true)


func _sound(kind: String, gain: float) -> void:
	if Omg.mod("fx") != null:
		Omg.mod("fx").ui(kind, gain)


func _narrate(key: String, args := {}) -> void:
	_who.text = ""
	_line.text = OmgLoc.t(key, args)


func _caption(who: String, text: String, _seconds: float) -> void:
	_who.text = OmgLoc.t("advisors." + who)
	_who.add_theme_color_override("font_color", Color("ffd98a") if who == "good" else Color("ff8d5e"))
	_line.text = text


func _hush() -> void:
	_who.text = ""
	_line.text = ""


func _headline(key: String, small: String, seconds: float, args := {}) -> void:
	_hush()
	_title.text = OmgLoc.t(key, args)
	_small.text = OmgLoc.t(small, args)
	_card = seconds
	_card_age = 0.0


# ---------------------------------------------------------------- Ablauf

func _next() -> void:
	if _leaving:
		return
	Omg.mod("advisors").clear()
	_hush()
	_card = 0.0
	_follow = false
	_at += 1
	_t = 0.0
	if _at >= _scenes.size():
		return _finish(false)
	_scenes[_at][1].call()


func _finish(skipped: bool) -> void:
	if _leaving:
		return
	_leaving = true
	Omg.mod("advisors").clear()
	_hush()
	_card = 0.0
	_beam_goal = 0.0
	if Omg.mod("alignment") != null:
		if skipped:
			Omg.mod("alignment").wake_up()
		else:
			Omg.mod("alignment").envision(0.0, 2.2)
	if skipped:
		Omg.mod("camera").fly(_village, 85.0, 1.2, 0.35)
	finished.emit()


func _exit_tree() -> void:
	preload("res://modules/structures/joinery.gd").vision(.0)
	var a := Omg.mod("advisors")
	if a != null:
		a.staged = false
		if a.said.is_connected(_caption):
			a.said.disconnect(_caption)
			a.hushed.disconnect(_hush)
	if Omg.mod("alignment") != null and not Omg.world.is_empty():
		Omg.mod("alignment").wake_up()
	if is_instance_valid(_stage):
		_stage.queue_free()


func _input(e: InputEvent) -> void:
	if _leaving or not (e is InputEventKey and not e.echo or e is InputEventMouseButton or e is InputEventJoypadButton) or not e.is_pressed():
		return
	if e is InputEventKey and e.keycode >= KEY_F1 and e.keycode <= KEY_F12 or e is InputEventMouseButton and e.button_index > MOUSE_BUTTON_MIDDLE:
		return
	get_viewport().set_input_as_handled()
	if e.is_action_pressed("ui_cancel"):
		_finish(true)
	elif _t > 0.35:                          # ein Doppelklick soll nicht zwei Bilder verschlucken
		_next()


func _process(delta: float) -> void:
	_t += delta
	_show = move_toward(_show, 0.0 if _leaving else 1.0, delta * (1.1 if _leaving else 0.9))
	var high := _root.size.y * BAR * smoothstep(0.0, 1.0, _show)
	_bars[0].size = Vector2(_root.size.x, high)
	_bars[1].size = Vector2(_root.size.x, high)
	_bars[1].position.y = _root.size.y - high
	_place(delta)
	_glow(delta)
	var cam := Omg.mod("camera")
	if _follow and not cam._flight.is_empty() and is_instance_valid(_pet):
		cam._flight.to[0] = _pet.pos
		cam._flight.from[0] = cam._flight.from[0].lerp(_pet.pos, minf(delta * 2.0, 1.0))
	if _leaving:
		if _show <= 0.0:
			queue_free()
		return
	if _t >= float(_scenes[_at][0]) and not Omg.mod("advisors").talking():
		_next()


func _place(delta: float) -> void:
	var view := _root.size
	var unit := clampf(view.y / 720.0, 0.75, 1.8)
	_line.add_theme_font_size_override("font_size", int(25 * unit))
	_who.add_theme_font_size_override("font_size", int(19 * unit))
	var wide := minf(view.x * 0.60, 900.0 * unit)
	_line.size = Vector2(wide, 0)
	_line.position = Vector2((view.x - wide) * 0.5, view.y * (1.0 - BAR) - _line.get_combined_minimum_size().y - 14.0 * unit)
	_who.size = Vector2(wide, 0)
	_who.position = Vector2(_line.position.x, _line.position.y - 28.0 * unit)
	var full := smoothstep(0.0, 1.0, _show)
	_line.modulate.a = full
	_who.modulate.a = full
	_shade.visible = _line.text != "" or _card > 0.0
	_shade.modulate.a = move_toward(_shade.modulate.a, full, delta * 2.0)
	_shade.position = Vector2(0, view.y * 0.62)
	_shade.size = Vector2(view.x, view.y * 0.38)
	_hint.add_theme_font_size_override("font_size", int(15 * unit))
	_hint.reset_size()
	_hint.position = Vector2(view.x - _hint.size.x - 24.0, view.y - view.y * BAR * 0.5 - _hint.size.y * 0.5)
	_hint.modulate.a = full * 0.8
	_card = maxf(_card - delta, 0.0)
	_card_age += delta
	var a := smoothstep(0.0, 0.8, _card_age) * smoothstep(0.0, 0.7, _card) if not _leaving else 0.0
	_title.add_theme_font_size_override("font_size", int(58 * unit))
	_small.add_theme_font_size_override("font_size", int(24 * unit))
	for l: Label in [_title, _small]:
		l.modulate.a = a
		l.size = Vector2(view.x * 0.84, 0)
		l.position.x = view.x * 0.08
	_title.position.y = view.y * 0.34 + (0.0 if _calm else 16.0 * (1.0 - smoothstep(0.0, 1.1, _card_age)))
	_sign.modulate.a=a
	_sign.size=view
	_sign.position.y=_title.position.y+_title.get_combined_minimum_size().y
	_small.position.y=_sign.position.y+18.*unit


## Lichtsäule über dem Tempel und Funken, die von den Menschen zum Himmel steigen.
func _glow(delta: float) -> void:
	if not is_instance_valid(_beam):
		return
	# Im Guten bricht warmes Licht von oben durch, im Bösen glüht es flach und rot über den Boden.
	var goal := {1.0: 1.1, -1.0: 0.7}.get(signf(_mood), 0.0) as float
	_glory.light_energy = move_toward(_glory.light_energy, 0.0 if _leaving else goal, delta * 0.8)
	_glory.visible = _glory.light_energy > 0.01
	if _mood != 0.0:
		_glory.light_color = Color(1.0, 0.90, 0.66) if _mood > 0.0 else Color(1.0, 0.24, 0.10)
		_glory.rotation = Vector3(-1.05 if _mood > 0.0 else -0.30, _facing(2.4), 0)
	var now := move_toward(float(_beam.get_meta("power", 0.0)), _beam_goal, delta * 0.8)
	_beam.set_meta("power", now)
	_beam.visible = now > 0.01
	_beam_mat.set_shader_parameter("tint", Color(1.0, 0.86, 0.52) * now)
	var next := move_toward(_omens,.0 if _leaving else _mood,delta*(2. if _calm else .88))
	if next!=_omens:
		_omens=next
		preload("res://modules/structures/joinery.gd").vision(_omens)
		_prism.material.set_shader_parameter("strength",maxf(.0,_omens))
		_petals.visible=absf(_omens)>.05
		_petals.material_override.set_shader_parameter("promise",_omens)
	if _petals.visible and not _calm:
		_petals.material_override.set_shader_parameter("clock",_t)
	if _at<=2 and _vigil:
		var answer := smoothstep(.0,.72,_t) if _at==2 else .0
		var knee := (1.-smoothstep(.96,2.58,_t)) if _at==2 else (smoothstep(.0,1.36,_t) if _at==1 else .0)
		if _calm: knee=1. if _at==1 else .0
		for c in _stage.get_children():
			if c is MultiMeshInstance3D and c!=_petals: c.set_instance_shader_parameter("vigil",Vector2(knee,answer))
	elif not _stage.has_meta("risen"):
		for c in _stage.get_children():
			if c is MultiMeshInstance3D and c!=_petals: c.set_instance_shader_parameter("vigil",Vector2.ZERO)
		_stage.set_meta("risen",true)
	var index := floori(_t*3.)
	if not _calm and index!=_beat and Omg.mod("fx"):
		_beat=index
		if _at==2 and _t<3. and _vigil:
			Omg.mod("fx").burst("magic",_shrine+Vector3(sin(index)*2.,.41,cos(index)*2.),1.24,Color("ffca4d"))
		elif absf(_omens)>.13:
			var p:=_village+Vector3(sin(index*2.39),0,cos(index*2.39))*(7.+index%8*3.)
			p.y=Omg.mod("terrain").height(p.x,p.z)+1.
			var tint:=Color.from_hsv(fposmod(index*.127,1.),.52,1.) if _omens>.0 else Color("ff570e")
			Omg.mod("fx").burst("heal" if _omens>.0 else "spark",p,1.92,tint)
	if _motes <= 0.0 or Omg.mod("fx") == null:
		return
	var before := int(_motes * 5.0)
	_motes -= delta
	if int(_motes * 5.0) != before:
		var people: Object = Omg.mod("settlement").people
		var ids: PackedInt32Array = people.ids()
		if ids.size() > 0:
			var p: Dictionary = Omg.mod("settlement").person(ids[randi() % ids.size()])
			if not p.is_empty() and p.town == 0:
				Omg.mod("fx").burst("magic", p.pos + Vector3.UP * 1.8, 0.9, Color(1.0, 0.82, 0.4))


# ---------------------------------------------------------------- Aufbau

func _build() -> void:
	_root = Control.new()
	_root.theme = OmgStyle.get_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_prism=ColorRect.new()
	_prism.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_prism.material=ShaderMaterial.new()
	_prism.material.shader=preload("res://shaders/prism.gdshader")
	_root.add_child(_prism)
	_shade = ColorRect.new()
	_shade.modulate.a = 0.0
	var ramp := ShaderMaterial.new()
	ramp.shader = preload("res://modules/ascent/shade.gdshader")
	_shade.material = ramp
	_root.add_child(_shade)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color("05060c")
		_root.add_child(b)
		_bars.append(b)
	for c in _root.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign = preload("res://modules/ascent/answer.gd").new()
	_sign.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_root.add_child(_sign)
	_title = _text("Title", Color("ffe9ab"), 9)
	_title.add_theme_font_override("font",preload("res://assets/fonts/Inter-schwer.ttf"))
	_title.add_theme_color_override("font_shadow_color",Color("521f0c"))
	_title.add_theme_constant_override("shadow_offset_y",5)
	_small = _text("Strong", Color("ffffff"), 8)
	_who = _text("Strong", Color("ffd98a"), 7)
	_line = _text("", Color("ffffff"), 8)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _text("Small", Color("d9d4e6"), 4)
	_hint.text = OmgLoc.t("ascent.arrival.hint")


func _text(kind: String, tint: Color, edge: int) -> Label:
	var l := OmgStyle.label("", kind)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", tint)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.06, 0.85))
	l.add_theme_constant_override("outline_size", edge)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	return l


## Betende auf dem Vorplatz und das Licht, das ihnen antwortet.
func _cast() -> void:
	_stage = Node3D.new()
	Omg.mod("camera").add_child(_stage)
	var ground := Omg.mod("terrain")
	var d := Vector3(_front.x, 0.0, _front.z).normalized()
	var away := 8.5 if _small_place else 13.0
	_shrine = ground.on(_temple.x + d.x * away, _temple.z + d.z * away)
	var side := d.cross(Vector3.UP)
	var town := Omg.mod("settlement")
	var mist := is_mist(town.towns)
	for i in 15:
		var row := i / 5
		var p: Vector3 = _shrine + d * (row * 1.9 - 1.0 + 0.35 * sin(i * 3.1)) + side * ((i % 5 - 2) * 1.75 + 0.4 * sin(i * 5.7))
		if ground.is_wet(p.x, p.z):
			continue
		var man := OmgCrowd.single([0, 1, 0, 1, 2][i % 5], Color(PRAY, 0.0, fposmod(i * 0.37, 1.0), 6.0))
		if mist: OmgCrowd.outfit_mist(man)
		_stage.add_child(man)
		man.global_position = Vector3(p.x, town.people.height(p.x, p.z), p.z)
		man.look_at(Vector3(_temple.x, man.global_position.y, _temple.z), Vector3.UP, true)
	_petals=MultiMeshInstance3D.new()
	_petals.multimesh=MultiMesh.new()
	_petals.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	_petals.multimesh.mesh=QuadMesh.new()
	_petals.multimesh.instance_count=360
	_petals.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_petals.material_override=ShaderMaterial.new()
	_petals.material_override.shader=preload("res://shaders/arrival_petals.gdshader")
	_petals.hide()
	_stage.add_child(_petals)
	var scatter:=RandomNumberGenerator.new()
	scatter.seed=638032
	for i in 360:
		var az:=scatter.randf_range(.0,TAU)
		var point:=_village+Vector3(sin(az),0,cos(az))*sqrt(scatter.randf_range(42.,2460.))
		_petals.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,point))
	_glory = DirectionalLight3D.new()
	_glory.light_energy = 0.0
	_glory.shadow_enabled = false
	_glory.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_stage.add_child(_glory)
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 7.0
	c.bottom_radius = 4.0
	c.height = 260.0
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 32
	_beam.mesh = c
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = preload("res://modules/quests/beam.gdshader")
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	_stage.add_child(_beam)
	_beam.global_position = _temple + Vector3.UP * 130.0


## Gehört das Dorf des Spielers dem Nebelvolk? Dann knien am Schrein Leute in Wolltracht.
static func is_mist(towns: Array) -> bool:
	for t: Dictionary in towns:
		if t.god == 0:
			return t.get("folk", "vale") == "mist"
	return false
