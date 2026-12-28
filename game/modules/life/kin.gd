class_name OmgKin
extends RefCounted
## Lebenslauf und Familie: Kindheit bis Alter, Fürsorge der Eltern, Partnerwahl, Abschied und Nachfolge.
##
## `age` misst das Wachstum (abhängig von der Weltregel `creature_growth`), `lived` die wirklich erlebten Tage.
## Wie viele Weltjahre ein Tier hat, steht im Gen `longevity`. Was am Ende geschieht, sagt die Weltregel `mortality`:
## 0 Unsterblich (es altert, stirbt aber nie), 1 Erschöpfung (tödliche Wunden kosten es Tage im Heim),
## 2 Vergänglich (wie 1, und im hohen Alter nimmt es Abschied; seine Jungen führen die Linie weiter).

const ETERNAL := 0
const WEARY := 1
const MORTAL := 2

const YEARS := 5.0                      ## so viele Weltjahre lebt ein durchschnittliches Tier
const OLD := 0.66                       ## ab diesem Anteil der Lebensspanne gilt es als alt
const CUB := 0.5                        ## bis zu diesem Wachstum ist es ein Junges, danach halbwüchsig
const SPENT := 3.0                      ## Tage Erholung im Freien
const REST := [1.0, 1.5, 2.0, 3.0]      ## so viel schneller geht es im Heim, je Ausbaustufe
const LAST := 1.0                       ## so viele Tage dauert der Abschied
const SPURN := -0.1                     ## darunter weist ein Tier die Werbung zurück

var life: OmgModule
var _line: Dictionary = {}               ## Nummer -> [Eltern, Generation]; nur ein Zwischenspeicher, steht in keinem Stand


func _init(owner: OmgModule) -> void:
	life = owner


# ---------------------------------------------------------------- Alter

static func rule() -> int:
	return clampi(int(Omg.rule("mortality", ETERNAL)), ETERNAL, MORTAL)


static func year() -> float:
	return Omg.mod("sky").length() if Omg.mod("sky") != null else 8.0


## Lebensspanne in Tagen.
static func span(c: OmgCreature) -> float:
	return YEARS * year() * c.genome.get_("longevity")


## Alter in Weltjahren.
static func years(c: OmgCreature) -> float:
	return snappedf(c.lived / year(), 0.1)


## Gebrechlichkeit 0..1: graue Schnauze, kürzere Wege, dafür Lebenserfahrung.
static func frail(c: OmgCreature) -> float:
	return smoothstep(OLD, 1.0, c.lived / span(c))


## Lebensabschnitt und Alter in Worten.
static func line(c: OmgCreature) -> String:
	if c.lived < year():
		return OmgLoc.t("life.stage.days", {"stage": OmgLoc.t("life.stage." + stage(c)), "n": floori(c.lived)})
	return OmgLoc.t("life.stage.line", {"stage": OmgLoc.t("life.stage." + stage(c)), "n": years(c)})


static func stage(c: OmgCreature) -> String:
	if c.age < CUB:
		return "cub"
	if c.age < 1.0:
		return "young"
	return "elder" if c.lived >= span(c) * OLD else "prime"


## Einmal je Sekunde.
func tick(c: OmgCreature) -> void:
	var now := stage(c)
	if now != c.stage:
		var was := c.stage
		c.stage = now
		# Ältere Spielstände kennen noch keinen Abschnitt: Der erste gilt still.
		if was != "":
			_turned(c, now)
	if c.spent > 0.0:
		_recover(c)
	if rule() < MORTAL or c.lived < span(c):
		c.ends = -1.0
	elif c.ends < 0.0:
		c.ends = LAST
		c.orders.clear()
		life.soul.recall(c, "farewell")
		_tell(c, "life.farewell", "farewell")
		Omg.events.send("creature_farewell", {"id": c.id, "pos": c.pos})
	else:
		c.ends -= 1.0 / life.DAY
		if c.ends <= 0.0 and not c.phase in ["held", "fall"]:
			depart(c, "age")


