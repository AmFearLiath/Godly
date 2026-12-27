extends OmgModule
## Wunder: kosten Glaubenskraft, wirken am Ort der Hand und kennen einander.
## Regen löscht Feuer, nasse Ziele brennen schlecht, Blitz trifft in Regen stärker.

signal cast_done(kind: String, at: Vector3)
signal armed(kind: String)

const LIMIT := 300.0
## Zwei Wunder kurz nacheinander am selben Ort verbinden sich: "a+b" (alphabetisch) -> Verbindung
const PAIRS := {
	"lightning+rain": "storm", "fireball+lightning": "firestorm", "fireball+rain": "steam", "forest+rain": "jungle",
	"food+rain": "harvest", "food+heal": "banquet", "forest+heal": "grove",
}
const WINDOW := 180                     ## Takte, in denen sich ein zweites Wunder verbinden kann
const FOUND := 25.0                     ## Kraft für die erste Entdeckung einer Verbindung

var info: Dictionary = {}
var power := 120.0
var kind := ""                          ## gewähltes Wunder in der Hand
var clouds: Array = []                  ## [Ort, Radius, Rest]
var recent: Array = []                  ## [Art, Ort, Radius, Takt] der letzten Wunder des Spielers
var found: Array = []                   ## entdeckte Verbindungen
var storms: Array = []                  ## [Ort, Radius, Blitze, Takt des nächsten]
var groves: Array = []                  ## [Ort, Radius, Takt bis]
var _rng := OmgRng.new()
var _fall: Dictionary = {}


func setup() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://modules/miracles/miracles.json"))
	Omg.events.define("miracle", {"kind": TYPE_STRING, "pos": TYPE_VECTOR3, "god": TYPE_INT})
	Omg.events.define("combo", {"kind": TYPE_STRING, "pos": TYPE_VECTOR3, "radius": TYPE_FLOAT})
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
	Omg.actions.define("cast", func(e: Dictionary, _who: int) -> bool: return not info[e.kind].get("held", false) and _clear(e.at) and cast(e.kind, e.at), {"right": "miracle", "rate": 3.0, "check": ok})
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


func world_begin(p: Dictionary) -> void:
	_rng = OmgRng.new(int(p.seed) + 311)
	for l in [recent, found, storms, groves]:
		l.clear()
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


## Unter den Wolken der verdeckten Karte wirkt kein Wunder.
func _clear(at: Vector3) -> bool:
	var map := Omg.mod("discovery")
	if map == null or map.knows(at):
		return true
	Omg.events.send("notice", {"key": "discovery.unseen", "args": {}, "tone": "bad"})
	return false


## Wirkt ein Wunder. Falsch, wenn die Kraft nicht reicht. `god` ist 0 für den Spieler, 1 für den Rivalen.
## `force` unter 1 ist ein schwächeres Wunder, etwa das einer Kreatur.
func cast(k: String, at: Vector3, free := false, god := 0, force := 1.0) -> bool:
	var m: Dictionary = info[k]
	if not free:
		if power < cost(k, at):
			Omg.events.send("notice", {"key": "miracles.too_weak", "args": {}, "tone": "bad"})
			return false
		power -= cost(k, at)
	var r: float = m.radius * (0.5 + 0.5 * force)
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
				town.people.heal(at.x, at.z, r, 0.8 * force)
			if life != null:
				for c in life.list.values():
					if c.pos.distance_to(at) < r:
						c.health = minf(c.health + force, 1.0)
			if flora != null:
				flora.bless(at, r, 0.5)
		"rain":
			clouds.append([at, r, 18.0 * force])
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
			_strike(at, 55.0 * wet * force, r * wet)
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
	if life != null and not life.magic.busy:
		for c in life.list.values():
			if c.pos.distance_to(at) < 130.0:
				c.mind.watch({"food": "help_field", "forest": "bring_wood", "heal": "greet", "rain": "help_field"}.get(k, "smash"))
	cast_done.emit(k, at)
	Omg.events.send("miracle", {"kind": k, "pos": at, "god": god})
	if god == 0:
		_combine(k, at, r)
	return true


# ---------------------------------------------------------------- Verbindungen

## Womit sich ein Wunder verbinden lässt: [[anderes Wunder, Verbindung], ...]
func partners(k: String) -> Array:
	var out: Array = []
	for p: String in PAIRS:
		var both := p.split("+")
		if k in both:
			out.append([both[1] if both[0] == k else both[0], PAIRS[p]])
	return out


func _combine(k: String, at: Vector3, r: float) -> void:
	recent = recent.filter(func(o: Array) -> bool: return Omg.tick - o[3] <= WINDOW)
	for o in recent:
		var both := [k, o[0]]
		both.sort()
		var which: String = PAIRS.get("+".join(both), "")
		if which != "" and o[1].distance_to(at) < (o[2] + r) * 0.7 + 4.0:
			recent.erase(o)
			return _join(which, at, maxf(r, o[2]))
	recent.append([k, at, r, Omg.tick])


