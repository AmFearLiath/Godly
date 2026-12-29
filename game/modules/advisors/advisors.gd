extends OmgModule
## Die beiden Berater: fliegen herbei, wenn es etwas zu sagen gibt, führen neue Götter
## Schritt für Schritt ein und kommentieren Taten, ohne sich dauernd zu wiederholen.

## Text beginnt; `who` ist good oder bad, `anchor` liefert den Bildpunkt des Sprechers.
signal said(who: String, text: String, seconds: float)
signal hushed
signal guided                           ## die Einführung ist vorbei

const GUIDE := ["welcome", "move", "tree", "stroke", "miracle", "path", "free"]
const REST := {"gift": 45.0, "throw": 25.0, "ruin": 30.0, "heal": 50.0, "fireball": 40.0, "forest": 60.0, "lightning": 45.0, "rain": 60.0, "food": 60.0, "creature_good": 90.0, "creature_bad": 40.0, "birth": 200.0, "legend": 160.0, "divine": 900.0, "infernal": 900.0, "idle": 150.0, "hungry": 120.0, "hungry_early": 120.0, "lean_good": 900.0, "lean_bad": 900.0, "bare": 240.0, "wolves": 300.0, "body_fat": 400.0, "body_thin": 300.0, "body_strong": 600.0, "diet_good": 600.0, "diet_mid": 600.0, "diet_bad": 600.0, "spring": 900.0, "summer": 900.0, "autumn": 900.0, "winter": 900.0, "fire": 60.0, "mend_hint": 9000.0, "mended_own": 90.0, "mended_gift": 120.0, "mishap_true": 150.0, "mishap_taken": 150.0}

## Anlässe, die ein laufendes Gespräch unterbrechen dürfen.
const URGENT := ["story", "throw", "ruin", "fire", "fireball", "lightning", "creature_bad", "hungry", "hungry_early", "bare", "wolves", "body_thin", "spent", "farewell"]

var lines: Dictionary = {}
var figures: Dictionary = {}
var guide := -1                         ## laufender Schritt der Einführung, -1 = aus
var enabled := false
var _waited := 0.0                       ## so lange steht der jetzige Einführungsschritt schon offen
var staged := false                     ## in der Startsequenz sagen sie nur, was dort im Buch steht
var _queue: Array = []                  ## [who, Geste, Schlüssel]
var _left := 0.0
var _show := 0.0
var _last: Dictionary = {}
var _heard: Dictionary = {}
var _time := 0.0
var _quiet := 0.0
var _topic := ""
var _seen := Vector3.ZERO
var _light: OmniLight3D


func setup() -> void:
	use_content("lines", func(d: Dictionary) -> void: lines = d)
	# Mit dem Beraterwerkzeug geänderte Dialoge gelten vor den mitgelieferten.
	var own := Omg.data_dir().path_join("advisors.json")
	if FileAccess.file_exists(own):
		var d = JSON.parse_string(FileAccess.get_file_as_string(own))
		if d is Dictionary and d.has("lines"):
			lines.merge(d.lines, true)
			for lang in d.texts:
				if Omg.loc.tables.has(lang):
					Omg.loc.tables[lang].merge(d.texts[lang], true)
	Omg.config.define("game/advisors", true, {"group": "game", "label": "advisors.option.chatter"})


func start() -> void:
	guided.connect(_story)
	var ev := Omg.events
	var on := func(event: String, fn: Callable) -> void:
		if ev.schemas.has(event):
			ev.on(event, fn)
	on.call("gift", func(e: Dictionary) -> void:
		_step("tree")
		remark("gift"))
	on.call("hand_throw", func(e: Dictionary) -> void:
		if e.type == "person":
			remark("throw"))
	on.call("ruin", func(e: Dictionary) -> void: if e.count > 2: remark("ruin"))
	on.call("mended", func(e: Dictionary) -> void: if e.whole and e.count > 8: remark("mended_own" if e.own else "mended_gift"))
	on.call("miracle", func(e: Dictionary) -> void:
		if e.god != 0:
			return
		_step("miracle")
		remark(e.kind))
	on.call("path_opened", func(_e: Dictionary) -> void: _step("path"))
	on.call("ascended", func(_e: Dictionary) -> void: _last["idle"] = _time)
	on.call("stroke", func(_e: Dictionary) -> void: _step("stroke"))
	on.call("deed", func(e: Dictionary) -> void:
		if e.kind in ["creature_good", "creature_bad"] and (e.kind == "creature_good" or e.valence < -0.5):
			remark(e.kind))
	on.call("person_born", func(_e: Dictionary) -> void: remark("birth"))
	on.call("legend", func(_e: Dictionary) -> void: remark("legend"))
	on.call("fire", func(_e: Dictionary) -> void: remark("fire"))
	on.call("alignment", func(e: Dictionary) -> void:
		var being := Omg.mod("alignment")
		if being.side() > 0.12 and not _heard.has("lean_good.1"):
			remark("lean_good")
		elif being.side() < -0.12 and not _heard.has("lean_bad.1"):
			remark("lean_bad")
		elif e.divine > 0.7:
			remark("divine")
		elif e.infernal > 0.7:
			remark("infernal"))


