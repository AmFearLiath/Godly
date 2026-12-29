extends OmgModule
## Wunder: kosten Glaubenskraft, wirken am Ort der Hand und kennen einander.
## Regen löscht Feuer, nasse Ziele brennen schlecht, Blitz trifft in Regen stärker.

signal cast_done(kind: String, at: Vector3)
signal armed(kind: String)

const LIMIT := 300.0
const WINDOW := 180                     ## Takte, in denen sich ein zweites Wunder verbinden kann
const FOUND := 25.0                     ## Kraft für die erste Entdeckung einer Verbindung
## Wetter für die ganze Insel: Kraft, Gefühl der Leute (-1..1) und Ehrfurcht
const WEATHER := {
	"clear": {"cost": 25.0, "feel": 0.3, "awe": 0.35}, "cloudy": {"cost": 10.0, "feel": 0.0, "awe": 0.1}, "fog": {"cost": 20.0, "feel": -0.05, "awe": 0.3},
	"rain": {"cost": 30.0, "feel": 0.12, "awe": 0.3}, "storm": {"cost": 50.0, "feel": -0.45, "awe": 0.8},
}
const HOLD := 240.0                     ## Sekunden, die gerufenes Wetter hält
const SLOTS := 3                        ## eigene Wunder je Welt

var info: Dictionary = {}               ## Wunder -> {cost, radius, tint, effects, ...}; eigene heißen own1 bis own3
var pairs: Dictionary = {}              ## "a+b" (alphabetisch) -> {id, effects, ...}: zwei Wunder kurz nacheinander am selben Ort
var blocks: OmgBlocks
var _base: Array = []
var _window: CanvasLayer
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
	use_content("miracles", func(d: Dictionary) -> void: info.merge(d, true))
	use_content("pairs", func(d: Dictionary) -> void: pairs = d)
	_base = info.keys()
	blocks = OmgBlocks.new(self)
	Omg.events.define("miracles_changed", {})
	Omg.events.define("miracle", {"kind": TYPE_STRING, "pos": TYPE_VECTOR3, "god": TYPE_INT})
	Omg.events.define("combo", {"kind": TYPE_STRING, "pos": TYPE_VECTOR3, "radius": TYPE_FLOAT})
	Omg.tools.add_panel("miracles", "miracles.forge", "devtools.group.world", func() -> Control:
		var s := ScrollContainer.new()
		s.add_child(OmgForge.new())
		return s)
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
	Omg.actions.define("cast", func(e: Dictionary, _who: int) -> bool: return not info[e.kind].get("held", false) and _awake(e.kind) and _clear(e.at) and cast(e.kind, e.at), {"right": "miracle", "rate": 3.0, "check": ok})
	Omg.actions.define("weather", func(e: Dictionary, _who: int) -> bool: return _awake("weather") and call_weather(e.kind), {"right": "miracle", "rate": 1.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("kind") is String and (e.kind == "" or WEATHER.has(e.kind))})
	Omg.actions.define("conjure", _conjure, {"right": "miracle", "rate": 2.0, "check": ok})
	# Eigene Wunder gehören zur Welt: Sie stehen im Spielstand und gelten für alle Mitspieler.
	Omg.actions.define("miracle_make", func(e: Dictionary, _who: int) -> bool: return make(e.slot, e.def), {"right": "rules", "rate": 2.0, "check":
		func(e: Dictionary, _who: int) -> bool: return e.get("slot") is int and e.slot >= 1 and e.slot <= SLOTS and e.get("def") is Dictionary and (e.def.is_empty() or not blocks.clean(e.def).is_empty())})


## Legt ein eigenes Wunder auf einen Platz; ein leeres Wunder räumt ihn. Falsch, wenn es nichts taugt.
func make(slot: int, def: Dictionary) -> bool:
	var own := blocks.clean(def)
	if slot < 1 or slot > SLOTS or own.is_empty() and not def.is_empty():
		return false
	if not Omg.world.has("miracles"):
		Omg.world.miracles = {}
	if own.is_empty():
		Omg.world.miracles.erase(slot)
	else:
		Omg.world.miracles[slot] = own
	_gather()
	return true


