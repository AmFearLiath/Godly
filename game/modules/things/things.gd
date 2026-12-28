extends OmgModule
## Lose Körper mit echter Physik. Alles, was gegriffen, geworfen oder zerbrochen
## wurde, läuft hier durch; andere Module reagieren auf `hit`, `settled` und `splash`.

## Aufprall: Körper, getroffener Körper (RID), Ort, Wucht in Kilojoule.
signal hit(thing: OmgThing, other: RID, at: Vector3, energy: float)
signal settled(thing: OmgThing)
signal splash(thing: OmgThing, at: Vector3, speed: float)

const LIMIT := 320

var root: Node3D
var list: Array[OmgThing] = []
var _ground: OmgModule
## Art -> Callable(data) -> Beschreibung. Module melden hier an, wie ihre losen Teile aussehen.
var makers: Dictionary = {}
## Art fester Körper -> [Callable(RID) -> Nummer oder -1, Callable(Nummer) -> RID]; damit Treffer übers Netz gehen.
var solids: Dictionary = {}

var _next := 1
var _index: Dictionary = {}


func setup() -> void:
	# Aufprälle entscheidet nur, wer über die Welt entscheidet; Clients spielen sie nach.
	Omg.actions.define("impact", _impact, {"world": true})
	Omg.actions.define("vanish", func(e: Dictionary, _who: int) -> void: remove(by_id(e.id)), {"world": true})


func world_begin(_p: Dictionary) -> void:
	_ground = Omg.mod("terrain")
	_next = 1
	_index.clear()
	root = Node3D.new()
	root.name = "Things"
	add_child(root)


func world_end() -> void:
	list.clear()
	if root != null:
		root.queue_free()
		root = null


## Erzeugt einen Körper aus angemeldeter Art und einfachen Daten; so lässt er sich auch laden.
func make(kind: String, data: Dictionary, x: Transform3D, velocity := Vector3.ZERO, spin := Vector3.ZERO) -> OmgThing:
	var d: Dictionary = makers[kind].call(data)
	d.kind = kind
	d.data = data
	d.xform = x
	d.velocity = velocity
	d.spin = spin
	return spawn(d)


## Erzeugt einen losen Körper.
## `d`: kind, xform, mass, shapes [[Form, Lage], ...]; wahlweise mesh, scale, view, center, velocity, spin, data, volume, hard, layer
func spawn(d: Dictionary) -> OmgThing:
	var t := OmgThing.new()
	t.id = _next
	_next += 1
	_index[t.id] = t
	t.kind = d.kind
	t.data = d.get("data", {})
	t.mass = maxf(float(d.mass), 0.5)
	t.volume = d.get("volume", t.mass / 600.0)
	t.hard = d.get("hard", 0.5)
	t.collision_layer = d.get("layer", 4)
	t.collision_mask = OmgThing.MASK
	t.contact_monitor = true
	t.max_contacts_reported = 4
	t.continuous_cd = true
	t.angular_damp = 0.25
	t.physics_material_override = PhysicsMaterial.new()
	t.physics_material_override.friction = d.get("friction", 0.8)
	t.physics_material_override.bounce = d.get("bounce", 0.08)
	for s in d.shapes:
		var c := CollisionShape3D.new()
		c.shape = s[0]
		c.transform = s[1]
		t.add_child(c)
	t.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	t.center_of_mass = d.get("center", d.shapes[0][1].origin)
	if d.get("mesh") != null:
		var m := MeshInstance3D.new()
		m.mesh = d.mesh
		m.scale = Vector3.ONE * float(d.get("scale", 1.0))
		t.add_child(m)
	if d.get("view") != null:
		t.add_child(d.view)
	t.transform = Transform3D(d.xform.basis.orthonormalized(), d.xform.origin)
	t.linear_velocity = d.get("velocity", Vector3.ZERO)
	t.angular_velocity = d.get("spin", Vector3.ZERO)
	t.before = t.linear_velocity
	t.spot = d.xform.origin if t.linear_velocity == Vector3.ZERO else Vector3.INF
	root.add_child(t)
	list.append(t)
	if list.size() > LIMIT:
		for old in list:
			if old.kind == "piece" and not old.held:
				remove(old)
				break
	return t


func by_id(id: int) -> OmgThing:
	var t: Variant = _index.get(id)
	return t if is_instance_valid(t) else null


func remove(t: OmgThing) -> void:
	if t == null:
		return
	list.erase(t)
	if is_instance_valid(t):
		_index.erase(t.id)
		t.queue_free()


## Wucht 0,5·m·v² in Kilojoule, nur der Anteil senkrecht zur Trefferfläche.
func report(t: OmgThing, other: RID, at: Vector3, speed: float) -> void:
	if Omg.authority and is_instance_valid(t) and list.has(t):
		var into := ["", 0]
		for k in solids:
			var n: int = solids[k][0].call(other)
			if n >= 0:
				into = [k, n]
		_send("hit", t, at, 0.0005 * t.mass * speed * speed * t.hard, into)