func world_begin(_p: Dictionary) -> void:
	_last = {"birth": 0.0}
	var cam: Camera3D = Omg.mod("camera").node
	for w in [["good", "engel"], ["bad", "kobold"]]:
		var f := OmgAdvisor.make(w[1], 14)
		# Die Weltsonne ist wesentlich heller als das Licht der Titelbühne.
		if w[0]=="good":
			f.body.view.set_instance_shader_parameter("coat",Color(.651,.659,.698))
			f.body.view.set_instance_shader_parameter("belly",Color(.732,.718,.712))
			f.body.view.set_instance_shader_parameter("stripe",Color(.841,.775,.646))
			f.body.view.get_surface_override_material(5).set_shader_parameter("tint",Color(.78,.764,.725))
		f.visible = false
		f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		cam.add_child(f)
		f.body.view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		figures[w[0]] = f
	_light = OmniLight3D.new()
	_light.light_energy = 0.0
	_light.light_specular = 0.2
	cam.add_child(_light)


func world_end() -> void:
	figures.clear()
	_queue.clear()
	_last = {"birth": 0.0}                  # die ersten Geburten kommentieren sie nicht
	_time = 0.0
	enabled = false
	staged = false
	guide = -1
	_show = 0.0


## Startet die Einführung für neue Götter. Wer die Startsequenz gesehen hat, ist schon begrüßt.
func begin_guide(greeted := false) -> void:
	guide = 0
	_seen = Omg.mod("camera").focus
	if not greeted:
		say("welcome", true)
	guide = 1
	say("move", greeted)


## Beginnt die Aufgaben, falls diese Welt welche hat und sie noch ruhen.
func _story() -> void:
	var q := Omg.mod("quests")
	if q != null and not q.go and Omg.world.get("story", false) and Omg.actions.table.has("story_go"):
		Omg.actions.request("story_go")


## Nach dem Laden: Eine unterbrochene Einführung geht weiter, und keine Welt bleibt ohne ihre Aufgaben.
func resume() -> void:
	if guide >= 0:
		_seen = Omg.mod("camera").focus
		say(GUIDE[guide])
	else:
		_story()


## Ein Einführungsschritt ist geschafft; der nächste folgt.
func _step(done: String) -> void:
	if guide < 0 or GUIDE[guide] != done:
		return
	guide += 1
	_waited = 0.0
	if GUIDE[guide] == "path" and not (Omg.mod("ascent") != null and Omg.mod("ascent").on()):
		guide += 1
	say(GUIDE[guide])
	if guide >= GUIDE.size() - 1:
		guide = -1
		guided.emit()


## Hat dieses Thema in dieser Welt schon jemand angesprochen?
func heard(topic: String) -> bool:
	return _heard.has(topic + ".1")


## Können die Berater jetzt gleich etwas sagen?
func at_ease() -> bool:
	return enabled and not staged and guide < 0 and not talking() and Omg.config.get_value("game/advisors", true)


## Kommentar zu einem Anlass, mit Ruhezeit je Anlass. Während der Einführung schweigen sie dazu.
func remark(topic: String) -> void:
	if not enabled or staged or guide >= 0 or not Omg.config.get_value("game/advisors", true):
		return
	if (_queue.size() > 0 or _left > 0.0) and (not topic in URGENT or _topic in URGENT):
		return
	if _time - float(_last.get(topic, -9999.0)) < float(REST.get(topic, 60.0)):
		return
	var i := 1
	var keys: Array[String] = []
	while lines.has("%s.%d" % [topic, i]):
		keys.append("%s.%d" % [topic, i])
		i += 1
	if keys.is_empty():
		return
	keys.sort_custom(func(a: String, b: String) -> bool: return int(_heard.get(a, 0)) < int(_heard.get(b, 0)))
	_last[topic] = _time
	_topic = topic
	say(keys[0], topic in URGENT)


func say(key: String, at_once := false) -> void:
	if at_once:
		_queue.clear()
		_left = 0.0
	_heard[key] = int(_heard.get(key, 0)) + 1
	for i in lines[key].size():
		_queue.append([lines[key][i][0], lines[key][i][1], "advisors.say.%s.%d" % [key, i + 1]])


