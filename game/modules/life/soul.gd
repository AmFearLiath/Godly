class_name OmgSoul
extends RefCounted
## Das Wesen eines einzelnen Tiers: was es liebt, was es fürchtet, wem es vertraut, was es sammelt und worüber
## es schmollt. Zwei Tiere derselben Art unterscheiden sich vor allem hier.
##
## Der Zustand steht als einfaches Wörterbuch in `OmgCreature.soul` und wandert mit in Spielstand und Netz.
## Das Wesen mischt sich über Gründe in dieselbe Abwägung wie Hunger und Gelerntes (`color`), dazu kommen
## eigene Einfälle (`options`). Der Spieler liest keine Zahlen: Er sieht, was ein Tier tut, und jede Eigenheit
## wird erst bekannt, wenn sie sich einmal gezeigt hat (`known`).

const WAYS := ["pride", "jealous", "mischief", "shy", "stubborn"]
const SNACKS := ["eat_bush", "eat_fish", "eat_gift", "hunt", "feed", "ask_meal"]
const FUNS := ["dance", "explore", "play", "heave", "bathe", "view", "romp", "help_field", "mimic"]
const FEARS := ["storm", "dark", "water", "fire", "wolf", "height", "sheep"]
## Sammelstücke -> Pflanzen- und Gesteinsarten der Natur
const TREASURES := {"pebble": ["rock_s"], "mushroom": ["mushroom"], "stick": ["log", "stump"], "flower": ["herb", "flax"], "bush": ["bush"]}
## Taten, bei denen andere zusehen
const PUBLIC := ["greet", "dance", "show", "ask_meal", "comfort"]
const HOARD := 5                        ## so viele Schätze behält es
const FRIENDS := 8                      ## so viele Bekannte merkt es sich
const PAST := 24                        ## so viele Erinnerungen fürs Buch
const CLOSE := 0.45                     ## ab hier ist jemand ein Freund
const FOE := -0.35                      ## ab hier ein Rivale
const PRANK := 9.0                      ## so viele Sekunden nach einem Streich zählt ein Klaps als Strafe dafür

var life: OmgModule
var _told := -100000                    ## letzter Hinweis auf eine neu entdeckte Eigenheit


func _init(owner: OmgModule) -> void:
	life = owner


# ---------------------------------------------------------------- Entstehen

## Wesen aus Erbgut und Zufall. Von jedem Elternteil kann eine Eigenheit übergehen.
static func born(c: OmgCreature, rng: OmgRng, parents: Array = []) -> Dictionary:
	var g := c.mind.genes
	var s := {
		"snack": rng.pick(SNACKS), "yuck": rng.pick(SNACKS), "fun": rng.pick(FUNS), "collects": rng.pick(TREASURES.keys()),
		"hour": snappedf(rng.between(6.0, 21.0), 0.5), "spot": Vector3.INF, "dread": {}, "friends": {}, "hoard": [], "den": Vector3.INF,
		"stash": 0, "sulk": 0.0, "why": "", "envy": 0.0, "grief": {}, "scared": "", "prank": -1000.0, "known": [], "past": [],
		"ways": {
			"pride": 0.2 + 0.4 * g.courage + 0.3 * g.aggression, "jealous": 0.1 + 0.6 * g.affection + 0.3 * g.aggression - 0.2 * g.calm,
			"mischief": 0.6 * g.playful + 0.3 * g.curiosity - 0.2 * g.calm, "shy": 1.05 - 0.6 * g.courage - 0.6 * g.social, "stubborn": 0.45 - 0.3 * g.calm + 0.4 * g.courage}}
	while s.yuck == s.snack:
		s.yuck = rng.pick(SNACKS)
	for w in WAYS:
		s.ways[w] = clampf(s.ways[w] + rng.normal() * 0.2, 0.02, 0.98)
	# Mut entscheidet, wie viele Ängste es mitbringt. Ganz ohne ist kaum eines.
	for i in 1 + int(rng.chance(0.75 - g.courage)):
		s.dread[rng.pick(FEARS)] = clampf(rng.between(0.55, 1.0) - 0.3 * (g.courage - 0.5), 0.3, 1.0)
	for p: Dictionary in parents:
		if not p.is_empty() and rng.chance(0.6):
			var what: String = rng.pick(["snack", "yuck", "fun", "collects", "hour", "dread"])
			s[what] = p[what].duplicate() if p[what] is Dictionary else p[what]
	if s.yuck == s.snack:
		s.yuck = SNACKS[(SNACKS.find(s.snack) + 1) % SNACKS.size()]
	return s


