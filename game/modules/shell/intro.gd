class_name OmgIntro
extends Node
## Das Intro: Streit um die schönere Hälfte, heimliches Zündeln, ein Fingerschnipsen.
## Alle Einträge stehen in einer Liste, damit Texte und Zeiten leicht zu ändern sind.

signal finished

var stage: OmgStage
var say: Callable                       ## (Sprecher, Textschlüssel, Sekunden)
var calm := false                       ## reduzierte Bewegung

var _t := 0.0
var _next := 0
var _plan: Array = []
var _goal: Dictionary = {}              ## Figur -> Zielort
var _spin: Dictionary = {}              ## weggeschnippte Figur -> Geschwindigkeit
var _hand_from: Transform3D
var _hand_to: Transform3D
var _hand_t := 1.0
var _hand_len := 0.4
var _pose := "drape"
var _done := false
var skipped := false
var preview := false
var _voice := AudioStreamPlayer.new()


func begin() -> void:
	_voice.bus = "Effects"
	add_child(_voice)
	stage.reveal = 1. if calm else 0.
	var g := stage.good
	var b := stage.bad
	var fx := Omg.mod("fx")
	var sound := func(k: String, gain := -8.0) -> void:
		if not preview and fx != null:
			fx.ui(k, gain)
	_goal = {g: Vector3(14, 6, -2.0), b: Vector3(-14, 6, -2.0)}
	g.position = _goal[g]
	b.position = _goal[b]
	_hand_from = stage.logo.hand.transform
	_hand_to = _hand_from
	_plan = [
		[0.45, func() -> void: sound.call("gong",-12.)],
		[3.0, func() -> void: _go(g, Vector3(5.12, 0.7, -1.75)); g.play("cheer"); sound.call("whoosh")],
		[4.0, func() -> void: _talk("good", "shell.intro.1", 4.2, "cheer")],
		[6.6, func() -> void: _go(b, Vector3(-5.12, 0.67, -1.75)); sound.call("whoosh")],
		[7.8, func() -> void: _talk("bad", "shell.intro.2", 3.8, "laugh")],
		[11.0, func() -> void: _talk("good", "shell.intro.3", 3.0, "scold")],
		[14.2, func() -> void: _talk("bad", "shell.intro.4", 3.8, "point")],
		[18.2, func() -> void: _talk("good", "shell.intro.5", 4.4, "polish"); _go(g, Vector3(4.93, 1.08, -1.63))],
		[19.4, func() -> void: _go(b, Vector3(-0.8, -1.0, -2.8)); b.play("torch")],
		[19.6, func() -> void: sound.call("hover",-11.)],
		[19.8, func() -> void: sound.call("hover",-13.)],
		[21.4, func() -> void: _go(b, Vector3(2.20, -.86, -2.12))],
		[22.8, func() -> void: _talk("bad", "shell.intro.6", 2.6, "torch")],
		[23.8, func() -> void: stage.fire = 0.08; sound.call("whoosh", -12.0)],
		[26.0, func() -> void: _talk("good", "shell.intro.7", 2.2, "think")],
		[28.4, func() -> void: _talk("bad", "shell.intro.8", 1.6, "shrug")],
		[30.2, func() -> void: _talk("good", "shell.intro.9", 2.4, "shock"); _go(g, Vector3(4.64, 1.23, -1.95))],
		[32.0, func() -> void: b.play("laugh"); _reach(Vector3(2.06, -.72, -3.1), 0.55); _pose = "flick_ready"],
		[32.9, func() -> void: _flick(b, Vector3(15.0, 8.0, 1.0)); sound.call("slam", -4.0)],
		[33.5, func() -> void: _reach(Vector3(3.88, 1.52, -3.1), 0.4); _pose = "flick_ready"; g.play("shock"); g.look_at_ = Vector3.INF],
		[34.2, func() -> void: _flick(g, Vector3(15.0, 9.0, 1.0)); sound.call("slam", -4.0)],
		[34.9, func() -> void: _back()],
		[35.4, func() -> void: stage.logo.hand.visible = false; stage.punch = 0.0 if calm else 1.0; stage.fire = 0.; stage.burn = 0.; sound.call("bell", -2.0)],
		[36.0, func() -> void: if not preview and fx != null: fx.music("menu")],
		[38.4, func() -> void: _end()]]


