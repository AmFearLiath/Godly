class_name OmgHerds
extends RefCounted
## Was die Rudel vorhaben. Einmal je Sekunde denkt jedes Rudel nach, die Tiere laufen dazwischen
## ihre Strecke weiter.
##
## Hirsche: graze, rest, move, flee.
## Wölfe: rest, prowl (streifen), stalk (anschleichen), chase (hetzen), feed, home, dazu gegen ein
## Dorf raid (anrücken), maul (am Dorfrand) und stand (Kampf gegen Verteidiger). flee für beide.

const IDLE := 0
const EAT := 3
const LIE := 4
const HOWL := 5
const SNAP := 6

const WARN := 130.0                     ## so nah am Dorf fallen Wölfe auf
const NEAR := 46.0                      ## so nah am Platz treten ihnen Bewohner entgegen
const SITES := 710000                   ## Nummern der Kampfplätze: SITES + Rudel
const RING := 4.2
const BITE := 0.17                      ## so sehr verletzt ein Biss
const DAY := 480.0                      ## Sekunden je Tag
const APPETITE := 0.5                   ## so viel Hunger bekommen Wölfe am Tag
const FILL := {"deer": 1.2, "doe": 1.0}
const HUNT := 760.0                     ## so weit ziehen sie für ein Rudel
const RANGE := 640.0                    ## und für ein Dorf

var w: OmgModule


func _init(home: OmgModule) -> void:
	w = home


# ---------------------------------------------------------------- Orte

## Begehbar und frei: trocken, nicht zu steil, kein Haus.
func open(p: Vector2) -> bool:
	var c: int = w._town.people.passable(p.x, p.y)
	return c > 0 and c < 58 and not w._ground.is_wet(p.x, p.y)


## Bleibt die gerade Strecke trocken und frei? Brücken zählen als Wasser, Wild meidet die Planken.
func clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 2.5)
	for i in range(1, n + 1):
		if not open(a.lerp(b, float(i) / n)):
			return false
	return true


## Wiese abseits von Weg und Dorf.
func meadow(p: Vector2, away := 70.0) -> bool:
	var c: int = w._town.people.passable(p.x, p.y)
	if c < 9 or c > 24 or w._ground.is_wet(p.x, p.y):
		return false
	return not w._town.towns.any(func(t: Dictionary) -> bool: return Vector2(t.center.x, t.center.z).distance_to(p) < away)


## Ein Revier zwischen `near_` und `far` um einen Ort, mit Abstand zu anderen Rudeln.
func haunt(at: Vector2, near_: float, far: float) -> Vector2:
	for i in 400:
		var gap := 130.0 * (1.0 - i / 400.0)
		var p := at + Vector2.from_angle(w.rng.f() * TAU) * lerpf(near_, far, sqrt(w.rng.f()))
		if w._ground.inside(p.x, p.y) and meadow(p) and meadow(p + Vector2(8, 0)) and meadow(p + Vector2(0, 8)) and joined(p) and not w.herds.values().any(func(h: Dictionary) -> bool: return h.home.distance_to(p) < gap):
			return p
	return Vector2.INF


## Der Bau der Wölfe: so weit weg von allen Dörfern, wie es die Insel hergibt.
func den() -> Vector2:
	var all: Array = []
	for i in 60:
		var p: Vector2 = Vector2(w.rng.between(-0.9, 0.9), w.rng.between(-0.9, 0.9)) * w._ground.half
		if not open(p) or not open(p + Vector2(7, 0)) or not open(p - Vector2(7, 0)):
			continue
		var d: float = minf(_nearest(p), 330.0) + w.rng.between(0.0, 60.0)
		if d > 110.0:
			all.append([d, p])
	all.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for e in all:
		if joined(e[1]):
			return e[1]
	return Vector2.INF


## Führt ein Weg zum ersten Dorf? Auf abgeschnittenen Felsen soll kein Rudel sitzen.
func joined(p: Vector2) -> bool:
	if w._town.towns.is_empty():
		return true
	var mid: Vector3 = w._town.towns[0].center
	return w._town.people.trail(p.x, p.y, mid.x, mid.z).size() > 0