func _turned(c: OmgCreature, now: String) -> void:
	Omg.events.send("creature_stage", {"id": c.id, "stage": now, "pos": c.pos})
	if now == "prime":
		life.soul.recall(c, "grown")
		_tell(c, "life.stage.now.prime", "grown")
	elif now == "elder":
		life.soul.recall(c, "elder")
		_tell(c, "life.stage.now.elder", "elder")


func _tell(c: OmgCreature, key: String, line := "", tone := "") -> void:
	Omg.events.send("notice", {"key": key, "args": {"name": c.name}, "tone": tone})
	if line != "" and Omg.mod("advisors") != null:
		Omg.mod("advisors").remark(line)


# ---------------------------------------------------------------- Erschöpfung

## Eine Wunde. Nimmt sie die letzte Kraft, bricht das Tier zusammen, sofern die Weltregel das vorsieht.
func wound(c: OmgCreature, amount: float, why := "wound") -> void:
	c.health -= amount
	if c.health > 0.1:
		return
	c.health = 0.1
	if rule() > ETERNAL and c.spent <= 0.0:
		collapse(c, why)


func collapse(c: OmgCreature, why: String) -> void:
	c.spent = SPENT
	c.orders.clear()
	life.leash.off(c)
	if not c.phase in ["held", "fall"]:
		life._end(c)
		c.pause = 0.1
	life.soul.recall(c, "spent")
	_tell(c, "life.spent.now", "spent", "bad")
	Omg.events.send("creature_spent", {"id": c.id, "why": why, "pos": c.pos})


## Pflege verkürzt die Erholung: Kraulen, Heilung, Besuch der Familie.
func soothe(c: OmgCreature, days: float) -> void:
	if c.spent > 0.0:
		c.spent = maxf(c.spent - days, 0.001)


## Ausbaustufe des Heims, in dem es gerade liegt; 0 im Freien.
func shelter(c: OmgCreature) -> int:
	return Omg.mod("works").grade("den", c.pos, 14.0) if Omg.mod("works") != null else 0


func _recover(c: OmgCreature) -> void:
	c.spent -= REST[clampi(shelter(c), 0, 3)] / life.DAY
	# Nachbarn bringen Wasser und Brei: Es hungert nicht, satt wird es davon auch nicht.
	c.mind.need.hunger = minf(c.mind.need.hunger, 0.55)
	c.mind.need.thirst = minf(c.mind.need.thirst, 0.5)
	c.health = maxf(c.health, lerpf(0.6, 0.1, clampf(c.spent / SPENT, 0.0, 1.0)))
	if c.spent > 0.0:
		return
	c.spent = 0.0
	c.health = maxf(c.health, 0.6)
	c.mind.need.fatigue = 0.1
	c.mind.feel("bond", 0.05)
	if c.act in ["recover", "limp"]:
		life._end(c)
	life.soul.recall(c, "recovered")
	_tell(c, "life.spent.over", "", "good")
	Omg.events.send("creature_recovered", {"id": c.id, "pos": c.pos})


## Ein erschöpftes Tier kann nur zwei Dinge: heimhumpeln und liegen.
func weary(c: OmgCreature) -> Array:
	var den: Object = Omg.mod("works").spot("den", c.pos, 420.0) if Omg.mod("works") != null else null
	if den != null and c.spent < SPENT - 0.04:
		var to: Vector3 = den.at * Vector3(0, 0, 0.5)
		if to.distance_to(c.pos) > 5.0 + 1.5 * c.size():
			return [{"act": "limp", "kind": "den", "pos": to, "ref": den.id, "dist": to.distance_to(c.pos)}]
	return [{"act": "recover", "kind": "self", "pos": c.pos, "ref": 0, "dist": 0.0}]


# ---------------------------------------------------------------- Abschied und Nachfolge