## Ältere Spielstände kennen kein Wesen: Es ergibt sich dann eindeutig aus dem Tier selbst.
static func of(c: OmgCreature, saved: Dictionary) -> Dictionary:
	var rng := OmgRng.new(c.id * 7919 + roundi(c.genome.get_("coat_l") * 100000.0))
	var s := born(c, rng)
	s.merge(saved.duplicate(true), true)
	return s


# ---------------------------------------------------------------- Einfluss auf die Abwägung

## Hängt die Gründe des Wesens an die Möglichkeiten: [[Grund, Gewicht], ...].
func color(c: OmgCreature, options: Array) -> void:
	var s := c.soul
	for o: Dictionary in options:
		var why: Array = []
		if o.act == s.snack:
			why.append(["fav", 0.20])
		elif o.act == s.yuck:
			why.append(["yuck", -0.32])
		if o.act == s.fun:
			why.append(["fun", 0.18])
		if o.act in PUBLIC and s.ways.shy > 0.45:
			why.append(["shy", (0.45 - s.ways.shy) * 0.5])
		if s.ways.pride > 0.5:
			if o.act == "show":
				why.append(["proud", (s.ways.pride - 0.5) * 0.6])
			elif o.act == "ask_meal":
				why.append(["proud", (0.5 - s.ways.pride) * 0.4])
		if o.has("bonus"):
			if s.sulk > 0.0:
				why.append(["sulk", -0.9])
			elif s.ways.stubborn > 0.5:
				# Dickschädel folgen vor allem dem, dem sie vertrauen.
				why.append(["stubborn", (0.5 - s.ways.stubborn) * (0.9 - c.mind.mood.bond * 0.7)])
		var dread := _dread_of(s, o)
		if dread > 0.0:
			why.append(["afraid", -dread])
		if o.kind == "person" and o.act in ["greet", "comfort", "scare", "eat_person", "fight"]:
			var f := feeling(c, "p", int(o.ref))
			if absf(f) > 0.1:
				why.append(["friend" if f > 0.0 else "foe", f * (0.35 if o.act in ["greet", "comfort"] else -0.8)])
		life.kin.color(c, o, why)
		if not why.is_empty():
			o.soul = why


static func _dread_of(s: Dictionary, o: Dictionary) -> float:
	match o.act:
		"eat_fish", "bathe": return float(s.dread.get("water", 0.0)) * 0.7
		"douse", "spell_fire": return float(s.dread.get("fire", 0.0)) * 0.7
		"chase": return float(s.dread.get("wolf", 0.0)) * 0.7 if o.kind == "wolf" else 0.0
		"eat_cattle": return float(s.dread.get("sheep", 0.0)) * 0.9
		"explore": return float(s.dread.get(s.scared, 0.0)) * 0.4 if s.scared != "" else 0.0
	return 0.0