## Gespräch aus der Geschichte: [[wer, Geste, Textschlüssel], ...]. Verdrängt Geplauder.
## Während der Startsequenz kommt nur sie selbst zu Wort (`scripted`).
func tell(what: Array, scripted := false) -> void:
	if staged and not scripted:
		return
	if _topic != "story":
		_queue.clear()
	_topic = "story"
	_queue.append_array(what)


func skip() -> void:
	_left = 0.0


## Reden sie gerade oder steht noch etwas an?
func talking() -> bool:
	return _left > 0.0 or not _queue.is_empty()


## Bricht jedes Gespräch ab.
func clear() -> void:
	_queue.clear()
	_topic = ""
	if _left > 0.0:
		_left = 0.0
		hushed.emit()


## Bildpunkt über dem Kopf eines Beraters.
func anchor(who: String) -> Vector2:
	var cam: Camera3D = Omg.mod("camera").node
	return cam.unproject_position(figures[who].global_transform * Vector3(0, 2.05, 0))


func _process(delta: float) -> void:
	if figures.is_empty() or not enabled:
		for f in figures.values():
			f.visible = false
		return
	_time += delta
	_quiet += delta
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_topic = _topic if _queue.size() > 0 else ""
			hushed.emit()
	elif _queue.size() > 0:
		var q: Array = _queue.pop_front()
		var text: String = Omg.loc.text(q[2])
		_left = clampf(1.6 + text.length() * 0.055, 2.4, 9.0)
		_quiet = 0.0
		figures[q[0]].play(q[1], _left * 0.85)
		figures[q[0]].say(_left * 0.7)
		var other: OmgAdvisor = figures["bad" if q[0] == "good" else "good"]
		if other.gesture == "idle":
			other.look_at_ = figures[q[0]].global_position
		said.emit(q[0], text, _left)
		var fx := Omg.mod("fx")
		if fx != null:
			fx.ui("whoosh" if _show < 0.1 else "page", -16.0)
	# Wer einen Schritt auslässt, soll nicht ewig ohne Aufgaben und Kommentare bleiben.
	if guide > 0 and not talking():
		_waited += delta
		if _waited > (30.0 if GUIDE[guide] == "path" else 100.0):
			_step(GUIDE[guide])
	if guide == 1 and Omg.mod("camera").focus.distance_to(_seen) > 14.0:
		_step("move")
	if _quiet > 140.0:
		_quiet = 0.0
		remark("idle")
	if int(_time) % 20 == 0 and Omg.mod("settlement") != null:
		var s: PackedFloat32Array = Omg.mod("settlement").people.stock(0)
		if s.size() > 0 and s[0] < Omg.mod("settlement").people.count() * 0.7:
			var up := Omg.mod("ascent")
			remark("hungry_early" if up != null and up.needs("food") > 0 else "hungry")
			if Omg.mod("quests") != null:
				Omg.mod("quests").show_food()
	_place(delta)


## Hält beide an festen Bildstellen, egal wie weit die Kamera zoomt.
func _place(delta: float) -> void:
	var cam: Camera3D = Omg.mod("camera").node
	_show = move_toward(_show, 1.0 if _left > 0.0 or _queue.size() > 0 else 0.0, delta * (2.2 if _left > 0.0 else 0.8))
	var s := smoothstep(0.0, 1.0, _show)
	var d := maxf(cam.near * 2.6, 0.7)
	var high := d * tan(deg_to_rad(cam.fov * 0.5))
	var wide := high * get_viewport().get_visible_rect().size.aspect()
	var size := high * 0.235
	for w in [["good", -1.0], ["bad", 1.0]]:
		var f: OmgAdvisor = figures[w[0]]
		f.visible = s > 0.01
		f.scale = Vector3.ONE * size
		f.position = Vector3(w[1] * lerpf(wide * 1.35, wide * 0.80, s), high * lerpf(0.9, -0.74, s), -d)
		f.rotation = Vector3(0, PI - w[1] * 0.42, w[1] * (1.0 - s) * 0.5)
		f.look_at_ = cam.global_position if _left > 0.0 and f.speaking > 0.0 else f.look_at_
	_light.position = Vector3(0, high * 1.4, d * 0.3)
	_light.omni_range = d * 4.0
	_light.light_energy = s * 0.55 * d


func save_state() -> Dictionary:
	return {"guide": guide, "heard": _heard}


func load_state(s: Dictionary) -> void:
	guide = s.guide
	_heard = s.heard
	_queue.clear()
