class_name OmgOutcrops
extends RefCounted
## Felsgruppen in der Landschaft: ein großer Findling, an den sich mittlere Brocken und Geröll lehnen.
## Rund um jedes Dorf stehen einige in Sichtweite, größere verteilen sich über die Insel. Der Plan folgt
## allein aus Karte und Startwert, jeder Rechner kommt also auf dieselben Felsen.

const HOMES := ["village", "clearing", "ruin", "hamlet", "outpost", "hideout"]
const AROUND := 24                       ## Gruppen je Dorf
const WIDE := 70                         ## und über die Insel verteilt


## Liste aus [Art, Ort, Größe, Drehung].
static func plan(ground: OmgModule, seed_: int) -> Array:
	var out: Array = []
	var taken: Array[Vector3] = []
	var rng := OmgRng.new(seed_ + 7731)
	var keep: Array = []
	for k: String in ground.info.places:
		if k != "quarry":
			var p: Array = ground.info.places[k]
			keep.append(Vector3(p[0], p[2], 34.0 if k in HOMES else minf(p[3], 30.0)))
	for k: String in HOMES:
		if ground.info.places.has(k):
			var p: Array = ground.info.places[k]
			for i in AROUND:
				# Reihum nach außen; findet sich in einer Richtung nichts, bleibt sie leer.
				for t in 9:
					var a := i * 2.4 + rng.between(-0.35, 0.35)
					var far := 40.0 + i * 5.2 + rng.between(-6.0, 12.0)
					var lead := rng.between(0.42, 0.75) if far < 80.0 else rng.between(0.65, 1.25)
					if _group(ground, rng, Vector2(p[0] + cos(a) * far, p[2] + sin(a) * far), lead, keep, taken, out):
						break
	for i in WIDE:
		for t in 6:
			var span: float = ground.half - 60.0
			if _group(ground, rng, Vector2(rng.between(-span, span), rng.between(-span, span)), rng.between(0.7, 1.7), keep, taken, out):
				break
	return out


static func _free(ground: OmgModule, x: float, z: float, r: float) -> bool:
	if not ground.inside(x, z) or ground.height(x, z) < 2.0:
		return false
	for i in 9:
		var q := Vector2(x, z) if i == 0 else Vector2(x, z) + Vector2.from_angle(i * TAU / 8.0) * r
		if ground.is_wet(q.x, q.y) or ground.ground_at("splat", q.x, q.y).g > 0.12 or ground.ground_at("cover", q.x, q.y).b > 0.1:
			return false
	return true


static func _group(ground: OmgModule, rng: OmgRng, at: Vector2, lead: float, keep: Array, taken: Array[Vector3], out: Array) -> bool:
	var r := lead * 2.7
	if ground.normal(at.x, at.y).y < 0.72 or not _free(ground, at.x, at.y, r + 3.0):
		return false
	for k: Vector3 in keep:
		if Vector2(k.x, k.y).distance_to(at) < k.z:
			return false
	for k in taken:
		if Vector2(k.x, k.y).distance_to(at) < k.z + r + 11.0:
			return false
	taken.append(Vector3(at.x, at.y, r))
	out.append(["rock_l", ground.on(at.x, at.y), lead, rng.f() * TAU])
	var turn := rng.f() * TAU
	for i in 2 + rng.below(4):
		# Die mittleren drängen sich auf einer Seite, das wirkt wie gebrochen statt wie gestreut.
		var a := turn + rng.between(-1.1, 1.1)
		var s := rng.between(0.7, 1.35) * clampf(lead * 1.3, 0.6, 1.5)
		var q := at + Vector2.from_angle(a) * (r * rng.between(0.85, 1.25) + s * rng.between(0.3, 1.2))
		if _free(ground, q.x, q.y, s):
			out.append(["rock_m", ground.on(q.x, q.y), s, rng.f() * TAU])
	for i in 4 + rng.below(6):
		var q := at + Vector2.from_angle(turn + rng.normal() * 1.3) * (r + rng.between(0.4, 4.2))
		if _free(ground, q.x, q.y, 0.4):
			out.append(["rock_s", ground.on(q.x, q.y), rng.between(0.7, 1.7), rng.f() * TAU])
	return true
