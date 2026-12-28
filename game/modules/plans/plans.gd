extends OmgModule
## Bauplätze von Götterhand: Der Spieler legt fest, wo etwas stehen soll, die Bewohner
## errichten es aus dem Lager. Kleines wie Brunnen oder Statuen steht sofort.

const REACH := 150.0                    ## so weit reicht der Einfluss um ein eigenes Dorf

var info: Dictionary = {}
var kind := ""                          ## gewählter Bau, leer = keiner
var yaw := 0.0
var _ghost: Node3D
var _mat: StandardMaterial3D
var _ok := false


func setup() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://modules/plans/plans.json"))
	Omg.events.define("planned", {"kind": TYPE_STRING, "pos": TYPE_VECTOR3, "town": TYPE_INT})


func start() -> void:
	Omg.actions.define("plan", func(e: Dictionary, _who: int) -> bool: return place(e.kind, e.at, e.yaw), {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool:
		return e.get("kind") is String and info.has(e.kind) and e.get("at") is Vector3 and e.at.is_finite() and e.get("yaw") is float and is_finite(e.yaw) and Omg.mod("terrain").inside(e.at.x, e.at.z)})


func world_end() -> void:
	drop()


## Kosten aus dem Lager: [Nahrung, Holz, Stein]. Häuser verbrauchen ihr Material erst beim Bauen.
func cost(what: String) -> Array:
	var k: Dictionary = info[what]
	var work: float = Omg.mod("structures").info.get(what, {}).get("work", 0.0) if not Omg.mod("structures").info.get(what, {}).has("model") else 0.0
	return [float(k.get("food", 0.0)), float(k.get("wood", 0.0)) + work * 0.5, float(k.get("stone", 0.0)) + work * 0.25]


## Warum hier nicht gebaut werden kann; leer, wenn alles passt.
func fault(what: String, at: Vector3, turn := 0.0) -> String:
	var town := Omg.mod("settlement")
	var works := Omg.mod("works")
	var t := _near(at)
	if t.is_empty():
		return "plans.fault.far"
	var have: PackedFloat32Array = town.people.stock(t.id)
	var c := cost(what)
	for i in 3:
		if have[i] < c[i]:
			return "plans.fault.poor"
	if works != null and works.info.has(what):
		if not works.missing(what, t.id).is_empty():
			return "plans.fault.early"
		if works.info[what].has("shore") and not works.at_shore(at, turn):
			return "plans.fault.shore"
	if not town._free(at, minf(info[what].size, 7.0)) or town.fields.any(func(f: Dictionary) -> bool: return f.at.distance_to(at) < info[what].size + 9.0):
		return "plans.fault.ground"
	return ""


func _near(at: Vector3) -> Dictionary:
	var best := {}
	var low := REACH
	for t in Omg.mod("settlement").towns:
		if t.god == 0 and t.center.distance_to(at) < low:
			low = t.center.distance_to(at)
			best = t
	if best.is_empty() and Omg.mod("works") != null:
		var far: int = Omg.mod("works").reaches(at)
		if far >= 0:
			best = Omg.mod("settlement").town(far)
	return best


func place(what: String, at: Vector3, turn: float) -> bool:
	var town := Omg.mod("settlement")
	at = Omg.mod("terrain").on(at.x, at.z)
	if fault(what, at, turn) != "":
		return false
	var t := _near(at)
	if what == "field":
		town.make_field(at, t.id)
	elif Omg.mod("structures").info[what].has("model"):
		if what == "well":
			town._well(at, t.id)
		else:
			town._place(what, at, turn, t.id)
	else:
		town._raise(at, turn, what, Omg.mod("structures").info[what].get("style", t.style), t.id, false)
	if what == "field" or Omg.mod("structures").info[what].has("model"):
		var c := cost(what)
		for i in 3:
			town.people.add_stock(t.id, i, -c[i])
	Omg.events.send("planned", {"kind": what, "pos": at, "town": t.id})
	return true


# ---------------------------------------------------------------- Auswahl mit der Hand

func arm(what: String) -> void:
	var hand := Omg.mod("hand")
	if hand == null or hand.held != null:
		return
	var again := what == kind
	drop()
	if again:
		return
	if Omg.mod("miracles") != null:
		Omg.mod("miracles").disarm()
	kind = what
	hand.capture = _touch
	_ghost = _outline(what)
	add_child(_ghost)


func drop() -> void:
	if kind != "" and Omg.mod("hand") != null:
		Omg.mod("hand").capture = Callable()
	kind = ""
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null


func _touch(phase: String, at: Vector3) -> void:
	if phase != "release" or kind == "":
		return
	var f := fault(kind, at, yaw)
	if f != "":
		Omg.events.send("notice", {"key": f, "args": {}, "tone": "bad"})
		return
	Omg.actions.request("plan", {"kind": kind, "at": at, "yaw": yaw})
	if Omg.mod("fx") != null:
		Omg.mod("fx").ui("tick", -8.0)
	drop()


func dismiss() -> bool:
	var was := kind != ""
	if was:
		drop()
	return was


func _unhandled_input(e: InputEvent) -> void:
	if kind == "":
		return
	if e.is_action_pressed("ui_cancel") or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		drop()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_R:
		yaw = wrapf(yaw + PI / 8.0, -PI, PI)
		get_viewport().set_input_as_handled()


## Durchscheinender Umriss: grün passt, rot passt nicht.
func _outline(what: String) -> Node3D:
	var n := Node3D.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var add := func(m: Mesh, at: Vector3) -> void:
		var i := MeshInstance3D.new()
		i.mesh = m
		i.position = at
		i.material_override = _mat
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(i)
	var k: Dictionary = Omg.mod("structures").info.get(what, {})
	var ring := TorusMesh.new()
	ring.outer_radius = info[what].size
	ring.inner_radius = info[what].size - 0.25
	add.call(ring, Vector3.UP * 0.3)
	if k.has("w"):
		var box := BoxMesh.new()
		box.size = Vector3(k.w * 2.0, 3.0, k.d * 2.0)
		add.call(box, Vector3.UP * 1.5)
		var roof := PrismMesh.new()
		roof.size = Vector3(k.d * 2.0 + 0.8, 2.4, k.w * 2.0 + 0.8)
		add.call(roof, Vector3.UP * 4.2)
		n.get_child(2).rotation.y = PI / 2
	elif what == "field":
		var box := BoxMesh.new()
		box.size = Vector3(20, 0.4, 16)
		add.call(box, Vector3.UP * 0.3)
	else:
		var c := CylinderMesh.new()
		c.top_radius = 0.7
		c.bottom_radius = 1.0
		c.height = 2.4
		add.call(c, Vector3.UP * 1.2)
	return n


func _process(_delta: float) -> void:
	if _ghost == null:
		return
	var at: Vector3 = Omg.mod("hand").spot
	_ghost.position = at
	_ghost.rotation.y = yaw
	if Engine.get_process_frames() % 6 == 0:
		_ok = fault(kind, at, yaw) == ""
	_mat.albedo_color = Color(0.45, 1.0, 0.5, 0.38) if _ok else Color(1.0, 0.35, 0.25, 0.38)
