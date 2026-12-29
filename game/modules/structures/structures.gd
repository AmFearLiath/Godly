extends OmgModule
## Gebäude aus einzelnen Bauteilen mit Tragwerk. Getroffene Teile brechen heraus,
## was nicht mehr getragen wird, stürzt nach, und jedes Teil lässt sich wieder setzen.

signal raised(id: int)
signal changed(id: int)
signal finished(id: int)
signal broke(id: int, at: Vector3, material: String, count: int)
signal lost(id: int)

## Je Stil: Festigkeit in kJ, Dichte, seitliche Tragweite in Feldern, brennbar
const STYLES := {
	"wood": {"hold": 5.0, "dense": 420.0, "reach": 3.0, "burn": 1.0, "sound": "wood"},
	"timber": {"hold": 8.0, "dense": 620.0, "reach": 3.0, "burn": 0.7, "sound": "wood"},
	"mist": {"hold": 8.0, "dense": 620.0, "reach": 3.0, "burn": 0.7, "sound": "wood"},
	"pearl": {"hold": 8.0, "dense": 620.0, "reach": 3.0, "burn": 0.6, "sound": "wood"},
	"thorn": {"hold": 8.0, "dense": 620.0, "reach": 3.0, "burn": 0.5, "sound": "wood"},
	"stone": {"hold": 26.0, "dense": 1500.0, "reach": 2.0, "burn": 0.0, "sound": "stone"},
	"marble": {"hold": 30.0, "dense": 1650.0, "reach": 2.0, "burn": 0.0, "sound": "stone"},
	"decor": {"hold": 3.0, "dense": 500.0, "reach": 1.0, "burn": 0.8, "sound": "wood"},
}


class Piece:
	var type := ""
	var style := ""
	var xf: Transform3D
	var hp := 1.0
	var whole := false
	var draw := 0                       ## Griff im Instanzspeicher
	var links: PackedInt32Array = []
	var base := false                   ## steht auf dem Boden
	var burn := 0.0
	var glow := 0.0
	var corner := false                 ## Wand endet an einer Hausecke
	var trim: Array = []                ## Zierrat: [Griff, Pflanze?], nur Bild
	var stage := 1                      ## Ausbaustufe, mit der es dazukam
	var looks: Array = []               ## Fassungen neutral, gütig, schrecklich; leer, wenn es nur eine gibt
	var stands := false                 ## steht nach Plan selbst auf dem Boden


class Building:
	var id := 0
	var kind := ""
	var style := ""
	var at: Transform3D
	var yaw := 0.0
	var seed_ := 0
	var pieces: Array[Piece] = []
	var spans: Array[AABB] = []         ## Maße der Teile in der Welt, bei Bedarf berechnet
	var body: RID
	var town := -1
	var radius := 4.0
	var top := 0.0
	var fire := 0.0
	var aim := ""                       ## Zielstil einer laufenden Verwandlung
	var done := false
	var level := 1                      ## bestellte Ausbaustufe
	var used := 0                       ## höchste Stufe, die schon einmal fertig war
	var lean := 0                       ## Fassung der Teile: 0 neutral, 1 gütig, 2 schrecklich
	var redress := false                ## noch nicht alle Teile tragen diese Fassung
	var own := 0                        ## fehlende Teile, die der Gott selbst zerbrochen hat
	var guilt := 0.0                    ## wie schwer ihm das angerechnet wurde, 0..1
	var blame := -1                     ## bis zu diesem Takt gilt jeder Bruch als seine Folge


var info: Dictionary = {}
var list: Dictionary = {}
var root: Node3D
var draw: OmgInstances
const BLAME := 300                      ## Takte, in denen Nachstürzendes noch zur Tat zählt
const TRIM_FAR := [130.0, 180.0, 230.0, 260.0]    ## Sichtweite des Zierrats je Grafikstufe
var trim: OmgInstances                  ## Sockel, Banner, Efeu und Vorräte (trim.gd)
var _next := 1
var _ground: OmgModule
var _things: OmgModule
var _bodies: Dictionary = {}
var _meshes: Dictionary = {}
var _boxes: Dictionary = {}
var _shapes: Dictionary = {}
var _falls: Array = []                  ## [Zeit, Gebäude, Teil, Schwung]
var _shaky: Dictionary = {}             ## Gebäude, deren Tragwerk im nächsten Takt geprüft wird
var _time := 0.0
var _links: Dictionary = {}
var _looks: Dictionary = {}             ## Name eines Teils -> seine drei Fassungen
var _glowing: Dictionary = {}
var _rng := OmgRng.new()