## Mitgelieferte und eigene Wunder zusammenstellen.
func _gather() -> void:
	for k in info.keys():
		if not k in _base:
			info.erase(k)
	var own: Dictionary = Omg.world.get("miracles", {})
	for slot in range(1, SLOTS + 1):
		var k := "own%d" % slot
		var def := blocks.clean(own.get(slot))
		if not def.is_empty():
			info[k] = blocks.entry(def)
		for l in Omg.loc.tables:
			if def.is_empty():
				Omg.loc.tables[l].erase("miracles.kind." + k)
			else:
				Omg.loc.tables[l]["miracles.kind." + k] = def.name if def.name != "" else Omg.loc.tables[l].get("miracles.unnamed", k)
	if kind != "" and not info.has(kind):
		disarm()
	Omg.events.send("miracles_changed", {})


## Erst eine Akademie weiß, wie man Wunder schreibt; nur der Gastgeber ändert die Welt.
func can_forge() -> bool:
	return Omg.authority and Omg.mod("structures").list.values().any(func(b: Object) -> bool: return b.kind == "academy" and b.done and b.town == 0)


func open_forge() -> void:
	if _window != null:
		return close_forge()
	disarm()
	_window = CanvasLayer.new()
	_window.layer = 7
	add_child(_window)
	var box := PanelContainer.new()
	box.theme = preload("res://modules/hud/ornament.gd").skin()
	box.theme_type_variation = "Card"
	_window.add_child(box)
	var form := OmgForge.new()
	form.closed.connect(close_forge)
	box.add_child(form)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH


func close_forge() -> void:
	if _window != null:
		_window.queue_free()
		_window = null


## Was ein Wunder tut, in Worten.
func about(k: String) -> String:
	return ", ".join(PackedStringArray(info[k].effects.map(blocks.tell))) if info[k].get("own", false) else Omg.loc.text("miracles.info." + k)


## Wofür ein Wunder bei Verbindungen und bei der Kreatur steht.
func element(k: String) -> String:
	return info.get(k, {}).get("element", k)


## Ruft Sonne, Wolken, Nebel, Regen oder Gewitter über die ganze Insel. Leer gibt der Natur das Wetter zurück.
func call_weather(which: String) -> bool:
	var sky := Omg.mod("sky")
	if sky == null:
		return false
	if which == "":
		sky.summon("", 0.0)
		return true
	var price := weather_cost(which)
	if power < price:
		Omg.events.send("notice", {"key": "miracles.too_weak", "args": {}, "tone": "bad"})
		return false
	power -= price
	sky.summon(which, HOLD)
	var w: Dictionary = WEATHER[which]
	var town := Omg.mod("settlement")
	if town != null:
		for t in town.towns:
			if t.god == 0:
				town.deed("weather_" + which, t.center, 130.0, w.feel, 0.3 + absf(w.feel), w.awe)
	if which == "storm":
		# Ein gerufenes Gewitter schlägt auch ein, irgendwo auf der Insel.
		var ground := Omg.mod("terrain")
		storms.append([ground.place("village"), 260.0, 7, Omg.tick + 150])
	return true


func weather_cost(which: String) -> float:
	var works := Omg.mod("works")
	var feel: float = WEATHER[which].feel
	return WEATHER[which].cost * float(Omg.rule("miracle_cost")) * (works.power.cost if works != null else 1.0) * _favour(signf(feel) if absf(feel) > 0.1 else 0.0)


## So viele Gläubige braucht ein Wunder, um zu erwachen; 0, wenn es wach ist.
func asleep(k: String) -> int:
	return Omg.mod("ascent").needs(k) if Omg.mod("ascent") != null else 0


## Fragt vor einer Handlung nach; ein schlafendes Wunder sagt, was ihm fehlt.
func _awake(k: String) -> bool:
	var need := asleep(k)
	if need > 0:
		Omg.events.send("notice", {"key": "miracles.asleep", "args": {"n": need}, "tone": "bad"})
	return need == 0


## Ist ein Wunder gütig (1), zornig (-1) oder keins von beidem (0)?
func tone(k: String) -> float:
	if element(k) == "fireball":
		return -1.0
	return signf(float(info[k].deed[1])) if info[k].has("deed") else 0.0


## Wem etwas im Wesen liegt, den kostet es weniger; wider die eigene Natur wird es teurer.
func _favour(kind_: float) -> float:
	var being := Omg.mod("alignment")
	var up := Omg.mod("ascent")
	return (being.factor("bright" if kind_ > 0.0 else "dark") if being != null and kind_ != 0.0 else 1.0) * (up.factor("thrift") if up != null else 1.0)