## Eigene Einfälle: Schätze, Streiche, Freunde, Lieblingsplatz, Schmollen, Verstecken.
func options(c: OmgCreature, put: Callable) -> void:
	var s := c.soul
	var reach: float = life.SIGHT
	if s.sulk > 0.0:
		put.call("sulk", "self", c.pos, 0, ["sulk", 1.0])
	if s.scared != "":
		var hide := _hideout(c)
		put.call("cower", hide[0], hide[1], hide[2], ["afraid", 0.3 + 0.9 * float(s.dread.get(s.scared, 0.0))])
	if not s.grief.is_empty():
		put.call("mourn", "grave", s.grief.pos, 0, ["grief", 0.55 * s.grief.left])
	_hoarding(c, put, reach)
	if s.spot != Vector3.INF and s.spot.distance_to(c.pos) < reach * 3.0:
		var due: float = Omg.mod("sky").hour - s.hour if Omg.mod("sky") != null else 99.0
		put.call("view", "spot", s.spot, 0, ["habit", 0.45] if due >= 0.0 and due < 1.5 else [])
	var shore: Vector3 = life._shore(c.pos)
	var pool: Object = Omg.mod("works").spot("toys", c.pos, reach * 2.0) if Omg.mod("works") != null else null
	if pool != null and life._build.grade(pool.id) >= 2:
		shore = pool.at * Vector3(-3.4, 0, 6.4)      # der Brunnen im Kreaturengarten
	if shore != Vector3.INF and (life._sky == null or life._sky.snow_cover < 0.4):
		put.call("bathe", "water", shore, 0, [])
	var hand: Object = Omg.mod("touch").nearest(c.pos, reach * 0.5) if Omg.mod("touch") != null else null
	if hand != null and c.mind.mood.bond > 0.25:
		put.call("mimic", "hand", hand.spot, 0, [])
	_company(c, put, reach)


func _hoarding(c: OmgCreature, put: Callable, reach: float) -> void:
	var s := c.soul
	s.hoard = s.hoard.filter(func(id: int) -> bool: return life._things != null and life._things.by_id(id) != null)
	if s.den != Vector3.INF and not s.hoard.is_empty() and s.den.distance_to(c.pos) < reach * 2.5:
		put.call("admire", "hoard", s.den, 0, [])
	if s.stash > 0 and s.den != Vector3.INF and c.mind.need.hunger > 0.4:
		put.call("eat_stash", "hoard", s.den, 0, ["stash", 0.15])
	if life._flora != null and life._things != null and s.hoard.size() < _most(c):
		# Fremde Schätze reizen freche Tiere mehr als der ganze Wald.
		if s.ways.mischief > 0.5:
			for o: OmgCreature in life.list.values():
				if o != c and not o.soul.hoard.is_empty() and o.soul.den.distance_to(c.pos) < reach and o.pos.distance_to(o.soul.den) > 18.0:
					var t: OmgThing = life._things.by_id(o.soul.hoard[0])
					if t != null and not t.held:
						put.call("treasure", "toy", t.global_position, t.id, ["mischief", 0.25 * s.ways.mischief])
						return
		var kinds: Array = TREASURES[s.collects]
		var best := -1
		var low := 1e9
		for id in life._flora.around(c.pos, reach * 0.7):
			var d: float = life._flora.pos[id].distance_squared_to(c.pos)
			if d < low and life._flora.kinds[life._flora.kind[id]] in kinds and (s.den == Vector3.INF or life._flora.pos[id].distance_to(s.den) > 8.0):
				low = d
				best = id
		if best >= 0:
			put.call("treasure", "tree", life._flora.pos[best], best, ["treasure", 0.2 - 0.03 * s.hoard.size()])


func _company(c: OmgCreature, put: Callable, reach: float) -> void:
	var s := c.soul
	for o: OmgCreature in life.list.values():
		if o == c or o.pos.distance_to(c.pos) > reach * 1.5 or o.phase in ["held", "fall"] or o.phase == "do" and o.act == "sleep":
			continue
		var f := feeling(c, "c", o.id)
		if f < FOE:
			put.call("growl", "creature", o.pos, o.id, ["foe", -f * 0.5])
		else:
			put.call("romp", "creature", o.pos, o.id, ["friend", f * 0.4] if f > 0.1 else [])
	if life._town == null:
		return
	var near := best_friend(c, "p")
	if near > 0:
		var p: Dictionary = life._town.person(near)
		if not p.is_empty() and p.pos.distance_to(c.pos) < reach * 2.5:
			put.call("greet", "person", p.pos, near, [])
	if s.ways.mischief > 0.4 and c.mind.mood.fear < 0.3:
		var who: int = life._town.people.pick(c.pos.x, c.pos.z, reach * 0.4)
		if who > 0:
			put.call("tease", "person", life._town.person(who).pos, who, ["mischief", 0.35 * (s.ways.mischief - 0.3)])
		var here: Dictionary = life._town.town_at(c.pos)
		var store: Object = life._build.list.get(here.get("store", 0)) if life._build != null and not here.is_empty() else null
		if store != null and s.stash < 3 and s.den != Vector3.INF and life._town.people.stock(here.id)[0] > 40.0 and store.at.origin.distance_to(c.pos) < reach:
			put.call("stash", "store", store.at.origin + store.at.basis.z * 6.0, store.id, ["mischief", 0.3 * (s.ways.mischief - 0.35)])