func _nearest(p: Vector2) -> float:
	var d := 1e9
	for t in w._town.towns:
		d = minf(d, Vector2(t.center.x, t.center.z).distance_to(p))
	return d


## Nächster begehbarer Ort, etwa für ein Tier, das ins Wasser fiel.
func ashore(p: Vector2) -> Vector2:
	if open(p):
		return p
	for r in range(4, 90, 4):
		for k in 12:
			var q := p + Vector2.from_angle(k * TAU / 12) * r
			if open(q):
				return q
	return Vector2.INF


# ---------------------------------------------------------------- Bewegung

func _go(b: Dictionary, to: Vector2, speed: float, run: bool, act: int) -> void:
	var from: Vector2 = w.pos(b)
	var d := from.distance_to(to)
	b.a = from
	b.b = to
	b.t0 = Omg.tick
	b.t1 = Omg.tick + maxi(ceili(d / maxf(speed, 0.1) * Omg.SIM_HZ), 1)
	b.run = run
	b.act = act
	if d > 0.1:
		b.yaw = atan2(from.x - to.x, from.y - to.y)


func _stay(b: Dictionary, act: int) -> void:
	if Omg.tick >= b.t1:
		b.act = act


## Weg weg von einem Ort. Ist er versperrt, wird gefächert ausgewichen.
func run_from(b: Dictionary, from: Vector2, speed: float) -> void:
	var p: Vector2 = w.pos(b)
	var dir := (p - from).normalized().rotated((int(b.id) % 5 - 2) * 0.13)
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT.rotated(b.yaw)
	var wet: bool = w._ground.is_wet(p.x, p.y)
	for turn: float in [0.0, 0.5, -0.5, 1.1, -1.1, 1.8, -1.8]:
		var step := dir.rotated(turn) * speed * 1.05
		if open(p + step) and (wet or clear(p, p + step)):
			_go(b, p + step, speed, true, IDLE)
			return
	# In die Enge getrieben springt es doch ins Wasser und schwimmt hinüber.
	for turn: float in [0.0, 0.7, -0.7, 1.5, -1.5]:
		var step := dir.rotated(turn) * speed * 1.05
		if w._town.people.passable(p.x + step.x, p.y + step.y) > 0:
			_go(b, p + step, speed, true, IDLE)
			return
	_go(b, p, 1.0, false, IDLE)


## Mitte des Rudels; liegt sie im Wasser oder in einem Haus, der Platz eines seiner Tiere.
func _foot(h: Dictionary) -> Vector2:
	if open(h.mid) or h.ids.is_empty():
		return h.mid
	return w.pos(w.beasts[h.ids[0]])


## Plant einen Weg, falsch wenn keiner hinführt. `dry` lehnt auch jeden ab, der durchs Wasser geht.
func _route(h: Dictionary, to: Vector2, dry := false) -> bool:
	var from := _foot(h)
	var pts: PackedFloat32Array = w._town.people.trail(from.x, from.y, to.x, to.y)
	if pts.size() < 4:
		return false
	var way := PackedVector2Array([Vector2(pts[0], pts[1])])
	var kept := 0
	for i in range(2, pts.size(), 2):
		var p := Vector2(pts[i], pts[i + 1])
		if dry and i > 6 and w._ground.is_wet(p.x, p.y):
			return false
		# Das Wegraster ist eckig; jeder dritte Punkt genügt und macht den Gang ruhig. Am Ufer bleiben
		# mehr Punkte stehen, damit die Abkürzung nicht durch die Flussbiegung führt.
		if i >= pts.size() - 2 or i - kept >= 6 or i - kept >= 2 and not clear(way[-1], Vector2(pts[i + 2], pts[i + 3])):
			way.append(p)
			kept = i
	h.way = way
	h.at = 0.0
	return true


func wander(h: Dictionary, to: Vector2) -> void:
	if _route(h, to):
		h.mood = "move"
		h.home = to


