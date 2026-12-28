class_name OmgLanes
extends RefCounted
## Gassennetz eines Dorfs. Eine Hauptgasse schlängelt sich über den Dorfplatz, von ihr zweigen Gassen
## ab, von denen wieder Gassen abzweigen. Jede Einmündung hat Abstand zur nächsten, deshalb trifft man
## nirgends auf eine Kreuzung mit vielen Armen. Häuser stehen an den Gassen und schauen zu ihnen hin.
##
## Reine Rechnung auf Punkten: Farbe, Wegsuche und Bauplätze legt settlement.gd daraus an.

const STEP := 2.0                       ## Abstand der Punkte einer Gasse
const PLAZA := 10.5                     ## Radius des Dorfplatzes, dort enden höchstens drei Gassen
const APART := 16.0                     ## Abstand zweier Einmündungen
const GAP := 12.0                       ## so viel Platz bleibt zwischen Gassen, damit Häuser dazwischen passen
const MAIN := 1.75                      ## halbe Breiten
const SIDE := 1.4
const CELL := 8.0

var mid := Vector2.ZERO
var reach := 60.0                       ## so weit reicht das Gassennetz
var lines: Array[PackedVector2Array] = []
var widths := PackedFloat32Array()
var knots := PackedVector2Array()       ## Einmündungen
var free: Callable                      ## (Vector2) -> bool: trocken, flach und unbebaut
var _grid: Dictionary = {}
var _ways: Dictionary = {}


func _init(centre := Vector2.ZERO, far := 60.0) -> void:
	mid = centre
	reach = far


func pack() -> Dictionary:
	return {"mid": mid, "reach": reach, "lines": lines.duplicate(), "widths": widths, "knots": knots}


static func unpack(d: Dictionary) -> OmgLanes:
	var l := OmgLanes.new(d.mid, d.reach)
	for i in d.lines.size():
		l.add(d.lines[i], d.widths[i])
	l.knots = d.knots
	return l


func length() -> float:
	var sum := 0.0
	for l in lines:
		sum += (l.size() - 1) * STEP
	return sum


func add(line: PackedVector2Array, width: float) -> int:
	lines.append(line)
	widths.append(width)
	for i in line.size():
		var k := Vector2i((line[i] / CELL).floor())
		if not _grid.has(k):
			_grid[k] = []
		_grid[k].append(Vector3(line[i].x, line[i].y, width))
	return lines.size() - 1


## Abstand vom Rand der nächsten Gasse, höchstens `far`.
func distance(q: Vector2, far := 12.0) -> float:
	var best := far
	var n := ceili((far + 2.0) / CELL)
	var k := Vector2i((q / CELL).floor())
	for y in range(-n, n + 1):
		for x in range(-n, n + 1):
			for p: Vector3 in _grid.get(k + Vector2i(x, y), []):
				best = minf(best, q.distance_to(Vector2(p.x, p.y)) - p.z)
	return best


## Legt das Netz an. `gates` sind die Stellen, an denen Landstraßen ins Dorf kommen, mit ihrer Richtung dort,
## `need` ist die Länge aller Gassen in Metern.
func grow(gates: Dictionary, need: float, rng: OmgRng) -> void:
	var left := gates.keys()
	_ways = gates
	# Hauptgasse: vom ersten Tor zum Platz und auf der anderen Seite wieder hinaus.
	var first: Vector2 = left.pop_front() if not left.is_empty() else _rim(rng.f() * TAU)
	var ahead := (first - mid).normalized()
	add(_to_plaza(first, rng), MAIN)
	var second := Vector2.INF
	var best := 0.35
	for g: Vector2 in left:
		var off := -ahead.dot((g - mid).normalized())
		if off > best:
			best = off
			second = g
	if second != Vector2.INF:
		left.erase(second)
	else:
		second = _rim((-ahead).angle() + rng.between(-0.6, 0.6))
	add(_to_plaza(second, rng), MAIN)
	# Weitere Landstraßen münden in eine Gasse und laufen nicht bis zum Platz durch.
	for g: Vector2 in left:
		var at := _mouth(g)
		if at != Vector2.INF:
			knots.append(at)
			var l := _nearest_line(at)
			var across := l.orthogonal() * signf(l.orthogonal().dot(at - g))
			add(curve(g, at, rng, 0.7, _ways[g], across), MAIN)
	extend(need, rng)