## Wohin mit der Angst? In die Schlafhöhle, zur vertrauten Hand oder hinter etwas viel zu Kleines.
func _hideout(c: OmgCreature) -> Array:
	var works := Omg.mod("works")
	var den: Object = works.spot("den", c.pos, 90.0) if works != null else null
	if den != null:
		return ["den", den.at.origin, den.id]
	var hand: Object = Omg.mod("touch").nearest(c.pos, 70.0) if Omg.mod("touch") != null else null
	if hand != null and c.mind.mood.bond > 0.5:
		return ["hand", hand.spot, 0]
	if life._flora != null:
		for id in life._flora.around(c.pos, 45.0):
			if life._flora.kinds[life._flora.kind[id]] in ["bush", "berry", "mushroom", "stump", "rock_s"]:
				return ["bush", life._flora.pos[id], id]
	return ["self", c.pos, 0]


# ---------------------------------------------------------------- Taten und ihre Folgen

## Ein Einfall ist ausgeführt. Falsch, wenn er misslang.
func act(c: OmgCreature) -> bool:
	var s := c.soul
	match c.act:
		"treasure":
			return _fetch(c)
		"admire":
			c.mind.feel("joy", 0.12)
			reveal(c, "collects")
		"eat_stash":
			if s.stash <= 0:
				return false
			s.stash -= 1
		"stash":
			life._town.people.add_stock(life._town.town_at(c.pos).id, 0, -3.0)
			s.stash += 1
			s.prank = c.mind.clock
			reveal(c, "mischief")
			_event(c, "stash")
		"tease":
			s.prank = c.mind.clock
			reveal(c, "mischief")
			like(c, "p", int(c.goal.ref), 0.04)
			_event(c, "tease")
		"view":
			reveal(c, "hour" if s.ways.shy < 0.6 or "hour" in s.known else "shy")
			c.mind.mood.stress = maxf(c.mind.mood.stress - 0.15, 0.0)
		"bathe":
			c.mind.mood.stress = maxf(c.mind.mood.stress - 0.1, 0.0)
		"mimic":
			c.mind.feel("bond", 0.01)
		"mourn":
			s.grief.left -= 0.2
			c.mind.mood.stress = maxf(c.mind.mood.stress - 0.1, 0.0)
			if s.grief.left <= 0.05:
				s.grief = {}
		"cower":
			c.mind.mood.fear = maxf(c.mind.mood.fear - 0.08, 0.0)
		"romp", "growl":
			_meet(c, life.list.get(int(c.goal.ref)))
		"greet", "comfort":
			like(c, "p", int(c.goal.ref), 0.10 + 0.12 * c.mind.genes.affection)
		"scare", "fight":
			like(c, "p", int(c.goal.ref), -0.15)
		"show":
			s.ways.pride = minf(s.ways.pride + 0.02, 1.0)
			reveal(c, "pride")
		"explore":
			_consider_spot(c)
	if c.act == s.yuck:
		reveal(c, "yuck")
	for e: Array in [["snack", s.snack], ["fun", s.fun]]:
		if c.act == e[1] and int(c.mind.tried.get(OmgMind.key(c.act, c.goal.kind), 0)) >= 2:
			reveal(c, e[0])
	return true


