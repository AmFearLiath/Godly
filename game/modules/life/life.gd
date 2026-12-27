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
## Bauten der Kreatur: Wirkung, Tat, Zielart, Abstand vor der Mitte
const PLACES := [["den", "sleep", "den", 0.5], ["feed", "feed", "trough", 3.4], ["train", "train", "yard", 1.6], ["toys", "play_yard", "toys", 1.0], ["show", "show", "arena", 0.0]]

var list: Dictionary = {}
## Stammbuch aller je geborenen Kreaturen: id -> {name, mother, father, born, female}
var book: Dictionary = {}
var orders := OmgOrders.new(self)
var menu: OmgOrderMenu
var _next := 1
var _rng := OmgRng.new()
var _ground: OmgModule
var _flora: OmgModule
var _build: OmgModule
var _town: OmgModule
var _things: OmgModule
var _sky: OmgModule
var _root: Node3D


func setup() -> void:
	OmgGenome.load_table()
	OmgMind.acts = JSON.parse_string(FileAccess.get_file_as_string("res://modules/life/acts.json"))
	Omg.events.define("creature_act", {"id": TYPE_INT, "act": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("creature_reward", {"id": TYPE_INT, "amount": TYPE_FLOAT, "act": TYPE_STRING})
	Omg.events.define("egg_laid", {"thing": TYPE_INT, "mother": TYPE_INT, "father": TYPE_INT})
	Omg.events.define("hatched", {"id": TYPE_INT, "mother": TYPE_INT, "father": TYPE_INT})
	Omg.events.define("order_done", {"id": TYPE_INT, "kind": TYPE_STRING, "tone": TYPE_STRING})
	Omg.events.define("order_refused", {"id": TYPE_INT, "kind": TYPE_STRING, "why": TYPE_STRING})
	Omg.events.define("slap", {"id": TYPE_INT, "power": TYPE_FLOAT})


func start() -> void:
	Omg.actions.define("order", func(e: Dictionary, _who: int) -> bool: return orders.give(list[e.creature], e.kind, e.ref, e.at, e.again), {"right": "act", "rate": 4.0, "check": func(e: Dictionary, _who: int) -> bool:
		return e.get("creature") is int and list.has(e.creature) and e.get("kind") is String and e.get("ref") is int and e.get("again") is bool and e.get("at") is Vector3 and e.at.is_finite() and _ground.inside(e.at.x, e.at.z)})
	Omg.actions.define("order_clear", func(e: Dictionary, _who: int) -> bool:
		list[e.creature].orders.clear()
		return true, {"right": "act", "rate": 4.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("creature") is int and list.has(e.creature)})
	if not Omg.is_headless():
		menu = OmgOrderMenu.new()
		add_child(menu)
	Omg.actions.define("call", func(e: Dictionary, _who: int) -> bool: return summon(e.at), {"right": "act", "rate": 2.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("at") is Vector3 and e.at.is_finite() and _ground.inside(e.at.x, e.at.z)})
	Omg.events.on("miracle", func(e: Dictionary) -> void:
		if e.kind == "heal" and _things != null:
			for t in _things.list:
				if is_instance_valid(t) and t.kind == "egg" and t.global_position.distance_to(e.pos) < 18.0:
					t.data.warm = float(t.data.warm) + 0.35)
	Omg.events.on("stroke", func(e: Dictionary) -> void:
		if list.has(e.id):
			list[e.id].attend = 1.2
		praise(e.id, clampf(e.amount / 900.0, 0.0, 0.5)))
	Omg.events.on("slap", func(e: Dictionary) -> void: praise(e.id, -clampf(e.power, 0.2, 1.0)))
	# Taten des Gottes, die Kreaturen in der Nähe abschauen
	if Omg.mod("settlement") != null:
		Omg.events.on("gift", func(e: Dictionary) -> void: _show(e.pos, "bring_wood" if e.what == "wood" else "help_field"))
	if Omg.mod("camera") != null:
		Omg.mod("camera").solids.append(func() -> Array:
			var out: Array = []
			for c: OmgCreature in list.values():
				out.append_array(c.bulk())
			return out)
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


func world_ready() -> void:
	if Omg.world.get("creature", true):
		var mid: Vector3 = _ground.place("village")
		var c := create(OmgGenome.wild(_rng), mid + Vector3(-16, 0, 15), {"name": Omg.world.get("creature_name", "Brumm")})
		c.yaw = -0.8


func world_end() -> void:
	list.clear()
	book.clear()
	_next = 1
	_root.queue_free()
	_root = null


func create(genome: OmgGenome, at: Vector3, o: Dictionary = {}) -> OmgCreature:
	var c := OmgCreature.new()
	c.id = _next
	_next += 1
	c.genome = genome
	c.mind = OmgMind.new(genome, _rng.u32())
	c.name = str(o.get("name", "Nr. %d" % c.id))
	c.female = o.get("female", _rng.chance(0.5))
	c.mother = int(o.get("mother", 0))
	c.father = int(o.get("father", 0))
	c.age = float(o.get("age", 1.2))
	c.pos = _ground.on(at.x, at.z)
	c.was = c.pos
	book[c.id] = {"name": c.name, "mother": c.mother, "father": c.father, "born": Omg.tick, "female": c.female}
	_enter(c)
	hatched.emit(c)
	return c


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
		c.node = OmgPuppet.new()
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
	c.shape.radius = 0.76 * c.made
	c.shape.height = 3.1 * c.made
	(c.shell.get_child(0) as CollisionShape3D).position = Vector3(0, 1.42, 0.12) * c.made
	var top := c.shell.get_child(1) as CollisionShape3D
	(top.shape as SphereShape3D).radius = OmgCreature.BULK[2][1] * c.made
	top.position = OmgCreature.BULK[2][0] * c.made


## Nachwuchs aus zwei Eltern. Verwandtschaft senkt die Vielfalt und damit die Gesundheit.
func breed(a: int, b: int) -> OmgCreature:
	var x: OmgCreature = list.get(a)
	var y: OmgCreature = list.get(b)
	if x == null or y == null or x.female == y.female:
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
	for j in 21:
		for i in 25:
			var v := j / 20.0 * PI
			var u := i / 24.0 * TAU
			var r := sin(v) * 0.6 * (1.0 + 0.16 * cos(v) * -1.0)
			var spot := sin(u * 5.0 + j * 1.7) * sin(v * 9.0 + i * 0.6)
			st.set_color(base.lerp(Color(0.42, 0.24, 0.16), smoothstep(0.35, 0.6, spot) * 0.8))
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
	if t.global_position.distance_to(_ground.place("nest")) < NEST or _brooding(t.global_position):
		return true
	for c in list.values():
		if c.age >= ADULT and c.pos.distance_to(t.global_position) < 6.0 * c.size():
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
			t.data.warm = float(t.data.warm) + (2.0 if _brooding(t.global_position) else 1.0) / BROOD
		if t.data.warm >= 1.0:
			var d: Dictionary = t.data
			var at: Vector3 = t.global_position
			_things.remove(t)
			var c := create(OmgGenome.unpack(d.genome), at, {"mother": d.mother, "father": d.father, "female": d.female, "age": d.age})
			var fx := Omg.mod("fx")
			if fx != null:
				fx.burst("magic", at + Vector3.UP, 1.2)
			Omg.events.send("hatched", {"id": c.id, "mother": c.mother, "father": c.father})


## Partner in Sichtweite, mit dem ein Tier Nachwuchs haben könnte.
func _mate(c: OmgCreature) -> OmgCreature:
	if c.age < ADULT or c.health < 0.6:
		return null
	for o: OmgCreature in list.values():
		if o != c and o.female != c.female and o.age >= ADULT and o.pos.distance_to(c.pos) < SIGHT * 2.0 and not c.id in [o.mother, o.father] and not o.id in [c.mother, c.father]:
			return o
	return null


## Balz geglückt: Das Weibchen legt nach genug gemeinsamer Zeit ein Ei.
func _court(c: OmgCreature) -> void:
	var o: OmgCreature = list.get(int(c.goal.ref))
	if o == null or _mate(c) == null:
		return
	o.mind.feel("joy", 0.2)
	var ma := c if c.female else o
	var pa := o if c.female else c
	ma.wooed += 1
	if ma.wooed >= 3 and list.size() < 8:
		ma.wooed = -6
		lay(OmgGenome.child(ma.genome, pa.genome, _rng), ma.pos + Vector3(2.5, 0, 2.5), {"mother": ma.id, "father": pa.id})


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
	_end(best)
	_begin(best, {"act": "come", "kind": "place", "pos": _ground.on(at.x, at.z), "ref": 0, "dist": best.pos.distance_to(at), "why": [], "total": 0.0})
	return true


## Lob oder Strafe durch die göttliche Hand.
func praise(id: int, amount: float) -> void:
	var c: OmgCreature = list.get(id)
	if c == null or absf(amount) < 0.005:
		return
	c.mind.reward(amount, c.pos)
	if c.phase == "do" and amount < -0.2 and c.act != "sleep":
		_end(c)
	Omg.events.send("creature_reward", {"id": id, "amount": amount, "act": c.mind.recent[-1][1] if c.mind.recent.size() > 0 else ""})


func _show(at: Vector3, act: String) -> void:
	for id in list:
		if list[id].pos.distance_to(at) < 160.0:
			list[id].mind.watch(act)


func label(id: int) -> String:
	return list[id].name if list.has(id) else ""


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
	if _flora != null:
		for need in [["food", "eat_bush", "bush"], ["wood", "bring_wood", "tree"]]:
			if need[0] == "wood" and _town == null:
				continue
			var near: PackedInt32Array = _flora.around(c.pos, SIGHT * 0.6, need[0])
			if near.size() > 0:
				var id := near[c.mind.rng.below(near.size())]
				add.call(need[1], need[2], (_flora.xform(id) as Transform3D).origin, id)
	if _things != null:
		for t in _things.list:
			if is_instance_valid(t) and not t.held and t.kind in ["plant", "piece"] and t.global_position.distance_to(c.pos) < SIGHT * 0.6:
				var food: bool = t.kind == "plant" and _flora.info[t.data.kind].has("food")
				if food or t.mass < 900.0 * c.made:
					add.call("eat_gift" if food else "play", "gift" if food else "toy", t.global_position, t.id)
					break
	var works := Omg.mod("works")
	if works != null:
		for e in PLACES:
			var b: Object = works.spot(e[0], c.pos, SIGHT * 1.6)
			if b != null:
				add.call(e[1], e[2], b.at * Vector3(0, 0, e[3]), b.id)
	var love := _mate(c)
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
	out.append_array(orders.options(c))
	if c.mind.mood.fear > 0.35:
		var away := (c.pos - _scare_from(c)).normalized()
		add.call("flee", "danger", _ground.on(c.pos.x + away.x * 45.0, c.pos.z + away.z * 45.0))
	return out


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
	for id in list:
		_step(list[id], dt)
	if Omg.tick % 10 == 2:
		_brood()
		for id in list:
			orders.tick(list[id])


func _step(c: OmgCreature, dt: float) -> void:
	c.was = c.pos
	c.yaw_was = c.yaw
	c.age += dt / DAY * float(Omg.rule("creature_growth"))
	var size := c.size()
	var gait := c.gait()
	if size > c.made * 1.04:
		_fit(c)
	var asleep := c.phase == "do" and c.act == "sleep"
	var cold: float = (_sky.night * 0.5 + _sky.rain * 0.6) if _sky != null else 0.0
	c.mind.tick(dt, asleep, cold)
	var weak: float = maxf(c.mind.need.hunger, c.mind.need.thirst)
	c.attend = maxf(c.attend - dt, 0.0)
	c.health = clampf(c.health + dt * (0.002 * c.genome.get_("immunity") if weak < 0.8 else -0.003), 0.1, 1.0)
	match c.phase:
		"think":
			c.speed = move_toward(c.speed, 0.0, dt * 6.0 * gait)
			c.pause -= dt
			if c.pause <= 0.0:
				_begin(c, c.mind.decide(_options(c)))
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
				c.mind.need.fatigue = maxf(c.mind.need.fatigue - dt / (28.0 if soft else 45.0), 0.0)
				if soft:
					c.health = minf(c.health + dt * 0.004, 1.0)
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
	c.best = 1e9
	c.mind.began(o.act, o.kind)
	chose.emit(c)


func _reach(c: OmgCreature, size: float) -> float:
	match c.goal.kind:
		"self": return 1e9
		"house": return _build.list[c.goal.ref].radius + 1.6 * size if _build.list.has(c.goal.ref) else 5.0
		"hand": return 5.0 * size
		"creature": return 3.4 * size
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
	var to: Vector3 = c.goal.pos - c.pos
	to.y = 0
	var d := to.length()
	if d < _reach(c, size):
		c.phase = "do"
		c.left = float(OmgMind.acts[c.act].time)
		if c.act in ["bring_wood", "bring_stone"] and c.load_ != null:
			_deliver(c)
		return
	var dir := to / d
	var ahead := c.pos + dir * 3.0 * size
	dir = _steer(c, dir, d, size)
	if _ground.water(ahead.x, ahead.z) - _ground.height(ahead.x, ahead.z) > 1.3 * size:
		dir = dir.rotated(Vector3.UP, 1.3)
	dir = dir.normalized()
	var want := atan2(-dir.x, -dir.z)
	var turn := wrapf(want - c.yaw, -PI, PI)
	var gait := c.gait()
	c.yaw = wrapf(c.yaw + clampf(turn, -2.2 * dt / gait, 2.2 * dt / gait), -PI, PI)
	var pace := 1.7 * gait
	if c.act == "flee":
		pace = 8.0 * gait
	elif c.act == "come":
		pace = 6.5 * gait
	elif d > 26.0 * gait:
		pace = 3.6 * gait
	pace *= clampf(1.0 - absf(turn) * 0.7, 0.12, 1.0) * (0.6 + c.health * 0.4)
	c.speed = move_toward(c.speed, pace, dt * 4.5 * gait)
	c.pos += Vector3(-sin(c.yaw), 0, -cos(c.yaw)) * c.speed * dt
	if d < c.best - 0.5:
		c.best = d
		c.stuck = 0.0
	else:
		c.stuck += dt
		if c.stuck > 9.0:
			c.mind.feel("stress", 0.05)
			_end(c)


## Wählt unter gefächerten Richtungen die günstigste: nah am Ziel, mit Platz für den ganzen Körper.
## Häuser zählen voll, Bäume nur für große Tiere und als bloße Unbequemlichkeit.
func _steer(c: OmgCreature, want: Vector3, d: float, size: float) -> Vector3:
	var reach := minf(3.2 * size + 2.0, d)
	var here := Vector2(c.pos.x, c.pos.z)
	var walls: Array = []
	if _build != null:
		for id in _build.near(c.pos, reach + size):
			var b: Object = _build.list[id]
			if not (id == c.goal.ref and c.goal.kind in ["house", "den", "trough", "yard", "toys", "arena"] or b.kind == "bridge" or b.top < 1.0):
				walls.append([Vector2(b.at.origin.x, b.at.origin.z) - here, b.radius * 0.8 + 0.85 * size, 1.0])
	if _flora != null and size > 1.4:
		for id in _flora.around(c.pos, reach, "wood"):
			if _flora.props(id).has("solid") and not (c.goal.kind == "tree" and id == c.goal.ref):
				walls.append([Vector2(_flora.pos[id].x, _flora.pos[id].z) - here, 0.6 * size, 0.12])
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
			_court(c)
		"eat_field", "eat_store":
			_town.people.add_stock(_town.town_at(c.pos).id, 0, -12.0 * c.heft())
		"help_field":
			_town.people.add_stock(_town.town_at(c.pos).id, 0, 10.0 * c.heft())
		"feed":
			var b: Object = _build.list.get(int(c.goal.ref))
			ok = b != null and _town.people.stock(b.town)[0] > 4.0
			if ok:
				_town.people.add_stock(b.town, 0, -7.0 * c.heft())
		"train":
			c.might = minf(c.might + 0.04 * (1.0 - c.might), 1.0)
		"eat_person":
			ok = _town.people.impact(at.x, at.z, 1.2, 9.0).size() > 0
		"smash":
			_build.strike(at + Vector3.UP * 1.5 + (c.pos - at).normalized() * 2.0, 9.0 * c.heft() * c.heft(), 1.6 + size * 0.5)
		"play":
			var t: OmgThing = _things.by_id(c.goal.ref)
			if t != null:
				t.sleeping = false
				t.linear_velocity = (Vector3(-sin(c.yaw), 0.9, -cos(c.yaw)) * 9.0).rotated(Vector3.UP, c.mind.rng.between(-0.6, 0.6))
		"build":
			ok = _town.help_build(int(c.goal.ref), 3.0 * c.heft())
		"douse":
			_build.douse(at, 4.0, 0.6)
		"comfort":
			_town.people.heal(at.x, at.z, 5.0, 0.4)
		"plant":
			ok = not _ground.is_wet(at.x, at.z) and _build.near(at, 2.0).is_empty()
			if ok:
				_flora.plant(["oak", "birch", "blossom", "pine"][c.mind.rng.below(4)], at, c.mind.rng.between(0.8, 1.2), 0.3, c.mind.rng.f() * TAU)
		"fight":
			ok = _town.people.impact(at.x, at.z, 1.4, 0.7).size() > 0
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
	if ok:
		c.mind.finished(c.act, c.goal.kind, c.pos)
		orders.finished(c)
		if a.has("deed") and _town != null:
			_town.deed(a.deed[0], at, 45.0, a.deed[1], a.deed[2], a.deed[3])
		did.emit(c, c.act)
		Omg.events.send("creature_act", {"id": c.id, "act": c.act, "pos": c.pos})
	_end(c)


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
	at.y = _ground.height(at.x, at.z)
	var s := c.size()
	var turn := lerp_angle(c.yaw_was, c.yaw, alpha)
	var fwd := Vector3(-sin(turn), 0, -cos(turn))
	var tilt := atan2(_ground.height(at.x + fwd.x * s, at.z + fwd.z * s) - _ground.height(at.x - fwd.x * s, at.z - fwd.z * s), 2.0 * s)
	c.node.global_transform = Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt * 0.7)).scaled(Vector3.ONE * s), at)


func _process(_delta: float) -> void:
	if _root == null:
		return
	var cam := get_viewport().get_camera_3d()
	for id in list:
		var c: OmgCreature = list[id]
		if c.node == null:
			continue
		_show_at(c, clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0))
		var n := c.node
		n.size = c.size()
		n.speed = c.speed
		n.turning = wrapf(c.yaw - c.yaw_was, -PI, PI) * Omg.SIM_HZ
		var h := c.mind.happiness()
		n.joy = lerpf(n.joy, h, 0.05)
		n.anger = c.mind.mood.anger
		n.fear = c.mind.mood.fear
		n.pose = str(OmgMind.acts[c.act].pose) if c.phase == "do" else ("cower" if c.mind.mood.fear > 0.75 else "stand")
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


const LIVE := ["pos", "yaw", "age", "health", "act", "goal", "phase", "left", "stuck", "best", "speed", "pause", "attend", "wooed", "orders", "might"]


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
	_next = s.all.next
	_rng.state = s.all.rng


func save_state() -> Dictionary:
	return {"list": list.values().map(func(c: OmgCreature) -> Dictionary: return c.pack()), "book": book, "next": _next, "rng": _rng.state}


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
	_next = s.next
	_rng.state = s.rng
