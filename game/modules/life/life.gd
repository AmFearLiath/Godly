extends OmgModule
## Künstliches Leben: hält alle Kreaturen, gibt ihnen Sinne und führt ihre Entschlüsse aus.

signal chose(creature: OmgCreature)
signal did(creature: OmgCreature, act: String)
signal hatched(creature: OmgCreature)

const NEST := 20.0                      ## so nah am Nest bleibt ein Ei warm
const BROOD := 90.0                     ## Sekunden Wärme bis zum Schlüpfen
const ADULT := 1.0

const DAY := 480.0
const SIGHT := 110.0
const MOST_DETOURS := 5                 ## so viele Umwege versucht ein Tier für ein Ziel
## Offene Bauten, durch die man hindurchgeht
const OPEN := ["bridge", "plaza"]
## Bauten der Kreatur: Wirkung, Tat, Zielart, Abstand vor der Mitte
const PLACES := [["den", "sleep", "den", 0.5], ["feed", "feed", "trough", 3.4], ["train", "train", "yard", 1.6], ["toys", "play_yard", "toys", 1.0], ["show", "show", "arena", 0.0], ["nurture", "cure", "bath", 0.6], ["teach", "study", "desk", 5.0], ["spell", "practice", "ring", 0.0]]
## Lehrstoff der Kreaturenschule: [Taten, Richtung, Wirkung auf den Charakter]
const LESSONS := {
	"lesson_work": [["bring_wood:tree", "bring_stone:tree", "help_field:field", "build:house", "douse:house"], 1.0, 0.02],
	"lesson_kind": [["greet:person", "comfort:person", "dance:square", "spell_nature:place"], 1.0, 0.06],
	"lesson_manners": [["eat_store:store", "eat_field:field", "eat_person:person", "smash:house"], -1.0, 0.03],
	"lesson_fear": [["scare:person", "smash:house", "tribute:house", "fight:person"], 1.0, -0.06],
}
## Segen des Genomheiligtums: Anlagen, die beim nächsten Kind stärker werden
const BLESSINGS := {"kind": ["affection", "social", "calm"], "strong": ["size", "heavy", "immunity"], "wild": ["aggression", "courage", "horn"], "magic": ["fire", "water", "nature", "storm"]}
const MOST := 8                         ## so viele Kreaturen trägt eine Insel

var list: Dictionary = {}
## Stammbuch aller je geborenen Kreaturen: id -> {name, mother, father, born, female, kind, coat},
## nach dem Abschied dazu {died, day, how, years, grave, moral}
var book: Dictionary = {}
var orders := OmgOrders.new(self)
var magic := OmgMagic.new(self)
var lift := OmgLift.new(self)
var soul := OmgSoul.new(self)            ## Wesen jedes Tiers
var kin := OmgKin.new(self)              ## Lebensalter, Familie, Abschied und Nachfolge
var chosen := 0                         ## das Tier des Gottes; 0 heißt: das erste
var leash := OmgLeash.new(self)          ## Führen und Anbinden
var tethers: Node3D                     ## sichtbare Leinen am Pflock und in fremder Hand
var menu: OmgOrderMenu
var card: OmgGenomeCard
var fares: Dictionary = {}              ## Krippe -> Kost, siehe OmgDiet.FARES; ohne Eintrag folgt sie dem Pflegeplan
var blessing := ""                      ## wartet auf das nächste Ei, siehe BLESSINGS
var _next := 1
var _rng := OmgRng.new()
var _ground: OmgModule
var _flora: OmgModule
var _build: OmgModule
var _town: OmgModule
var _things: OmgModule
var _sky: OmgModule
var _root: Node3D
var _lair: OmgLair                      ## Bruthöhle am Nestplatz
var _cleared := false                   ## der Platz vor der Höhle ist geräumt