## Nimmt ein Fundstück auf und trägt es heim. Das erste bestimmt, wo der Schatzplatz liegt.
func _fetch(c: OmgCreature) -> bool:
	var s := c.soul
	var loose: bool = c.goal.kind == "toy"
	var t: OmgThing = life._things.by_id(c.goal.ref) if loose else life._flora.uproot(c.goal.ref)
	if t == null or t.held:
		return false
	for o: OmgCreature in life.list.values():
		if o != c and t.id in o.soul.hoard:
			o.soul.hoard.erase(t.id)
			like(o, "c", c.id, -0.35)
			offend(o, "stolen", {"who": c.name})
			s.prank = c.mind.clock
			reveal(c, "mischief")
			_event(c, "steal")
	if s.den == Vector3.INF or s.hoard.is_empty():
		s.den = _den(c)
	c.load_ = t
	t.spot = Vector3.INF
	t.sleeping = false
	t.gravity_scale = 0.0
	t.held = true
	var a: float = s.hoard.size() * 2.4
	c.goal = {"act": "treasure", "kind": "hoard", "pos": life._ground.on(s.den.x + cos(a) * 2.2, s.den.z + sin(a) * 2.2), "ref": 0, "home": true}
	c.phase = "carry"
	c.best = 1e9
	c.stuck = 0.0
	return true


## Das Fundstück liegt am Schatzplatz.
func store(c: OmgCreature) -> void:
	var s := c.soul
	var t := c.load_
	c.load_ = null
	if not is_instance_valid(t):
		return
	t.held = false
	t.gravity_scale = 1.0
	t.linear_velocity = Vector3.DOWN * 0.5
	# Blieb es unterwegs an etwas hängen, liegt es trotzdem hier und nicht irgendwo im Wald.
	if t.global_position.distance_to(c.pos) > 3.0 + 3.0 * c.size():
		t.global_position = c.pos + Vector3.UP * 0.6
	t.data["hoard"] = c.id
	s.hoard.append(t.id)
	c.mind.feel("joy", 0.25)
	c.mind.finished("treasure", "tree", c.pos)
	reveal(c, "collects")
	if s.hoard.size() == 1:
		recall(c, "treasure", {"what": s.collects})
	Omg.events.send("creature_act", {"id": c.id, "act": "treasure", "pos": c.pos})


## So viele Schätze finden Platz; ein ausgebautes Heim hat ein Lager dafür.
func _most(c: OmgCreature) -> int:
	var works := Omg.mod("works")
	return HOARD + 4 if works != null and c.soul.den != Vector3.INF and works.grade("den", c.soul.den, 14.0) >= 3 else HOARD


## Neben dem eigenen Heim, sonst am Rand des Dorfes: trocken, eben und nicht im Weg.
func _den(c: OmgCreature) -> Vector3:
	var works := Omg.mod("works")
	var home: Object = works.spot("den", c.pos, 140.0) if works != null else null
	if home != null:
		var at: Vector3 = home.at * Vector3(-6.6, 0, 3.4)
		if not life._ground.is_wet(at.x, at.z):
			return life._ground.on(at.x, at.z)
	for i in 24:
		var a := c.mind.rng.f() * TAU
		var d := c.mind.rng.between(12.0, 45.0)
		var p: Vector3 = life._ground.on(c.pos.x + cos(a) * d, c.pos.z + sin(a) * d)
		if life._ground.inside(p.x, p.z) and not life._ground.is_wet(p.x, p.z) and life._ground.normal(p.x, p.z).y > 0.9 and (life._build == null or life._build.near(p, 8.0).is_empty()) and (life._town == null or not life._town.way_under(p, 4.0)):
			return p
	return c.pos


func _meet(c: OmgCreature, o: OmgCreature) -> void:
	if o == null:
		return
	if c.act == "growl":
		o.mind.feel("anger", 0.15)
		like(o, "c", c.id, -0.08)
		return
	# Meist wird Freundschaft daraus, unter Hitzköpfen auch einmal Streit.
	var quarrel: bool = c.mind.rng.chance(0.22 * (c.mind.genes.aggression + o.mind.genes.aggression))
	var by: float = -0.22 if quarrel else 0.10 + 0.08 * c.mind.genes.social
	like(c, "c", o.id, by)
	like(o, "c", c.id, by)
	o.mind.feel("anger" if quarrel else "joy", 0.2)
	o.mind.need.lonely = maxf(o.mind.need.lonely - 0.3, 0.0)
	if quarrel:
		_event(c, "quarrel")