## Lässt Gassen abzweigen, bis das Netz `need` Meter lang ist. Liefert die Nummern der neuen.
func extend(need: float, rng: OmgRng) -> PackedInt32Array:
	var out := PackedInt32Array()
	var fails := 0
	while length() < need and fails < 4:
		var top := -1e9
		var line := PackedVector2Array()
		var ends := false
		for i in 22:
			var c := _branch(rng)
			if c.is_empty() or c.score <= top:
				continue
			top = c.score
			line = c.line
			ends = c.joined
		if line.is_empty():
			fails += 1
			continue
		knots.append(line[0])
		if ends:
			knots.append(line[-1])
		out.append(add(line, SIDE))
	return out


func _rim(a: float) -> Vector2:
	for turn in 12:
		var q := mid + Vector2.from_angle(a + turn * 0.5 * (1 if turn % 2 else -1)) * reach * 0.9
		if not free.is_valid() or free.call(q):
			return q
	return mid + Vector2.from_angle(a) * reach * 0.5


func _to_plaza(from: Vector2, rng: OmgRng) -> PackedVector2Array:
	return curve(from, mid + (from - mid).normalized().rotated(rng.between(-0.35, 0.35)) * PLAZA, rng, 1.0, _ways.get(from, Vector2.ZERO))


## Stelle an einer Gasse, an der ein Weg von `from` gut mündet: nah, nicht am Platz, fern anderer Einmündungen.
func _mouth(from: Vector2) -> Vector2:
	for strict: float in [1.0, 0.55, 0.0]:
		var best := Vector2.INF
		var low := 1e9
		for l in lines:
			for i in range(2, l.size() - 2):
				var q := l[i]
				if q.distance_to(mid) < 24.0 * strict or _crowded(q, APART * strict) or q.distance_to(from) < 7.0 * strict:
					continue
				var way := (from - q).normalized()
				var flat := absf(way.dot((l[i + 1] - l[i - 1]).normalized()))
				var s := q.distance_to(from) * (1.0 + 0.8 * maxf(flat - 0.5, 0.0))
				if s < low:
					low = s
					best = q
		if best != Vector2.INF:
			return best
	return Vector2.INF


func _crowded(q: Vector2, r: float) -> bool:
	for k in knots:
		if k.distance_to(q) < r:
			return true
	return false


## Geschwungene Linie zwischen zwei festen Punkten. Unter mehreren Schwüngen gewinnt der mit den wenigsten Hindernissen.
## `start` und `end` sind die Richtungen an den Enden, damit nichts knickt.
func curve(from: Vector2, to: Vector2, rng: OmgRng, wild := 1.0, start := Vector2.ZERO, end := Vector2.ZERO) -> PackedVector2Array:
	var way := to - from
	var len_ := way.length()
	var n := maxi(int(len_ / STEP), 1)
	var side := way.orthogonal().normalized()
	var a := start * len_ if start != Vector2.ZERO else way
	var b := end * len_ if end != Vector2.ZERO else way
	var best := PackedVector2Array()
	var low := 1e9
	for go in 10:
		var waves := maxf(len_ / rng.between(44.0, 62.0), 0.5)
		var wide := clampf(len_ * 0.13, 0.4, 8.5) * rng.between(0.75, 1.2) * wild * (1.0 if go < 7 else 0.4)
		var turn := 0.0 if rng.chance(0.5) else PI
		var line := PackedVector2Array()
		var bad := go * 0.15
		for i in n + 1:
			var t := float(i) / n
			var q := _hermite(from, to, a, b, t)
			q += side * wide * sin(t * waves * TAU + turn) * minf(sin(t * PI) * 1.6, 1.0)
			line.append(q)
			if free.is_valid() and i > 2 and i < n - 2:
				bad += 0.0 if free.call(q) else 1.0
				bad += 0.35 if t > 0.15 and t < 0.85 and distance(q, GAP) < GAP * 0.6 else 0.0
		if bad < low:
			low = bad
			best = line
	return best


