extends OmgModule
## Wunder: kosten Glaubenskraft, wirken am Ort der Hand und kennen einander.
## Regen löscht Feuer, nasse Ziele brennen schlecht, Blitz trifft in Regen stärker.

signal cast_done(kind: String, at: Vector3)
signal armed(kind: String)

const LIMIT := 300.0

var info: Dictionary = {}
var power := 120.0
var kind := ""                          ## gewähltes Wunder in der Hand
var clouds: Array = []                  ## [Ort, Radius, Rest]
var _fall: Dictionary = {}


func setup() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://modules/miracles/miracles.json"))
	Omg.events.define("miracle", {"kind": TYPE_STRING, "pos": TYPE_VECTOR3, "god": TYPE_INT})
	Omg.tools.add_command("miracle", "miracles.command", func(a: Array) -> String:
		if a.is_empty() or not info.has(a[0]):
			return " ".join(PackedStringArray(info.keys()))
		var hand := Omg.mod("hand")
		cast(a[0], hand.spot if hand != null else Omg.mod("terrain").place("village"), true)
		return "ok")


func start() -> void:
	var ok := func(e: Dictionary, _who: int) -> bool:
		var g := Omg.mod("terrain")
		return e.get("kind") is String and info.has(e.kind) and e.get("at") is Vector3 and e.at.is_finite() and g.inside(e.at.x, e.at.z)
	Omg.actions.define("cast", func(e: Dictionary, _who: int) -> bool: return not info[e.kind].get("held", false) and cast(e.kind, e.at), {"right": "miracle", "rate": 3.0, "check": ok})
	Omg.actions.define("conjure", _conjure, {"right": "miracle", "rate": 2.0, "check": ok})


## Wunder, das als Körper in die Hand kommt.
## Preis eines Wunders nach den Regeln der Welt.
## Akademien senken ihn überall, Wunderstätten in ihrer Nähe.
func cost(k: String, at := Vector3.INF) -> float:
	var c := float(info[k].cost) * float(Omg.rule("miracle_cost"))
	var works := Omg.mod("works")
	if works != null:
		c *= works.power.cost * (0.7 if at != Vector3.INF and works.boost(at) else 1.0)
	return c


## Fassungsvermögen der göttlichen Kraft; große Heiligtümer erweitern es.
func limit() -> float:
	return LIMIT + (Omg.mod("works").power.limit if Omg.mod("works") != null else 0.0)


func add_power(amount: float) -> void:
	power = clampf(power + amount, 0.0, limit())


func _conjure(e: Dictionary, who: int) -> bool:
	var hands := Omg.mod("touch")
	if hands == null or not info[e.kind].get("held", false) or power < cost(e.kind) or hands.held(who) != null:
		return false
	power -= cost(e.kind)
	var t: OmgThing = Omg.mod("things").make("fireball", {"radius": info[e.kind].radius}, Transform3D(Basis.IDENTITY, e.at))
	t.burning = 99.0
	hands.take(who, t)
	return true


func world_begin(_p: Dictionary) -> void:
	power = float(Omg.world.get("power", 120.0))
	kind = ""
	clouds.clear()
	Omg.mod("things").makers.fireball = _ball
	var t := Omg.mod("things")
	if not t.hit.is_connected(_on_hit):
		t.hit.connect(_on_hit)


func world_end() -> void:
	for n in _fall.values():
		n.queue_free()
	_fall.clear()
	disarm()


func _unhandled_input(e: InputEvent) -> void:
	var hand := Omg.mod("hand")
	if hand == null or not hand.enabled or Omg.world.is_empty():
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode >= KEY_1 and e.keycode < KEY_1 + info.size():
		arm(info.keys()[e.keycode - KEY_1])
	elif kind != "" and (e.is_action_pressed("ui_cancel") or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT):
		disarm()
		get_viewport().set_input_as_handled()


## Nimmt ein Wunder in die Hand. Erneutes Wählen legt es weg.
func arm(which: String) -> void:
	var hand := Omg.mod("hand")
	if which == kind or hand == null or hand.held != null:
		return disarm()
	if power < cost(which):
		Omg.events.send("notice", {"key": "miracles.too_weak", "args": {}, "tone": "bad"})
		return
	kind = which
	if info[which].get("held", false):
		# Feuerball liegt als echter Körper in der Hand und wird geworfen.
		kind = ""
		Omg.actions.request("conjure", {"kind": which, "at": hand.root.global_position})
		armed.emit(which)
		return
	hand.capture = _touch
	armed.emit(which)