func _send(what: String, t: OmgThing, at: Vector3, power: float, into := ["", 0]) -> void:
	Omg.actions.run("impact", {"what": what, "id": t.id, "at": at, "power": power, "into": into, "x": t.global_transform, "v": t.linear_velocity, "before": t.before, "burning": t.burning}, 0)


func _impact(e: Dictionary, _who: int) -> void:
	var t := by_id(e.id)
	if t == null:
		return
	if not Omg.authority:
		t.global_transform = e.x
		t.linear_velocity = e.v
		t.before = e.before
		t.burning = e.burning
	match e.what:
		"hit": hit.emit(t, solids[e.into[0]][1].call(e.into[1]) if solids.has(e.into[0]) else RID(), e.at, e.power)
		"settled":
			t.spot = e.x.origin
			settled.emit(t)
		"splash": splash.emit(t, e.at, e.power)


## Druckwelle: stößt lose Körper fort. `power` in Meter je Sekunde im Zentrum für 100 kg.
func blast(at: Vector3, r: float, power: float) -> void:
	for t in list:
		var d := t.global_position - at
		if d.length() < r and not t.held:
			t.sleeping = false
			t.linear_velocity += (d.normalized() + Vector3.UP * 0.6) * power * (1.0 - d.length() / r) * clampf(sqrt(100.0 / t.mass), 0.12, 2.0)


func _physics_process(delta: float) -> void:
	if root == null:
		return
	for t in list.duplicate():
		if not is_instance_valid(t) or t.held:
			continue
		if t.sleeping or t.linear_velocity.length_squared() < 0.04:
			t.rested += delta
			# Rundes kriecht am Hang langsam weiter; nach einem Meter zieht die Ruhelage nach.
			if Omg.authority and t.rested > 1.2 and (t.rested - delta <= 1.2 or t.spot.distance_to(t.global_position) > 1.0):
				_send("settled", t, t.global_position, 0.0)
			continue
		t.rested = 0.0
		var p: Vector3 = t.global_position + t.global_basis * t.center_of_mass
		if not _ground.inside(p.x, p.z):
			if p.y < 0.5 and not t.wet:
				t.wet = true
				if Omg.authority:
					_send("splash", t, p, t.linear_velocity.length())
			if Omg.authority and (p.y < -25.0 or p.length() > 2500.0):
				Omg.actions.run("vanish", {"id": t.id}, 0)
			continue
		var w: float = _ground.water(p.x, p.z)
		if p.y < w and _ground.height(p.x, p.z) < w:
			if not t.wet:
				t.wet = true
				if Omg.authority:
					_send("splash", t, Vector3(p.x, w, p.z), t.linear_velocity.length())
					if not list.has(t):
						continue
			var deep := clampf((w - p.y) / 0.8 + 0.4, 0.0, 1.0)
			t.apply_central_force(Vector3.UP * t.volume * 9800.0 * deep - t.linear_velocity * t.mass * 1.6 * deep)
			t.apply_torque(-t.angular_velocity * t.mass * 0.6)
			t.burning = 0.0
		else:
			t.wet = false
		if p.y < _ground.height(p.x, p.z) - 3.0:
			t.global_position.y = _ground.height(p.x, p.z) + 1.0
			t.linear_velocity = Vector3.ZERO


## Lagen strömen laufend; verglichen wird nur, welche Körper es gibt.
func sync_hash() -> int:
	var ids := PackedInt32Array()
	for t in list:
		if is_instance_valid(t):
			ids.append(t.id)
	ids.sort()
	return hash([ids, _next])


func save_state_empty() -> bool:
	return false


func save_state() -> Dictionary:
	var out: Array = []
	for t in list:
		if is_instance_valid(t) and makers.has(t.kind):
			out.append([t.kind, t.data, t.global_transform, t.linear_velocity, t.angular_velocity, t.burning, t.id, t.spot])
	return {"list": out, "next": _next}


## Im Netz bleiben bekannte Körper bestehen, damit niemand seine Last verliert.
func sync_apply(s: Dictionary) -> void:
	var keep: Dictionary = {}
	for e in s.list:
		keep[e[6]] = e
	for t in list.duplicate():
		if not is_instance_valid(t) or not keep.has(t.id) or keep[t.id][0] != t.kind:
			remove(t)
		else:
			t.global_transform = keep[t.id][2]
			t.linear_velocity = keep[t.id][3]
			t.angular_velocity = keep[t.id][4]
			t.burning = keep[t.id][5]
			t.spot = keep[t.id][7]
			keep.erase(t.id)
	_bring(keep.values())
	_next = s.next


func load_state(s: Dictionary) -> void:
	for t in list.duplicate():
		remove(t)
	_bring(s.list)
	_next = s.next


func _bring(what: Array) -> void:
	for e in what:
		if makers.has(e[0]):
			var t := make(e[0], e[1], e[2], e[3], e[4])
			t.burning = e[5]
			_index.erase(t.id)
			t.id = e[6]
			t.spot = e[7] if e.size() > 7 else e[2].origin      # ältere Spielstände kennen sie nicht
			_index[t.id] = t