## Zieht den geplanten Weg entlang, jedes Tier an seinem Platz im Zug. Wahr, wenn alle da sind.
func _march(h: Dictionary, all: Array, pace: float, tight := 1.0) -> bool:
	h.at += pace
	var end := OmgWay.length(h.way)
	# Führt kein trockener Weg ans Ziel, geht es zügig durch die Furt.
	var ford := OmgWay.spot(h.way, minf(h.at, end))
	if w._ground.is_wet(ford.x, ford.y):
		pace = maxf(pace, 3.6)
		h.at += pace * 0.5
	for b in all:
		var on: float = clampf(h.at + b.off.y * tight, 0.0, end)
		var spot := OmgWay.spot(h.way, on)
		var dir := (OmgWay.spot(h.way, on + 2.0) - OmgWay.spot(h.way, on - 2.0)).normalized()
		var to: Vector2 = spot + dir.orthogonal() * b.off.x * tight
		if not open(to):
			to = spot
		var here: Vector2 = w.pos(b)
		if not clear(here, to) and open(here):
			# Nachzügler schneiden die Flussbiegung nicht ab, sie bleiben auf dem Weg.
			for back: float in [3.0, 6.0, 10.0, 15.0]:
				if clear(here, OmgWay.spot(h.way, maxf(on - back, 0.0))):
					to = OmgWay.spot(h.way, maxf(on - back, 0.0))
					break
		var d: float = to.distance_to(here)
		if d > 0.4:
			_go(b, to, clampf(d, pace * 0.6, pace * 1.7), pace > 4.0, IDLE)
	return h.at > end + 9.0 * tight


func _middle(h: Dictionary, all: Array) -> void:
	var sum := Vector2.ZERO
	for b in all:
		sum += w.pos(b)
	h.mid = sum / all.size()


# ---------------------------------------------------------------- Ablauf

func step(h: Dictionary) -> void:
	var all: Array = w.members(h)
	if all.is_empty():
		# Ein leeres Rudel wartet höchstens auf ein Tier, das gerade abgesetzt wird.
		w.herds.erase(h.id)
		return
	_middle(h, all)
	if h.kind == "deer":
		_deer(h, all)
	else:
		_wolf(h, all)


## Ein Rudel flieht vor einem Ort.
## Im Nebel findet kein Rudel den Weg ins Dorf.
func _foggy() -> bool:
	var sky := Omg.mod("sky")
	return sky != null and sky.fog > 0.5


func bolt(h: Dictionary, from: Vector2, seconds: float) -> void:
	var fresh: bool = h.mood != "flee"
	h.fear = from
	h.until = maxi(h.until if not fresh else 0, Omg.tick + int(seconds * Omg.SIM_HZ))
	if not fresh:
		return
	if h.kind == "wolf":
		if h.town >= 0:
			_leave(h, true, "wild.wolves.scared", from)
			return
		if not h.meal.is_empty():
			# Die Beute bleibt zurück.
			w.lay(h.meal[1], w._ground.on(h.meal[0].x, h.meal[0].y), h.meal[2])
			h.meal = []
	h.town = -1
	h.seen = false
	h.mood = "flee"
	for b in w.members(h):
		run_from(b, from, _speed(b))


## Donner, Einschlag, Feuer: Wer in der Nähe ist, rennt.
func startle(at: Vector3, r: float) -> void:
	for h in w.herds.values():
		if h.mid.distance_to(Vector2(at.x, at.z)) < r:
			bolt(h, Vector2(at.x, at.z), 8.0)


func _speed(b: Dictionary) -> float:
	var top := 9.6 if b.wolf else 9.0 + 0.2 * (int(b.id) % 4)
	return top * lerpf(0.68, 1.0, clampf(b.age / w.GROWN, 0.0, 1.0)) * (0.7 + 0.3 * b.health)


func _flee(h: Dictionary, all: Array) -> bool:
	if Omg.tick >= h.until:
		return true
	for b in all:
		run_from(b, h.fear, _speed(b))
	return false


# ---------------------------------------------------------------- Hirsche