func disarm() -> void:
	kind = ""
	var hand := Omg.mod("hand")
	if hand != null:
		hand.capture = Callable()
	armed.emit("")


func _touch(phase: String, at: Vector3) -> void:
	if phase == "release" and kind != "":
		var k := kind
		Omg.actions.request("cast", {"kind": k, "at": at})
		if power < cost(k):
			disarm()


## Wirkt ein Wunder. Falsch, wenn die Kraft nicht reicht. `god` ist 0 für den Spieler, 1 für den Rivalen.
func cast(k: String, at: Vector3, free := false, god := 0) -> bool:
	var m: Dictionary = info[k]
	if not free:
		if power < cost(k, at):
			Omg.events.send("notice", {"key": "miracles.too_weak", "args": {}, "tone": "bad"})
			return false
		power -= cost(k, at)
	var r: float = m.radius
	if god == 0 and Omg.mod("works") != null and Omg.mod("works").boost(at):
		r *= 1.25
	var town := Omg.mod("settlement")
	var flora := Omg.mod("flora")
	var build := Omg.mod("structures")
	var fx := Omg.mod("fx")
	var life := Omg.mod("life")
	match k:
		"heal":
			if town != null:
				town.people.heal(at.x, at.z, r, 0.8)
			if life != null:
				for c in life.list.values():
					if c.pos.distance_to(at) < r:
						c.health = 1.0
			if flora != null:
				flora.bless(at, r, 0.5)
		"rain":
			clouds.append([at, r, 18.0])
			flora.douse(at, r)
			build.douse(at, r)
		"food":
			if flora != null:
				for i in 5:
					var a := i * TAU / 5.0 + fmod(absf(at.x * 7.31 + at.z * 3.17), TAU)
					var p := Omg.mod("terrain").on(at.x + cos(a) * r * 0.5, at.z + sin(a) * r * 0.5) as Vector3
					flora.plant("berry", p, 1.1, 0.7, a)
			if town != null:
				town.people.add_stock(town.town_at(at).id, 0, 90.0)
		"forest":
			for i in 14:
				var a := i * 2.4
				var d := r * sqrt((i + 0.5) / 14.0)
				var p := Omg.mod("terrain").on(at.x + cos(a) * d, at.z + sin(a) * d) as Vector3
				if not Omg.mod("terrain").is_wet(p.x, p.z) and build.near(p, 1.0).is_empty():
					flora.plant(["oak", "birch", "blossom", "pine"][i % 4], p, 0.8 + fmod(i * 0.37, 0.4), 0.45, a)
		"lightning":
			var wet := 1.0
			for c in clouds:
				if c[0].distance_to(at) < c[1]:
					wet = 1.7
			_strike(at, 55.0 * wet, r * wet)
			var sky := Omg.mod("sky")
			if sky != null:
				sky.flash()
			_bolt(at)
			if fx != null:
				fx.play("thunder", at, 1.0, 8.0)
	if m.has("deed") and town != null:
		town.deed(m.deed[0], at, 70.0, m.deed[1], m.deed[2], m.deed[3], god)
	if fx != null:
		fx.play("cast", at, 1.0, 2.0)
		if k != "lightning":
			fx.burst("heal" if k == "heal" else "magic", at + Vector3.UP * 1.5, r * 0.32, Color(str(m.tint)))
	if life != null:
		for c in life.list.values():
			if c.pos.distance_to(at) < 130.0:
				c.mind.watch({"food": "help_field", "forest": "bring_wood", "heal": "greet", "rain": "help_field"}.get(k, "smash"))
	cast_done.emit(k, at)
	Omg.events.send("miracle", {"kind": k, "pos": at, "god": god})
	return true


func _strike(at: Vector3, energy: float, r: float) -> void:
	var build := Omg.mod("structures")
	var flora := Omg.mod("flora")
	var town := Omg.mod("settlement")
	if build != null:
		build.strike(at + Vector3.UP * 1.5, energy, r, Vector3.UP * 3.0)
		for id in build.near(at, r):
			build.ignite(id, 0.45)
	if flora != null:
		for id in flora.around(at, r, "wood"):
			flora.ignite(id)
	if town != null:
		town.people.impact(at.x, at.z, r * 0.8, 0.9)
	Omg.mod("things").blast(at, r * 2.0, 15.0)
	Omg.mod("terrain").paint("splat", 1, at, r * 0.5, 0.8, 0.8)
	var cam := Omg.mod("camera")
	if cam != null:
		cam.shake(0.5)