## Das Tier geht. Sein Platz bleibt: im Stammbuch, als Baum in der Welt und bei denen, die es mochten.
func depart(c: OmgCreature, how: String) -> void:
	var was_own: bool = life.own() == c
	var b: Dictionary = life.book[c.id]
	b.merge({"died": Omg.tick, "day": Omg.mod("sky").day if Omg.mod("sky") != null else 1, "how": how, "years": snappedf(years(c), 0.1), "grave": c.pos, "moral": c.mind.moral}, true)
	for t: OmgThing in life._things.list if life._things != null else []:
		if is_instance_valid(t) and t.data.get("hoard", 0) == c.id:
			t.data.erase("hoard")
	life.leash.off(c)
	life._end(c)
	Omg.events.send("creature_died", {"id": c.id, "how": how, "years": maxi(roundi(years(c)), 1), "pos": c.pos})
	Omg.events.send("notice", {"key": "life.died", "args": {"name": c.name}, "tone": ""})
	if life._flora != null and not life._ground.is_wet(c.pos.x, c.pos.z):
		life._flora.plant("blossom" if c.mind.moral > -0.35 else "dead", c.pos, 1.25, 0.35, c.yaw)
	var fx := Omg.mod("fx")
	if fx != null:
		fx.burst("magic", c.pos + Vector3.UP * c.size(), 2.0 + c.size())
	life.remove(c)
	for o: OmgCreature in life.list.values():
		if o.mate == c.id:
			o.mate = 0
	life.soul.lost(c.id, "c", c.pos)
	var next := heir(c.id)
	if next == 0 and not _promised(c.id):
		_legacy(c, was_own)
	if was_own:
		life.chosen = next
		if next > 0:
			Omg.events.send("notice", {"key": "life.heir", "args": {"name": life.label(next), "who": c.name}, "tone": "good"})


## Der älteste lebende Nachkomme, Kinder vor Enkeln; 0, wenn die Linie endet.
func heir(id: int) -> int:
	var line: Array = [id]
	while not line.is_empty():
		var next: Array = []
		for p: int in line:
			next.append_array(young(p).filter(func(k: int) -> bool: return not k in next))
		var here: Array = next.filter(func(k: int) -> bool: return life.list.has(k))
		if not here.is_empty():
			here.sort_custom(func(x: int, y: int) -> bool: return life.list[x].lived > life.list[y].lived or life.list[x].lived == life.list[y].lived and x < y)
			return here[0]
		line = next
	return 0


## Liegt schon ein Ei dieses Tiers in der Welt?
func _promised(id: int) -> bool:
	return life._things != null and life._things.list.any(func(t: Variant) -> bool: return is_instance_valid(t) and t.kind == "egg" and id in [t.data.mother, t.data.father])


## Wer ohne Nachwuchs geht, hinterlässt ein letztes Ei am Nestplatz.
func _legacy(c: OmgCreature, own_: bool) -> void:
	if life._things == null:
		return
	var other: OmgCreature = life.list.get(c.mate)
	var with: OmgGenome = other.genome if other != null and other.genome.kind == c.genome.kind else OmgGenome.wild(life._rng, c.genome.kind)
	var nest: Vector3 = life._ground.place("nest")
	life.lay(OmgGenome.child(c.genome, with, life._rng), nest + Vector3(1.5, 0, 1.0), {"mother": c.id if c.female else (other.id if other != null else 0), "father": (other.id if other != null else 0) if c.female else c.id, "heir": own_})
	Omg.events.send("notice", {"key": "life.legacy", "args": {"name": c.name}, "tone": "good"})


# ---------------------------------------------------------------- Verwandtschaft

func young(id: int) -> Array:
	return life.book.keys().filter(func(k: int) -> bool: return id > 0 and id in [life.book[k].mother, life.book[k].father])


func parents(id: int) -> Array:
	var b: Dictionary = life.book.get(id, {})
	return [b.get("mother", 0), b.get("father", 0)].filter(func(p: int) -> bool: return p > 0)


func siblings(id: int) -> Array:
	var out: Array = []
	for p: int in parents(id):
		for k: int in young(p):
			if k != id and not k in out:
				out.append(k)
	return out


## Neue Welt oder geladener Stand: Dieselben Nummern gehören jetzt anderen Tieren.
func forget() -> void:
	_line.clear()


## Zählt Generationen auf dieser Insel, ab 1.
func generation(id: int) -> int:
	var up := parents(id)
	if _line.has(id) and _line[id][0] == up:
		return _line[id][1]
	var n := 1
	for p: int in up:
		if p < id:
			n = maxi(n, generation(p) + 1)
	_line[id] = [up, n]
	return n