func _deer(h: Dictionary, all: Array) -> void:
	var threat := _threat(h)
	if threat != Vector2.INF:
		bolt(h, threat, 5.0)
	match h.mood:
		"flee":
			if _flee(h, all):
				_graze_at(h)
		"move":
			if _march(h, all, 1.5):
				_graze_at(h)
		"rest":
			for b in all:
				_stay(b, LIE)
			if Omg.tick >= h.until:
				_graze_at(h)
		_:
			_graze(h, all)
			if h.seen and Omg.tick % 20 < 10:
				w._town.people.add_stock(h.town, 0, -0.06 * all.size())
				w._town.crops.tend(Vector3(h.mid.x, 0, h.mid.y), 9.0, -0.0005 * all.size())
			if Omg.tick >= h.until:
				_choose(h)


func _graze_at(h: Dictionary) -> void:
	h.mood = "graze"
	h.until = Omg.tick + 300 + w.rng.below(600)
	h.town = -1
	h.seen = false
	# Stehen sie an einem Feld, merkt es das Dorf.
	for f in w._town.fields:
		if Vector2(f.at.x, f.at.z).distance_to(h.mid) < 17.0:
			h.town = f.town
			h.seen = true
			break


func _graze(h: Dictionary, all: Array) -> void:
	for b in all:
		if Omg.tick < b.t1:
			continue
		var p: Vector2 = w.pos(b)
		var lost := p.distance_to(h.mid)
		if w._ground.is_wet(p.x, p.y):
			# Niemand äst im Fluss.
			var land := ashore(p)
			if land != Vector2.INF:
				_go(b, land, 3.2, false, IDLE)
			continue
		if lost > 13.0 or w.rng.chance(0.15):
			var to: Vector2 = (h.mid if lost > 9.0 else p) + Vector2.from_angle(w.rng.f() * TAU) * w.rng.between(1.6, 5.5)
			if clear(p, to):
				_go(b, to, 1.2 if lost < 13.0 else 2.4, false, EAT if w.rng.chance(0.75) else IDLE)
		elif w.rng.chance(0.1):
			b.act = EAT if w.rng.chance(0.7) else IDLE


## Weiterziehen, ruhen oder in der Dämmerung an die Felder.
func _choose(h: Dictionary) -> void:
	var sky := Omg.mod("sky")
	var hour: float = sky.hour if sky != null else 10.0
	h.until = Omg.tick + 400
	if (hour > 22.0 or hour < 4.0 or hour > 11.5 and hour < 14.0) and w.rng.chance(0.6):
		h.mood = "rest"
		h.town = -1
		h.seen = false
		h.until = Omg.tick + 350 + w.rng.below(600)
		return
	var cold: float = sky.along(sky.COLD) if sky != null else 0.0
	if (hour > 18.5 or hour < 7.0) and w.rng.chance(0.08 + 0.45 * cold):
		var f := _field(h.mid)
		if f != Vector2.INF and _route(h, f, true):
			h.mood = "move"
			return
	# Je Entscheidung höchstens eine Wegsuche; führt keiner hin, wird bald neu überlegt.
	for i in 20:
		var p: Vector2 = h.home + Vector2.from_angle(w.rng.f() * TAU) * w.rng.between(10.0, 95.0)
		if p.distance_to(h.mid) > 22.0 and meadow(p):
			h.until = Omg.tick + 50
			if _route(h, p, true):
				h.mood = "move"
			return
	h.home = h.mid


func _field(at: Vector2) -> Vector2:
	var best := Vector2.INF
	var near_ := 270.0
	for f in w._town.fields:
		var p := Vector2(f.at.x, f.at.z)
		if p.distance_to(at) < near_:
			near_ = p.distance_to(at)
			best = p
	return best