func _consider_spot(c: OmgCreature) -> void:
	var s := c.soul
	var here: float = c.pos.y * 0.012 + c.mind.place_feeling(c.pos) + c.mind.happiness() * 0.4
	var old: float = -1e9 if s.spot == Vector3.INF else s.spot.y * 0.012 + c.mind.place_feeling(s.spot) + 0.5
	if here > old:
		s.spot = c.pos


# ---------------------------------------------------------------- Zuneigung, Kränkung, Angst

## Gefühl für jemanden: `who` ist p (Bewohner) oder c (Kreatur). -1 Feind .. 1 Freund.
static func feeling(c: OmgCreature, who: String, id: int) -> float:
	return c.soul.friends.get(who + str(id), [0.0])[0]


func like(c: OmgCreature, who: String, id: int, by: float) -> void:
	var f: Dictionary = c.soul.friends
	var k := who + str(id)
	var was := feeling(c, who, id)
	var now := clampf(was + by, -1.0, 1.0)
	var name_ := _name(who, id)
	if name_ == "":
		return
	f[k] = [now, name_]
	if was < CLOSE and now >= CLOSE and not "friend" + k in c.soul.known:
		c.soul.known.append("friend" + k)
		recall(c, "friend", {"who": name_})
	elif was > FOE and now <= FOE:
		recall(c, "foe", {"who": name_})
	while f.size() > FRIENDS:
		var least := ""
		for e in f:
			if e != k and (least == "" or absf(f[e][0]) < absf(f[least][0])):
				least = e
		f.erase(least)


func _name(who: String, id: int) -> String:
	if who == "c":
		return life.label(id)
	return life._town.full_name(id) if life._town != null else ""


## Der liebste Bekannte, sonst 0.
static func best_friend(c: OmgCreature, who: String) -> int:
	var best := 0
	var top := CLOSE
	for k: String in c.soul.friends:
		if k.begins_with(who) and c.soul.friends[k][0] >= top:
			top = c.soul.friends[k][0]
			best = int(k.substr(1))
	return best


## Beleidigt: Es schmollt, bis die Zeit oder eine Hand es versöhnt.
func offend(c: OmgCreature, why: String, args := {}) -> void:
	var s := c.soul
	if s.sulk > 0.0:
		return
	s.sulk = 45.0 + 60.0 * s.ways.pride
	s.why = why
	s.envy = 0.0
	recall(c, "sulk_" + why, args)
	reveal(c, "jealous" if why == "jealous" else "pride")
	if c.phase == "go" and not c.act in ["cower", "flee"]:
		life._end(c)


## Lob, Strafe und Zärtlichkeit hinterlassen Spuren im Wesen, auch bei denen, die zusehen.
func praised(c: OmgCreature, amount: float) -> void:
	var s := c.soul
	if amount > 0.0:
		s.ways.shy = maxf(s.ways.shy - 0.012 * amount, 0.0)
		s.ways.pride = minf(s.ways.pride + 0.008 * amount, 1.0)
		if s.sulk > 0.0:
			s.sulk -= 160.0 * amount
			if s.sulk <= 0.0:
				s.sulk = 0.0
				c.mind.feel("bond", 0.05)
				recall(c, "peace")
		if s.scared != "":
			_soothe(c, 0.10 * amount)
		for o: OmgCreature in life.list.values():
			if o != c and o.pos.distance_to(c.pos) < 70.0 and o.soul.ways.jealous > 0.4:
				o.soul.envy += amount * o.soul.ways.jealous
				if o.soul.envy > 1.6:
					like(o, "c", c.id, -0.12)
					offend(o, "jealous", {"who": c.name})
		return
	s.ways.shy = minf(s.ways.shy - 0.02 * amount, 1.0)
	if c.mind.clock - s.prank < PRANK:
		s.ways.mischief = maxf(s.ways.mischief + 0.07 * amount, 0.0)
	elif not c.mind.recent.is_empty() and float(OmgMind.acts[c.mind.recent[-1][1]].get("moral", 0.0)) >= 0.35 and amount < -0.25:
		# Für eine gute Tat geschlagen zu werden, vergisst es nicht.
		offend(c, "unfair")