func _join(which: String, at: Vector3, r: float) -> void:
	var flora := Omg.mod("flora")
	var build := Omg.mod("structures")
	var town := Omg.mod("settlement")
	var ground := Omg.mod("terrain")
	var fx := Omg.mod("fx")
	var here: Dictionary = town.town_at(at, 90.0) if town != null else {}
	match which:
		"storm":
			storms.append([at, r * 0.8, 6, Omg.tick + 12])
		"firestorm":
			for i in 9:
				var p := at + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 18.0 * sqrt((i + 0.5) / 9.0)
				for id in build.near(p, 3.0):
					build.ignite(id, 0.3)
				for id in flora.around(p, 5.0, "wood"):
					flora.ignite(id)
				if fx != null:
					fx.burst("spark", ground.on(p.x, p.z) + Vector3.UP * 2.0, 2.0)
		"steam":
			build.douse(at, r * 2.0)
			flora.douse(at, r * 2.0)
			if town != null:
				town.people.heal(at.x, at.z, r, 0.4)
			for t in Omg.mod("things").list:
				if is_instance_valid(t) and t.kind == "egg" and t.global_position.distance_to(at) < r:
					t.data.warm = float(t.data.warm) + 0.35
		"jungle":
			for i in 22:
				var a := i * 2.4
				var p := ground.on(at.x + cos(a) * r * 0.8 * sqrt((i + 0.5) / 22.0), at.z + sin(a) * r * 0.8 * sqrt((i + 0.5) / 22.0)) as Vector3
				if not ground.is_wet(p.x, p.z) and build.near(p, 2.0).is_empty():
					flora.plant(["oak", "berry", "birch", "blossom"][i % 4], p, _rng.between(1.0, 1.4), 0.8, a)
			flora.bless(at, r, 0.8)
		"harvest":
			flora.bless(at, r, 0.6)
			if not here.is_empty():
				town.people.add_stock(here.id, 0, 140.0)
		"banquet":
			if not here.is_empty():
				if Omg.mod("works") != null:
					Omg.mod("works").cheer[here.id] = [Omg.tick + 1800, 0.2]
				town.deed("feast", at, 80.0, 0.7, 0.5, 0.4)
		"grove":
			groves.append([at, r * 1.2, Omg.tick + 3000])
	if fx != null:
		fx.burst("magic", at + Vector3.UP * 3.0, r * 0.4, Color(str(info["lightning" if which in ["storm", "firestorm"] else "heal"].tint)))
		fx.play("cast", at, 1.0, 1.0)
	if not which in found:
		found.append(which)
		add_power(FOUND)
		Omg.events.send("notice", {"key": "miracles.found", "args": {"what": Omg.loc.text("miracles.combo." + which)}, "tone": "good"})
	Omg.events.send("combo", {"kind": which, "pos": at, "radius": r})


## Unwetter und Heilhaine wirken nach.
func _linger() -> void:
	for s in storms.duplicate():
		if Omg.tick < s[3]:
			continue
		var a := _rng.f() * TAU
		var d: float = sqrt(_rng.f()) * s[1]
		var p: Vector3 = Omg.mod("terrain").on(s[0].x + cos(a) * d, s[0].z + sin(a) * d)
		_strike(p, 42.0, 4.0)
		_bolt(p)
		if Omg.mod("sky") != null:
			Omg.mod("sky").flash()
		if Omg.mod("fx") != null:
			Omg.mod("fx").play("thunder", p, 0.8, 8.0)
		s[2] -= 1
		s[3] = Omg.tick + 6 + _rng.below(12)
		if s[2] <= 0:
			storms.erase(s)
	if Omg.tick % 10 != 7:
		return
	for g in groves.duplicate():
		if Omg.tick > g[2]:
			groves.erase(g)
			continue
		if Omg.mod("settlement") != null:
			Omg.mod("settlement").people.heal(g[0].x, g[0].z, g[1], 0.04)
		if Omg.mod("life") != null:
			for c in Omg.mod("life").list.values():
				if c.pos.distance_to(g[0]) < g[1]:
					c.health = minf(c.health + 0.03, 1.0)
		Omg.mod("flora").bless(g[0], g[1], 0.05)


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
	if Omg.mod("life") != null:
		Omg.mod("life").hurt(at, r, energy * 0.006)
	Omg.mod("things").blast(at, r * 2.0, 15.0)
	Omg.mod("terrain").paint("splat", 1, at, r * 0.5, 0.8, 0.8)
	var cam := Omg.mod("camera")
	if cam != null:
		cam.shake(0.5)