## Preis eines Wunders nach den Regeln der Welt. Akademien senken ihn überall, Wunderstätten in ihrer Nähe.
func cost(k: String, at := Vector3.INF) -> float:
	var c := float(info[k].cost) * float(Omg.rule("miracle_cost")) * _favour(tone(k))
	var works := Omg.mod("works")
	if works != null:
		c *= works.power.cost * (0.7 if at != Vector3.INF and works.boost(at) else 1.0)
	return c


## Faktor auf jeden Preis göttlicher Kraft: Weltregel, eigenes Wesen (1 gütig, -1 grausam) und Akademien.
func share(nature: float) -> float:
	var works := Omg.mod("works")
	return float(Omg.rule("miracle_cost")) * _favour(nature) * (works.power.cost if works != null else 1.0)


## Fassungsvermögen der göttlichen Kraft; große Heiligtümer erweitern es.
func limit() -> float:
	var up := Omg.mod("ascent")
	return (up.limit(LIMIT) if up != null else LIMIT) + (Omg.mod("works").power.limit if Omg.mod("works") != null else 0.0)


## Gibt oder nimmt Kraft. Was schon über dem Rand steht, geht dabei nicht verloren.
func add_power(amount: float) -> void:
	power = clampf(power + amount, 0.0, maxf(limit(), power))


## Glaubenskraft je Sekunde aus dem Alltag, ohne die Gebete am Tempel: jeder Mensch zählt, je fester er
## glaubt. In Welten mit Aufstieg bringt auch Furcht Kraft, am meisten für einen gefürchteten Gott.
func flow() -> float:
	var town := Omg.mod("settlement")
	var gain := 0.05
	var being := Omg.mod("alignment")
	var dread: float = 0.003 * being.factor("dread") if being != null and Omg.world.get("awaken", false) else 0.0
	for t in town.towns:
		if t.god == 0:
			var s: PackedFloat32Array = town.people.summary(t.id)
			gain += s[0] * (s[5] * 0.004 + s[4] * dread)
	return gain * _strength()


func _strength() -> float:
	var works := Omg.mod("works")
	var up := Omg.mod("ascent")
	return (works.power.gain if works != null else 1.0) * (up.factor("gain") if up != null else 1.0) * float(Omg.rule("power_gain"))


## Wunder, das als Körper in die Hand kommt.
func _conjure(e: Dictionary, who: int) -> bool:
	var hands := Omg.mod("touch")
	if hands == null or not _awake(e.kind) or not info[e.kind].get("held", false) or power < cost(e.kind) or hands.held(who) != null:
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
	_gather()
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
	close_forge()


func dismiss() -> bool:
	if _window != null:
		close_forge()
		return true
	if kind != "":
		disarm()
		return true
	return false


func _unhandled_input(e: InputEvent) -> void:
	var hand := Omg.mod("hand")
	if hand == null or not hand.enabled or Omg.world.is_empty():
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode >= KEY_1 and e.keycode < KEY_1 + mini(info.size(), 9):
		arm(info.keys()[e.keycode - KEY_1])
	elif kind != "" and (e.is_action_pressed("ui_cancel") or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT):
		disarm()
		get_viewport().set_input_as_handled()


## Nimmt ein Wunder in die Hand. Erneutes Wählen legt es weg.
func arm(which: String) -> void:
	var hand := Omg.mod("hand")
	if which == kind or hand == null or hand.held != null:
		return disarm()
	if not _awake(which):
		return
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
	if god == 0 and Omg.mod("ascent") != null:
		r *= Omg.mod("ascent").factor("reach")
	var town := Omg.mod("settlement")
	var fx := Omg.mod("fx")
	var life := Omg.mod("life")
	blocks.run(m.effects, at, r, force)
	if m.has("deed") and town != null:
		town.deed(m.deed[0], at, 70.0, m.deed[1], m.deed[2], m.deed[3], god)
	if fx != null:
		fx.play("cast", at, 1.0, 2.0)
		if m.get("burst", "magic") != "":
			fx.burst(m.get("burst", "magic"), at + Vector3.UP * 1.5, r * 0.32, Color(str(m.tint)))
	if life != null and not life.magic.busy:
		for c in life.list.values():
			if c.pos.distance_to(at) < 130.0:
				c.mind.watch({"food": "help_field", "forest": "bring_wood", "heal": "greet", "rain": "help_field"}.get(element(k), "smash"))
	cast_done.emit(k, at)
	Omg.events.send("miracle", {"kind": k, "pos": at, "god": god})
	if element(k) == "food" and Omg.mod("settlement") != null:
		Omg.mod("settlement").crops.tend(at, r, 1.0)     # was hier wächst, wird auf der Stelle reif
	if god == 0:
		_combine(k, at, r)
	return true