## Eine Angst verliert ihren Schrecken, wenn jemand dabei ist.
func _soothe(c: OmgCreature, by: float) -> void:
	var s := c.soul
	var what: String = s.scared
	s.dread[what] = float(s.dread.get(what, 0.0)) - by
	if s.dread[what] < 0.22:
		s.dread.erase(what)
		s.scared = ""
		c.mind.mood.fear = 0.0
		s.ways.pride = minf(s.ways.pride + 0.08, 1.0)
		recall(c, "brave_" + what)


## Ruhe und Wärme nehmen allen Ängsten etwas von ihrem Schrecken.
func calm(c: OmgCreature, by: float) -> void:
	c.soul.sulk = 0.0
	for what: String in c.soul.dread.keys():
		if c.soul.scared == "":
			c.soul.scared = what
			_soothe(c, by)
			c.soul.scared = ""


## Ein Wunder schlug neben ihm ein: So entstehen neue Ängste.
func frighten(c: OmgCreature, what: String, by: float) -> void:
	var was := float(c.soul.dread.get(what, 0.0))
	c.soul.dread[what] = clampf(was + by * (1.3 - c.mind.genes.courage), 0.0, 1.0)
	if was < 0.3 and c.soul.dread[what] >= 0.3:
		recall(c, "fear_" + what)


## Einmal je Sekunde: Kränkung klingt ab, Ängste melden sich.
func tick(c: OmgCreature) -> void:
	var s := c.soul
	s.sulk = maxf(s.sulk - 1.0, 0.0)
	s.envy = maxf(s.envy - 0.004, 0.0)
	var was: String = s.scared
	s.scared = ""
	for what: String in s.dread:
		if s.dread[what] >= 0.22 and _near(c, what):
			s.scared = what
			c.mind.mood.fear = minf(c.mind.mood.fear + 0.16 * s.dread[what], 0.35 + 0.6 * s.dread[what])
			reveal(c, "dread_" + what)
			break
	if s.scared != "" and was == "" and c.phase == "go" and c.act != "cower":
		life._end(c)
		c.pause = 0.2
	if s.scared == "" and was != "" and c.act == "cower":
		life._end(c)


func _near(c: OmgCreature, what: String) -> bool:
	var sky := Omg.mod("sky")
	# Unter dem Dach des eigenen Heims sind Donner und Dunkelheit nur halb so schlimm.
	if what in ["storm", "dark"] and Omg.mod("works") != null and Omg.mod("works").grade("den", c.pos, 9.0) >= 2:
		return false
	match what:
		"storm": return sky != null and sky.storm > 0.78
		"dark": return sky != null and sky.night > 0.75 and c.act != "sleep" and (life._town == null or life._town.town_at(c.pos).is_empty() or life._town.town_at(c.pos).center.distance_to(c.pos) > 85.0)
		"fire": return life._build != null and life._build.near(c.pos, 42.0).any(func(id: int) -> bool: return life._build.list[id].fire > 0.08)
		"wolf": return Omg.mod("wild") != null and Omg.mod("wild").wolves(c.pos, 60.0) > 0
		"height": return c.phase == "held" and c.air > 7.0
		"water": return life._ground.water(c.pos.x, c.pos.z) - life._ground.height(c.pos.x, c.pos.z) > 0.3 * c.made
		"sheep":
			if life._town == null:
				return false
			var cow: Dictionary = life._town.herd.nearest(life._town.towns, c.pos, 9.0 + 2.0 * c.made)
			return not cow.is_empty()
	return false


## Jemand ist gestorben: Freunde trauern an dem Ort, an dem sie ihn zuletzt sahen.
func lost(id: int, who := "p", grave := Vector3.INF) -> void:
	for c: OmgCreature in life.list.values():
		var k := who + str(id)
		if not c.soul.friends.has(k):
			continue
		var f: Array = c.soul.friends[k]
		c.soul.friends.erase(k)
		if f[0] >= CLOSE:
			var home: Vector3 = life._town.town_at(c.pos).get("center", c.pos) if life._town != null else c.pos
			c.soul.grief = {"name": f[1], "pos": grave if grave != Vector3.INF else life._ground.on(home.x + 9.0, home.z - 9.0), "left": 1.0}
			c.mind.mood.joy = 0.0
			c.mind.feel("stress", 0.3)
			recall(c, "grief" if who == "p" else "grief_beast", {"who": f[1]})