func setup() -> void:
	use_content("buildings", func(d: Dictionary) -> void: info.merge(d, true))
	Omg.events.define("building_done", {"id": TYPE_INT, "kind": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.config.changed.connect(func(k: String, v: Variant) -> void: if k == "graphics/quality" and trim != null: trim.reach(TRIM_FAR[int(v)]))
	Omg.events.define("ruin", {"pos": TYPE_VECTOR3, "count": TYPE_INT})
	Omg.events.define("building_hit", {"id": TYPE_INT, "pos": TYPE_VECTOR3, "energy": TYPE_FLOAT})


func start() -> void:
	if Omg.mod("camera") != null:
		Omg.mod("camera").solids.append(_near_camera)


## Häuser dicht an der Kamera als Kugeln, damit der Blick nie unter ein Dach gerät.
func _near_camera() -> Array:
	var out: Array = []
	var cam: Camera3D = Omg.mod("camera").node
	if root == null or cam == null or cam.position.y - _ground.height(cam.position.x, cam.position.z) > 26.0:
		return out
	for id in near(cam.position, 3.0):
		var b: Building = list[id]
		if b.top > 4.0 and not info[b.kind].get("open", false) and b.kind != "bridge":
			out.append([b.at.origin + Vector3.UP * b.top * 0.4, maxf(b.radius, b.top) * 0.6])
	return out


func world_begin(params: Dictionary) -> void:
	_ground = Omg.mod("terrain")
	_things = Omg.mod("things")
	_rng = OmgRng.new(int(params.seed) + 31)
	# Jede Welt zählt ihre Bauten neu, sonst hinge der Ablauf davon ab, was vorher lief.
	_next = 1
	_time = 0.0
	root = Node3D.new()
	root.name = "Structures"
	add_child(root)
	if not Omg.is_headless():
		draw = OmgInstances.new(mesh)
		root.add_child(draw)
		trim = OmgInstances.new(func(type: String) -> Mesh: return OmgTrim.mesh(type) if type.begins_with("trim_") else mesh(type))
		trim.block = 96.0
		trim.far = TRIM_FAR[int(Omg.config.get_value("graphics/quality", 2))]
		trim.shadow = false
		root.add_child(trim)
	_things.makers.piece = _loose
	if not _things.hit.is_connected(_on_hit):
		_things.hit.connect(_on_hit)
		_things.solids.building = [of_body, func(id: int) -> RID: return list[id].body if list.has(id) else RID()]


func world_end() -> void:
	for id in list:
		PhysicsServer3D.free_rid(list[id].body)
	for d in [list, _bodies, _glowing]:
		d.clear()
	_falls.clear()
	_shaky.clear()
	draw = null
	trim = null
	if root != null:
		root.queue_free()
		root = null


## Netz eines Bauteils ("timber_wall") oder Einzelstücks ("decor_well").
func mesh(type: String) -> Mesh:
	if not _meshes.has(type):
		var path := "res://assets/models/%s.glb" % (("decor/" + type.trim_prefix("decor_")) if type.begins_with("decor_") else "build/" + type)
		var base: Mesh = OmgMaterials.meshes(path).values()[0] if ResourceLoader.exists(path) else null
		_meshes[type] = OmgLods.refine(preload("res://modules/structures/joinery.gd").dress(type,base), type)
	return _meshes[type]


## Umhüllender Quader eines Teils in eigenen Koordinaten.
func box(type: String) -> AABB:
	if not _boxes.has(type):
		var m := mesh(type)
		_boxes[type] = m.get_aabb() if m != null else AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	return _boxes[type]


func _spans(b: Building) -> Array[AABB]:
	if b.spans.size() != b.pieces.size():
		b.spans.clear()
		for p in b.pieces:
			b.spans.append(p.xf * box(p.type))
	return b.spans


## Kollisionsform und ihre Lage. Dachschrägen bekommen eine geneigte Platte.
func shape(type: String) -> Array:
	if not _shapes.has(type):
		var s := BoxShape3D.new()
		var at := Transform3D.IDENTITY
		if type.ends_with("_slope"):
			s.size = Vector3(2, 0.2, 3.0)
			at = Transform3D(Basis(Vector3.RIGHT, PI / 4), Vector3(0, 0.88, 0.12))
		elif type.ends_with("_found"):
			s.size = Vector3(2, 1.6, 2)
			at.origin = Vector3(0, -0.8, 0)
		else:
			var b := box(type)
			s.size = b.size.max(Vector3.ONE * 0.12)
			at.origin = b.get_center()
		_shapes[type] = [s, at]
	return _shapes[type]


func plan(kind: String, style: String, seed_value: int, level := 1) -> Array:
	var k: Dictionary = info[kind]
	if k.has("model"):
		return [{"k": "decor_" + str(k.model), "p": Vector3.ZERO, "y": 0.0}]
	var parts: Array
	match str(k.get("form", "house")):
		"hall": parts = OmgPlanner.hall(int(k.w), int(k.d), style, int(k.get("steps", 2)), k.get("roof", "gable"))
		"bridge": parts = OmgPlanner.bridge(int(k.w), style, k.get("deep", 5.0))
		"court": parts = OmgPlanner.court(int(k.w), int(k.d), style, k.get("pillars", false))
		"church": parts = OmgPlanner.church(int(k.w), int(k.d), {"style": style, "storeys": int(k.get("storeys", 2)), "tower": int(k.get("tower", 4)), "seed": seed_value, "win": k.get("win", 0.7)})
		"arena": parts = OmgPlanner.arena(int(k.w), int(k.d), style)
		"aqueduct": parts = OmgPlanner.aqueduct(int(k.w), style)
		"yard": parts = []
		_:
			parts = OmgPlanner.house(OmgPlanner.rect(int(k.w), int(k.d)), {"style": style, "storeys": int(k.get("storeys", 1)), "roof": k.get("roof", "gable"), "seed": seed_value, "chimney": k.get("chimney", true), "win": k.get("win", 0.45)})
	parts = OmgPlanner.moved(parts, Vector3(-(k.w - 1.0), 0, -(k.d - 1.0) if k.get("form", "") != "bridge" else 0.0))
	# Beiwerk: Ofen, Schild, Altar und Ähnliches, vom Mittelpunkt aus gemessen.
	for e in k.get("parts", {}).get("1", k.get("with", [])):
		parts.append(_part(e, style, 1))
	for s in range(2, level + 1):
		parts.append_array(stage(kind, style, s))
	return parts


## Teile, die mit einer Ausbaustufe dazukommen.
func stage(kind: String, style: String, level: int) -> Array:
	return info[kind].get("parts", {}).get(str(level), []).map(func(e: Array) -> Dictionary: return _part(e, style, level))


## Wie viele Stufen ein Bau haben kann.
func stages(kind: String) -> int:
	return 1 + info[kind].get("stages", []).size() if info.has(kind) else 1


## Beschreibung [Teil, x, y, z, Winkel]. „a|b|c“ nennt die Fassungen neutral, gütig und schrecklich; sonst gelten
## Modelle `a_light` und `a_dark`, falls es sie gibt. „@pillar“ ist ein Stück aus dem Bausatz im Stil des Hauses.
func _part(e: Array, style: String, level: int) -> Dictionary:
	var name_ := str(e[0])
	if name_.begins_with("@"):
		return {"k": style + "_" + name_.substr(1), "p": Vector3(e[1], e[2], e[3]), "y": float(e[4]), "s": level}
	if not _looks.has(name_):
		var all: Array = Array(name_.split("|")).map(func(n: String) -> String: return "decor_" + n)
		if all.size() == 1:
			for t in ["_light", "_dark"]:
				all.append(all[0] + t if ResourceLoader.exists("res://assets/models/decor/%s%s.glb" % [name_, t]) else all[0])
		_looks[name_] = all
	var looks: Array = _looks[name_]
	return {"k": looks[0], "p": Vector3(e[1], e[2], e[3]), "y": float(e[4]), "s": level, "looks": looks if looks[1] != looks[0] or looks[2] != looks[0] else []}


## Stellt ein Gebäude auf. `o`: style, seed, town, done (fertig oder als Baustelle)
func raise(kind: String, at: Vector3, yaw: float, o: Dictionary = {}) -> int:
	var b := Building.new()
	b.id = int(o.get("id", _next))
	_next = maxi(_next, b.id + 1)
	b.kind = kind
	b.style = o.get("style", "timber")
	b.seed_ = int(o.get("seed", b.id))
	b.town = int(o.get("town", -1))
	b.yaw = yaw
	b.at = Transform3D(Basis(Vector3.UP, yaw), at)
	b.level = clampi(int(o.get("level", 1)), 1, stages(kind))
	var parts := plan(kind, b.style, b.seed_, b.level)
	for p in parts:
		_add(b, p)
	_link(b, kind + str(b.seed_) + str(parts.size()))
	if draw != null:
		_corners(b)
	b.body = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b.body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(b.body, 16)
	PhysicsServer3D.body_set_collision_mask(b.body, 0)
	PhysicsServer3D.body_attach_object_instance_id(b.body, get_instance_id())
	for i in b.pieces.size():
		var s := shape(b.pieces[i].type)
		PhysicsServer3D.body_add_shape(b.body, s[0].get_rid(), b.pieces[i].xf * s[1], true)
	PhysicsServer3D.body_set_space(b.body, get_viewport().world_3d.space)
	list[b.id] = b
	_bodies[b.body.get_id()] = b.id
	if o.get("done", true):
		for i in b.pieces.size():
			_set_piece(b, i)
		b.done = true
		b.used = b.level
	raised.emit(b.id)
	return b.id


func _add(b: Building, p: Dictionary) -> void:
	var q := Piece.new()
	q.type = p.k
	q.style = p.k.get_slice("_", 0)
	q.stage = p.get("s", 1)
	q.looks = p.get("looks", [])
	q.xf = b.at * Transform3D(Basis(Vector3.UP, deg_to_rad(p.y)), p.p)
	if p.k in ["decor_rowboat", "decor_fishrack", "decor_fishnet", "decor_fishbasket"]:
		# Am Ufer fällt der Boden ab: Boot, Gestell und Netz stehen auf dem Strand, das Boot schwimmt notfalls.
		q.xf.origin.y = maxf(Omg.mod("terrain").height(q.xf.origin.x, q.xf.origin.z), -0.15)
	elif q.stage > 1:
		# Angebautes steht außerhalb des geebneten Grunds auf dem Boden, wie er dort eben ist.
		var k: Dictionary = info[b.kind]
		var rise := 0.0
		if k.get("form", "") == "yard" or absf(p.p.x) > k.w or absf(p.p.z) > k.d:
			rise = Omg.mod("terrain").height(q.xf.origin.x, q.xf.origin.z) - b.at.origin.y
			q.xf.origin.y += rise
		q.stands = p.p.y < 0.3
	b.pieces.append(q)
	b.radius = maxf(b.radius, Vector2(p.p.x, p.p.z).length() + 1.4)
	b.top = maxf(b.top, p.p.y + 2.5)


## Bestellt die nächste Ausbaustufe: Ihre Teile gehören ab jetzt zum Haus, stehen aber noch nicht.
func extend(id: int) -> bool:
	var b: Building = list.get(id)
	if b == null or not b.done or b.level >= stages(b.kind):
		return false
	b.level += 1
	for p in stage(b.kind, b.style, b.level):
		_add(b, p)
		var s := shape(b.pieces[-1].type)
		PhysicsServer3D.body_add_shape(b.body, s[0].get_rid(), b.pieces[-1].xf * s[1], true)
	b.spans.clear()
	_link(b, b.kind + str(b.seed_) + str(b.pieces.size()))
	b.done = false
	b.redress = true
	return true


## Stufe, deren Wirkung gerade gilt. Fällt die Hälfte einer Stufe aus, ruht sie, und die darunter bleibt.
## Häuser ohne Stufen wirken wie bisher nur, solange sie ganz sind.
func grade(id: int) -> int:
	var b: Building = list.get(id)
	if b == null:
		return 0
	if b.done:
		return b.level
	if not info[b.kind].has("stages"):
		return 0
	for s in range(1, b.used + 1):
		var n := 0
		var up := 0
		for p in b.pieces:
			if p.stage == s:
				n += 1
				up += int(p.whole)
		if up * 2 < n:
			return s - 1
	return b.used


## Anteil heiler Teile in den Stufen, die gerade gelten. Offene Ausbauten zählen nicht als Schaden.
func sound(id: int) -> float:
	var b: Building = list.get(id)
	if b == null:
		return 0.0
	var now := maxi(grade(id), 1)
	var n := 0
	var up := 0
	for p in b.pieces:
		if p.stage <= now:
			n += 1
			up += int(p.whole)
	return float(up) / maxi(n, 1)


## Arbeit, bis alles Bestellte steht: je Stufe ihr Aufwand, anteilig nach fehlenden Teilen.
func open_work(id: int) -> float:
	var b: Building = list[id]
	var sum := 0.0
	for s in range(1, b.level + 1):
		var n := 0
		var gone := 0
		for p in b.pieces:
			if p.stage == s:
				n += 1
				gone += int(not p.whole)
		var work := maxf(float(info[b.kind].get("work", 10) if s == 1 else info[b.kind].stages[s - 2].work), 1.0)
		sum += work * gone / maxi(n, 1)
	return sum


## Lässt die Teile nach und nach zur Gesinnung passen: 0 neutral, 1 gütig, 2 schrecklich.
func dress(id: int, lean: int) -> void:
	var b: Building = list.get(id)
	if b != null and b.lean != lean:
		b.lean = lean
		b.redress = true


func _redress(b: Building) -> void:
	for i in b.pieces.size():
		var p := b.pieces[i]
		if not p.looks.is_empty() and p.type != p.looks[b.lean]:
			_swap(b, i, p.looks[b.lean], 0.8)
			return
	b.redress = false


## Tauscht das Modell eines Teils an Ort und Stelle.
func _swap(b: Building, i: int, fresh: String, glow: float) -> void:
	var p := b.pieces[i]
	var stood := p.whole
	if stood:
		_unset(b, i)
	p.type = fresh
	p.style = fresh.get_slice("_", 0)
	b.spans.clear()
	PhysicsServer3D.body_set_shape(b.body, i, shape(fresh)[0].get_rid())
	PhysicsServer3D.body_set_shape_transform(b.body, i, p.xf * shape(fresh)[1])
	if stood:
		_set_piece(b, i, glow)


func remove(id: int) -> void:
	var b: Building = list.get(id)
	if b == null:
		return
	for p in b.pieces:
		if p.draw:
			draw.remove(p.draw)
			_strip(p)
	_bodies.erase(b.body.get_id())
	PhysicsServer3D.free_rid(b.body)
	list.erase(id)
	lost.emit(id)


func _link(b: Building, key: String) -> void:
	if not _links.has(key):
		var boxes: Array[AABB] = []
		var out: Array = []
		var low := 1e9 if b.pieces.any(func(p: Piece) -> bool: return not p.type.begins_with("decor_")) else 0.0
		for p in b.pieces:
			var a := (b.at.affine_inverse() * p.xf) * box(p.type if p.looks.is_empty() else p.looks[0])
			boxes.append(a.grow(0.07))
			# Beiwerk wie ein Steg auf Pfählen reicht tiefer als das Fundament und zählt hier nicht.
			if not p.type.begins_with("decor_") or b.pieces.size() == 1:
				low = minf(low, a.position.y)
			out.append(PackedInt32Array())
		var base := PackedByteArray()
		for i in boxes.size():
			var kit := b.pieces[i].type
			base.append(1 if kit.ends_with("_found") and boxes[i].position.y < low + 1.2 or boxes[i].position.y < low + 0.15 or kit.begins_with("decor_") and boxes[i].position.y < 0.3 else 0)
			for j in i:
				if boxes[i].intersects(boxes[j]):
					out[i].append(j)
					out[j].append(i)
		_links[key] = [out, base]
	for i in b.pieces.size():
		b.pieces[i].links = _links[key][0][i]
		b.pieces[i].base = _links[key][1][i] == 1 or b.pieces[i].stands


func _hold(p: Piece) -> float:
	var v := box(p.type).size
	return STYLES[p.style].hold * clampf(v.x * v.y * v.z, 0.25, 3.0)


func _set_piece(b: Building, i: int, glow := 0.0) -> void:
	var p := b.pieces[i]
	p.whole = true
	p.hp = _hold(p)
	p.burn = 0.0
	p.glow = glow
	if glow > 0.0:
		_glowing[Vector2i(b.id, i)] = true
	PhysicsServer3D.body_set_shape_disabled(b.body, i, false)
	if draw != null and p.draw == 0:
		p.draw = draw.add(p.type, p.xf, Color(p.burn, p.glow, fposmod(i * 0.618, 1.0), 0))
		for t in OmgTrim.of(p.type, (b.at.affine_inverse() * p.xf.origin).y, p.corner, b.town >= 0, b.seed_ * 977 + i):
			if t[0].begins_with("trim_canopy") and info[b.kind].get("plain", false):
				continue                     # etwa der Jagdhütte steht keine Markise
			p.trim.append([trim.add(t[0], p.xf * t[1], _state(p, i, OmgTrim.leafy(t[0]))), OmgTrim.leafy(t[0])])


func _unset(b: Building, i: int) -> void:
	var p := b.pieces[i]
	p.whole = false
	PhysicsServer3D.body_set_shape_disabled(b.body, i, true)
	if p.draw:
		draw.remove(p.draw)
		p.draw = 0
		_strip(p)


func _strip(p: Piece) -> void:
	for t in p.trim:
		trim.remove(t[0])
	p.trim.clear()


## Zusatzwerte je Instanz: Ruß, Bauleuchten, Zufall. Bei Pflanzen steht an zweiter Stelle die Welke.
func _state(p: Piece, i: int, plant := false) -> Color:
	return Color(p.burn, 0.0 if plant else p.glow, fposmod(i * 0.618, 1.0), 0)


## Merkt sich, welche Wandstücke rechts an einer Hausecke enden; dort sitzt später ein Eckquader.
func _corners(b: Building) -> void:
	var at: Dictionary = {}
	var walls: Array[Piece] = []
	for p in b.pieces:
		if p.type.get_slice("_", 1) in ["wall", "window", "bigwin", "door"]:
			walls.append(p)
			at[Vector3i((p.xf.origin * 4.0).round())] = true
	for p in walls:
		p.corner = not at.has(Vector3i(((p.xf * Vector3(2, 0, 0)) * 4.0).round()))


func _tint(b: Building, i: int) -> void:
	var p := b.pieces[i]
	if p.draw:
		draw.set_data(p.draw, _state(p, i))
		for t in p.trim:
			trim.set_data(t[0], _state(p, i, t[1]))


# ---------------------------------------------------------------- Abfragen

func of_body(rid: RID) -> int:
	return _bodies.get(rid.get_id(), -1)


func whole(id: int) -> float:
	var b: Building = list.get(id)
	if b == null:
		return 0.0
	var n := 0
	for p in b.pieces:
		n += 1 if p.whole else 0
	return float(n) / b.pieces.size()


func near(at: Vector3, r: float) -> Array[int]:
	var out: Array[int] = []
	for id in list:
		var b: Building = list[id]
		if Vector2(b.at.origin.x - at.x, b.at.origin.z - at.z).length() < r + b.radius:
			out.append(id)
	return out


# ---------------------------------------------------------------- Zerstören

func _on_hit(t: OmgThing, other: RID, at: Vector3, energy: float) -> void:
	if of_body(other) >= 0 and energy > 0.4:
		accuse(at, clampf(pow(energy, 0.34) * 0.5, 0.5, 5.0))
		var n := strike(at, energy, clampf(pow(energy, 0.34) * 0.5, 0.5, 5.0), t.before * 0.35)
		if n > 0:
			Omg.events.send("ruin", {"pos": at, "count": n})
			accuse(at, 1.0, clampf(n / 8.0, 0.15, 1.0))
	if t.burning > 0.0:
		for id in near(at, 1.5):
			ignite(id, 0.2)


## Was hier in den nächsten Augenblicken bricht, geht auf den Gott zurück, auch wenn es erst nachstürzt.
func accuse(at: Vector3, r: float, guilt := 0.0) -> void:
	for id in near(at, r):
		list[id].blame = Omg.tick + BLAME
		list[id].guilt = minf(list[id].guilt + guilt, 1.0)


## Schlag gegen Gebäude: verteilt Wucht auf nahe Teile. Liefert die Zahl gebrochener Teile.
func strike(at: Vector3, energy: float, r: float, push := Vector3.ZERO) -> int:
	var total := 0
	energy *= float(Omg.rule("damage"))
	if energy <= 0.0:
		return 0
	for id in near(at, r):
		var b: Building = list[id]
		var n := 0
		var mat := "wood"
		var spans := _spans(b)
		for i in b.pieces.size():
			var p := b.pieces[i]
			if not p.whole:
				continue
			var d := spans[i].grow(0.05)
			var away := at.distance_to(at.clamp(d.position, d.end))
			if away > r:
				continue
			p.hp -= energy * (1.0 - 0.75 * away / r)
			if p.hp <= 0.0:
				n += 1
				mat = STYLES[p.style].sound
				_release(b, i, push + (d.get_center() - at).normalized() * minf(sqrt(energy) * 0.8, 9.0))
		if n > 0:
			total += n
			_after(b, at, mat, n)
		Omg.events.send("building_hit", {"id": id, "pos": at, "energy": energy})
	return total


func _after(b: Building, at: Vector3, mat: String, n: int) -> void:
	broke.emit(b.id, at, mat, n)
	if Omg.tick <= b.blame:
		b.own += n
	b.done = false
	_shaky[b.id] = true
	changed.emit(b.id)


## Reißt ein einzelnes Teil heraus und gibt es als losen Körper zurück.
func tear(id: int, at: Vector3) -> OmgThing:
	var b: Building = list.get(id)
	if b == null:
		return null
	var best := -1
	var bd := 1e9
	for i in b.pieces.size():
		if b.pieces[i].whole and not b.pieces[i].type.ends_with("_found"):
			var box_ := b.pieces[i].xf * box(b.pieces[i].type)
			var d := at.distance_to(at.clamp(box_.position, box_.end)) + at.distance_to(box_.get_center()) * 0.05
			if d < bd:
				bd = d
				best = i
	if best < 0:
		return null
	var mat: String = STYLES[b.pieces[best].style].sound
	b.blame = Omg.tick + BLAME
	var t := _release(b, best, Vector3.ZERO)
	_after(b, at, mat, 1)
	return t


func _release(b: Building, i: int, velocity: Vector3) -> OmgThing:
	var p := b.pieces[i]
	_unset(b, i)
	return _things.make("piece", {"type": p.type, "style": p.style, "burn": p.burn, "of": b.id, "no": i}, p.xf, velocity, Vector3(_rng.normal(), _rng.normal() * 0.5, _rng.normal()) * minf(velocity.length() * 0.3, 2.5))


func _loose(d: Dictionary) -> Dictionary:
	var s := shape(d.type)
	var size: Vector3 = s[0].size
	var vol := size.x * size.y * size.z
	return {"shapes": [s], "mass": clampf(vol * STYLES[d.style].dense * 0.5, 12.0, 3200.0), "mesh": mesh(d.type) if draw != null else null, "volume": vol * 0.5, "hard": 0.35}


## Prüft das Tragwerk: Lasten laufen kostenlos nach oben, seitlich nur begrenzt weit.
func _settle(b: Building) -> void:
	var spans := _spans(b)
	var going: Dictionary = {}
	for f in _falls:
		if f[1] == b.id:
			going[f[2]] = true
	var cost := PackedFloat32Array()
	cost.resize(b.pieces.size())
	cost.fill(1e9)
	var todo: Array[int] = []
	for i in b.pieces.size():
		if b.pieces[i].base and b.pieces[i].whole:
			cost[i] = 0.0
			todo.append(i)
	var k := 0
	while k < todo.size():
		var i := todo[k]
		k += 1
		var a := b.pieces[i]
		var ya := spans[i].get_center().y
		for j in a.links:
			var q := b.pieces[j]
			if not q.whole:
				continue
			var dy := spans[j].get_center().y - ya
			var c := cost[i] + (0.0 if dy > 0.25 else (1.0 if dy > -0.6 else 1.6))
			if c < cost[j] - 0.01 and c <= STYLES[q.style].reach:
				cost[j] = c
				todo.append(j)
	for i in b.pieces.size():
		if b.pieces[i].whole and cost[i] > 1e8 and not going.has(i):
			_falls.append([_time + 0.06 + _rng.f() * 0.35, b.id, i])


func ignite(id: int, amount := 0.3) -> void:
	var b: Building = list.get(id)
	if b != null and STYLES.has(b.style) and STYLES[b.style].burn > 0.0:
		b.fire = clampf(b.fire + amount, 0.0, 1.0)


func douse(at: Vector3, r: float, amount := 1.0) -> void:
	for id in near(at, r):
		list[id].fire = maxf(list[id].fire - amount, 0.0)


## Teile ohne Halt stürzen nach; im Simulationstakt, damit alle Rechner dasselbe sehen.
func _collapse(dt: float) -> void:
	_time += dt
	# Einmal je Takt und Gebäude genügt, auch wenn es Trümmer hagelt.
	for id in _shaky:
		if list.has(id):
			_settle(list[id])
	_shaky.clear()
	var hit: Dictionary = {}
	for f in _falls.duplicate():
		if _time >= f[0]:
			_falls.erase(f)
			var b: Building = list.get(f[1])
			if b != null and b.pieces[f[2]].whole:
				_release(b, f[2], Vector3(_rng.normal(), -0.5, _rng.normal()) * 0.6)
				hit[b.id] = [hit.get(b.id, [0])[0] + 1, b.pieces[f[2]].xf.origin, STYLES[b.pieces[f[2]].style].sound]
	for id in hit:
		_after(list[id], hit[id][1], hit[id][2], hit[id][0])


# ---------------------------------------------------------------- Bauen, Brennen, Verwandeln

func sim_tick(dt: float) -> void:
	_collapse(dt)
	var sky := Omg.mod("sky")
	var wet: float = sky.rain if sky != null else 0.0
	for id in list:
		var b: Building = list[id]
		if b.fire > 0.0:
			b.fire = clampf(b.fire + dt * (0.03 - wet * 0.10), 0.0, 1.0)
			# Ein Brand, den der Gott gelegt hat, bleibt seiner, auch auf dem Nachbardach.
			var his := Omg.tick <= b.blame
			if his:
				b.blame = Omg.tick + BLAME
			var i := _rng.below(b.pieces.size())
			for n in 3:
				var p := b.pieces[(i + n * 7) % b.pieces.size()]
				if p.whole and STYLES[p.style].burn > 0.0:
					p.burn = minf(p.burn + dt * 0.6 * b.fire, 1.0)
					p.hp -= dt * b.fire * _hold(p) * 0.25
					_tint(b, (i + n * 7) % b.pieces.size())
					if p.hp <= 0.0:
						_release(b, (i + n * 7) % b.pieces.size(), Vector3.ZERO)
						_after(b, p.xf.origin, "wood", 1)
			if Omg.tick % 40 == 0 and wet < 0.3:
				for o in near(b.at.origin, 3.0):
					if o != id and _rng.chance(0.12 * b.fire):
						ignite(o, 0.15)
						if his:
							list[o].blame = Omg.tick + BLAME
		if b.aim != "" and Omg.tick % 3 == 0:
			_morph(b)
		if b.redress and Omg.tick % 5 == 0:
			_redress(b)
	for k in _glowing.keys():
		var b: Building = list.get(k.x)
		if b == null:
			_glowing.erase(k)
			continue
		b.pieces[k.y].glow = maxf(b.pieces[k.y].glow - dt * 0.6, 0.0)
		_tint(b, k.y)
		if b.pieces[k.y].glow <= 0.0:
			_glowing.erase(k)


## Setzt fehlende Teile von unten nach oben, bis der Anteil `share` steht.
func build_to(id: int, share: float) -> void:
	var b: Building = list.get(id)
	if b == null or b.done:
		return
	var want := ceili(share * b.pieces.size())
	var have := 0
	var open: Array[int] = []
	for i in b.pieces.size():
		if b.pieces[i].whole:
			have += 1
		else:
			open.append(i)
	open.sort_custom(func(x: int, y: int) -> bool: return b.pieces[x].xf.origin.y < b.pieces[y].xf.origin.y - 0.01)
	for i in mini(want - have, open.size()):
		_set_piece(b, open[i], 0.8)
	b.own = mini(b.own, maxi(b.pieces.size() - want, 0))
	if want >= b.pieces.size():
		_finish(b)


func _finish(b: Building, quiet := false) -> void:
	b.done = true
	b.used = b.level
	b.own = 0
	b.guilt = 0.0
	finished.emit(b.id)
	if not quiet:
		Omg.events.send("building_done", {"id": b.id, "kind": b.kind, "pos": b.at.origin})


# ---------------------------------------------------------------- Wieder zusammensetzen

## Teile, die schon einmal standen und jetzt fehlen, von unten nach oben. Bestellte Ausbauten und
## Neubauten gehören nicht dazu, die bleiben Sache der Bauleute.
func fallen(id: int) -> Array[int]:
	var out: Array[int] = []
	var b: Building = list.get(id)
	if b == null:
		return out
	for i in b.pieces.size():
		if not b.pieces[i].whole and b.pieces[i].stage <= b.used:
			out.append(i)
	out.sort_custom(func(x: int, y: int) -> bool:
		var a := b.pieces[x].xf.origin.y
		var c := b.pieces[y].xf.origin.y
		return x < y if absf(a - c) < 0.01 else a < c)
	return out


## Setzt ein gefallenes Teil an seinen Platz zurück. Steht danach alles, ist das Haus wieder fertig.
func put_back(id: int, i: int, quiet := false) -> bool:
	var b: Building = list.get(id)
	if b == null or i < 0 or i >= b.pieces.size() or b.pieces[i].whole or b.pieces[i].stage > b.used:
		return false
	_set_piece(b, i, 1.0)
	if quiet:
		# Gerade noch rechtzeitig: Was schon wankte, wird neu geprüft, statt trotzdem zu fallen.
		_falls = _falls.filter(func(f: Array) -> bool: return f[1] != id)
		_shaky[id] = true
	for p in b.pieces:
		if not p.whole:
			return true
	_finish(b, quiet)
	return true


## Nimmt Ruß und Risse von allem, was steht.
func freshen(id: int) -> void:
	var b: Building = list.get(id)
	if b == null:
		return
	b.fire = 0.0
	for i in b.pieces.size():
		if b.pieces[i].whole:
			b.pieces[i].hp = _hold(b.pieces[i])
			b.pieces[i].burn = 0.0
			_tint(b, i)


## Beginnt die Verwandlung in einen anderen Baustil, Teil für Teil.
func restyle(id: int, style: String) -> void:
	var b: Building = list.get(id)
	if b != null and b.style != style and STYLES.has(b.style) and not info[b.kind].has("model"):
		b.aim = style


func _morph(b: Building) -> void:
	var left := 0
	var pick := -1
	for i in b.pieces.size():
		if b.pieces[i].style != b.aim and b.pieces[i].style != "decor":
			left += 1
			if pick < 0 or _rng.chance(1.0 / left):
				pick = i
	if pick < 0:
		b.style = b.aim
		b.aim = ""
		return
	var p := b.pieces[pick]
	var fresh := b.aim + p.type.substr(p.style.length())
	if mesh(fresh) == null:
		p.style = b.aim
		return
	_swap(b, pick, fresh, 1.0)


func save_state() -> Dictionary:
	var out: Array = []
	for id in list:
		var b: Building = list[id]
		var gone := PackedInt32Array()
		var kits := PackedStringArray()
		var burn := PackedFloat64Array()
		var hp := PackedFloat64Array()
		for i in b.pieces.size():
			if not b.pieces[i].whole:
				gone.append(i)
			kits.append(b.pieces[i].type)
			burn.append(b.pieces[i].burn)
			hp.append(b.pieces[i].hp)
		out.append({"id": id, "kind": b.kind, "style": b.style, "at": b.at.origin, "yaw": b.yaw, "seed": b.seed_, "town": b.town, "gone": gone, "types": kits, "burn": burn, "hp": hp, "fire": b.fire, "aim": b.aim, "done": b.done, "level": b.level, "used": b.used, "lean": b.lean, "own": b.own, "guilt": b.guilt, "blame": b.blame})
	return {"list": out, "next": _next, "rng": _rng.state, "time": _time, "falls": _falls, "shaky": _shaky.keys()}


## Gleicht nur Unterschiede an; stehende Gebäude bleiben stehen.
func load_state(s: Dictionary) -> void:
	var known: Dictionary = {}
	for e in s.list:
		known[e.id] = e
	for id in list.keys():
		var b: Building = list[id]
		var e: Dictionary = known.get(id, {})
		if e.is_empty() or b.kind != e.kind or b.seed_ != e.seed or b.yaw != e.yaw or b.at.origin != e.at or b.level != _level(e) or b.pieces.size() != e.types.size():
			remove(id)
	var order: Dictionary = {}
	for e in s.list:
		if not list.has(e.id):
			raise(e.kind, e.at, e.yaw, {"id": e.id, "style": e.style, "seed": e.seed, "town": e.town, "done": false, "level": _level(e)})
		var b: Building = list[e.id]
		order[e.id] = b
		var gone: Dictionary = {}
		for i in e.gone:
			gone[i] = true
		for i in b.pieces.size():
			var p := b.pieces[i]
			if i >= e.types.size():
				# Beiwerk, das es beim Speichern noch nicht gab, steht so da wie das Haus.
				if e.done and not p.whole:
					_set_piece(b, i)
				continue
			# Beiwerk behält seinen Platz im Plan, auch wenn dort früher ein anderes Modell stand.
			if p.type != e.types[i] and (not p.type.begins_with("decor_") or e.types[i] in p.looks):
				if p.whole:
					_unset(b, i)
				p.type = e.types[i]
				p.style = p.type.get_slice("_", 0)
				b.spans.clear()
				PhysicsServer3D.body_set_shape(b.body, i, shape(p.type)[0].get_rid())
				PhysicsServer3D.body_set_shape_transform(b.body, i, p.xf * shape(p.type)[1])
			if p.whole and gone.has(i):
				_unset(b, i)
			elif not p.whole and not gone.has(i):
				_set_piece(b, i)
			p.hp = e.hp[i]
			if p.burn != e.burn[i]:
				p.burn = e.burn[i]
				_tint(b, i)
		b.style = e.style
		b.town = e.town
		b.fire = e.fire
		b.aim = e.aim
		b.done = e.done
		b.used = int(e.get("used", b.level if e.done or e.gone.size() * 2 < e.types.size() else 0))
		b.lean = int(e.get("lean", 0))
		b.own = int(e.get("own", 0))
		b.guilt = float(e.get("guilt", 0.0))
		b.blame = int(e.get("blame", -1))
		b.redress = true
	# Die Reihenfolge bestimmt, wer zuerst würfelt.
	list = order
	_next = s.next
	_rng.state = s.rng
	_time = s.time
	_falls = s.falls.duplicate(true)
	_shaky.clear()
	for id in s.get("shaky", []):
		_shaky[id] = true


## Stufe aus einem Spielstand. Ältere kennen keine; `since` sagt, was der Bau damals schon konnte.
func _level(e: Dictionary) -> int:
	return int(e.get("level", info[e.kind].get("since", 1)))