## Was ein Hirschrudel gerade erschreckt, sonst INF. Ein sanftes Tier duldet es länger in der Nähe,
## eine jagende Kreatur pirscht, und vor der Hand eines finsteren Gottes läuft alles davon.
func _threat(h: Dictionary) -> Vector2:
	var life := Omg.mod("life")
	if life != null:
		for c: OmgCreature in life.list.values():
			if c.act == "sleep" and c.phase == "do" or c.phase == "held":
				continue
			var r := 14.0 + 3.0 * c.size()
			if c.act == "hunt":
				r = 5.0 + 1.5 * c.size()
			elif c.mind.moral > 0.35:
				r *= 0.5
			var p := Vector2(c.pos.x, c.pos.z)
			if p.distance_to(h.mid) < r + 5.0:
				return p
	var who: int = w._town.people.pick(h.mid.x, h.mid.y, 8.0)
	if who > 0:
		var at: Vector3 = w._town.person(who).pos
		return Vector2(at.x, at.z)
	var lean: float = Omg.mod("alignment").lean() if Omg.mod("alignment") != null else 0.0
	if lean < -0.2 and Omg.mod("touch") != null:
		var hand: Object = Omg.mod("touch").nearest(w._ground.on(h.mid.x, h.mid.y), 8.0 - 18.0 * lean)
		if hand != null:
			return Vector2(hand.spot.x, hand.spot.z)
	return Vector2.INF


# ---------------------------------------------------------------- Wölfe

func _wolf(h: Dictionary, all: Array) -> void:
	var sky := Omg.mod("sky")
	var hour: float = sky.hour if sky != null else 22.0
	var cold: float = sky.along(sky.COLD) if sky != null else 0.0
	h.hunger += APPETITE / DAY * (1.0 + 0.4 * cold)
	if h.mood != "flee":
		var c := _fright(h)
		if c != null:
			var from := Vector2(c.pos.x, c.pos.z)
			if h.town >= 0:
				_leave(h, true, "wild.wolves.creature", from, {"name": c.name})
			else:
				bolt(h, from, 9.0)
	var dark := hour >= 18.0 or hour < 5.5
	match h.mood:
		"rest":
			for b in all:
				_stay(b, LIE)
			if Omg.tick >= h.until and (dark and h.hunger > 0.3 or h.hunger > 1.0):
				_set_out(h, hour, cold)
		"prowl":
			if _march(h, all, 1.8):
				if not dark:
					_home(h)
				elif Omg.tick >= h.until:
					_set_out(h, hour, cold)
				else:
					for b in all:
						_stay(b, IDLE)
		"home":
			if _march(h, all, 2.4):
				h.mood = "rest"
				h.until = Omg.tick + 100
		"stalk":
			_stalk(h, all)
		"chase":
			_chase(h, all)
		"feed":
			_feed(h, all)
		"raid":
			_raid(h, all)
		"maul":
			_maul(h, all)
		"stand":
			_stand(h, all)
		"flee":
			if _flee(h, all):
				_home(h)


## Nur eine wache Kreatur in der Nähe vertreibt Wölfe; eine sehr kleine nehmen sie nicht ernst.
func _fright(h: Dictionary) -> OmgCreature:
	var life := Omg.mod("life")
	if life == null:
		return null
	for c: OmgCreature in life.list.values():
		if c.size() > 1.1 and not (c.act == "sleep" and c.phase == "do") and Vector2(c.pos.x, c.pos.z).distance_to(h.mid) < 7.0 + 2.4 * c.size():
			return c
	return null


func _home(h: Dictionary) -> void:
	h.town = -1
	h.seen = false
	h.aim = 0
	h.mood = "home" if _route(h, h.home) else "rest"
	h.until = Omg.tick + 200
	if h.mood == "rest":
		h.home = h.mid


func _set_out(h: Dictionary, hour: float, cold: float) -> void:
	h.until = Omg.tick + 300
	if not joined(_foot(h)):
		_swim(h)
		return
	var at: Vector3 = w._ground.on(h.mid.x, h.mid.y)
	Omg.events.send("howl", {"herd": h.id, "pos": at})
	for b in w.members(h):
		_stay(b, HOWL)
	# Im Winter lockt das Dorf, sonst nur großer Hunger. In der Abenddämmerung sind noch Leute draußen.
	if (cold > 0.5 and h.hunger > 0.6 or h.hunger > 1.5) and hour > 17.5 and hour < 22.0 and w.rng.chance(0.65) and not _foggy():
		var t := _prey_town(h)
		if t >= 0 and raid(h, t):
			return
	var herd := _prey_herd(h)
	if herd > 0 and w.rng.chance(0.85):
		if _route(h, _foot(w.herds[herd])):
			h.aim = herd
			h.mood = "stalk"
		else:
			h.aim = -herd                   # unerreichbar, beim nächsten Mal ein anderes
		return
	for i in 20:
		var p: Vector2 = h.home + Vector2.from_angle(w.rng.f() * TAU) * w.rng.between(40.0, 200.0)
		if open(p) and _nearest(p) > 80.0:
			if _route(h, p, true):
				h.mood = "prowl"
			return


