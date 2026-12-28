class_name OmgStairs
extends Node3D
## Treppen auf steilen Wegen. Sie sind reine Anschauung: Aus dem Verlauf der Wege und der Höhe des Bodens
## errechnet, nichts davon steht im Spielstand. Ändert sich der Boden, werden betroffene Wege neu bestuft.

const RISE := 0.22                      ## Höhe einer Stufe
const STEEP := 0.30                     ## ab dieser Steigung beginnt eine Treppe
const EASE := 0.20                      ## und hier hört sie wieder auf
const LEAST := 0.9                      ## so viele Höhenmeter muss sie mindestens überwinden
const GRID := 0.5
const FAR := 170.0
const DEEP := 0.55                      ## Mindesttiefe einer Stufe

var _ground: Node
var _open: Callable
var people: Object                      ## Simulation der Bewohner, damit ihre Füße auf den Stufen stehen
var _ways: Array[Dictionary] = []       ## {line, half, rect, dirty, steps, nodes}
var _wait := 0.0


## Stufen eines Wegs: {"steps": Lagen der Vorderkanten, "posts": Lagen der Pfosten, "scale": Breite}.
## `height` ist (x, z) -> Höhe, `open` ist (x, z) -> bool und sagt, ob dort wirklich Weg liegt.
static func plan(line: PackedVector2Array, half: float, height: Callable, open: Callable) -> Dictionary:
	var out := {"steps": [] as Array[Transform3D], "posts": [] as Array[Transform3D]}
	var p := PackedVector2Array()
	for i in line.size() - 1:
		var n := maxi(roundi(line[i].distance_to(line[i + 1]) / GRID), 1)
		for k in n:
			p.append(line[i].cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], float(k) / n))
	if p.size() < 12:
		return out
	var raw := PackedFloat32Array()
	for q in p:
		raw.append(height.call(q.x, q.y))
	var h := PackedFloat32Array()
	for i in p.size():
		var sum := 0.0
		for k in range(-3, 4):
			sum += raw[clampi(i + k, 0, p.size() - 1)]
		h.append(sum / 7.0)
	var slope := func(i: int) -> float:
		var a := maxi(i - 3, 0)
		var b := mini(i + 3, p.size() - 1)
		return (h[b] - h[a]) / ((b - a) * GRID)
	var i := 0
	while i < p.size():
		var s: float = slope.call(i)
		if absf(s) < STEEP or not open.call(p[i].x, p[i].y):
			i += 1
			continue
		var up := signf(s)
		var a := i
		var b := i
		while a > 0 and slope.call(a - 1) * up > EASE and open.call(p[a - 1].x, p[a - 1].y):
			a -= 1
		while b < p.size() - 1 and slope.call(b + 1) * up > EASE and open.call(p[b + 1].x, p[b + 1].y):
			b += 1
		i = b + 1
		if absf(h[b] - h[a]) < LEAST:
			continue
		# Von unten nach oben: bei jedem erreichten Höhenschritt eine Vorderkante.
		var at := a if up > 0.0 else b
		var level := h[at]
		var count := 0
		var first := out.steps.size() as int
		var steps := roundi((b - a))
		for k in steps + 1:
			var j := at + k * int(up)
			while h[j] >= level:
				var before := j - int(up) if k > 0 else j
				var t := clampf(inverse_lerp(h[before], h[j], level), 0.0, 1.0) if before != j and h[j] > h[before] else 0.0
				var q := p[before].lerp(p[j], t)
				var on := (p[mini(j + 2, p.size() - 1)] - p[maxi(j - 2, 0)]).normalized() * up
				# Das Modell schaut mit der Vorderkante nach +Z, also bergab.
				var turn := Basis(Vector3.UP, atan2(-on.x, -on.y))
				# Abwechselnd leicht versetzt, damit die Fugen nicht in einer Linie laufen.
				q += on.orthogonal() * (0.13 if count % 2 else -0.13)
				out.steps.append(Transform3D(turn.scaled_local(Vector3((half * 2.0 + 0.2) / 3.0, 1, 1)), Vector3(q.x, level + RISE * 0.85, q.y)))
				if count % 7 == 0:
					for side: float in [-1.0, 1.0]:
						var e := q + on.orthogonal() * side * (half + 0.3)
						out.posts.append(Transform3D(turn, Vector3(e.x, height.call(e.x, e.y), e.y)))
				count += 1
				level += RISE
		_deepen(out.steps, first)
		_lift(out.steps, first, height)
	return out


