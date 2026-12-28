class_name OmgWild
extends OmgModule
## Wildtiere der Insel. Hirsche und Rehe äsen, ziehen und fliehen in Rudeln, Wölfe schlafen am Tag
## und jagen nachts; im Winter treibt sie der Hunger an die Dörfer. Alles lebt ohne den Spieler
## weiter: Kitze kommen im Frühling, Alte sterben, und wird es zu leer, wandern Tiere zu.
##
## Ein Tier ist ein einfacher Eintrag, kein Objekt. Es bewegt sich in Strecken: von `a` nach `b`
## zwischen den Takten `t0` und `t1`. So kostet ein laufendes Tier nichts, bis es sich neu
## entscheidet, und das Bild kann jeden Augenblick dazwischen genau ausrechnen.
## Was ein Rudel vorhat, steht in OmgHerds.

const FIRST_BEAST := 100000             ## Tiere und Funde teilen sich Verweise in Aufträgen
const MOST := {"deer": 34, "wolf": 9}
const HERD := {"deer": 11, "wolf": 6}   ## so groß wird ein Rudel, dann teilt es sich oder bleibt so
const GROWN := 4.0                      ## Tage, bis ein Kitz erwachsen ist
const MEAT := {"deer": 34.0, "doe": 24.0, "wolf": 8.0}
const ROT := 1500                       ## Takte, bis ein erlegtes Tier verschwindet
const MASS := {"deer": 130.0, "doe": 75.0, "wolf": 45.0}
const TALL := {"deer": 1.38, "doe": 1.05, "wolf": 0.88}

var herds: Dictionary = {}              ## Nummer -> Rudel
var beasts: Dictionary = {}             ## Nummer -> Tier
var met: Dictionary = {}                ## was der Spieler schon gesehen hat
var acts := OmgHerds.new(self)
var hunters := OmgHunters.new(self)
var rng := OmgRng.new()
var _next_herd := 1
var _next_beast := FIRST_BEAST
var _day := 0
var _ground: OmgModule
var _town: OmgModule
var _things: OmgModule
var _build: OmgModule
var _view: Node3D