# ---------------------------------------------------------------- Kennenlernen und Erinnern

## Eine Eigenheit hat sich gezeigt. Ab jetzt steht sie im Göttersaal.
func reveal(c: OmgCreature, what: String) -> void:
	if what in c.soul.known:
		return
	c.soul.known.append(what)
	Omg.events.send("creature_known", {"id": c.id, "what": what})
	if Omg.tick - _told > 450 and Omg.mod("alignment") != null:
		_told = Omg.tick
		var t := trait_text(c, what)
		Omg.events.send("notice", {"key": t[0], "args": t[1].merged({"name": c.name}), "tone": "good"})


## Text einer Eigenheit: [Schlüssel, Werte].
static func trait_text(c: OmgCreature, what: String) -> Array:
	match what:
		"snack", "yuck", "fun", "collects": return ["life.trait.%s.%s" % [what, c.soul[what]], {}]
		"hour":
			var h: float = c.soul.hour
			return ["life.trait.hour." + ("dawn" if h < 9.0 else "noon" if h < 14.0 else "late" if h < 18.0 else "dusk"), {}]
	return ["life.trait." + what, {}]


## Hält ein Erlebnis fest, das ins Buch gehört.
func recall(c: OmgCreature, what: String, args := {}) -> void:
	var day: int = Omg.mod("sky").day if Omg.mod("sky") != null else 1
	c.soul.past.append({"what": what, "args": args, "day": day})
	if c.soul.past.size() > PAST:
		c.soul.past.pop_front()
	Omg.events.send("creature_memory", {"id": c.id, "what": what, "args": args.merged({"name": c.name}), "pos": c.pos})


## Ein Erlebnis als Satz. Werte mit @ sind Schlüssel und werden erst hier übersetzt.
static func past_text(c: OmgCreature, e: Dictionary) -> String:
	var args: Dictionary = e.args.merged({"name": c.name})
	for a in args:
		if args[a] is String and args[a].begins_with("@"):
			args[a] = OmgLoc.t(args[a].substr(1))
	return OmgLoc.t("life.past." + e.what, args)


func _event(c: OmgCreature, what: String) -> void:
	Omg.events.send("prank", {"id": c.id, "what": what, "pos": c.pos})


## Was ihm gerade durch den Kopf geht: [Schlüssel, Werte]. Ein Satz, keine Liste.
static func thought(c: OmgCreature) -> Array:
	var s := c.soul
	var key := "life.think."
	if c.phase in ["held", "fall"]:
		return [key + ("height" if s.scared == "height" else "held"), {}]
	if c.spent > 0.0:
		return [key + "spent", {}]
	if s.scared != "":
		return [key + "fear_" + s.scared, {}]
	if s.sulk > 0.0:
		return [key + "sulk_" + s.why, {}]
	if c.act == "mourn":
		return [key + "mourn", {"who": s.grief.get("name", "")}]
	if c.act == "greet" and s.friends.has("p%d" % int(c.goal.ref)) and s.friends["p%d" % int(c.goal.ref)][0] >= CLOSE:
		return [key + "friend", {"who": s.friends["p%d" % int(c.goal.ref)][1]}]
	if c.act in ["romp", "growl", "nurse", "trail", "coach", "vigil"]:
		return [key + c.act, {"who": Omg.mod("life").label(int(c.goal.ref))}]
	if c.act == "treasure":
		return [key + "treasure_" + s.collects, {}]
	if c.act == s.snack:
		return [key + "snack", {}]
	if c.act != "":
		return [key + c.act, {}]
	var top := ""
	for n in ["hunger", "thirst", "fatigue", "lonely", "bored"]:
		if c.mind.need[n] > 0.62 and (top == "" or c.mind.need[n] > c.mind.need[top]):
			top = n
	return [key + ("need_" + top if top != "" else "happy" if c.mind.happiness() > 0.25 else "idle"), {}]