## Auf sanfteren Aufgängen liegen die Vorderkanten weiter auseinander; die Platten reichen dann bis zur nächsten.
static func _deepen(steps: Array[Transform3D], first: int) -> void:
	for i in range(first, steps.size() - 1):
		var gap := Vector2(steps[i].origin.x - steps[i + 1].origin.x, steps[i].origin.z - steps[i + 1].origin.z).length()
		if gap < DEEP * 2.4:
			steps[i].basis = steps[i].basis.scaled_local(Vector3(1, 1, maxf((gap + 0.04) / DEEP, 1.0)))


## Hebt Stufen, über die der Boden ragt; die Nachbarn steigen mit, damit keine Lücke entsteht.
static func _lift(steps: Array[Transform3D], first: int, height: Callable) -> void:
	var up := PackedFloat32Array()
	for i in range(first, steps.size()):
		var most := 0.0
		for x: float in [-1.3, -0.65, 0.0, 0.65, 1.3]:
			var q := steps[i] * Vector3(x, 0, -0.25)
			most = maxf(most, height.call(q.x, q.z) - steps[i].origin.y + 0.02)
		up.append(minf(most, 0.55))
	for i in range(1, up.size()):
		up[i] = maxf(up[i], up[i - 1] - 0.015)
	for i in range(up.size() - 2, -1, -1):
		up[i] = maxf(up[i], up[i + 1] - 0.015)
	for i in up.size():
		steps[first + i].origin.y += up[i]


## Trittflächen für die Standhöhe: je Stufe x, z, Drehung, halbe Breite, halbe Tiefe, Oberkante.
static func treads(steps: Array[Transform3D], half: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for t in steps:
		var mid := t.origin - t.basis.z * DEEP * 0.5
		out.append_array([mid.x, mid.z, t.basis.orthonormalized().get_euler().y, half + 0.1, t.basis.z.length() * DEEP * 0.5, t.origin.y])
	return out


## Nimmt die Wege der Welt auf: [[Linie, halbe Breite], …].
func lay(ground: Node, ways: Array, open: Callable) -> void:
	_ground = ground
	_open = open
	for c in get_children():
		c.queue_free()
	_ways.clear()
	if people != null:
		people.set_treads(-1, PackedFloat32Array())
	for w in ways:
		var line: PackedVector2Array = w[0]
		if line.size() < 2:
			continue
		var rect := Rect2(line[0], Vector2.ZERO)
		for q in line:
			rect = rect.expand(q)
		_ways.append({"line": line, "half": w[1], "rect": rect.grow(3.0), "dirty": true, "steps": 0, "nodes": []})
	if not _ground.changed.is_connected(_on_ground):
		_ground.changed.connect(_on_ground)


func count() -> int:
	return _ways.reduce(func(n: int, w: Dictionary) -> int: return n + w.steps, 0)


func _on_ground(area: Rect2) -> void:
	for w in _ways:
		if w.rect.intersects(area):
			w.dirty = true
			_wait = 0.4


## Höchstens ein Weg je Bild, damit nichts ruckelt.
func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	for w in _ways:
		if w.dirty:
			_build(w)
			return


func _build(w: Dictionary) -> void:
	w.dirty = false
	for n: Node in w.nodes:
		n.queue_free()
	w.nodes.clear()
	var made := plan(w.line, w.half, _ground.height, _open)
	w.steps = made.steps.size()
	if people != null:
		people.set_treads(_ways.find(w), treads(made.steps, w.half))
	if made.steps.is_empty():
		return
	var build := Omg.mod("structures")
	for part in [["decor_step", made.steps], ["decor_step_post", made.posts]]:
		var mesh: Mesh = build.mesh(part[0])
		if mesh == null:
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = part[1].size()
		var mid: Vector3 = part[1][part[1].size() / 2].origin
		for i in part[1].size():
			var t: Transform3D = part[1][i]
			t.origin -= mid
			many.set_instance_transform(i, t)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.position = mid
		node.visibility_range_end = FAR
		node.visibility_range_end_margin = 12.0
		node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if part[0] == "decor_step_post" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(node)
		w.nodes.append(node)