func setup() -> void:
	use_content("genes", func(_d: Dictionary) -> void: OmgGenome.load_table())
	use_content("species", func(_d: Dictionary) -> void: OmgGenome.load_table(), false)
	use_content("acts", func(d: Dictionary) -> void: OmgMind.acts = d)
	Omg.events.define("creature_act", {"id": TYPE_INT, "act": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("creature_reward", {"id": TYPE_INT, "amount": TYPE_FLOAT, "act": TYPE_STRING})
	Omg.events.define("egg_laid", {"thing": TYPE_INT, "mother": TYPE_INT, "father": TYPE_INT})
	Omg.events.define("hatched", {"id": TYPE_INT, "mother": TYPE_INT, "father": TYPE_INT})
	Omg.events.define("creature_body", {"id": TYPE_INT, "what": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("order_done", {"id": TYPE_INT, "kind": TYPE_STRING, "tone": TYPE_STRING})
	Omg.events.define("order_refused", {"id": TYPE_INT, "kind": TYPE_STRING, "why": TYPE_STRING})
	Omg.events.define("creature_known", {"id": TYPE_INT, "what": TYPE_STRING})
	Omg.events.define("creature_memory", {"id": TYPE_INT, "what": TYPE_STRING, "args": TYPE_DICTIONARY, "pos": TYPE_VECTOR3})
	Omg.events.define("creature_stage", {"id": TYPE_INT, "stage": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("creature_paired", {"a": TYPE_INT, "b": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("creature_spent", {"id": TYPE_INT, "why": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("creature_recovered", {"id": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("creature_farewell", {"id": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("creature_died", {"id": TYPE_INT, "how": TYPE_STRING, "years": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("generation", {"id": TYPE_INT, "n": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("prank", {"id": TYPE_INT, "what": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("leash", {"id": TYPE_INT, "state": TYPE_STRING})
	Omg.events.define("slap", {"id": TYPE_INT, "power": TYPE_FLOAT})


func start() -> void:
	Omg.actions.define("order", func(e: Dictionary, _who: int) -> bool: return orders.give(list[e.creature], e.kind, e.ref, e.at, e.again), {"right": "act", "rate": 4.0, "check": func(e: Dictionary, _who: int) -> bool:
		return e.get("creature") is int and list.has(e.creature) and e.get("kind") is String and e.get("ref") is int and e.get("again") is bool and e.get("at") is Vector3 and e.at.is_finite() and _ground.inside(e.at.x, e.at.z)})
	Omg.actions.define("order_clear", func(e: Dictionary, _who: int) -> bool:
		list[e.creature].orders.clear()
		return true, {"right": "act", "rate": 4.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("creature") is int and list.has(e.creature)})
	Omg.actions.define("creature_plan", func(e: Dictionary, _who: int) -> bool:
		list[e.id].plan = e.plan
		Omg.events.send("notice", {"key": "life.plan.now." + (e.plan if e.plan != "" else "free"), "args": {"name": list[e.id].name}, "tone": ""})
		return true, {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("id") is int and list.has(e.id) and e.get("plan") in OmgDiet.PLANS})
	Omg.actions.define("creature_name", func(e: Dictionary, _who: int) -> bool:
		var now := clean_name(e.name)
		if now == "":
			return false
		list[e.id].name = now
		book[e.id].name = now
		return true, {"right": "act", "rate": 2.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("id") is int and list.has(e.id) and e.get("name") is String and e.name.length() < 200})
	Omg.actions.define("creature_chosen", func(e: Dictionary, _who: int) -> bool:
		chosen = e.id
		Omg.events.send("notice", {"key": "life.chosen", "args": {"name": list[e.id].name}, "tone": "good"})
		return true, {"right": "act", "rate": 2.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("id") is int and list.has(e.id)})
	Omg.actions.define("fare", func(e: Dictionary, _who: int) -> bool:
		if e.fare == "auto":
			fares.erase(e.id)
		else:
			fares[e.id] = e.fare
		return true, {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("id") is int and is_trough(e.id) and (e.get("fare") is String and (e.fare == "auto" or OmgDiet.FARES.has(e.fare)))})
	Omg.actions.define("creature_lift", func(e: Dictionary, who: int) -> bool: return lift.take(e.id, who), {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("id") is int and list.has(e.id)})
	Omg.actions.define("creature_drop", func(e: Dictionary, who: int) -> bool: return lift.drop(who, e.v, e.view), {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool:
		if not e.get("v") is Vector3 or not e.v.is_finite():
			return false
		e.v = e.v.limit_length(130.0)
		e.view = clampf(float(e.get("view", 50.0)), 3.0, 2000.0)
		return true})
	Omg.actions.define("leash", func(e: Dictionary, who: int) -> bool: return leash.take(e.id, who), {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("id") is int and list.has(e.id)})
	Omg.actions.define("leash_tie", func(e: Dictionary, who: int) -> bool: return leash.tie(e.id, who, e.at), {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool:
		return e.get("id") is int and list.has(e.id) and e.get("at") is Vector3 and e.at.is_finite() and _ground.inside(e.at.x, e.at.z)})
	Omg.actions.define("leash_off", func(e: Dictionary, _who: int) -> bool: return leash.off(list[e.id]), {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("id") is int and list.has(e.id)})
	if not Omg.is_headless():
		tethers = preload("res://modules/life/tethers.gd").new()
		tethers.life = self
		add_child(tethers)
		menu = OmgOrderMenu.new()
		add_child(menu)
		card = OmgGenomeCard.new()
		add_child(card)
	Omg.actions.define("call", func(e: Dictionary, _who: int) -> bool: return summon(e.at), {"right": "act", "rate": 2.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("at") is Vector3 and e.at.is_finite() and _ground.inside(e.at.x, e.at.z)})
	Omg.tools.add_command("craft", "life.craft_command", func(a: Array) -> String:
		for c: OmgCreature in list.values():
			for e in c.craft:
				c.craft[e] = clampf(float(a[0]) if a.size() > 0 else 1.0, 0.0, 1.0)
		return "ok")
	Omg.events.on("miracle", magic.watch)
	Omg.events.on("stroke", func(e: Dictionary) -> void:
		if list.has(e.id):
			list[e.id].attend = 1.2
		praise(e.id, clampf(e.amount / 900.0, 0.0, 0.5)))
	Omg.events.on("slap", func(e: Dictionary) -> void: praise(e.id, -clampf(e.power, 0.2, 1.0)))
	Omg.events.on("miracle", func(e: Dictionary) -> void:
		var what: String = {"fireball": "fire", "lightning": "storm"}.get(e.kind, "")
		for c: OmgCreature in list.values() if what != "" else []:
			if c.pos.distance_to(e.pos) < 16.0 + 2.0 * c.made:
				soul.frighten(c, what, 0.3))
	if Omg.mod("settlement") != null:
		Omg.events.on("person_died", func(e: Dictionary) -> void: soul.lost(int(e.id)))
	# Taten des Gottes, die Kreaturen in der Nähe abschauen
	if Omg.mod("settlement") != null:
		Omg.events.on("gift", func(e: Dictionary) -> void: _show(e.pos, "bring_wood" if e.what == "wood" else "help_field"))
	if Omg.mod("camera") != null:
		Omg.mod("camera").solids.append(func() -> Array:
			var out: Array = []
			for c: OmgCreature in list.values():
				out.append_array(c.bulk())
			return out)
	if Omg.mod("wild") != null:
		Omg.events.on("kill", func(e: Dictionary) -> void:
			if e.by == "hand":
				_show(e.pos, "hunt"))
	if Omg.mod("touch") != null:
		Omg.events.on("hand_throw", func(e: Dictionary) -> void: _show(e.pos, "scare" if e.type == "person" else "play"))


func world_begin(params: Dictionary) -> void:
	_ground = Omg.mod("terrain")
	_flora = Omg.mod("flora")
	_build = Omg.mod("structures")
	_town = Omg.mod("settlement")
	_things = Omg.mod("things")
	if _things != null:
		_things.makers.egg = _egg
	_sky = Omg.mod("sky")
	_rng = OmgRng.new(int(params.seed) + 77)
	_root = Node3D.new()
	_root.name = "Life"
	add_child(_root)
	_cleared = false


func world_ready() -> void:
	if Omg.world.get("creature", true):
		var mid: Vector3 = _ground.place("village")
		var c := create(OmgGenome.wild(_rng, str(Omg.world.get("creature_kind", OmgGenome.FIRST))), mid + Vector3(-16, 0, 15), {"name": Omg.world.get("creature_name", "Brumm")})
		c.yaw = -0.8


func world_end() -> void:
	list.clear()
	book.clear()
	kin.forget()
	blessing = ""
	chosen = 0
	fares.clear()
	_next = 1
	_root.queue_free()
	_root = null
	_lair = null


func create(genome: OmgGenome, at: Vector3, o: Dictionary = {}) -> OmgCreature:
	var c := OmgCreature.new()
	c.id = _next
	_next += 1
	c.genome = genome
	c.mind = OmgMind.new(genome, _rng.u32())
	c.female = o.get("female", _rng.chance(0.5))
	c.name = str(o.name) if o.has("name") else kin.name_for(genome.kind, c.female, _rng)
	c.mother = int(o.get("mother", 0))
	c.father = int(o.get("father", 0))
	c.age = float(o.get("age", 1.2))
	c.lived = float(o.get("lived", c.age))
	c.stage = OmgKin.stage(c)
	c.pos = _ground.on(at.x, at.z)
	c.was = c.pos
	c.soul = OmgSoul.born(c, _rng, [c.mother, c.father].map(func(p: int) -> Dictionary: return list[p].soul if list.has(p) else {}))
	book[c.id] = {"name": c.name, "mother": c.mother, "father": c.father, "born": Omg.tick, "female": c.female, "kind": genome.kind}.merged(looks(genome))
	_enter(c)
	hatched.emit(c)
	return c


## Setzt ein mitgebrachtes Tier an die Stelle des ersten: Erbgut, Wesen, Gelerntes und Körper bleiben,
## Ort, Aufträge und Erinnerungen an die alte Insel nicht.
func inherit(d: Dictionary) -> OmgCreature:
	if list.is_empty():
		return null
	var was: OmgCreature = list.values()[0]
	var p := d.duplicate(true)
	p.merge({"id": was.id, "pos": was.pos, "yaw": was.yaw, "mother": 0, "father": 0, "wooed": 0, "orders": [], "lead": {}, "mate": 0, "spent": 0.0, "ends": -1.0}, true)
	p.mind.merge({"recent": [], "episodes": []}, true)
	# Freunde, Schätze und Lieblingsplatz bleiben auf der alten Insel, die Erinnerung an sie nicht.
	if p.has("soul"):
		p.soul.merge({"spot": Vector3.INF, "den": Vector3.INF, "hoard": [], "friends": {}, "stash": 0, "sulk": 0.0, "grief": {}, "scared": ""}, true)
	var c := OmgCreature.unpack(p)
	if c == null:
		Omg.log.error("life", "Mitgebrachte Kreatur mit ungültigem Erbgut, es bleibt bei der neuen")
		return was
	if was.node != null:
		was.node.queue_free()
	was.shell.queue_free()
	list.erase(was.id)
	c.was = c.pos
	soul.recall(c, "voyage")
	book[c.id].merge({"name": c.name, "female": c.female, "kind": c.genome.kind}.merged(looks(c.genome)), true)
	_enter(c)
	return c


## Das Tier des Gottes: das erwählte, sonst das erste.
func own() -> OmgCreature:
	return list.get(chosen, null if list.is_empty() else list.values()[0])


## Nimmt ein Tier aus der Welt, im Stammbuch bleibt es stehen.
func remove(c: OmgCreature) -> void:
	list.erase(c.id)
	if c.node != null:
		c.node.queue_free()
	c.shell.queue_free()


## Fellfarbe für Stammbaum und Anzeige.
static func coat(g: OmgGenome) -> Color:
	if g.kind == "ringel":
		return Color.from_hsv(0.10 + (g.get_("coat_h") - 0.07) * 0.28, 0.58, 0.86)
	return Color.from_hsv(g.get_("coat_h"), 0.42 - g.get_("coat_l") * 0.25, 0.16 + g.get_("coat_l") * 0.84)


## Was das Stammbuch vom Aussehen behält, auch wenn das Tier nicht mehr lebt.
static func looks(g: OmgGenome) -> Dictionary:
	return {"coat": coat(g), "pattern": g.get_("pattern"), "horn": g.get_("horn")}


## Namen von Spielern: kurz, eine Zeile, keine Auszeichnung.
static func clean_name(text: String) -> String:
	var out := ""
	for ch in text.strip_edges().replace("[", "").replace("]", "").replace("{", "").replace("}", "").replace("@", ""):
		if ch.unicode_at(0) >= 32:
			out += ch
	return out.left(16).strip_edges()


func _enter(c: OmgCreature) -> void:
	list[c.id] = c
	c.shell = AnimatableBody3D.new()
	c.shell.collision_layer = 8
	c.shell.collision_mask = 0
	c.shell.sync_to_physics = false
	c.shell.set_meta("omg_target", "creature")
	c.shell.set_meta("omg_id", c.id)
	c.shape = CapsuleShape3D.new()
	var s := CollisionShape3D.new()
	s.shape = c.shape
	s.rotation.x = PI / 2
	c.shell.add_child(s)
	var top := CollisionShape3D.new()
	top.shape = SphereShape3D.new()
	c.shell.add_child(top)
	_root.add_child(c.shell)
	_fit(c)
	if not Omg.is_headless():
		c.node = load(c.genome.trait_("puppet")).new()
		c.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		c.node.ground = func(x: float, z: float) -> float: return _ground.height(x, z)
		_root.add_child(c.node)
		c.node.setup(c.genome)
		_show_at(c, 1.0)
		c.node.plant_feet()


## Hülle sofort an das Alter anpassen, z. B. nach einem Eingriff im Werkzeugfenster.
func refit(c: OmgCreature) -> void:
	_fit(c)


func _fit(c: OmgCreature) -> void:
	c.made = c.size()
	var hull: Array = c.genome.trait_("hull")
	c.shape.radius = hull[0] * c.made
	c.shape.height = hull[1] * c.made
	(c.shell.get_child(0) as CollisionShape3D).position = Vector3(0, hull[2], hull[3]) * c.made
	var top := c.shell.get_child(1) as CollisionShape3D
	var head: Array = c.genome.trait_("bulk")[2]
	(top.shape as SphereShape3D).radius = head[3] * c.made
	top.position = Vector3(head[0], head[1], head[2]) * c.made


## Nachwuchs aus zwei Eltern. Verwandtschaft senkt die Vielfalt und damit die Gesundheit.
func breed(a: int, b: int) -> OmgCreature:
	var x: OmgCreature = list.get(a)
	var y: OmgCreature = list.get(b)
	if x == null or y == null or x.female == y.female or x.genome.kind != y.genome.kind:
		return null
	var ma := x if x.female else y
	var pa := y if x.female else x
	return create(OmgGenome.child(ma.genome, pa.genome, _rng), ma.pos + Vector3(3, 0, 3), {"mother": ma.id, "father": pa.id, "age": 0.05})


# ---------------------------------------------------------------- Eier und Nachwuchs

## Legt ein Ei. `o` ergänzt Mutter, Vater, Geschlecht und Alter beim Schlüpfen.
func lay(genome: OmgGenome, at: Vector3, o: Dictionary = {}) -> OmgThing:
	var d := {"genome": genome.pack(), "warm": 0.0, "mother": 0, "father": 0, "female": _rng.chance(0.5), "age": 0.05}
	d.merge(o, true)
	var t: OmgThing = _things.make("egg", d, Transform3D(Basis.IDENTITY, _ground.on(at.x, at.z) + Vector3.UP * 0.2))
	Omg.events.send("egg_laid", {"thing": t.id, "mother": d.mother, "father": d.father})
	return t


func _egg(d: Dictionary) -> Dictionary:
	var s := SphereShape3D.new()
	s.radius = 0.62
	var out := {"shapes": [[s, Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0))]], "mass": 90.0, "volume": 0.12, "hard": 0.25}
	if not Omg.is_headless():
		out.mesh = _egg_mesh(OmgGenome.unpack(d.genome))
	return out


## Eiform mit gesprenkelter Schale in der Fellfarbe des Kindes.
func _egg_mesh(g: OmgGenome) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Color.from_hsv(fposmod(0.08 + g.get_("size") * 0.4, 1.0), 0.16, 0.92)
	var ring := g.kind == "ringel"
	for j in 21:
		for i in 25:
			var v := j / 20.0 * PI
			var u := i / 24.0 * TAU
			var r := sin(v) * 0.6 * (1.0 + 0.16 * cos(v) * -1.0)
			var spot := sin(u + v * 13.0) if ring else sin(u * 5.0 + j * 1.7) * sin(v * 9.0 + i * 0.6)
			st.set_color(base.lerp(Color(0.78, 0.38, 0.12) if ring else Color(0.42, 0.24, 0.16), smoothstep(0.35, 0.6, spot) * 0.8))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(u) * r, 0.8 - cos(v) * -0.8, sin(u) * r))
	for j in 20:
		for i in 24:
			var a := j * 25 + i
			for k in [a, a + 1, a + 25, a + 1, a + 26, a + 25]:
				st.add_index(k)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.45
	st.set_material(mat)
	return st.commit()


## Liegt das Ei warm: am Nest oder bei einer erwachsenen Kreatur?
func snug(t: OmgThing) -> bool:
	if t.spot == Vector3.INF:
		return false
	if t.spot.distance_to(_ground.place("nest")) < NEST or _brooding(t.spot):
		return true
	for c in list.values():
		if c.age >= ADULT and c.pos.distance_to(t.spot) < 6.0 * c.size():
			return true
	return false


func _brooding(at: Vector3) -> bool:
	return Omg.mod("works") != null and Omg.mod("works").spot("brood", at, 16.0) != null


func _brood() -> void:
	if _things == null:
		return
	for t in _things.list.duplicate():
		if not is_instance_valid(t) or t.kind != "egg" or t.held:
			continue
		if snug(t):
			t.data.warm = float(t.data.warm) + ([1.0, 2.0, 2.0, 3.0][Omg.mod("works").grade("brood", t.spot, 16.0)] if Omg.mod("works") != null else 1.0) / BROOD
		if t.data.warm >= 1.0:
			var d: Dictionary = t.data
			var at: Vector3 = t.spot if t.spot != Vector3.INF else _ground.place("nest")
			_things.remove(t)
			var c := create(OmgGenome.unpack(d.genome), at, {"mother": d.mother, "father": d.father, "female": d.female, "age": d.age})
			var fx := Omg.mod("fx")
			if fx != null:
				fx.burst("magic", at + Vector3.UP, 1.2)
			kin.arrived(c, d.get("heir", false))
			Omg.events.send("hatched", {"id": c.id, "mother": c.mother, "father": c.father})


## Verbraucht den wartenden Segen: Die passenden Anlagen beider Stränge werden stärker.
func bless(g: OmgGenome) -> OmgGenome:
	for n in BLESSINGS.get(blessing, []):
		var i := OmgGenome.order.find(n)
		var t: Dictionary = OmgGenome.table[n]
		for s in 2:
			g.value[s][i] = clampf(g.value[s][i] + t.sd * 1.3, t.min, t.max)
	blessing = ""
	return g


## Ei der Ahnen am Genomheiligtum: Wer allein ist, bekommt einen Partner seiner Art. Hat jeder einen,
## schlüpft ein Tier der anderen Art.
func call_egg(at: Vector3) -> bool:
	var eggs: int = _things.list.filter(func(t: Variant) -> bool: return is_instance_valid(t) and t.kind == "egg").size() if _things != null else MOST
	if list.size() + eggs >= MOST:
		return false
	var kind := ""
	var girl := list.is_empty()
	for k: String in OmgGenome.species:
		var girls: int = list.values().filter(func(c: OmgCreature) -> bool: return c.genome.kind == k and c.female).size()
		var boys: int = list.values().filter(func(c: OmgCreature) -> bool: return c.genome.kind == k and not c.female).size()
		if (girls == 0) != (boys == 0):
			kind = k
			girl = girls == 0
			break
	if kind == "":
		# Die seltenere Art; am Anfang ohne jedes Tier entscheidet das Los.
		var most := MOST + 1
		for k: String in OmgGenome.species:
			var n: int = list.values().filter(func(c: OmgCreature) -> bool: return c.genome.kind == k).size()
			if n < most or n == most and _rng.chance(0.5):
				most = n
				kind = k
		girl = _rng.chance(0.5)
	lay(bless(OmgGenome.wild(_rng, kind)), at, {"female": girl, "age": 0.4})
	return true


## Ein Einschlag trifft auch Tiere.
func hurt(at: Vector3, r: float, amount: float) -> void:
	for c: OmgCreature in list.values():
		var reach := r + 1.2 * c.made
		var d := Vector2(c.pos.x - at.x, c.pos.z - at.z).length()
		if d < reach:
			kin.wound(c, amount * (1.0 - d / reach * 0.5))
			c.mind.feel("fear", 0.35 * (1.2 - c.mind.genes.courage))
			c.mind.feel("anger", 0.3 * c.mind.genes.aggression)
			if c.act == "sleep":
				_end(c)


func closest(at: Vector3) -> OmgCreature:
	var best: OmgCreature
	for c: OmgCreature in list.values():
		if best == null or c.pos.distance_to(at) < best.pos.distance_to(at):
			best = c
	return best


## Ruft die nächste Kreatur zur Hand.
func summon(at: Vector3) -> bool:
	var best := closest(at)
	if best == null or best.phase == "do" and best.act == "sleep" and best.mind.need.fatigue > 0.6:
		return false
	leash.off(best)
	_end(best)
	_begin(best, {"act": "come", "kind": "place", "pos": _ground.on(at.x, at.z), "ref": 0, "dist": best.pos.distance_to(at), "why": [], "total": 0.0})
	return true


## Lob oder Strafe durch die göttliche Hand.
func praise(id: int, amount: float) -> void:
	var c: OmgCreature = list.get(id)
	if c == null or absf(amount) < 0.005:
		return
	soul.praised(c, amount)
	if amount > 0.0:
		kin.soothe(c, amount * 0.05)
	c.mind.reward(amount, c.pos, 1.6 if Omg.mod("works") != null and Omg.mod("works").spot("teach", c.pos, 80.0) != null else 1.0)
	if c.phase == "do" and amount < -0.2 and c.act != "sleep":
		_end(c)
	Omg.events.send("creature_reward", {"id": id, "amount": amount, "act": c.mind.recent[-1][1] if c.mind.recent.size() > 0 else ""})


func _show(at: Vector3, act: String) -> void:
	for id in list:
		if list[id].pos.distance_to(at) < 160.0:
			list[id].mind.watch(act)
			if leash.of(list[id].lead.get("who", 0)) == list[id]:
				list[id].mind.watch(act)


func label(id: int) -> String:
	return list[id].name if list.has(id) else str(book.get(id, {}).get("name", ""))


## Gründe der letzten Entscheidung, übersetzt und nach Gewicht sortiert.
func explain(id: int, count := 4) -> Array:
	var c: OmgCreature = list.get(id)
	if c == null:
		return []
	var out: Array = []
	for o in c.mind.last.slice(0, count):
		var why: Array = o.why.duplicate()
		why.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1]) > absf(b[1]))
		out.append({"act": Omg.loc.text("life.act." + o.act), "total": o.total, "why": why.slice(0, 3).map(func(w: Array) -> String: return "%s %+.2f" % [Omg.loc.text("life.why." + str(w[0])), w[1]])})
	return out


# ---------------------------------------------------------------- Wahrnehmen

func _options(c: OmgCreature) -> Array:
	if c.spent > 0.0:
		return kin.weary(c)
	var out: Array = []
	var add := func(act: String, kind: String, pos: Vector3, ref: Variant = 0) -> void:
		out.append({"act": act, "kind": kind, "pos": pos, "ref": ref, "dist": Vector2(pos.x - c.pos.x, pos.z - c.pos.z).length()})
	add.call("rest", "self", c.pos)
	add.call("sleep", "self", c.pos)
	for i in 2:
		var a := c.mind.rng.f() * TAU
		var d := c.mind.rng.between(18.0, 70.0)
		var p := _ground.on(c.pos.x + cos(a) * d, c.pos.z + sin(a) * d) as Vector3
		if not _ground.is_wet(p.x, p.z) and _ground.inside(p.x, p.z) and _ground.normal(p.x, p.z).y > 0.8 and c.mind.place_feeling(p) > -0.4:
			add.call("explore", "place", p)
	var shore := _shore(c.pos)
	if shore != Vector3.INF:
		add.call("drink", "water", shore)
		if _sky == null or _sky.snow_cover < 0.6:
			add.call("eat_fish", "water", shore)
	if _flora != null:
		for need in [["food", "eat_bush", "bush"], ["wood", "bring_wood", "tree"]]:
			if need[0] == "wood" and _town == null:
				continue
			var near: PackedInt32Array = _flora.around(c.pos, SIGHT * 0.6, need[0])
			if near.size() > 0:
				var id := near[c.mind.rng.below(near.size())]
				add.call(need[1], need[2], (_flora.xform(id) as Transform3D).origin, id)
				if need[0] == "wood" and OmgDiet.eats(c, "eat_tree"):
					add.call("eat_tree", "tree", _flora.pos[id], id)
	if _things != null:
		for t in _things.list:
			if is_instance_valid(t) and not t.held and not t.data.has("hoard") and (t.kind in ["plant", "piece"] or t.kind == "beast" and t.data.dead) and t.spot.distance_to(c.pos) < SIGHT * 0.6:
				var food := OmgDiet.edible(c, t, _flora.info[t.data.kind] if t.kind == "plant" else {})
				if food or t.mass < 900.0 * c.made:
					add.call("eat_gift" if food else "play", "gift" if food else "toy", t.spot, t.id)
					if food:
						# Was der Gott ihm hinlegt, schmeckt auch ohne Hunger. So lässt es sich mästen.
						out[-1].push = ["treat", 0.12 + 0.22 * c.mind.mood.bond]
					break
	var weight := heavy(c, c.pos, SIGHT * 0.6)
	if not weight.is_empty():
		add.call("heave", weight.kind, weight.pos, weight.ref)
	var works := Omg.mod("works")
	if works != null:
		for e in PLACES:
			if e[1] == "cure" and c.health > 0.85 and c.mind.mood.stress < 0.4:
				continue
			var b: Object = works.spot(e[0], c.pos, SIGHT * (3.0 if e[1] == "cure" else 1.6))
			if b != null:
				# Den Wunderkreis der Akademie teilt sich der Schüler mit dem Pult.
				add.call(e[1], e[2], b.at * Vector3(0, 0, 5.0 if e[1] == "practice" and b.kind != "spellyard" else e[3]), b.id)
				if e[1] == "cure":
					out[-1].push = ["hurt", (1.0 - c.health) * 1.3 + c.mind.mood.stress * 0.4]
	var love := kin.match_(c)
	if love != null:
		add.call("court", "creature", love.pos, love.id)
	var here: Dictionary = _town.town_at(c.pos) if _town != null else {}
	if not here.is_empty():
		var mid: Vector3 = here.center
		if mid.distance_to(c.pos) < SIGHT * 2.0:
			add.call("dance", "square", mid + Vector3(4, 0, 12))
			var store: Object = _build.list.get(here.store)
			if store != null:
				add.call("eat_store", "store", store.at.origin + store.at.basis.z * 6.0)
				if _town.people.stock(here.id)[0] > _town.people.summary(here.id)[0]:
					add.call("ask_meal", "store", store.at.origin + store.at.basis.z * 7.0)
		if OmgDiet.eats(c, "eat_cattle"):
			var cow: Dictionary = _town.herd.nearest(_town.towns, c.pos, SIGHT * 1.5)
			if not cow.is_empty():
				add.call("eat_cattle", "cattle", cow.pos, int(cow.town) * 10 + int(cow.slot))
		for f in _town.fields:
			if f.at.distance_to(c.pos) < SIGHT * 2.0:
				add.call("eat_field", "field", f.at)
				add.call("help_field", "field", f.at)
				break
		var who: int = _town.people.pick(c.pos.x, c.pos.z, SIGHT * 0.5)
		if who > 0:
			var at: Vector3 = _town.person(who).pos
			for act in ["greet", "scare", "eat_person"]:
				add.call(act, "person", at, who)
		var homes: Array[int] = _build.near(c.pos, 45.0)
		if homes.size() > 0:
			var h: int = homes[c.mind.rng.below(homes.size())]
			add.call("smash", "house", _build.list[h].at.origin, h)
	var hand: Object = Omg.mod("touch").nearest(c.pos, SIGHT) if Omg.mod("touch") != null else null
	if hand != null:
		add.call("follow", "hand", hand.spot)
	var foe: int = Omg.mod("finds").hunted(c.pos, SIGHT * 1.5) if Omg.mod("finds") != null else 0
	if foe > 0:
		add.call("chase", "gang", Omg.mod("finds").prey(foe), foe)
	var wild := Omg.mod("wild")
	if wild != null:
		var game: int = wild.game(c.pos, SIGHT) if c.size() > 1.3 else 0
		if game > 0:
			add.call("hunt", "deer", wild.place(game), game)
		var pack: int = wild.wolves(c.pos, SIGHT * 1.6, true)
		if pack > 0:
			add.call("chase", "wolf", wild.pack_at(pack), pack)
			out[-1].push = ["wolves", 0.3]
	out.append_array(magic.options(c, here, _build))
	var put := func(act: String, kind: String, pos: Vector3, ref: int, push: Array) -> void:
		add.call(act, kind, pos, ref)
		out[-1].push = push
	soul.options(c, put)
	kin.options(c, put)
	out = out.filter(func(o: Dictionary) -> bool: return OmgDiet.eats(c, o.act))
	OmgDiet.guide(c, out)
	out.append_array(orders.options(c))
	soul.color(c, out)
	if c.mind.mood.fear > 0.35 and c.soul.scared == "":
		var away := (c.pos - _scare_from(c)).normalized()
		add.call("flee", "danger", _ground.on(c.pos.x + away.x * 45.0, c.pos.z + away.z * 45.0))
	return out


## Etwas Schweres zum Üben: am liebsten, was schon lose herumliegt, sonst ein Fels oder ein Baum.
func heavy(c: OmgCreature, at: Vector3, r: float, want := -1) -> Dictionary:
	var most := 900.0 * c.made * (1.0 + c.might)
	if want < 0 and _things != null:
		for t in _things.list:
			# Was es eben abgesetzt hat, rollt vielleicht noch. Darauf wartet es, statt das Nächste auszureißen.
			if is_instance_valid(t) and t.spot == Vector3.INF and t.data.get("by", 0) == c.id and Omg.tick < int(t.data.get("until", 0)):
				return {}
			if is_instance_valid(t) and not t.held and not t.data.has("hoard") and t.kind == "plant" and t.mass > 60.0 and t.mass < most and _flora.info[t.data.kind].has("solid") and t.spot.distance_to(at) < r:
				return {"kind": "toy", "pos": t.spot, "ref": t.id}
	if _flora == null:
		return {}
	var best := -1
	var low := 1e9
	for id: int in (PackedInt32Array([want]) if want >= 0 else _flora.around(at, r)):
		if id >= _flora.alive.size() or not _flora.alive[id]:
			continue
		var p: Dictionary = _flora.props(id)
		var mass: float = float(p.get("mass", 0.0)) * pow(_flora.size[id], 3.0)
		if not p.has("solid") or mass < 60.0 or mass > most:
			continue
		# Steine vor Bäumen, und die im Steinbruch gehören dem Dorf.
		var d: float = _flora.pos[id].distance_to(at) * (1.0 if p.has("stone") else 1.8)
		if d < low and (want >= 0 or _town == null or not _town.towns.any(func(t: Dictionary) -> bool: return t.quarry.distance_to(_flora.pos[id]) < 13.0)):
			low = d
			best = id
	return {} if best < 0 else {"kind": "tree", "pos": _flora.pos[best], "ref": best}


## Nimmt etwas Schweres auf und trägt es ein Stück weiter.
func _heave(c: OmgCreature) -> void:
	var loose: bool = c.goal.kind == "toy"
	var t: OmgThing = _things.by_id(c.goal.ref) if loose else _flora.uproot(c.goal.ref)
	if t == null or t.held:
		return _end(c)
	c.load_ = t
	t.spot = Vector3.INF
	t.sleeping = false
	t.gravity_scale = 0.0
	t.held = true
	var mid: Vector3 = c.goal.get("base", c.pos)
	var to := mid
	for i in 8:
		var a := c.mind.rng.f() * TAU
		var d := c.mind.rng.between(9.0, 18.0)
		var p := _ground.on(mid.x + cos(a) * d, mid.z + sin(a) * d) as Vector3
		if _ground.inside(p.x, p.z) and not _ground.is_wet(p.x, p.z) and (_build == null or _build.near(p, 3.0).is_empty()) and (_town == null or not _town.way_under(p, 2.5)):
			to = p
			break
	var from := c.goal
	c.goal = {"act": "heave", "kind": "tree", "pos": to, "ref": -1, "home": true, "load": clampf(t.mass / (450.0 * c.made), 0.6, 1.6)}
	if from.has("order"):
		c.goal.order = from.order
	c.phase = "carry"
	c.best = 1e9
	c.stuck = 0.0


## Ist dieses Gebäude eine Krippe, und was liegt darin für dieses Tier?
func is_trough(id: int) -> bool:
	var works := Omg.mod("works")
	return works != null and _build != null and _build.list.has(id) and "feed" in works.stages.offers(_build.list[id].kind, _build.grade(id))


func fare(id: int, c: OmgCreature) -> String:
	return fares.get(id, {"slim": "fruit", "round": "honey", "strong": "meat"}.get(c.plan, "mixed"))


## Meldet, wenn sich das Wesen so weit verändert hat, dass es anders frisst.
func _watch_side(c: OmgCreature) -> void:
	var now := OmgDiet.side(c.mind.moral)
	if now == c.side or now == "mid" and absf(c.mind.moral) > absf(OmgDiet.KIND) - OmgDiet.LOOSEN:
		return
	c.side = now
	Omg.events.send("notice", {"key": "life.diet.now." + now, "args": {"name": c.name}, "tone": {"bad": "bad", "good": "good"}.get(now, "")})
	if Omg.mod("advisors") != null:
		Omg.mod("advisors").remark("diet_" + now)


func _scare_from(c: OmgCreature) -> Vector3:
	var hand: Object = Omg.mod("touch").nearest(c.pos, SIGHT) if Omg.mod("touch") != null else null
	return hand.spot if hand != null else c.pos + Vector3(1, 0, 0)


## Nächste Stelle, an der eine Kreatur trinken kann.
func _shore(p: Vector3) -> Vector3:
	var best := Vector3.INF
	var low := 260.0
	for r in _ground.info.river:
		var d := Vector2(r[0] - p.x, r[1] - p.z)
		if d.length() < low:
			low = d.length()
			var n := d.normalized()
			best = _ground.on(r[0] - n.x * (r[3] + 1.0), r[1] - n.y * (r[3] + 1.0))
	for l in _ground.ponds:
		var d := Vector2(l[0] - p.x, l[2] - p.z)
		if d.length() < low:
			low = d.length()
			var n := d.normalized()
			best = _ground.on(l[0] - n.x * (l[3] + 1.0), l[2] - n.y * (l[4] + 1.0))
	if best == Vector3.INF and _build != null:
		# Ohne Bach in der Nähe tut es ein Brunnen.
		for id in _build.list:
			var b: Object = _build.list[id]
			if b.kind == "well" and b.at.origin.distance_to(p) < low:
				low = b.at.origin.distance_to(p)
				best = b.at.origin + (p - b.at.origin).normalized() * 2.4
	return best


# ---------------------------------------------------------------- Handeln

func sim_tick(dt: float) -> void:
	if not _cleared:
		_cleared = true
		var nest: Vector3 = _ground.place("nest")
		if Omg.mod("structures") == null or Omg.mod("structures").near(nest, 10.0).is_empty():
			OmgLair.settle(nest)
	for id in list:
		_step(list[id], dt)
	if Omg.tick % 10 == 2:
		_brood()
		for id in list.keys():
			orders.tick(list[id])
			soul.tick(list[id])
			_watch_side(list[id])
			kin.tick(list[id])               # als Letztes: Danach ist es vielleicht nicht mehr da


func _step(c: OmgCreature, dt: float) -> void:
	c.was = c.pos
	c.yaw_was = c.yaw
	c.age += dt / DAY * float(Omg.rule("creature_growth"))
	c.lived += dt / DAY
	var frail := OmgKin.frail(c)
	var size := c.size()
	var gait := c.gait()
	if size > c.made * 1.04:
		_fit(c)
	var asleep := c.phase == "do" and c.act == "sleep"
	var cold: float = (_sky.night * 0.5 + _sky.rain * 0.6 + _sky.along(_sky.COLD) * 0.5) if _sky != null else 0.0
	c.mind.tick(dt, asleep, cold * OmgPhysique.chill(c))
	_body(c, OmgPhysique.tick(c, dt))
	if frail > 0.0 and not asleep:
		c.mind.need.fatigue = minf(c.mind.need.fatigue + dt * 0.0006 * frail, 1.0)
	var weak: float = maxf(c.mind.need.hunger, c.mind.need.thirst)
	c.attend = maxf(c.attend - dt, 0.0)
	if weak < 0.8:
		c.health = clampf(c.health + dt * 0.002 * c.genome.get_("immunity"), 0.1, 1.0)
	else:
		kin.wound(c, dt * 0.003, "hunger")
	if c.phase in ["held", "fall"]:
		lift.step(c, dt)
		c.pos.y = _ground.height(c.pos.x, c.pos.z)
		c.shell.global_transform = Transform3D(Basis(Vector3.UP, c.yaw), c.pos + Vector3.UP * c.air)
		return
	leash.step(c, dt)
	match c.phase:
		"think":
			c.speed = move_toward(c.speed, 0.0, dt * 6.0 * gait)
			c.pause -= dt
			if c.pause <= 0.0:
				_begin(c, c.mind.decide(leash.within(c, _options(c))))
		"go", "carry":
			if c.attend > 0.0:
				c.speed = move_toward(c.speed, 0.0, dt * 9.0 * gait)
			else:
				_walk(c, dt, size)
		"do":
			c.speed = move_toward(c.speed, 0.0, dt * 8.0 * gait)
			c.left -= dt
			if asleep:
				var soft: bool = c.goal.kind == "den"
				var home: int = _build.grade(int(c.goal.ref)) if soft and _build != null else 0
				c.mind.need.fatigue = maxf(c.mind.need.fatigue - dt / (45.0 if not soft else (28.0 if home < 2 else 21.0)), 0.0)
				if soft:
					c.health = minf(c.health + dt * (0.004 if home < 3 else 0.009), 1.0)
				if c.mind.need.fatigue > 0.03 and c.mind.mood.fear < 0.4:
					c.left = 1.0
			elif c.goal.kind == "person" and _town != null:
				var p: Dictionary = _town.person(int(c.goal.ref))
				if not p.is_empty():
					c.goal.pos = p.pos
			if c.left <= 0.0:
				_effect(c, size)
	c.pos.y = _ground.height(c.pos.x, c.pos.z)
	c.shell.global_transform = Transform3D(Basis(Vector3.UP, c.yaw), c.pos)
	if c.load_ != null and is_instance_valid(c.load_):
		var mouth: Vector3 = c.node.carry if c.node != null else c.pos + Vector3.UP * 2.0 * size
		c.load_.linear_velocity = (mouth - c.load_.global_position) * 12.0


func _begin(c: OmgCreature, o: Dictionary) -> void:
	if o.is_empty():
		c.pause = 2.0
		return
	c.act = o.act
	c.goal = o
	c.phase = "go"
	c.stuck = 0.0
	c.tries = 0
	c.best = 1e9
	c.way = []
	c.mind.began(o.act, o.kind)
	chose.emit(c)


func _reach(c: OmgCreature, size: float) -> float:
	match c.goal.kind:
		"self": return 1e9
		"house": return _build.list[c.goal.ref].radius + 1.6 * size if _build.list.has(c.goal.ref) else 5.0
		"hand": return 5.0 * size
		"creature": return 1.7 * (size + (list[int(c.goal.ref)].size() if list.has(int(c.goal.ref)) else size))
		"gang", "wolf": return 5.0 + 2.0 * size
		"deer": return 2.4 * size + 1.5
		"place" when c.act.begins_with("spell_"): return 9.0 + 2.6 * size
		"person", "bush", "tree", "gift", "toy": return 2.3 * size
	return 1.8 * size + 1.0


func _walk(c: OmgCreature, dt: float, size: float) -> void:
	if c.goal.kind == "person" and Omg.tick % 5 == 0:
		var p: Dictionary = _town.person(int(c.goal.ref))
		if p.is_empty():
			return _end(c)
		c.goal.pos = p.pos
	elif c.goal.kind == "creature":
		if not list.has(int(c.goal.ref)):
			return _end(c)
		c.goal.pos = list[int(c.goal.ref)].pos
	elif c.goal.kind == "hand":
		var hand: Object = Omg.mod("touch").nearest(c.pos, SIGHT * 2.0) if Omg.mod("touch") != null else null
		if hand == null:
			return _end(c)
		c.goal.pos = hand.spot
	elif c.goal.kind == "deer":
		var there: Vector3 = Omg.mod("wild").place(int(c.goal.ref))
		if there == Vector3.INF:
			return _end(c)
		c.goal.pos = there
	elif c.goal.kind in ["gang", "wolf"]:
		var prey: Vector3 = Omg.mod("wild").pack_at(int(c.goal.ref)) if c.goal.kind == "wolf" else Omg.mod("finds").prey(int(c.goal.ref))
		if prey == Vector3.INF:
			# Schon auf der Flucht: War es selbst der Grund, brüllt es hinterher.
			if c.pos.distance_to(c.goal.pos) > 14.0 + 3.0 * size:
				return _end(c)
			prey = c.pos
		c.goal.pos = prey
	var to: Vector3 = c.goal.pos - c.pos
	to.y = 0
	var d := to.length()
	if d < _reach(c, size):
		c.phase = "do"
		c.left = float(OmgMind.acts[c.act].time)
		if c.act in ["bring_wood", "bring_stone"] and c.load_ != null:
			_deliver(c)
		elif c.act == "heave" and c.load_ != null:
			c.load_.held = false
			c.load_.gravity_scale = 1.0
			c.load_.linear_velocity = Vector3(-sin(c.yaw), 0.7, -cos(c.yaw)) * 4.0
			c.load_.data["by"] = c.id
			c.load_.data["until"] = Omg.tick + 300
			c.load_ = null
			c.left = 0.8
		elif c.act == "treasure" and c.load_ != null:
			soul.store(c)
			c.left = 1.6
		return
	var dir := to / d
	while not c.way.is_empty() and Vector2(c.way[0].x - c.pos.x, c.way[0].z - c.pos.z).length() < 0.7 * size + 1.0:
		c.way.pop_front()
		c.stuck = 0.0
		c.best = 1e9
	if not c.way.is_empty():
		dir = c.way[0] - c.pos
		dir.y = 0.0
		dir = dir.normalized()
	var ahead := c.pos + dir * 3.0 * size
	if c.way.is_empty():
		dir = _steer(c, dir, d, size)
	if c.way.is_empty() and _ground.water(ahead.x, ahead.z) - _ground.height(ahead.x, ahead.z) > 1.3 * size:
		dir = dir.rotated(Vector3.UP, 1.3)
	dir = dir.normalized()
	var want := atan2(-dir.x, -dir.z)
	var turn := wrapf(want - c.yaw, -PI, PI)
	var gait := c.gait()
	c.yaw = wrapf(c.yaw + clampf(turn, -2.2 * dt / gait, 2.2 * dt / gait), -PI, PI)
	var pace := 1.7 * gait
	if c.act == "flee":
		pace = 8.0 * gait
	elif c.act == "chase":
		pace = 6.0 * gait
	elif c.act == "hunt":
		# Erst pirschen, auf den letzten Metern losstürmen.
		pace = (3.2 if d > 30.0 else 5.6) * gait
	elif c.act == "limp":
		pace = 1.05 * gait
	elif c.act == "come":
		pace = leash.pace(c, d) if c.goal.has("lead") else 6.5 * gait
	elif d > 26.0 * gait:
		pace = 3.6 * gait
	pace *= clampf(1.0 - absf(turn) * 0.7, 0.12, 1.0) * (0.6 + c.health * 0.4) * OmgPhysique.pace(c)
	c.speed = move_toward(c.speed, pace, dt * 4.5 * gait)
	c.pos += Vector3(-sin(c.yaw), 0, -cos(c.yaw)) * c.speed * dt
	if d < c.best - 0.5:
		c.best = d
		c.stuck = 0.0
	else:
		c.stuck += dt
		if c.stuck > 2.0 and c.way.is_empty():
			c.tries += 1
			if c.tries > MOST_DETOURS:
				# Kein Umweg führt hin. Früher lief es hier endlos im Kreis und verhungerte dabei.
				c.mind.feel("stress", 0.05)
				return _end(c)
			c.way = _detour(c, size)
			c.stuck = maxf(c.stuck - 1.0, 0.0) if not c.way.is_empty() else c.stuck
		if c.stuck > 9.0:
			c.mind.feel("stress", 0.05)
			_end(c)


## Kommt es geradeaus nicht weiter, sucht es auf einem Raster einen Weg um Häuser und tiefes Wasser.
## Führt keiner bis zum Ziel, nimmt es den, der am nächsten heranreicht.
func _detour(c: OmgCreature, size: float) -> Array:
	const CELLS := 48
	var goal: Vector3 = c.goal.pos
	var step := clampf(maxf(size * 0.7, Vector2(goal.x - c.pos.x, goal.z - c.pos.z).length() / (CELLS * 0.55)), 1.4, 4.0)
	var corner := Vector2((c.pos.x + goal.x) * 0.5, (c.pos.z + goal.z) * 0.5) - Vector2.ONE * step * CELLS * 0.5
	var from := Vector2i(((Vector2(c.pos.x, c.pos.z) - corner) / step).round())
	var to := Vector2i(((Vector2(goal.x, goal.z) - corner) / step).round())
	var all := Rect2i(0, 0, CELLS, CELLS)
	if not all.has_point(from):
		return []
	to = to.clamp(Vector2i.ZERO, Vector2i.ONE * (CELLS - 1))
	var grid := AStarGrid2D.new()
	grid.region = all
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for z in CELLS:
		for x in CELLS:
			var p := corner + Vector2(x, z) * step
			if not _ground.inside(p.x, p.y) or _ground.water(p.x, p.y) - _ground.height(p.x, p.y) > 1.2 * size:
				grid.set_point_solid(Vector2i(x, z))
	if _build != null:
		for id in _build.near((c.pos + goal) * 0.5, step * CELLS * 0.75):
			var b: Object = _build.list[id]
			if id == int(c.goal.ref) and c.goal.kind != "place" or b.kind in OPEN or b.top < 1.0:
				continue
			var r: float = b.radius * 0.8 + 0.65 * size
			var mid := (Vector2(b.at.origin.x, b.at.origin.z) - corner) / step
			for z in range(maxi(floori(mid.y - r / step), 0), mini(ceili(mid.y + r / step), CELLS - 1) + 1):
				for x in range(maxi(floori(mid.x - r / step), 0), mini(ceili(mid.x + r / step), CELLS - 1) + 1):
					if Vector2(x, z).distance_to(mid) * step < r:
						grid.set_point_solid(Vector2i(x, z))
	grid.set_point_solid(from, false)
	var out: Array = []
	var cells: Array[Vector2i] = grid.get_id_path(from, to, true)
	for i in range(1, cells.size()):
		# Nur Knicke merken, gerade Stücke brauchen keine Zwischenpunkte.
		if i == cells.size() - 1 or cells[i] - cells[i - 1] != cells[i + 1] - cells[i]:
			var p := corner + Vector2(cells[i]) * step
			out.append(_ground.on(p.x, p.y))
	return out


## Wählt unter gefächerten Richtungen die günstigste: nah am Ziel, mit Platz für den ganzen Körper.
## Häuser zählen voll, Bäume nur für große Tiere und als bloße Unbequemlichkeit.
func _steer(c: OmgCreature, want: Vector3, d: float, size: float) -> Vector3:
	var reach := minf(3.2 * size + 2.0, d)
	var here := Vector2(c.pos.x, c.pos.z)
	var walls: Array = []
	if _build != null:
		var mine: bool = c.goal.kind == "house" or PLACES.any(func(e: Array) -> bool: return e[2] == c.goal.kind)
		for id in _build.near(c.pos, reach + size):
			var b: Object = _build.list[id]
			if not (id == c.goal.ref and mine or b.kind in OPEN or b.top < 1.0):
				walls.append([Vector2(b.at.origin.x, b.at.origin.z) - here, b.radius * 0.8 + 0.85 * size, 1.0])
	if _flora != null and size > 1.4:
		for id in _flora.around(c.pos, reach, "wood"):
			if _flora.props(id).has("solid") and not (c.goal.kind == "tree" and id == c.goal.ref):
				walls.append([Vector2(_flora.pos[id].x, _flora.pos[id].z) - here, 0.6 * size, 0.12])
	if _flora != null:
		for id in _flora.around(c.pos, reach + 3.0, "stone"):
			if _flora.size[id] * _flora.props(id).solid > 1.2 and not (c.goal.kind == "stone" and id == c.goal.ref):
				walls.append([Vector2(_flora.pos[id].x, _flora.pos[id].z) - here, 2.2 * _flora.size[id] + 0.4 * size, 0.6])
	if walls.is_empty():
		return want
	var best := want
	var low := 1e9
	for k in 15:
		var a := ceili(k * 0.5) * 0.23 * (1.0 if k % 2 else -1.0)
		var v := want.rotated(Vector3.UP, a)
		var line := Vector2(v.x, v.z)
		var cost := absf(a) * 0.30 + absf(wrapf(atan2(-v.x, -v.z) - c.yaw, -PI, PI)) * 0.10
		for w in walls:
			# Steht es schon zu dicht an der Wand, etwa nach dem Fressen am Lager, erst weg davon.
			if w[2] >= 1.0 and w[0].length() < w[1]:
				cost += (1.0 + line.dot(w[0].normalized())) * 0.9
			var along := clampf(line.dot(w[0]), 0.0, reach)
			var gap: float = (w[0] - line * along).length() - w[1]
			if gap < 0.0:
				cost += w[2] * (0.6 - gap / w[1] * 1.6) * (1.25 - along / reach)
		if cost < low:
			low = cost
			best = v
	return best


func _effect(c: OmgCreature, size: float) -> void:
	var a: Dictionary = OmgMind.acts[c.act]
	var ok := true
	var kost := "mixed"
	var at: Vector3 = c.goal.pos
	match c.act:
		"eat_bush":
			var d: Dictionary = _flora.take(c.goal.ref)
			ok = not d.is_empty()
			if ok:
				_flora.plant(d.kind, d.xform.origin, d.size, 0.1, 0.0)
		"eat_gift":
			var t: OmgThing = _things.by_id(c.goal.ref)
			ok = t != null and not t.held
			if ok:
				_things.remove(t)
		"court":
			kin.court(c)
		"hunt":
			ok = Omg.mod("wild").pounce(int(c.goal.ref), prowess(c), c.pos, c.id)
			if not ok:
				c.mind.feel("anger", 0.05)
		"eat_field", "eat_store":
			_town.people.add_stock(_town.town_at(c.pos).id, 0, -12.0 * c.heft())
			if c.act == "eat_field":
				_town.crops.tend(c.pos, 4.0, -0.2)
		"help_field":
			_town.people.add_stock(_town.town_at(c.pos).id, 0, 10.0 * c.heft())
			_town.crops.tend(c.pos, 4.0, 0.06)
		"feed":
			var b: Object = _build.list.get(int(c.goal.ref))
			var grade: int = _build.grade(int(c.goal.ref))
			var larder: Dictionary = Omg.mod("works").larder
			var own: float = larder.get(int(c.goal.ref), 0.0) if grade >= 3 else 0.0
			ok = b != null and (own > 0.0 or _town.people.stock(b.town)[0] > 4.0)
			if ok:
				kost = fare(b.id, c)
				var price: float = float(OmgDiet.FARES[kost].cost) * c.heft()
				# Erst die eigene Kammer, dann das Lager des Dorfs.
				if own > 0.0:
					larder[b.id] = maxf(own - price, 0.0)
				_town.people.add_stock(b.town, 0, -maxf(price - own, 0.0))
				if grade >= 2:
					c.mind.feel("joy", 0.18)
					c.soul.sulk = maxf(c.soul.sulk - 40.0, 0.0)
				if grade >= 3 and c.age < ADULT:
					c.age += 0.015
		"ask_meal":
			var here: Dictionary = _town.town_at(c.pos)
			ok = _town.people.stock(here.id)[0] > _town.people.summary(here.id)[0] * 0.5
			if ok:
				_town.people.add_stock(here.id, 0, -7.0 * c.heft())
		"eat_cattle":
			ok = _town.herd.take(int(c.goal.ref) / 10, int(c.goal.ref) % 10)
		"eat_tree":
			ok = not _flora.take(c.goal.ref).is_empty()
		"heave":
			if not c.goal.has("home"):
				return _heave(c)
		"treasure":
			if c.goal.has("home"):
				return _end(c)               # liegt schon, siehe OmgSoul.store
			if not soul.act(c):
				_end(c)
			return
		"cure":
			var grade: int = _build.grade(int(c.goal.ref))
			c.health = minf(c.health + (0.35 if grade < 2 else 0.65), 1.0)
			c.mind.mood.stress = maxf(c.mind.mood.stress - 0.35, 0.0)
			c.mind.mood.fear = maxf(c.mind.mood.fear - 0.4, 0.0)
			if grade >= 3:
				soul.calm(c, 0.05)
		"train":
			var grade: int = _build.grade(int(c.goal.ref))
			c.poise = minf(c.poise + (0.0 if grade < 2 else 0.035) * (1.0 - c.poise), 1.0)
			if grade >= 3:
				c.wind = minf(c.wind + 0.03 * (1.0 - c.wind), 1.0)
				c.might = minf(c.might + 0.015 * (1.0 - c.might), 1.0)
				c.soul.ways.shy = maxf(c.soul.ways.shy - 0.015, 0.0)
		"play_yard":
			if _build.grade(int(c.goal.ref)) >= 2:
				c.poise = minf(c.poise + 0.015 * (1.0 - c.poise), 1.0)
				c.mind.need.lonely = maxf(c.mind.need.lonely - 0.1, 0.0)
		"study":
			_study(c, str(c.goal.get("order", "")))
		"practice":
			magic.practise(c)
		"spell_water", "spell_nature", "spell_fire", "spell_storm":
			ok = magic.cast(c, c.act.trim_prefix("spell_"), at)
		"eat_person":
			ok = _town.people.impact(at.x, at.z, 1.2, 9.0).size() > 0
		"smash":
			_build.strike(at + Vector3.UP * 1.5 + (c.pos - at).normalized() * 2.0, 9.0 * c.heft() * c.heft(), 1.6 + size * 0.5)
		"play":
			var t: OmgThing = _things.by_id(c.goal.ref)
			if t != null:
				t.sleeping = false
				t.spot = Vector3.INF
				t.linear_velocity = (Vector3(-sin(c.yaw), 0.9, -cos(c.yaw)) * 9.0).rotated(Vector3.UP, c.mind.rng.between(-0.6, 0.6))
		"build":
			ok = _town.help_build(int(c.goal.ref), 3.0 * c.heft())
		"douse":
			_build.douse(at, 4.0, 0.6)
		"comfort":
			_town.people.heal(at.x, at.z, 5.0, 0.4)
		"plant":
			ok = not _ground.is_wet(at.x, at.z) and _build.near(at, 2.0).is_empty() and not _town.way_under(at, 2.0)
			if ok:
				_flora.plant(["oak", "birch", "blossom", "pine"][c.mind.rng.below(4)], at, c.mind.rng.between(0.8, 1.2), 0.3, c.mind.rng.f() * TAU)
		"fight":
			ok = _town.people.impact(at.x, at.z, 1.4, 0.7).size() > 0
			kin.wound(c, 0.05 / c.heft())
		"tribute":
			var b: Object = _build.list.get(int(c.goal.ref))
			ok = b != null
			if ok:
				var got: float = minf(_town.people.stock(b.town)[0], 22.0 * c.heft())
				_town.people.add_stock(b.town, 0, -got)
				_town.people.add_stock(0, 0, got)
				Omg.events.send("notice", {"key": "life.tribute", "args": {"name": c.name, "n": int(got)}, "tone": ""})
		"bring_wood", "bring_stone":
			if not c.goal.has("home"):
				c.load_ = _flora.uproot(c.goal.ref)
				var store: Object = _build.list.get(_town.town_at(c.pos).get("store", 0))
				if c.load_ == null or store == null:
					return _end(c)
				c.load_.gravity_scale = 0.0
				c.load_.held = true
				var from := c.goal
				c.goal = {"act": c.act, "kind": "tree", "pos": store.at.origin + store.at.basis.z * 5.0, "ref": 0, "home": true}
				if from.has("order"):
					c.goal.order = from.order
				c.phase = "carry"
				c.best = 1e9
				c.stuck = 0.0
				return
	if ok and c.act != "treasure":
		ok = kin.act(c) and soul.act(c)
	if ok:
		var hunger: float = c.mind.need.hunger
		var fills: float = OmgDiet.FARES[kost].fills if c.act == "feed" else -float(a.needs.get("hunger", 0.0))
		c.mind.finished(c.act, c.goal.kind, c.pos, 1.0, fills)
		if a.needs.has("hunger"):
			var worth := OmgDiet.worth(c.act, kost)
			_body(c, OmgPhysique.meal(c, fills, hunger - float(c.mind.need.hunger), worth[0], worth[1]))
		_body(c, OmgPhysique.train(c, c.act, c.goal.get("load", 1.0)))
		orders.finished(c)
		if a.has("deed") and _town != null:
			_town.deed(a.deed[0], at, 45.0, a.deed[1], a.deed[2], a.deed[3])
		did.emit(c, c.act)
		Omg.events.send("creature_act", {"id": c.id, "act": c.act, "pos": c.pos})
	_end(c)


## Der Körper hat sich sichtbar verändert: rund, dürr oder muskulös.
func _body(c: OmgCreature, what: String) -> void:
	if what == "":
		return
	Omg.events.send("creature_body", {"id": c.id, "what": what, "pos": c.pos})
	Omg.events.send("notice", {"key": "life.body.now." + what, "args": {"name": c.name}, "tone": {"thin": "bad", "strong": "good"}.get(what, "")})
	if Omg.mod("advisors") != null:
		Omg.mod("advisors").remark("body_" + what)


## Wie oft ein Sprung auf Wild gelingt: Kraft, Mut und vor allem Übung.
func prowess(c: OmgCreature) -> float:
	return 0.28 + 0.3 * c.might + 0.2 * c.mind.genes.courage + 0.2 * c.poise + 0.03 * minf(c.mind.tried.get("hunt:deer", 0), 12.0)


## Unterricht: Ohne Wunsch des Gottes lernt es, was zu seinem Wesen passt.
func _study(c: OmgCreature, lesson: String) -> void:
	if not LESSONS.has(lesson):
		lesson = "lesson_fear" if c.mind.moral < -0.35 else ["lesson_work", "lesson_kind", "lesson_manners"][c.mind.rng.below(3)]
	var l: Array = LESSONS[lesson]
	# In der Bibliothek mit den Riesenbüchern bleibt mehr hängen, und Rätsel machen auch Dickschädel geduldig.
	var wise: bool = _build != null and _build.grade(int(c.goal.ref)) >= 3
	if wise:
		c.soul.ways.stubborn = maxf(c.soul.ways.stubborn - 0.02, 0.0)
		c.mind.need.bored = maxf(c.mind.need.bored - 0.2, 0.0)
	for k: String in l[0]:
		c.mind._teach(k.get_slice(":", 0), k.get_slice(":", 1), l[1], 0.24 if wise else 0.16)
	c.mind.moral = clampf(c.mind.moral + l[2], -1.0, 1.0)


func _deliver(c: OmgCreature) -> void:
	var t := c.load_
	c.load_ = null
	if is_instance_valid(t):
		_town.give(t, _town.town_at(c.pos).id)
	c.left = 0.4


func _end(c: OmgCreature) -> void:
	if c.load_ != null and is_instance_valid(c.load_):
		c.load_.held = false
		c.load_.gravity_scale = 1.0
	c.load_ = null
	c.phase = "think"
	c.act = ""
	c.pause = c.mind.rng.between(0.6, 2.5)


# ---------------------------------------------------------------- Zeigen

func _show_at(c: OmgCreature, alpha: float) -> void:
	var at := c.was.lerp(c.pos, alpha)
	at.y = _ground.height(at.x, at.z) + lerpf(c.air_was, c.air, alpha)
	var s := c.size()
	var turn := lerp_angle(c.yaw_was, c.yaw, alpha)
	var fwd := Vector3(-sin(turn), 0, -cos(turn))
	var tilt := atan2(_ground.height(at.x + fwd.x * s, at.z + fwd.z * s) - _ground.height(at.x - fwd.x * s, at.z - fwd.z * s), 2.0 * s)
	if c.air > 0.05:
		tilt = 0.0
	c.node.global_transform = Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt * 0.7)).scaled(Vector3.ONE * s), at)


## Haltung zu einer Tat. Eigene Gesten (`show`) gelten, sobald die Puppe sie beherrscht.
func _pose(act: String) -> String:
	var a: Dictionary = OmgMind.acts[act]
	return str(a.show) if OmgPuppet.POSES.has(a.get("show", "")) else str(a.pose)


## Die Höhle erscheint, sobald ihr Platz geräumt ist.
func _show_lair() -> void:
	if _lair == null and _cleared and Omg.mod("structures") != null and Omg.mod("structures").near(_ground.place("nest"), 6.0).is_empty():
		_lair = OmgLair.new()
		_root.add_child(_lair)
		_lair.place(_ground.place("nest"))


func _process(_delta: float) -> void:
	if _root == null:
		return
	_show_lair()
	var cam := get_viewport().get_camera_3d()
	for id in list:
		var c: OmgCreature = list[id]
		if c.node == null:
			continue
		_show_at(c, clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0))
		var n := c.node
		n.acting.sample(c)
		n.size = c.size()
		n.speed = c.speed
		n.air = c.air
		n.kick = 0.35 if lift.like(c) > 0.0 else 1.0
		n.turning = wrapf(c.yaw - c.yaw_was, -PI, PI) * Omg.SIM_HZ
		var h := c.mind.happiness()
		n.joy = lerpf(n.joy, h, 0.05)
		n.anger = c.mind.mood.anger
		n.fear = c.mind.mood.fear
		n.build(c.fat, c.might)
		n.aged(OmgKin.frail(c))
		n.pose = _pose(c.act) if c.phase == "do" else ("cower" if c.mind.mood.fear > 0.75 else "stand")
		var hand := Omg.mod("hand")
		if c.phase == "do" and c.goal.kind != "self":
			n.look_at_ = c.goal.pos
		elif hand != null and hand.enabled and hand.root != null and hand.spot.distance_to(c.pos) < 30.0 * c.made:
			n.look_at_ = hand.root.global_position
		elif c.phase == "go" and c.goal.kind != "self":
			n.look_at_ = c.goal.pos + Vector3.UP * 1.5 * c.made
		else:
			n.look_at_ = Vector3.INF
		if cam != null:
			n.detail(cam.global_position.distance_to(c.pos))


## Auftragsmenü und Erbgutkarte.
func dismiss() -> bool:
	if menu != null and menu._open:
		menu.close()
		return true
	if card != null and card._box.visible:
		card.close()
		return true
	return false


const LIVE := ["pos", "yaw", "age", "health", "act", "goal", "phase", "left", "stuck", "tries", "best", "way", "speed", "pause", "attend", "wooed", "orders", "might", "fat", "craft", "lead", "plan", "fuel", "side", "wind", "poise", "held", "air", "air_was", "fly", "patience", "from", "soul", "lived", "stage", "spent", "ends", "mate", "name"]


func sync_extra() -> bool:
	return true


## Für den Netzabgleich zählt auch, was ein Tier gerade tut.
func sync_state() -> Dictionary:
	var out: Dictionary = {}
	for id in list:
		var c: OmgCreature = list[id]
		var d := {"mind": c.mind.pack(), "load": c.load_.id if is_instance_valid(c.load_) else 0}
		for k in LIVE:
			d[k] = c.get(k)
		out[id] = d
	return {"live": out, "all": save_state()}


func sync_apply(s: Dictionary) -> void:
	if s.live.keys() != list.keys():
		load_state(s.all)
	for id in s.live:
		var c: OmgCreature = list.get(id)
		if c == null:
			continue
		var d: Dictionary = s.live[id]
		for k in LIVE:
			c.set(k, d[k])
		c.mind.unpack(d.mind)
		c.load_ = Omg.mod("things").by_id(d.load)
	book = s.all.book
	kin.forget()
	blessing = s.all.blessing
	chosen = s.all.get("chosen", 0)
	fares = s.all.fares
	_cleared = s.all.get("cleared", true)
	_next = s.all.next
	_rng.state = s.all.rng


func save_state() -> Dictionary:
	return {"list": list.values().map(func(c: OmgCreature) -> Dictionary: return c.pack()), "book": book, "next": _next, "chosen": chosen, "blessing": blessing, "fares": fares, "rng": _rng.state, "cleared": _cleared}


func load_state(s: Dictionary) -> void:
	for id in list:
		if list[id].node != null:
			list[id].node.queue_free()
		list[id].shell.queue_free()
	list.clear()
	for d in s.list:
		var c := OmgCreature.unpack(d)
		if c == null:
			Omg.log.error("life", "Kreatur mit ungültigem Erbgut übersprungen")
			continue
		_enter(c)
	book = s.book
	kin.forget()
	# Ältere Stände führen Fellfarbe, Zeichnung und Hornlänge nicht im Stammbuch.
	for c: OmgCreature in list.values():
		if book.has(c.id):
			book[c.id].merge(looks(c.genome))
	blessing = s.get("blessing", "")
	chosen = s.get("chosen", 0)
	fares = s.get("fares", {})
	_cleared = s.get("cleared", false)
	_next = s.next
	_rng.state = s.rng


## Hinweise in der Welt: offene Aufträge an ihrem Ziel, nur vor Ort zu sehen, siehe OmgAlerts.
func alerts() -> Array:
	var out: Array = []
	for c: OmgCreature in list.values():
		if c.spent > 0.0 or c.ends >= 0.0:
			out.append({"id": "kin:%d" % c.id, "pos": c.pos, "sign": "paw", "tone": "bad" if c.spent > 0.0 else "", "level": 1, "text": "alerts.spent" if c.spent > 0.0 else "alerts.farewell", "args": {"name": c.name}})
		for i in c.orders.size():
			var o: Dictionary = c.orders[i]
			out.append({"id": "order:%d:%d" % [c.id, i], "pos": o.at, "sign": OmgOrderMenu.SIGNS.get(o.kind, "paw"), "tone": OmgOrders.KINDS[o.kind].tone, "level": 0, "text": "alerts.order", "args": {"name": c.name, "what": Omg.loc.text("life.order." + o.kind)}})
	return out