# ---------------------------------------------------------------- Verbindungen

## Womit sich ein Wunder verbinden lässt: [[anderes Wunder, Verbindung], ...]
func partners(k: String) -> Array:
	var out: Array = []
	var e := element(k)
	for p: String in pairs:
		var both := p.split("+")
		if e in both:
			out.append([both[1] if both[0] == e else both[0], pairs[p].id])
	return out


func _combine(what: String, at: Vector3, r: float) -> void:
	var k := element(what)
	recent = recent.filter(func(o: Array) -> bool: return Omg.tick - o[3] <= WINDOW)
	for o in recent:
		var both := [k, o[0]]
		both.sort()
		var which: Dictionary = pairs.get("+".join(both), {})
		if not which.is_empty() and o[1].distance_to(at) < (o[2] + r) * 0.7 + 4.0:
			recent.erase(o)
			return _join(which, at, maxf(r, o[2]))
	recent.append([k, at, r, Omg.tick])


func _join(p: Dictionary, at: Vector3, r: float) -> void:
	var which: String = p.id
	r = p.get("radius", r) * p.get("wide", 1.0)
	blocks.run(p.effects, at, r)
	if p.has("deed") and Omg.mod("settlement") != null:
		Omg.mod("settlement").deed(p.deed[0], at, 80.0, p.deed[1], p.deed[2], p.deed[3])
	var fx := Omg.mod("fx")
	if fx != null:
		fx.burst("magic", at + Vector3.UP * 3.0, r * 0.4, Color(str(p.tint)))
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
		strike(p, 42.0, 4.0)
		bolt(p)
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


func strike(at: Vector3, energy: float, r: float) -> void:
	var build := Omg.mod("structures")
	var flora := Omg.mod("flora")
	var town := Omg.mod("settlement")
	if build != null:
		build.accuse(at, r, 0.5)
		build.strike(at + Vector3.UP * 1.5, energy, r, Vector3.UP * 3.0)
		for id in build.near(at, r):
			build.ignite(id, 0.45)
	if flora != null:
		for id in flora.around(at, r, "wood"):
			flora.ignite(id)
	if town != null:
		town.people.impact(at.x, at.z, r * 0.8, 0.9)
		town.crops.burn(at, r * 0.6)
	if Omg.mod("life") != null:
		Omg.mod("life").hurt(at, r, energy * 0.006)
	if Omg.mod("wild") != null:
		Omg.mod("wild").hurt(at, r, 1.4)
	Omg.mod("things").blast(at, r * 2.0, 15.0)
	Omg.mod("terrain").paint("splat", 1, at, r * 0.5, 0.8, 0.8)
	var cam := Omg.mod("camera")
	if cam != null:
		cam.shake(0.5)


func bolt(at: Vector3) -> void:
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
	strike(at, energy, r)
	if Omg.mod("settlement") != null:
		Omg.mod("settlement").deed("wrath", at, 80.0, -0.7, 0.9, 0.9)
	Omg.events.send("miracle", {"kind": "fireball", "pos": at, "god": 0})


func sim_tick(dt: float) -> void:
	_linger()
	var town := Omg.mod("settlement")
	if town != null and Omg.tick % 10 == 1:
		# Gebete am Tempel zählen voll, stiller Glaube im Alltag gibt einen kleinen, steten Strom.
		var gain := 0.0
		for t in town.towns:
			if t.god == 0:
				gain += town.people.take_belief(t.id) * 4.0
		add_power(gain * _strength() + flow())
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
				town.crops.tend(c[0], c[1], 0.012)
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
	return {"power": power, "clouds": clouds, "recent": recent, "found": found, "storms": storms, "groves": groves, "rng": _rng.state}


func load_state(s: Dictionary) -> void:
	power = s.power
	clouds = s.clouds
	recent = s.get("recent", [])
	found = s.get("found", [])
	storms = s.get("storms", [])
	groves = s.get("groves", [])
	_rng.state = s.get("rng", _rng.state)