func setup() -> void:
	Omg.events.define("howl", {"herd": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("kill", {"kind": TYPE_STRING, "by": TYPE_STRING, "who": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("spear", {"from": TYPE_VECTOR3, "to": TYPE_VECTOR3, "hit": TYPE_BOOL})
	Omg.events.define("wolves_near", {"id": TYPE_INT, "town": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("wolves_over", {"id": TYPE_INT, "town": TYPE_INT, "beaten": TYPE_BOOL})
	Omg.tools.add_command("wild", "wild.command", _command)


func start() -> void:
	_ground = Omg.mod("terrain")
	_town = Omg.mod("settlement")
	_things = Omg.mod("things")
	_build = Omg.mod("structures")
	if _things != null:
		_things.settled.connect(_on_rest)
		_things.hit.connect(_on_hit)
	if Omg.mod("miracles") != null:
		Omg.events.on("miracle", func(e: Dictionary) -> void:
			if Omg.mod("miracles").element(e.kind) in ["fireball", "lightning"]:
				acts.startle(e.pos, 55.0))


func world_begin(params: Dictionary) -> void:
	herds = {}
	beasts = {}
	met = {}
	hunters.clear()
	_next_herd = 1
	_next_beast = FIRST_BEAST
	_day = 0
	rng = OmgRng.new(int(params.seed) + 9173)
	if _things != null:
		_things.makers.beast = _loose


func world_ready() -> void:
	if not Omg.is_headless():
		_view = preload("res://modules/wild/herd_view.gd").new()
		_view.wild = self
		add_child(_view)
	var many: float = Omg.rule("wildlife", 1.0)
	if many <= 0.0:
		return
	# Das erste Rudel steht so, dass man es vom Dorf aus bald entdeckt.
	var home: Vector3 = _town.towns[0].center if not _town.towns.is_empty() else Vector3.ZERO
	for i in ceili(3.0 * many):
		var at := acts.haunt(Vector2(home.x, home.z), 82.0, 170.0) if i == 0 else acts.haunt(Vector2.ZERO, 0.0, _ground.half * 1.3)
		if at != Vector2.INF:
			settle("deer", at, 5 + rng.below(4))
	if Omg.rule("wolves", true):
		var den := acts.den()
		if den != Vector2.INF:
			settle("wolf", den, 4)


func world_end() -> void:
	if _view != null:
		_view.queue_free()
		_view = null
	herds = {}
	beasts = {}
	hunters.clear()


# ---------------------------------------------------------------- Bestand

## Ein neues Rudel. Bei Hirschen ist eines von vier Tieren männlich, bei Wölfen die Hälfte.
func settle(kind: String, at: Vector2, n: int, young := 0) -> int:
	var h := {"id": _next_herd, "kind": kind, "home": at, "mid": at, "mood": "graze" if kind == "deer" else "rest", "until": Omg.tick + 200 + rng.below(500), "ids": [], "way": PackedVector2Array(), "at": 0.0, "fear": Vector2.ZERO, "hunger": rng.between(0.2, 0.5), "aim": 0, "prey": 0, "town": -1, "meal": [], "stand": {}, "shy": {}, "seen": false, "n": 0}
	herds[h.id] = h
	_next_herd += 1
	for i in n:
		var male := i % 4 == 0 if kind == "deer" else i % 2 == 0
		add(h, at + Vector2.from_angle(rng.f() * TAU) * rng.between(1.5, 7.0), male, rng.between(0.4, 2.0) if i >= n - young else rng.between(6.0, 34.0))
	return h.id


func add(h: Dictionary, at: Vector2, male: bool, age: float) -> int:
	var id := _next_beast
	_next_beast += 1
	beasts[id] = {"id": id, "herd": h.id, "wolf": h.kind == "wolf", "male": male, "age": age, "span": rng.between(42.0, 66.0), "health": 1.0, "a": at, "b": at, "t0": 0, "t1": 0, "run": false, "act": 0, "yaw": rng.f() * TAU, "off": Vector2(rng.between(-4.5, 4.5), rng.between(-9.0, 0.0))}
	h.ids.append(id)
	return id


func drop(id: int) -> void:
	var b: Dictionary = beasts.get(id, {})
	if b.is_empty():
		return
	beasts.erase(id)
	var h: Dictionary = herds.get(b.herd, {})
	if not h.is_empty():
		h.ids.erase(id)
		if h.ids.is_empty():
			acts.over(h, true)
			herds.erase(h.id)


func model(b: Dictionary) -> String:
	return "wolf" if b.wolf else ("deer" if b.male and b.age >= GROWN else "doe")


## Größe gegenüber dem ausgewachsenen Modell.
func scale_of(b: Dictionary) -> float:
	return lerpf(0.48, 1.0, clampf(b.age / GROWN, 0.0, 1.0)) * (0.94 + 0.03 * (int(b.id) % 5))


## Wo ein Tier zum Takt `t` steht; Bruchteile sind erlaubt.
func pos(b: Dictionary, t := -1.0) -> Vector2:
	var now := float(Omg.tick) if t < 0.0 else t
	return b.b if now >= b.t1 else (b.a as Vector2).lerp(b.b, clampf((now - b.t0) / maxf(b.t1 - b.t0, 1.0), 0.0, 1.0))


func place(id: int) -> Vector3:
	var b: Dictionary = beasts.get(id, {})
	if b.is_empty():
		return Vector3.INF
	var p := pos(b)
	return _ground.on(p.x, p.y)


func members(h: Dictionary) -> Array:
	return h.ids.map(func(id: int) -> Dictionary: return beasts[id])


func count(kind: String) -> int:
	var n := 0
	for h in herds.values():
		if h.kind == kind:
			n += h.ids.size()
	return n


# ---------------------------------------------------------------- Ablauf

func sim_tick(_dt: float) -> void:
	for h in herds.values():
		if (Omg.tick + h.id * 3) % 10 == 0 and herds.has(h.id):
			acts.step(h)
	if Omg.tick % 10 != 9:
		return
	_meet()
	_rot()
	hunters.tick()
	var sky := Omg.mod("sky")
	if sky != null and sky.day != _day:
		if _day > 0:
			_new_day(sky)
		_day = sky.day


## Einmal am Tag: altern, Nachwuchs, Teilung, Zuwanderung.
func _new_day(sky: OmgModule) -> void:
	hunters.new_day()
	var many: float = Omg.rule("wildlife", 1.0)
	if many <= 0.0:
		for id in beasts.keys():
			drop(id)
		return
	for id in beasts.keys():
		var b: Dictionary = beasts[id]
		b.age += 1.0
		b.health = minf(b.health + 0.25, 1.0)
		if b.age > b.span:
			drop(id)
	var spring := 0.42 if sky.quarter() == 0 and Omg.rule("seasons", true) else (0.0 if Omg.rule("seasons", true) else 0.1)
	for h in herds.values():
		if h.kind == "wolf" and h.hunger > 2.4 and h.ids.size() > 1:
			# Hungernde ziehen fort.
			drop(h.ids[-1])
			h.hunger = 1.6
		for b in members(h):
			if not b.male and b.age >= GROWN and h.ids.size() < HERD[h.kind] and count(h.kind) < MOST[h.kind] * many and rng.chance(spring):
				add(h, pos(b) + Vector2(1.2, 0.6), rng.chance(0.35 if h.kind == "deer" else 0.5), 0.0)
		if h.kind == "deer" and h.ids.size() >= HERD.deer and herds.size() < 7:
			_split(h)
	if count("deer") < 6 * many and rng.chance(0.4):
		_arrive("deer", 5 + rng.below(3))
	if Omg.rule("wolves", true) and count("wolf") < 2 and rng.chance(0.25):
		_company()


func _split(h: Dictionary) -> void:
	var at := acts.haunt(h.mid, 90.0, 320.0)
	if at == Vector2.INF:
		return
	var other := settle("deer", at, 0)
	for id in h.ids.slice(-4):
		h.ids.erase(id)
		beasts[id].herd = other
		herds[other].ids.append(id)
	herds[other].mid = h.mid
	acts.wander(herds[other], at)


## Ein einzelner Wolf findet Anschluss, sonst kommt ein neues Rudel über die Berge.
func _company() -> void:
	for h in herds.values():
		if h.kind == "wolf":
			for i in 2 + rng.below(2):
				add(h, h.mid + Vector2(2.0 + i, 1.5), i % 2 == 0, rng.between(5.0, 18.0))
			h.hunger = minf(h.hunger, 0.6)
			return
	_arrive("wolf", 3 + rng.below(2))


func _arrive(kind: String, n: int) -> void:
	var at := acts.den() if kind == "wolf" else acts.haunt(Vector2.ZERO, 0.0, _ground.half * 1.3)
	if at != Vector2.INF:
		settle(kind, at, n)


## Die erste Begegnung mit einer Art wird erzählt.
func _meet() -> void:
	var map := Omg.mod("discovery")
	for h in herds.values():
		if met.has(h.kind) or map != null and (map._open or not map.knows(_ground.on(h.mid.x, h.mid.y))):
			continue
		met[h.kind] = Omg.tick
		say("wild.met." + h.kind, {}, "" if h.kind == "deer" else "bad")


func say(key: String, args: Dictionary, tone: String) -> void:
	Omg.events.send("notice", {"key": key, "args": args, "tone": tone})


# ---------------------------------------------------------------- Beute, Hand und lose Tiere

## Nächstes Wild für eine jagende Kreatur, 0 wenn keines da ist.
func game(at: Vector3, r: float) -> int:
	var best := 0
	for h in herds.values():
		if h.kind != "deer" or Vector2(at.x, at.z).distance_to(h.mid) > r + 25.0:
			continue
		for b in members(h):
			var d := pos(b).distance_to(Vector2(at.x, at.z))
			if d < r:
				r = d
				best = b.id
	return best


## Nächstes Wolfsrudel, 0 wenn keines da ist. `bold` zählt nur solche, die es auf ein Dorf abgesehen haben.
func wolves(at: Vector3, r: float, bold := false) -> int:
	var best := 0
	for h in herds.values():
		if h.kind != "wolf" or h.mood == "flee" or bold and not h.mood in ["raid", "stand", "maul"]:
			continue
		var d: float = h.mid.distance_to(Vector2(at.x, at.z))
		if d < r:
			r = d
			best = h.id
	return best


func pack_at(id: int) -> Vector3:
	var h: Dictionary = herds.get(id, {})
	return Vector3.INF if h.is_empty() or h.mood == "flee" else _ground.on(h.mid.x, h.mid.y)


## Eine Kreatur springt zu. Übung und Kraft helfen; danebengegangen flieht das Rudel.
func pounce(id: int, skill: float, from: Vector3, who := 0) -> bool:
	var b: Dictionary = beasts.get(id, {})
	if b.is_empty():
		return false
	var h: Dictionary = herds[b.herd]
	var at := place(id)
	acts.bolt(h, Vector2(from.x, from.z), 7.0)
	if not rng.chance(clampf(skill, 0.1, 0.97)):
		return false
	drop(id)
	Omg.events.send("kill", {"kind": model(b), "by": "creature", "who": who, "pos": at})
	return true


## Tier unter einem Sehstrahl, für die Hand. `slack` ist die erlaubte Abweichung in Metern.
func under(from: Vector3, dir: Vector3, slack: float) -> int:
	var best := 0
	for h in herds.values():
		var mid: Vector3 = _ground.on(h.mid.x, h.mid.y)
		if (mid - from).cross(dir).length() > slack + 70.0:
			continue
		for b in members(h):
			var p := pos(b)
			var to: Vector3 = _ground.on(p.x, p.y) + Vector3.UP * TALL[model(b)] * 0.6 * scale_of(b) - from
			var d := to.cross(dir).length()
			if to.dot(dir) > 0.0 and d < slack:
				slack = d
				best = b.id
	return best


func label(id: int) -> String:
	return title(beasts[id]) if beasts.has(id) else ""


func title(b: Dictionary) -> String:
	return OmgLoc.t("wild.kind." + (model(b) if b.age >= GROWN else ("cub" if b.wolf else "fawn")))


## Was ein Tier gerade tut, für die Infokarte.
func doing(id: int) -> String:
	var b: Dictionary = beasts.get(id, {})
	return "" if b.is_empty() else OmgLoc.t("wild.mood." + str(herds[b.herd].mood), {"n": herds[b.herd].ids.size()})


## Die Hand greift ein Tier; das Rudel stiebt davon.
func lift(id: int) -> OmgThing:
	var b: Dictionary = beasts.get(id, {})
	if b.is_empty() or _things == null:
		return null
	var at := place(id)
	var h: Dictionary = herds[b.herd]
	acts.bolt(h, Vector2(at.x, at.z), 6.0)
	var t: OmgThing = _things.make("beast", {"beast": _keep(b), "harm": 0.0, "dead": false, "until": 0}, Transform3D(Basis(Vector3.UP, b.yaw), at + Vector3.UP * 0.1))
	drop(id)
	return t


func _keep(b: Dictionary) -> Dictionary:
	return {"id": b.id, "wolf": b.wolf, "male": b.male, "age": b.age, "span": b.span, "health": b.health}


func _loose(d: Dictionary) -> Dictionary:
	var b: Dictionary = d.beast
	var kind := model(b)
	var k := scale_of(b)
	var s := CapsuleShape3D.new()
	s.radius = 0.24 * k * TALL[kind]
	s.height = 1.25 * k * TALL[kind]
	var view: Node3D = null
	if not Omg.is_headless():
		view = preload("res://modules/wild/figure.gd").new()
		view.setup(kind, k, d)
	return {"shapes": [[s, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.62 * k * TALL[kind], 0))]], "mass": MASS[kind] * k * k * k, "hard": 0.4, "view": view, "layer": 8}


## So viel Fleisch gibt ein erlegtes Tier.
func meat(d: Dictionary) -> float:
	return MEAT[model(d.beast)] * pow(scale_of(d.beast), 2.0)


func dead(t: OmgThing) -> bool:
	return t.kind == "beast" and t.data.dead


func _on_hit(t: OmgThing, _other: RID, at: Vector3, energy: float) -> void:
	if t.kind == "beast" and not t.data.dead:
		var speed := sqrt(energy / (0.0005 * t.mass * t.hard))
		t.data.harm = float(t.data.harm) + clampf((speed - 9.0) / 14.0, 0.0, 1.2)
		if t.data.harm >= t.data.beast.health:
			_die(t, "hand")
	if energy > 6.0:
		hurt(at, clampf(0.8 + pow(energy, 0.33) * 0.3, 1.0, 4.0), energy * 0.04)


func _die(t: OmgThing, by: String) -> void:
	t.data.dead = true
	t.data.until = Omg.tick + ROT
	Omg.events.send("kill", {"kind": model(t.data.beast), "by": by, "who": 0, "pos": t.global_position})
	# Ein Reh zu Tode zu werfen spricht sich herum; einem Wolf weint niemand nach.
	if by == "hand" and not t.data.beast.wolf:
		_town.deed("wrath", t.global_position, 50.0, -0.35, 0.4, 0.3)


## Alles im Umkreis nimmt Schaden: Blitz, Feuerball oder ein geworfener Fels.
func hurt(at: Vector3, r: float, amount: float) -> void:
	for id in beasts.keys():
		var b: Dictionary = beasts[id]
		var d := pos(b).distance_to(Vector2(at.x, at.z))
		if d > r:
			continue
		b.health -= amount * (1.0 - 0.5 * d / r)
		if b.health <= 0.0:
			fell(id, "wrath")
	acts.startle(at, r + 22.0)


## Ein Tier bleibt erlegt liegen; die Hand oder eine Kreatur kann es holen.
func fell(id: int, by: String) -> void:
	var b: Dictionary = beasts[id]
	var at := place(id)
	drop(id)
	Omg.events.send("kill", {"kind": model(b), "by": by, "who": 0, "pos": at})
	lay(_keep(b), at, b.yaw)


func lay(b: Dictionary, at: Vector3, yaw: float) -> void:
	if _things != null:
		_things.make("beast", {"beast": b, "harm": 1.0, "dead": true, "until": Omg.tick + ROT}, Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * 0.15))


func _on_rest(t: OmgThing) -> void:
	if t.kind == "beast" and not t.data.dead and _things.list.has(t):
		put(t)


## Setzt ein lebendes Tier zurück in die Welt. Es läuft zum nächsten Rudel seiner Art.
func put(t: OmgThing) -> void:
	var p := Vector2(t.global_position.x, t.global_position.z)
	var b: Dictionary = t.data.beast
	b.health = clampf(b.health - float(t.data.harm), 0.05, 1.0)
	_things.remove(t)
	p = acts.ashore(p)
	if p == Vector2.INF:
		return
	var kind := "wolf" if b.wolf else "deer"
	var near_ := 380.0
	var h: Dictionary = {}
	for o in herds.values():
		if o.kind == kind and o.mid.distance_to(p) < near_:
			near_ = o.mid.distance_to(p)
			h = o
	if h.is_empty():
		h = herds[settle(kind, p, 0)]
	var id := add(h, p, b.male, b.age)
	beasts[id].merge({"span": b.span, "health": b.health, "yaw": t.rotation.y}, true)
	acts.run_from(beasts[id], p + Vector2.from_angle(rng.f() * TAU), 7.0)


func _rot() -> void:
	if _things == null:
		return
	for t in _things.list.duplicate():
		if is_instance_valid(t) and dead(t) and not t.held and Omg.tick > t.data.until:
			_things.remove(t)


# ---------------------------------------------------------------- Auskunft und Werkzeug

## Hinweise in der Welt, siehe OmgAlerts.
func alerts() -> Array:
	var out: Array = []
	for h in herds.values():
		var t: Dictionary = _town.town(h.town) if h.town >= 0 else {}
		if t.is_empty() or t.god != 0 or not h.seen:
			continue
		var at: Vector3 = _ground.on(h.mid.x, h.mid.y)
		if h.kind == "wolf" and h.mood in ["raid", "stand", "maul"]:
			out.append({"id": "wolves:%d" % h.id, "pos": at, "sign": "wolf", "tone": "bad", "level": 2, "text": "alerts.wolves", "args": {"town": t.name}})
		elif h.kind == "deer" and h.mood == "graze":
			out.append({"id": "nibble:%d" % h.id, "pos": at, "sign": "deer", "tone": "", "level": 1, "text": "alerts.nibble", "args": {"town": t.name}})
	return out


func _command(a: Array) -> String:
	if Omg.shared and not a.is_empty():
		return "-"                           # sonst lebten bei jedem andere Tiere
	if a.is_empty():
		var out := ""
		for h in herds.values():
			out += "%d %s %s n=%d hunger=%.2f (%d, %d)\n" % [h.id, h.kind, h.mood, h.ids.size(), h.hunger, h.mid.x, h.mid.y]
		return out
	var at := Vector3.ZERO
	if Omg.mod("hand") != null and Omg.mod("hand").enabled:
		at = Omg.mod("hand").spot
	elif Omg.mod("camera") != null:
		at = Omg.mod("camera").focus
	match a[0]:
		"deer", "wolf":
			settle(a[0], Vector2(at.x, at.z), int(a[1]) if a.size() > 1 else 5)
			return "ok"
		"raid":
			for h in herds.values():
				if h.kind == "wolf":
					h.shy = {}
					return "ok" if acts.raid(h, 0) else "kein Weg"
			return "keine Wölfe"
		"hunt":
			for band in hunters.bands.values():
				band.rest = 0
				band.until = 0
			return "%s %s" % [hunters.bands, hunters.furs]
	return "wild [deer|wolf [n] | raid | hunt]"


func save_state() -> Dictionary:
	return {"herds": herds, "beasts": beasts, "met": met, "next": [_next_herd, _next_beast], "day": _day, "rng": rng.state, "hunters": hunters.save_state()}


func load_state(s: Dictionary) -> void:
	herds = s.herds
	beasts = s.beasts
	met = s.met
	_next_herd = s.next[0]
	_next_beast = s.next[1]
	_day = s.day
	rng.state = s.rng
	hunters.load_state(s.get("hunters", {}))
