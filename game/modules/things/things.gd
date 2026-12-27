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


func world_begin(_p: Dictionary) -> void:
	_ground = Omg.mod("terrain")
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
	t.kind = d.kind
	t.data = d.get("data", {})
	t.mass = maxf(float(d.mass), 0.5)
	t.volume = d.get("volume", t.mass / 600.0)
	t.hard = d.get("hard", 0.5)
	t.collision_layer = d.get("layer", 4)
	t.collision_mask = 1 | 2 | 4 | 16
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
	root.add_child(t)
	list.append(t)
	if list.size() > LIMIT:
		for old in list:
			if old.kind == "piece" and not old.held:
				remove(old)
				break
	return t


func remove(t: OmgThing) -> void:
	list.erase(t)
	if is_instance_valid(t):
		t.queue_free()


## Wucht 0,5·m·v² in Kilojoule, nur der Anteil senkrecht zur Trefferfläche.
func report(t: OmgThing, other: RID, at: Vector3, speed: float) -> void:
	if is_instance_valid(t) and list.has(t):
		hit.emit(t, other, at, 0.0005 * t.mass * speed * speed * t.hard)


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
			if t.rested > 1.2 and t.rested - delta <= 1.2:
				settled.emit(t)
			continue
		t.rested = 0.0
		var p: Vector3 = t.global_position + t.global_basis * t.center_of_mass
		if not _ground.inside(p.x, p.z):
			if p.y < 0.5 and not t.wet:
				t.wet = true
				splash.emit(t, p, t.linear_velocity.length())
			if p.y < -25.0 or p.length() > 2500.0:
				remove(t)
			continue
		var w: float = _ground.water(p.x, p.z)
		if p.y < w and _ground.height(p.x, p.z) < w:
			if not t.wet:
				t.wet = true
				splash.emit(t, Vector3(p.x, w, p.z), t.linear_velocity.length())
			var deep := clampf((w - p.y) / 0.8 + 0.4, 0.0, 1.0)
			t.apply_central_force(Vector3.UP * t.volume * 9800.0 * deep - t.linear_velocity * t.mass * 1.6 * deep)
			t.apply_torque(-t.angular_velocity * t.mass * 0.6)
			t.burning = 0.0
		else:
			t.wet = false
		if p.y < _ground.height(p.x, p.z) - 3.0:
			t.global_position.y = _ground.height(p.x, p.z) + 1.0
			t.linear_velocity = Vector3.ZERO


func save_state() -> Dictionary:
	var out: Array = []
	for t in list:
		if is_instance_valid(t) and makers.has(t.kind):
			out.append([t.kind, t.data, t.global_transform, t.linear_velocity, t.angular_velocity, t.burning])
	return {"list": out}


func load_state(s: Dictionary) -> void:
	for t in list.duplicate():
		remove(t)
	for e in s.list:
		if makers.has(e[0]):
			make(e[0], e[1], e[2], e[3], e[4]).burning = e[5]