## Abgeschnitten, etwa nach einer Flucht über einen Bach: geradewegs zurück zu festem Land.
func _swim(h: Dictionary) -> void:
	# Wenige Versuche je Mal, eine vergebliche Wegsuche ist teuer. Beim nächsten Mal geht es weiter.
	h.until = Omg.tick + 40
	var tries := 0
	for i in 60:
		var p: Vector2 = h.mid + Vector2.from_angle(w.rng.f() * TAU) * w.rng.between(8.0, 30.0 + i * 3.0)
		if not open(p):
			continue
		if joined(p):
			h.way = PackedVector2Array([_foot(h), p])
			h.at = 0.0
			h.home = p
			h.mood = "home"
			return
		tries += 1
		if tries >= 3:
			return


func _prey_herd(h: Dictionary) -> int:
	var best := 0
	var near_ := HUNT
	for o in w.herds.values():
		if o.kind == "deer" and h.aim != -o.id and o.mid.distance_to(h.mid) < near_:
			near_ = o.mid.distance_to(h.mid)
			best = o.id
	return best


func _prey_town(h: Dictionary) -> int:
	var best := -1
	var near_ := RANGE
	for t in w._town.towns:
		var d: float = Vector2(t.center.x, t.center.z).distance_to(h.mid)
		if d < near_ and h.shy.get(t.id, 0) < Omg.tick:
			near_ = d
			best = t.id
	return best


func _stalk(h: Dictionary, all: Array) -> void:
	var prey: Dictionary = w.herds.get(h.aim, {})
	if prey.is_empty():
		_home(h)
		return
	var d: float = prey.mid.distance_to(h.mid)
	if Omg.tick >= h.until:
		h.until = Omg.tick + 80
		if h.way.is_empty() or h.way[-1].distance_to(prey.mid) > 18.0:
			if d > HUNT * 1.3 or not _route(h, _foot(prey)):
				_home(h)
				return
	var there := _march(h, all, 2.6 if d > 60.0 else 1.9)
	if d < 46.0 and w.rng.chance(0.025 if d > 28.0 else 0.10):
		bolt(prey, h.mid, 8.0)
	if d < 21.0 or prey.mood == "flee" and d < 46.0:
		h.mood = "chase"
		h.prey = 0
		# Wer lange nichts gefangen hat, gibt nicht so schnell auf.
		h.until = Omg.tick + int(260.0 * (1.0 + 0.7 * clampf(h.hunger - 0.8, 0.0, 1.0)))
	elif there:
		h.until = 0