func _bolt(at: Vector3) -> void:
	if Omg.is_headless():
		return
	var m := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(5, 6, 9)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pts := PackedVector3Array()
	var p := at
	for i in 16:
		pts.append(p)
		p += Vector3(randf_range(-6, 6), 13.0, randf_range(-6, 6))
	for side in [Vector3.RIGHT, Vector3.BACK]:
		m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
		for i in pts.size():
			var w := 0.55 + i * 0.05
			m.surface_add_vertex(pts[i] - side * w)
			m.surface_add_vertex(pts[i] + side * w)
		m.surface_end()
	var n := MeshInstance3D.new()
	n.mesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var l := OmniLight3D.new()
	l.position = at + Vector3.UP * 8.0
	l.omni_range = 90.0
	l.light_energy = 12.0
	l.light_color = Color(0.75, 0.85, 1.0)
	n.add_child(l)
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, 0.32)
	t.tween_callback(n.queue_free)


func _ball(d: Dictionary) -> Dictionary:
	var s := SphereShape3D.new()
	s.radius = 0.9
	var out := {"shapes": [[s, Transform3D.IDENTITY]], "mass": 140.0, "volume": 0.1, "hard": 0.2, "data": d}
	if not Omg.is_headless():
		var m := SphereMesh.new()
		m.radius = 0.75
		m.height = 1.5
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(5.0, 2.0, 0.5)
		m.material = mat
		out.mesh = m
	return out


func _on_hit(t: OmgThing, _other: RID, at: Vector3, energy: float) -> void:
	if t.kind != "fireball" or energy < 0.02:
		return
	Omg.mod("things").remove(t)
	burn(at, 38.0, t.data.radius)
	cast_done.emit("fireball", at)
	_combine("fireball", at, t.data.radius)


## Feuerball schlägt ein, geworfen vom Gott oder gespien von einer Kreatur.
func burn(at: Vector3, energy: float, r: float) -> void:
	var fx := Omg.mod("fx")
	if fx != null:
		fx.burst("blast", at + Vector3.UP, 1.6)
		fx.burst("smoke", at + Vector3.UP * 2.0, 1.6)
		fx.burst("spark", at + Vector3.UP, 1.8)
		fx.play("boom", at, 1.0, 6.0)
	_strike(at, energy, r)
	if Omg.mod("settlement") != null:
		Omg.mod("settlement").deed("wrath", at, 80.0, -0.7, 0.9, 0.9)
	Omg.events.send("miracle", {"kind": "fireball", "pos": at, "god": 0})


func sim_tick(dt: float) -> void:
	_linger()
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
	n.global_position = at + Vector3.UP * 38.0
	for k in 2:
		var p := GPUParticles3D.new()
		p.amount = 900 if k == 0 else 60
		p.lifetime = 1.15 if k == 0 else 6.0
		p.preprocess = 0.0 if k == 0 else 1.5
		p.visibility_aabb = AABB(Vector3(-r - 12, -46, -r - 12), Vector3(r * 2 + 24, 66, r * 2 + 24))
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		m.emission_ring_axis = Vector3.UP
		m.emission_ring_radius = r * (1.0 if k == 0 else 0.8)
		m.emission_ring_inner_radius = 0.0
		m.emission_ring_height = 1.0 if k == 0 else 5.0
		m.direction = Vector3.DOWN
		m.spread = 1.0 if k == 0 else 180.0
		m.initial_velocity_min = 32.0 if k == 0 else 0.2
		m.initial_velocity_max = 36.0 if k == 0 else 1.0
		m.gravity = Vector3.ZERO
		p.process_material = m
		var q := QuadMesh.new()
		q.size = Vector2(0.07, 2.2) if k == 0 else Vector2(17, 13)
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if k == 0 else BaseMaterial3D.BILLBOARD_PARTICLES
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if k == 0 else BaseMaterial3D.SHADING_MODE_PER_VERTEX
		mat.albedo_color = Color(0.75, 0.88, 1.0, 0.35) if k == 0 else Color(0.62, 0.66, 0.74, 0.5)
		if k == 1:
			mat.albedo_texture = Omg.mod("fx")._puff if Omg.mod("fx") != null else null
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
			g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
			var ramp := GradientTexture1D.new()
			ramp.gradient = g
			m.color_ramp = ramp
			mat.vertex_color_use_as_albedo = true
		q.material = mat
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(p)
	return n


func save_state() -> Dictionary:
	return {"power": power, "clouds": clouds, "recent": recent, "found": found, "storms": storms, "groves": groves, "rng": _rng.state}


func load_state(s: Dictionary) -> void:
	power = s.power
	clouds = s.clouds
	recent = s.get("recent", [])
	found = s.get("found", [])
	storms = s.get("storms", [])
	groves = s.get("groves", [])
	_rng.state = s.get("rng", _rng.state)
