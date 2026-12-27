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
var _drum := 0.0
var _done := false


func begin() -> void:
	var g := stage.good
	var b := stage.bad
	var fx := Omg.mod("fx")
	var sound := func(k: String, gain := -8.0) -> void:
		if fx != null:
			fx.ui(k, gain)
	_goal = {g: Vector3(14, 6, -2.0), b: Vector3(-14, 6, -2.0)}
	g.position = _goal[g]
	b.position = _goal[b]
	_hand_from = stage.logo.hand.transform
	_hand_to = _hand_from
	_plan = [
		[1.2, func() -> void: _go(g, Vector3(4.1, 1.3, -2.4)); g.play("cheer"); sound.call("whoosh")],
		[2.6, func() -> void: _talk("good", "shell.intro.1", 4.2, "cheer")],
		[5.6, func() -> void: _go(b, Vector3(-4.2, 1.2, -2.4)); sound.call("whoosh")],
		[7.0, func() -> void: _talk("bad", "shell.intro.2", 3.8, "laugh")],
		[11.0, func() -> void: _talk("good", "shell.intro.3", 3.0, "scold")],
		[14.2, func() -> void: _talk("bad", "shell.intro.4", 3.8, "point")],
		[18.2, func() -> void: _talk("good", "shell.intro.5", 4.4, "polish"); _go(g, Vector3(4.0, 1.7, -2.6))],
		[19.4, func() -> void: _go(b, Vector3(-0.8, -1.3, -2.8)); b.play("torch")],
		[21.4, func() -> void: _go(b, Vector3(3.0, -1.3, -2.4))],
		[22.8, func() -> void: _talk("bad", "shell.intro.6", 2.6, "torch")],
		[23.8, func() -> void: stage.fire = 0.02; sound.call("whoosh", -12.0)],
		[26.0, func() -> void: _talk("good", "shell.intro.7", 2.2, "think")],
		[28.4, func() -> void: _talk("bad", "shell.intro.8", 1.6, "shrug")],
		[30.2, func() -> void: _talk("good", "shell.intro.9", 2.4, "shock"); _go(g, Vector3(4.3, 1.4, -2.4))],
		[30.6, func() -> void: _drum = 1.0],
		[32.0, func() -> void: b.play("laugh"); _reach(Vector3(1.6, 0.1, -2.4), 0.55); _pose = "flick_ready"],
		[32.9, func() -> void: _flick(b, Vector3(9.0, 5.0, 3.0)); sound.call("slam", -4.0)],
		[33.5, func() -> void: _reach(Vector3(3.0, 2.3, -2.4), 0.4); _pose = "flick_ready"; g.play("shock"); g.look_at_ = Vector3.INF],
		[34.2, func() -> void: _flick(g, Vector3(10.0, 7.0, 2.0)); sound.call("slam", -4.0)],
		[34.9, func() -> void: _back()],
		[35.4, func() -> void: say.call("", "shell.intro.title", 2.6); stage.punch = 0.4 if calm else 1.0; stage.fire = 0.0; sound.call("bell", -2.0); Omg.mod("camera").shake(0.5)],
		[36.0, func() -> void: if fx != null: fx.music("menu")],
		[38.4, func() -> void: _end()]]


func _talk(who: String, key: String, seconds: float, gesture: String) -> void:
	var a := stage.good if who == "good" else stage.bad
	var other := stage.bad if who == "good" else stage.good
	a.play(gesture, seconds)
	a.say(seconds * 0.8)
	a.look_at_ = Vector3.INF
	other.look_at_ = a.global_position
	say.call(who, key, seconds)


func _go(a: OmgAdvisor, at: Vector3) -> void:
	_goal[a] = at


func _reach(tip: Vector3, seconds: float) -> void:
	_drum = 0.0
	_hand_from = stage.logo.hand.transform
	# Der Zeigefinger liegt vor der Handmitte, deshalb der Versatz.
	_hand_to = Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, 0.10) * Basis.from_scale(Vector3.ONE * 1.9), tip + Vector3(0.2, 0.35, 2.4))
	_hand_t = 0.0
	_hand_len = seconds


func _back() -> void:
	_hand_from = stage.logo.hand.transform
	stage.logo.rest_hand()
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
		stage.logo.rest_hand()
		stage.fire = 0.0
		if Omg.mod("fx") != null:
			Omg.mod("fx").music("menu")
		say.call("", "", 0.0)
		_end()


func _end() -> void:
	_done = true
	for a in [stage.good, stage.bad]:
		a.visible = false
	stage.burn = 0.0 if stage.burn < 0.1 else 0.55
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	while _next < _plan.size() and _t >= _plan[_next][0]:
		_plan[_next][1].call()
		_next += 1
		if _done:
			return
	if stage.fire > 0.0 and stage.fire < 1.0:
		stage.fire = minf(stage.fire + delta * 0.16, 1.0)
	stage.burn = maxf(stage.burn, clampf(stage.fire * 1.2 - 0.35, 0.0, 0.85))
	for a in _goal:
		if _spin.has(a):
			_spin[a] += Vector3(0, -6.0, 0) * delta
			a.position += _spin[a] * delta * (Vector3(1.0 if a == stage.good else -1.0, 1, 1))
			if not calm:
				a.rotation += Vector3(4.0, 2.5, 9.0) * delta
			continue
		var way: Vector3 = _goal[a] - a.position
		a.position += way * (1.0 - exp(-delta * 2.6))
		# Beide blicken leicht zur Bildmitte und legen sich in die Kurve.
		a.rotation = Vector3(0, signf(-a.position.x) * -0.38 + clampf(way.x * -0.10, -0.6, 0.6), clampf(way.x * -0.08, -0.4, 0.4))
	_hand_t = minf(_hand_t + delta / _hand_len, 1.0)
	if _hand_t < 1.0:
		stage.logo.hand.transform = _hand_from.interpolate_with(_hand_to, smoothstep(0.0, 1.0, _hand_t))
	stage.logo.pose.toward(_pose, 1.0 - exp(-delta * 16.0))
	if _drum > 0.0:
		for i in 4:
			stage.logo.pose.bend[i] += maxf(sin(_t * 13.0 - i * 0.9), 0.0) * -0.16
		stage.logo.pose.apply()