static func _hermite(p: Vector2, q: Vector2, a: Vector2, b: Vector2, t: float) -> Vector2:
	var u := t * t
	var v := u * t
	return p * (2.0 * v - 3.0 * u + 1.0) + a * (v - 2.0 * u + t) + q * (3.0 * u - 2.0 * v) + b * (v - u)


## Richtung der Gasse, die an diesem Punkt verläuft.
func _nearest_line(at: Vector2) -> Vector2:
	for l in lines:
		for i in range(1, l.size() - 1):
			if l[i] == at:
				return (l[i + 1] - l[i - 1]).normalized()
	return Vector2.RIGHT


## Ein Versuch für eine Abzweigung: {line, joined, score} oder {}.
func _branch(rng: OmgRng) -> Dictionary:
	var parent := rng.below(lines.size())
	var from := lines[parent]
	if from.size() < 10:
		return {}
	var i := 3 + rng.below(from.size() - 6)
	var start := from[i]
	if start.distance_to(mid) < PLAZA + 9.0 or start.distance_to(mid) > reach * 0.88 or _crowded(start, APART):
		return {}
	var h := (from[i + 1] - from[i - 1]).normalized().rotated((PI if rng.chance(0.5) else 0.0) + PI / 2 + rng.between(-0.35, 0.35))
	var bend := rng.between(-0.016, 0.016)
	var swing := rng.between(0.035, 0.06)
	var wave := rng.between(24.0, 38.0)
	var shift := rng.f() * TAU
	var line := PackedVector2Array([start])
	var most := int(rng.between(26.0, 70.0) / STEP)
	var joined := false
	var room := 0.0
	var tight := 0
	for s in range(1, most):
		h = h.rotated(STEP * (bend + swing * sin(s * STEP * TAU / wave + shift)))
		var q := line[-1] + h * STEP
		if q.distance_to(mid) > reach or q.distance_to(mid) < PLAZA + 4.0 or free.is_valid() and not free.call(q):
			break
		var far := s * STEP
		if far > 8.0:
			var d := distance(q, 26.0)
			if d < 3.2:
				var hit := _nearest(q)
				if _crowded(hit, 10.0) or hit.distance_to(mid) < PLAZA + 6.0 or hit.distance_to(start) < 22.0:
					return {}
				line.append(hit)
				joined = true
				break
			room += minf(d, 24.0)
			tight += int(d < GAP and far > 14.0)
		line.append(q)
	# Die letzten Meter vor einer Einmündung dürfen eng sein, sonst braucht es Platz für Häuser.
	if line.size() < 9 or tight > (5 if joined else 0):
		return {}
	return {"line": line, "joined": joined, "score": room / line.size() * 2.0 + line.size() * 0.5 + (16.0 if joined else 0.0) - start.distance_to(mid) * 0.45}


func _nearest(q: Vector2) -> Vector2:
	var best := Vector2.INF
	var low := 1e9
	for l in lines:
		for p in l:
			if p.distance_to(q) < low:
				low = p.distance_to(q)
				best = p
	return best


## Bauplätze zu beiden Seiten der Gasse `i`: {at, yaw, ring, rank}. Die zweite Reihe ist für große Bauten.
func lots(i: int, rng: OmgRng) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var line := lines[i]
	for k in range(2, line.size() - 1, 3):
		var along := (line[k + 1] - line[k - 1]).normalized()
		for side: float in [-1.0, 1.0]:
			for row in 2:
				var off := widths[i] + 5.9 + rng.between(0.0, 1.1) + row * 5.6
				var at := line[k] + along.orthogonal() * side * off + along * rng.between(-0.9, 0.9)
				var ring := at.distance_to(mid)
				if ring < PLAZA + 7.0:
					continue
				var to := line[k] - at
				out.append({"at": at, "yaw": atan2(to.x, to.y) + rng.between(-0.12, 0.12), "ring": ring, "rank": ring + row * 10.0 + rng.between(0.0, 7.0)})
	return out