## Hetzen: Das schwächste nahe Tier wird ausgesucht, und wer müde ist, bleibt zurück.
func _chase(h: Dictionary, all: Array) -> void:
	var herd: Dictionary = w.herds.get(h.aim, {})
	if herd.is_empty() or Omg.tick >= h.until:
		h.until = Omg.tick + 250
		h.mood = "prowl"
		h.way = PackedVector2Array([h.mid, h.mid + Vector2(0.1, 0.0)])
		h.at = 0.0
		return
	bolt(herd, h.mid, 4.0)
	if not w.beasts.has(h.prey) or w.beasts[h.prey].herd != herd.id:
		var low := 1e9
		for b in w.members(herd):
			var d: float = w.pos(b).distance_to(h.mid) * (0.5 if b.age < w.GROWN else 1.0) * (0.5 + 0.5 * b.health) * (0.8 if b.age > 40.0 else 1.0)
			if d < low:
				low = d
				h.prey = b.id
	var prey: Dictionary = w.beasts[h.prey]
	var next: Vector2 = w.pos(prey, Omg.tick + 10.0)
	var close := 1e9
	for i in all.size():
		var b: Dictionary = all[i]
		var to := next + Vector2.from_angle(i * TAU / all.size()) * 1.1
		close = minf(close, w.pos(b).distance_to(w.pos(prey)))
		_go(b, to if open(to) else next, 11.9 * (0.7 + 0.3 * b.health), true, SNAP)
	if close < 3.4 and w.rng.chance(0.6):
		var at: Vector2 = w.pos(prey)
		var kind: String = w.model(prey)
		h.hunger = maxf(h.hunger - FILL[kind] * lerpf(0.4, 1.0, clampf(prey.age / w.GROWN, 0.0, 1.0)) * minf(4.0 / all.size(), 1.2), 0.0)
		h.meal = [at, w._keep(prey), prey.yaw]
		w.drop(prey.id)
		Omg.events.send("kill", {"kind": kind, "by": "wolf", "who": 0, "pos": w._ground.on(at.x, at.y)})
		h.mood = "feed"
		h.until = Omg.tick + 450


func _feed(h: Dictionary, all: Array) -> void:
	if Omg.tick >= h.until or h.meal.is_empty():
		h.meal = []
		_home(h)
		return
	for i in all.size():
		var to: Vector2 = h.meal[0] + Vector2.from_angle(i * TAU / all.size() + 0.4) * 1.25
		if w.pos(all[i]).distance_to(to) > 0.5 and Omg.tick >= all[i].t1:
			_go(all[i], to, 2.5, false, EAT)
		else:
			_stay(all[i], EAT)


# ---------------------------------------------------------------- Wölfe am Dorf

## Bricht zu einem Dorf auf. Falsch, wenn kein Weg hinführt.
func raid(h: Dictionary, town: int) -> bool:
	var t: Dictionary = w._town.town(town)
	if t.is_empty():
		return false
	var mid := Vector2(t.center.x, t.center.z)
	if not _route(h, mid + (h.mid - mid).normalized() * 24.0):
		return false
	h.mood = "raid"
	h.town = town
	h.seen = false
	h.n = 0
	return true


func _shield(town: int) -> float:
	return Omg.mod("works").guard.get(town, 0.0) if Omg.mod("works") != null else 0.0


func _raid(h: Dictionary, all: Array) -> void:
	var t: Dictionary = w._town.town(h.town)
	if t.is_empty():
		_home(h)
		return
	var d: float = h.mid.distance_to(Vector2(t.center.x, t.center.z))
	if not h.seen and d < WARN:
		h.seen = true
		if t.god == 0:
			w.say("wild.wolves.near", {"town": t.name}, "bad")
			if Omg.mod("discovery") != null:
				Omg.mod("discovery").reveal(w._ground.on(h.mid.x, h.mid.y), 30.0)
			if Omg.mod("advisors") != null:
				Omg.mod("advisors").remark("wolves")
		Omg.events.send("wolves_near", {"id": h.id, "town": t.id, "pos": w._ground.on(h.mid.x, h.mid.y)})
	if d < NEAR and h.stand.is_empty() and h.n == 0:
		h.n = 1
		if w.rng.chance(_shield(h.town)):
			_leave(h, true, "wild.wolves.watched" if w._build.list.values().any(func(b: Object) -> bool: return b.town == h.town and b.kind in ["watchtower", "barracks", "wall"] and b.done) else "wild.wolves.hunters")
			return
		if _meet(h):
			return
	if _march(h, all, 2.7, 0.7):
		h.mood = "maul"
		h.until = Omg.tick + 280