func _bolt(at: Vector3) -> void:
	if Omg.is_headless():
		return
	var bolt := preload("res://modules/fx/bolt.gd").new()
	add_child(bolt)
	bolt.strike(at)
	var fx := Omg.mod("fx")
	if fx!=null and not Omg.config.get_value("access/reduced_motion"):
		fx.burst("spark",at+Vector3.UP*.43,1.3,Color(.65,.91,1.6))


func _ball(d: Dictionary) -> Dictionary:
	var s := SphereShape3D.new()
	s.radius = 0.9
	var out := {"shapes": [[s, Transform3D.IDENTITY]], "mass": 140.0, "volume": 0.1, "hard": 0.2, "data": d}
	if not Omg.is_headless():
		var m := SphereMesh.new()
		m.radius = 0.75
		m.height = 1.5
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/cinder.gdshader")
		mat.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
		m.material = mat
		out.mesh = m
	return out


func _on_hit(t: OmgThing, _other: RID, at: Vector3, energy: float) -> void:
	if t.kind != "fireball" or energy < 0.02:
		return
	Omg.mod("things").remove(t)
	var fx := Omg.mod("fx")
	if fx != null:
		fx.burst("blast", at + Vector3.UP, 1.6)
		fx.burst("smoke", at + Vector3.UP * 2.0, 1.6)
		fx.burst("spark", at + Vector3.UP, 1.8)
		fx.play("boom", at, 1.0, 6.0)
	_strike(at, 38.0, t.data.radius)
	if Omg.mod("settlement") != null:
		Omg.mod("settlement").deed("wrath", at, 80.0, -0.7, 0.9, 0.9)
	cast_done.emit("fireball", at)
	Omg.events.send("miracle", {"kind": "fireball", "pos": at, "god": 0})


func sim_tick(dt: float) -> void:
	var town := Omg.mod("settlement")
	if town != null and Omg.tick % 10 == 1:
		# Gebete am Tempel zählen voll, stiller Glaube im Alltag gibt einen kleinen, steten Strom.
		var gain := 0.05
		for t in town.towns:
			if t.god == 0:
				var s: PackedFloat32Array = town.people.summary(t.id)
				gain += town.people.take_belief(t.id) * 4.0 + s[0] * s[5] * 0.004
		if Omg.mod("works") != null:
			gain *= Omg.mod("works").power.gain
		power = minf(power + gain * float(Omg.rule("power_gain")), limit())
	for c in clouds.duplicate():
		c[2] -= dt
		if Omg.tick % 10 == 4:
			Omg.mod("flora").douse(c[0], c[1])
			Omg.mod("flora").bless(c[0], c[1], 0.03)
			Omg.mod("structures").douse(c[0], c[1], 0.3)
			if town != null:
				for f in town.fields:
					if f.at.distance_to(c[0]) < c[1] + 8.0:
						town.people.add_stock(f.town, 0, 3.0)
		if c[2] <= 0.0:
			clouds.erase(c)


func _process(_d: float) -> void:
	if Omg.is_headless():
		return
	for c in clouds:
		if not _fall.has(c[0]):
			_fall[c[0]] = _cloud(c[0], c[1])
	for at in _fall.keys():
		var live := clouds.any(func(c: Array) -> bool: return c[0] == at)
		if not live and _fall[at].get_child(0).emitting:
			for p in _fall[at].get_children():
				p.emitting = false
			get_tree().create_timer(4.0).timeout.connect(func() -> void:
				if _fall.has(at):
					_fall[at].queue_free()
					_fall.erase(at))


## Eigene kleine Wolke mit Regen über dem Zielort.
func _cloud(at: Vector3, r: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	n.add_child(preload("res://modules/fx/downpour.gd").new(r))
	return n


func save_state() -> Dictionary:
	return {"power": power, "clouds": clouds}


func load_state(s: Dictionary) -> void:
	power = s.power
	clouds = s.clouds