func elders(id: int, depth := 2) -> Array:
	var out: Array = []
	for p: int in parents(id):
		out.append(p)
		if depth > 1:
			out.append_array(elders(p, depth - 1))
	return out


## Haben die beiden Mutter oder Vater gemeinsam?
func sibling(a: int, b: int) -> bool:
	return a != b and parents(a).any(func(p: int) -> bool: return p in parents(b))


## Zu nah verwandt für Nachwuchs: Geschwister, Eltern, Großeltern.
func related(a: int, b: int) -> bool:
	return a in elders(b) or b in elders(a) or sibling(a, b)


## Name für ein neues Tier: aus dem Vorrat seiner Art (`species.json`), möglichst einer, den hier noch keiner trug.
func name_for(kind: String, female: bool, rng: OmgRng) -> String:
	var pool: Array = OmgGenome.species[kind].names[0 if female else 1]
	var used: Array = life.book.values().map(func(b: Dictionary) -> String: return b.name)
	var free: Array = pool.filter(func(n: String) -> bool: return not n in used)
	if not free.is_empty():
		return rng.pick(free)
	var base: String = rng.pick(pool)
	var n := 2
	while "%s %s" % [base, _roman(n)] in used:
		n += 1
	return "%s %s" % [base, _roman(n)]


static func _roman(n: int) -> String:
	var out := ""
	for e: Array in [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= e[0]:
			out += e[1]
			n -= e[0]
	return out


# ---------------------------------------------------------------- Partnerwahl

## Wie gern ein Tier ein anderes hat, wenn es um mehr als Toben geht: Freundschaft zählt am meisten,
## dazu gemeinsame Vorlieben und eine ähnliche Gesinnung.
func fond(c: OmgCreature, o: OmgCreature) -> float:
	var f := OmgSoul.feeling(c, "c", o.id) * 0.6 + 0.10
	f -= 0.25 * maxf(absf(c.mind.moral - o.mind.moral) - 0.3, 0.0)
	if c.soul.fun == o.soul.fun:
		f += 0.15
	if c.soul.snack == o.soul.snack:
		f += 0.08
	if c.mate == o.id:
		f += 0.5
	return f


## Wen dieses Tier umwerben würde: der Liebste in Reichweite, nicht zu nah verwandt und nicht vergeben.
func match_(c: OmgCreature) -> OmgCreature:
	if not _ready(c) or c.mate > 0 and not life.list.has(c.mate):
		return null
	var best: OmgCreature
	var top := SPURN
	for o: OmgCreature in life.list.values():
		if o == c or o.genome.kind != c.genome.kind or o.female == c.female or not _ready(o) or o.pos.distance_to(c.pos) > life.SIGHT * 2.0:
			continue
		if c.mate > 0 and c.mate != o.id or o.mate > 0 and o.mate != c.id or related(c.id, o.id):
			continue
		var f := fond(c, o)
		if f > top:
			top = f
			best = o
	return best


func _ready(c: OmgCreature) -> bool:
	return c.age >= life.ADULT and c.health >= 0.6 and c.spent <= 0.0 and c.ends < 0.0


## Balz geglückt? Das andere Tier entscheidet mit. Nach genug gemeinsamer Zeit legt das Weibchen ein Ei.
func court(c: OmgCreature) -> void:
	var o: OmgCreature = life.list.get(int(c.goal.ref))
	if o == null or match_(c) == null:
		return
	if fond(o, c) < SPURN:
		life.soul.like(c, "c", o.id, -0.05)
		o.mind.feel("anger", 0.1)
		life.soul.recall(c, "spurned", {"who": o.name})
		return
	o.mind.feel("joy", 0.2)
	life.soul.like(c, "c", o.id, 0.08)
	life.soul.like(o, "c", c.id, 0.08)
	var ma := c if c.female else o
	var pa := o if c.female else c
	ma.wooed += 1
	if ma.wooed >= 3 and life.list.size() < life.MOST:
		ma.wooed = -roundi(6.0 / ma.genome.get_("fertility"))
		if ma.mate != pa.id:
			ma.mate = pa.id
			pa.mate = ma.id
			life.soul.recall(ma, "paired", {"who": pa.name})
			life.soul.recall(pa, "paired", {"who": ma.name})
			Omg.events.send("creature_paired", {"a": ma.id, "b": pa.id, "pos": ma.pos})
		life.lay(life.bless(OmgGenome.child(ma.genome, pa.genome, life._rng)), ma.pos + Vector3(2.5, 0, 2.5), {"mother": ma.id, "father": pa.id})


# ---------------------------------------------------------------- Kinderstube

## Ein Junges ist geschlüpft.
func arrived(c: OmgCreature, heir_: bool) -> void:
	for p in parents(c.id):
		if life.list.has(p):
			life.soul.like(life.list[p], "c", c.id, 0.5)
			life.soul.recall(life.list[p], "child", {"who": c.name})
			life.soul.like(c, "c", p, 0.6)
	for s: int in siblings(c.id):
		if life.list.has(s):
			life.soul.like(life.list[s], "c", c.id, 0.25)
			life.soul.like(c, "c", s, 0.3)
	if heir_ or life.own() == null:
		life.chosen = c.id
	var n := generation(c.id)
	if n >= 3 and life.book.keys().all(func(k: int) -> bool: return k == c.id or generation(k) < n):
		Omg.events.send("generation", {"id": c.id, "n": n, "pos": c.pos})


## Junge, um die sich dieses Tier kümmert: die eigenen, jüngere Geschwister und, wer ein großes Herz hat, Waisen.
func wards(c: OmgCreature) -> Array:
	return life.list.values().filter(func(o: OmgCreature) -> bool: return cares(c, o))


## Kümmert sich das große Tier um dieses Junge?
func cares(c: OmgCreature, o: OmgCreature) -> bool:
	if o == c or c.age < life.ADULT or o.age >= life.ADULT:
		return false
	if c.id in [o.mother, o.father] or sibling(c.id, o.id):
		return true
	var alone := parents(o.id).all(func(p: int) -> bool: return not life.list.has(p))
	return alone and (c.mind.genes.affection > 0.5 or OmgSoul.feeling(c, "c", o.id) > OmgSoul.CLOSE)


## An wen sich ein Junges hält: Mutter, Vater, sonst wer sich kümmert.
func guardian(c: OmgCreature) -> OmgCreature:
	var best: OmgCreature
	for o: OmgCreature in life.list.values():
		if cares(o, c) and (best == null or o.pos.distance_to(c.pos) < best.pos.distance_to(c.pos)):
			best = o
	return best


## Einfälle aus Fürsorge und Abschied, wie `OmgSoul.options`.
func options(c: OmgCreature, put: Callable) -> void:
	var reach: float = life.SIGHT * 2.0
	if c.ends >= 0.0:
		var s := c.soul
		var at: Vector3 = s.spot if s.spot != Vector3.INF else (s.den if s.den != Vector3.INF else c.pos)
		put.call("farewell", "spot", at, 0, ["farewell", 0.75])
	for o: OmgCreature in life.list.values():
		if o != c and o.ends >= 0.0 and OmgSoul.feeling(c, "c", o.id) > 0.2 and o.pos.distance_to(c.pos) < reach:
			put.call("vigil", "creature", o.pos, o.id, ["farewell", 0.45])
		elif o != c and o.spent > 0.0 and OmgSoul.feeling(c, "c", o.id) > 0.2 and o.pos.distance_to(c.pos) < reach:
			put.call("vigil", "creature", o.pos, o.id, ["friend", 0.25])
	if c.age < life.ADULT:
		var g := guardian(c)
		if g != null and g.pos.distance_to(c.pos) < reach * 2.0:
			put.call("trail", "creature", g.pos, g.id, ["parent", 0.34 - 0.16 * c.age + minf(g.pos.distance_to(c.pos) * 0.003, 0.25)])
		return
	for o: OmgCreature in wards(c):
		if o.pos.distance_to(c.pos) > reach or o.phase in ["held", "fall"]:
			continue
		put.call("nurse", "creature", o.pos, o.id, ["cub", 0.08 + 0.6 * maxf(o.mind.need.hunger - 0.35, 0.0)])
		if o.age > 0.12:
			put.call("coach", "creature", o.pos, o.id, ["cub", 0.12 + 0.12 * frail(c)])


## Gründe aus der Verwandtschaft, wie `OmgSoul.color`.
func color(c: OmgCreature, o: Dictionary, why: Array) -> void:
	match o.act:
		"romp":
			if sibling(int(o.ref), c.id):
				why.append(["sibling", 0.16])
		"growl":
			if sibling(int(o.ref), c.id) or int(o.ref) in parents(c.id) or int(o.ref) == c.mate:
				why.append(["kin", -0.25])
		"court":
			why.append(["love", 0.25 * fond(c, life.list[int(o.ref)])] if life.list.has(int(o.ref)) else ["love", 0.0])
		"chase":
			if wards(c).any(func(k: OmgCreature) -> bool: return k.pos.distance_to(c.pos) < 90.0):
				why.append(["cub", 0.3])


## Folgen einer Tat aus Fürsorge. Falsch, wenn sie misslang.
func act(c: OmgCreature) -> bool:
	var o: OmgCreature = life.list.get(int(c.goal.ref)) if c.goal.kind == "creature" else null
	match c.act:
		"nurse":
			if o == null:
				return false
			o.mind.need.hunger = maxf(o.mind.need.hunger - 0.35, 0.0)
			o.mind.need.lonely = maxf(o.mind.need.lonely - 0.4, 0.0)
			o.health = minf(o.health + 0.1, 1.0)
			o.mind.feel("joy", 0.2)
			_bond(c, o, 0.08)
		"trail":
			if o == null:
				return false
			_pass_on(o, c, 0.06)
			_bond(c, o, 0.04)
		"coach":
			if o == null:
				return false
			var what := _pass_on(c, o, 0.18 * (1.0 + frail(c)))
			_bond(c, o, 0.05)
			if what != "" and not "taught" in o.soul.known:
				o.soul.known.append("taught")
				life.soul.recall(o, "taught", {"who": c.name, "what": "@life.act." + what})
		"vigil":
			if o == null:
				return false
			o.mind.feel("joy", 0.25)
			o.mind.need.lonely = maxf(o.mind.need.lonely - 0.4, 0.0)
			soothe(o, 0.03)
			_bond(c, o, 0.04)
		"farewell":
			c.mind.mood.stress = 0.0
			c.mind.mood.fear = 0.0
	return true


func _bond(a: OmgCreature, b: OmgCreature, by: float) -> void:
	life.soul.like(a, "c", b.id, by)
	life.soul.like(b, "c", a.id, by)


## Was das große Tier am deutlichsten gelernt hat, färbt auf das kleine ab: Gutes wie Schlechtes,
## dazu ein wenig Gesinnung und Mut. Liefert die weitergegebene Tat.
func _pass_on(from: OmgCreature, to: OmgCreature, rate: float) -> String:
	to.mind.moral = lerpf(to.mind.moral, from.mind.moral, rate * 0.35)
	for d: String in to.soul.dread.keys():
		if float(from.soul.dread.get(d, 0.0)) < 0.2:
			to.soul.dread[d] = maxf(float(to.soul.dread[d]) - rate * 0.08, 0.1)
	var known: Array = from.mind.learned.keys().filter(func(k: String) -> bool: return absf(from.mind.learned[k]) > 0.2 and OmgMind.acts.has(k.get_slice(":", 0)))
	if known.is_empty():
		if not from.mind.recent.is_empty():
			to.mind.watch(from.mind.recent[-1][1], rate)
		return ""
	known.sort_custom(func(x: String, y: String) -> bool: return absf(from.mind.learned[x]) > absf(from.mind.learned[y]) or absf(from.mind.learned[x]) == absf(from.mind.learned[y]) and x < y)
	var k: String = known[to.mind.rng.below(mini(known.size(), 4))]
	to.mind._teach(k.get_slice(":", 0), k.get_slice(":", 1), signf(from.mind.learned[k]), rate)
	return k.get_slice(":", 0)
