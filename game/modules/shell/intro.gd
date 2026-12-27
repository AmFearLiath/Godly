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
var _spin: Dictionary = {}              ## weggeschnippte Figur -> Startpunkt
const FIRST := 32.92
const SECOND := 34.28
# Letztes Glied samt Kuppe aus art/hand.py (Länge 0,235, Radius 0,092).
const PAD := Vector3(-.027, -.101, -.309)
const SIZE := 1.48
var _contact := Vector3.ZERO
var _wrist := Vector3.ZERO
var _impact := -10.0
var _actor: OmgAdvisor
var _glint := MeshInstance3D.new()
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
	_glint.mesh = QuadMesh.new()
	_glint.mesh.size = Vector2.ONE * .85
	_glint.material_override = stage._shine.material_override
	_glint.visible = false
	stage.add_child(_glint)
	tree_exiting.connect(_glint.queue_free)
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
		[31.52, func() -> void: b.play("laugh",.58); _aim(b,FIRST)],
		[32.15, func() -> void: b.play("shock"); b.look_at_ = stage.logo.hand.global_position],
		[33.28, func() -> void: _aim(g,SECOND); g.play("shock"); g.look_at_ = stage.logo.hand.global_position],
		[35.3, func() -> void: stage.logo.rest_hand(); _actor = null],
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


func _tip() -> Vector3:
	var h := stage.logo.hand
	return h.skeleton.get_bone_global_pose(h.bone.zeige3) * PAD


func _bend(amount: float) -> void:
	var pose := stage.logo.pose
	pose.bend = [amount, .83, .91, .94]
	pose.thumb = Vector2(.64, .19)
	pose.spread = .38
	pose.apply()


func _aim(actor: OmgAdvisor, when: float) -> void:
	_actor = actor
	_impact = when
	# Kamerarechts an der Flanke. Nur die Kuppe darf die Silhouette erreichen.
	_contact = _goal[actor] + Vector3(-.30 if actor==stage.bad else -.43, .56, -.24)
	_bend(-.085)
	var hand := stage.logo.hand
	hand.basis = (Basis(Vector3.BACK, .24) * Basis(Vector3.UP, -PI*.5)
			* Basis(Vector3.BACK, .73)).scaled(Vector3.ONE*SIZE)
	_wrist = _contact - hand.basis * _tip()
	hand.visible = true


func _strike() -> void:
	if not is_instance_valid(_actor):
		return
	var dt := _t - _impact
	var hand := stage.logo.hand
	var windup := smoothstep(-.50,-.17,dt)
	var release := smoothstep(-.175,0.,dt)
	var leave := smoothstep(.075,.35,dt)
	var entry := 1.-smoothstep(-1.35 if _actor==stage.bad else -.95,-.46,dt)
	# Die Faust kommt von außen ins Bild und weicht vor dem zweiten Schlag zurück.
	# Beide Flugbahnen führen von ihr weg. Kontaktbild auch bei niedriger Bildrate zeigen.
	var hit := dt >= -.00001 and not _spin.has(_actor)
	if hit:
		release = 1.
		leave = 0.
	_bend(lerpf(.43+.28*windup,-.085,release)+.54*leave)
	var retreat := maxf(entry,leave)
	hand.position = _wrist + Vector3(-9.,-.6,0.)*retreat
	hand.position += Vector3(-.24,-.14,0.)*(1.-release)*windup
	if dt>0. and not hit:
		hand.position += Vector3(.14,.08,0.)*sin(PI*clampf(dt/.24,0.,1.))
	if hit:
		_glint.position = hand.transform * _tip()
		_spin[_actor] = _actor.position
		_actor.play("tumble")
		if not preview and Omg.mod("fx") != null:
			Omg.mod("fx").ui("slam",-5.)
	_glint.visible = not calm and dt>=-.00001 and dt<.16
	_glint.scale = Vector3.ONE*maxf(.01,1.-dt/.16)
	hand.visible = dt<.35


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
	stage.close_up = 0. if calm else smoothstep(18.9,22.4,_t)*(1.-smoothstep(34.52,35.42,_t))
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
			var elapsed := maxf(0.,_t-(FIRST if a==stage.bad else SECOND))
			var v := Vector3(19,5.1,1.1) if a==stage.bad else Vector3(14,12,.8)
			a.position = _spin[a]+v*elapsed+Vector3.DOWN*4.*elapsed*elapsed
			a.rotation = Vector3(0.,-.78 if a==stage.bad else .38,0.)+Vector3(3.,1.8,9. if a==stage.bad else -6.)*elapsed
			a.visible = elapsed<.8
			continue
		var way: Vector3 = _goal[a] - a.position
		a.position += way * (1.0 if calm else 1.0 - exp(-delta * 3.6))
		# Beide blicken leicht zur Bildmitte und legen sich in die Kurve.
		var yaw := signf(a.position.x)*.38
		if a==stage.bad:
			yaw = lerpf(yaw,-.78,stage.close_up)
		a.rotation = Vector3(0, yaw + clampf(way.x * -0.10, -0.6, 0.6), clampf(way.x * -0.08, -0.4, 0.4))
	_strike()