## Wache Bewohner treten ihnen entgegen. Nachts schläft das Dorf, nur Jäger weckt der Lärm.
func _meet(h: Dictionary) -> bool:
	var p := OmgWay.spot(h.way, h.at + 9.0)
	var id: int = SITES + h.id
	w._town.people.set_site(id, 0, p.x, p.y, RING, 12, 0.0, h.town)
	if w._town.people.rally(id, 55.0, 4 + roundi(_shield(h.town) * 6.0) + (3 if w.hunters.lodge_of(h.town) > 0 else 0)) == 0:
		w._town.people.remove_site(id)
		return false
	h.stand = {"at": p, "left": 40, "nerve": 1.0, "on": false}
	h.mood = "stand"
	return true


func _stand(h: Dictionary, all: Array) -> void:
	var s: Dictionary = h.stand
	if s.is_empty():
		_home(h)
		return
	s.left -= 1
	var side: PackedFloat32Array = w._town.people.brawl(SITES + h.id, 0.022 * all.size() * s.nerve if s.on else 0.0)
	if side[0] > 0.0 and not s.on:
		s.on = true
	for i in all.size():
		# Sie umkreisen die Verteidiger und stoßen vor.
		var a: float = i * TAU / all.size() + Omg.tick * 0.012
		var to: Vector2 = s.at + Vector2.from_angle(a) * (2.0 if s.on and (Omg.tick / 10 + i) % 3 == 0 else 4.4)
		if open(to):
			_go(all[i], to, clampf(w.pos(all[i]).distance_to(to), 1.5, 6.0), true, SNAP)
	s.nerve -= side[1] * (1.0 + _shield(h.town)) * 0.016
	if side[2] <= 0.0:
		over(h, false)
		h.mood = "maul"
		h.until = Omg.tick + 280
	elif s.nerve <= 0.0 or s.left <= 0:
		if all.size() > 2 and w.rng.chance(0.35):
			w.fell(h.ids[-1], "town")
		_leave(h, true, "wild.wolves.beaten")


## Beendet einen Kampf mit Verteidigern, falls einer läuft.
func over(h: Dictionary, won: bool) -> void:
	if h.stand.is_empty():
		return
	h.stand = {}
	w._town.people.disband(SITES + h.id, int(won))
	w._town.people.remove_site(SITES + h.id)


## Am Dorfrand: Wer noch draußen ist, wird gebissen; sonst holen sie sich ein Schaf.
func _maul(h: Dictionary, all: Array) -> void:
	var t: Dictionary = w._town.town(h.town)
	if t.is_empty():
		_home(h)
		return
	var who: int = w._town.people.pick(h.mid.x, h.mid.y, 24.0)
	if who > 0 and h.n < 5:
		var at: Vector3 = w._town.person(who).pos
		var p := Vector2(at.x, at.z)
		for i in all.size():
			_go(all[i], p + Vector2.from_angle(i * TAU / all.size()) * 1.0, 7.5, true, SNAP)
		if all.any(func(b: Dictionary) -> bool: return w.pos(b).distance_to(p) < 2.6):
			w._town.people.impact(p.x, p.y, 1.3, BITE)
			h.n += 1
		return
	if h.n < 5 and Omg.tick < h.until - 180:
		for b in all:
			_stay(b, IDLE)
		return
	var had: float = w._town.people.stock(h.town)[0]
	w._town.people.add_stock(h.town, 0, -minf(had, 5.0 * all.size()))
	h.hunger = maxf(h.hunger - 0.8, 0.0)
	_leave(h, false, "wild.wolves.stole")


## Sie ziehen ab, satt oder verjagt, und meiden das Dorf eine Weile.
func _leave(h: Dictionary, beaten: bool, key: String, from := Vector2.INF, args := {}) -> void:
	var t: Dictionary = w._town.town(h.town)
	over(h, beaten)
	h.shy[h.town] = Omg.tick + int(DAY * Omg.SIM_HZ * (2.5 if beaten else 1.2))
	if h.seen:
		if t.get("god", -1) == 0:
			w.say(key, {"town": t.name}.merged(args), "good" if beaten else "bad")
		Omg.events.send("wolves_over", {"id": h.id, "town": h.town, "beaten": beaten})
	h.seen = false
	h.town = -1
	bolt(h, from if from != Vector2.INF else Vector2(t.center.x, t.center.z), 9.0)