func _talk(who: String, key: String, seconds: float, gesture: String) -> void:
	var a := stage.good if who == "good" else stage.bad
	var other := stage.bad if who == "good" else stage.good
	a.play(gesture, seconds)
	var path := "res://modules/shell/voice/%s/%s.ogg" % [Omg.loc.language,key.get_slice(".",2)]
	if not preview and ResourceLoader.exists(path):
		_voice.stream = load(path)
		_voice.play()
		a.say(_voice.stream.get_length())
	else:
		a.say(seconds * 0.8)
	a.look_at_ = Vector3.INF
	other.look_at_ = a.global_position
	if gesture=="torch":
		a.look_at_ = stage.to_global(Vector3(3.55,.65,-.7))
		other.look_at_ = Vector3.INF
	say.call(who, key, seconds)


func _go(a: OmgAdvisor, at: Vector3) -> void:
	_goal[a] = at


func _reach(tip: Vector3, seconds: float) -> void:
	stage.logo.hand.visible = true
	_hand_from = stage.logo.hand.transform
	# Der Zeigefinger liegt vor der Handmitte, deshalb der Versatz.
	_hand_to = Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, 0.10) * Basis.from_scale(Vector3.ONE * 1.9), tip + Vector3(0.2, 0.35, 2.4))
	_hand_t = 0.0
	_hand_len = seconds


func _back() -> void:
	_hand_from = stage.logo.hand.transform
	stage.logo.rest_hand()
	stage.logo.hand.visible = true
	_hand_to = stage.logo.hand.transform
	stage.logo.hand.transform = _hand_from
	_hand_t = 0.0
	_hand_len = 0.7
	_pose = "drape"


func _flick(a: OmgAdvisor, speed: Vector3) -> void:
	_pose = "point"
	_spin[a] = speed
	a.play("tumble")
	stage.logo.pose.toward("point", 0.8)


## Bricht ab und stellt den Endzustand her.
func skip() -> void:
	if not _done:
		skipped = true
		stage.logo.rest_hand()
		stage.fire = 0.0
		if Omg.mod("fx") != null:
			Omg.mod("fx").music("menu")
		say.call("", "", 0.0)
		_end()


func _end() -> void:
	_done = true
	stage.punch = 0.
	stage.close_up = 0.
	stage.reveal = 1.
	for a in [stage.good, stage.bad]:
		a.visible = false
	stage.burn = 0.0
	stage.logo.rest_hand()
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	stage.reveal = 1. if calm else smoothstep(0.,2.85,_t)
	# Beim Zündeln ist das linke Blütenbeet die Mitte der Einstellung.
	stage.close_up = 0. if calm else smoothstep(18.9,22.4,_t)*(1.-smoothstep(34.15,35.42,_t))
	while _next < _plan.size() and _t >= _plan[_next][0]:
		_plan[_next][1].call()
		_next += 1
		if _done:
			return
	if stage.fire > 0.0 and stage.fire < 1.0:
		stage.fire = minf(stage.fire + delta * 0.29, 1.0)
	stage.burn = maxf(stage.burn, clampf(stage.fire * 1.2 - 0.35, 0.0, 0.85))
	for a in _goal:
		if _spin.has(a):
			if calm:
				a.visible = false
				continue
			_spin[a] += Vector3(0, -6.0, 0) * delta
			a.position += _spin[a] * delta * (Vector3(1.0 if a == stage.good else -1.0, 1, 1))
			a.rotation += Vector3(4.0, 2.5, 9.0) * delta
			continue
		var way: Vector3 = _goal[a] - a.position
		a.position += way * (1.0 if calm else 1.0 - exp(-delta * 3.6))
		# Beide blicken leicht zur Bildmitte und legen sich in die Kurve.
		var yaw := signf(a.position.x)*.38
		if a==stage.bad:
			yaw = lerpf(yaw,-.78,stage.close_up)
		a.rotation = Vector3(0, yaw + clampf(way.x * -0.10, -0.6, 0.6), clampf(way.x * -0.08, -0.4, 0.4))
	_hand_t = minf(_hand_t + delta / _hand_len, 1.0)
	if stage.logo.hand.visible:
		stage.logo.hand.transform = _hand_from.interpolate_with(_hand_to, smoothstep(0.0, 1.0, _hand_t))
	stage.logo.pose.toward(_pose, 1.0 - exp(-delta * 16.0))
