class_name OmgMind
extends RefCounted
## Gehirn einer Kreatur: Bedürfnisse, Botenstoffe, Gedächtnis, Lernen und Entscheiden.
## Jede Entscheidung bleibt nachvollziehbar: `last` nennt alle Gründe mit ihrem Gewicht.

const NEEDS := ["hunger", "thirst", "fatigue", "lonely", "bored", "comfort"]
const RATE := {"hunger": 0.0016, "thirst": 0.0022, "fatigue": 0.0017, "lonely": 0.0019, "bored": 0.0032, "comfort": 0.0}
const MOODS := ["fear", "anger", "joy", "bond", "stress"]
const DECAY := {"fear": 0.10, "anger": 0.035, "joy": 0.03, "bond": 0.0006, "stress": 0.012}

static var acts: Dictionary = {}

var genes: Dictionary = {}              ## ausgeprägte Werte
var likes: Dictionary = {}              ## Vorlieben der Art je Handlung
var need := {"hunger": 0.35, "thirst": 0.3, "fatigue": 0.1, "lonely": 0.3, "bored": 0.4, "comfort": 0.0}
var mood := {"fear": 0.0, "anger": 0.0, "joy": 0.2, "bond": 0.15, "stress": 0.0}
var learned: Dictionary = {}            ## "act:kind" -> erwarteter Wert -1..1
var tried: Dictionary = {}              ## "act:kind" -> Häufigkeit
var seen: Dictionary = {}               ## vom Gott abgeschaute Taten 0..1
var recent: Array = []                  ## [Zeit, act, kind]
var episodes: Array = []                ## {t, act, kind, pos, feel}
var moral := 0.0                        ## -1 grausam .. 1 gütig
var clock := 0.0
var last: Array = []                    ## letzte Abwägung, beste zuerst
var rng: OmgRng


func _init(genome: OmgGenome = null, seed_value := 1) -> void:
	rng = OmgRng.new(seed_value)
	if genome != null:
		for g in OmgGenome.order:
			genes[g] = genome.get_(g)
		likes = genome.trait_("likes")


func tick(dt: float, asleep: bool, cold: float) -> void:
	clock += dt
	for n in NEEDS:
		var r: float = RATE[n]
		if n == "hunger":
			r *= genes.metabolism * (0.35 if asleep else 1.0)
		elif n == "fatigue":
			r = 0.0 if asleep else r * genes.sleep
		elif n == "lonely":
			r *= 0.5 + genes.social
		elif n == "bored":
			r = 0.0 if asleep else r * (0.5 + genes.playful)
		need[n] = clampf(need[n] + r * dt, 0.0, 1.0)
	need.comfort = move_toward(need.comfort, clampf(cold * (1.2 - genes.warmth), 0.0, 1.0), dt * 0.05)
	for m in MOODS:
		var k: float = DECAY[m] * (0.6 + genes.calm * 0.8)
		mood[m] = move_toward(mood[m], 0.0, k * dt)
	var misery: float = maxf(need.hunger - 0.75, 0.0) + maxf(need.thirst - 0.75, 0.0) + maxf(need.fatigue - 0.85, 0.0)
	mood.stress = clampf(mood.stress + misery * dt * 0.05, 0.0, 1.0)


func feel(which: String, amount: float) -> void:
	mood[which] = clampf(mood[which] + amount, 0.0, 1.0)


## Wohlbefinden -1..1 für Mimik und Anzeige.
func happiness() -> float:
	return clampf(mood.joy * 0.8 + mood.bond * 0.3 - mood.fear * 0.9 - mood.anger * 0.6 - mood.stress * 0.7 - maxf(need.hunger - 0.6, 0.0) - maxf(need.fatigue - 0.7, 0.0) * 0.5 + 0.1, -1.0, 1.0)


static func key(act: String, kind: String) -> String:
	return act + ":" + kind


func value(act: String, kind: String) -> float:
	return learned.get(key(act, kind), 0.0)


## Wählt aus Möglichkeiten {act, kind, pos, dist, ref}. Liefert den Eintrag mit `total` und `why`.
func decide(options: Array) -> Dictionary:
	last.clear()
	for o in options:
		var a: Dictionary = acts[o.act]
		var why: Array = []
		var sum: float = a.base
		for n in a.needs:
			var w: float = pow(need[n], 1.7) * -float(a.needs[n]) * 1.5
			if absf(w) > 0.01:
				why.append(["need." + n, w])
			sum += w
		for t in a.get("trait", {}):
			var w: float = (genes[t] - 0.35) * float(a.trait[t])
			why.append(["trait." + t, w])
			sum += w
		for m in a.get("mood", {}):
			var w: float = mood[m] * float(a.mood[m])
			if w > 0.01:
				why.append(["mood." + m, w])
			sum += w
		var like: float = likes.get(o.act, 0.0)
		if like != 0.0:
			why.append(["species", like])
			sum += like
		var l := value(o.act, o.kind) * 0.95
		if absf(l) > 0.01:
			why.append(["learned", l])
		var c: float = 0.22 * genes.curiosity / (1.0 + tried.get(key(o.act, o.kind), 0)) if a.get("moral", 0.0) > -0.5 else 0.0
		if c > 0.02:
			why.append(["novel", c])
		var s: float = seen.get(o.act, 0.0) * 0.4
		if s > 0.01:
			why.append(["copied", s])
		var g: float = moral * float(a.get("moral", 0.0)) * 0.45
		if absf(g) > 0.01:
			why.append(["character", g])
		var d := -minf(o.get("dist", 0.0) * 0.0016, 0.35)
		if d < -0.02:
			why.append(["far", d])
		var again := 0.0
		for r in recent:
			if r[1] == o.act:
				again -= 0.16 * exp(-(clock - r[0]) / 45.0)
		if again < -0.02:
			why.append(["again", again])
		var care: float = o.get("plan", 0.0)
		if care != 0.0:
			why.append(["plan", care])
		var ask: float = o.get("bonus", 0.0) + care
		if o.has("bonus"):
			why.append(["order", o.bonus])
		# Anlass aus der Umgebung, etwa eine Wunde oder ein Brand: [Grund, Gewicht]
		var push: Array = o.get("push", [])
		if not push.is_empty():
			why.append(push)
			ask += float(push[1])
		# Eigenheiten dieses einen Tiers, siehe OmgSoul.color
		for e: Array in o.get("soul", []):
			why.append(e)
			ask += float(e[1])
		o.total = sum + l + c + s + g + d + again + ask
		o.why = why
		last.append(o)
	last.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.total > y.total)
	if last.is_empty():
		return {}
	# Weiche Auswahl unter den besten: lebendig, aber nachvollziehbar.
	var pool := 0.0
	var top: float = last[0].total
	for o in last:
		pool += exp((o.total - top) / 0.05)
	var x := rng.f() * pool
	for o in last:
		x -= exp((o.total - top) / 0.05)
		if x <= 0.0:
			return o
	return last[0]


## Beginn einer Handlung merken, damit spätere Folgen ihr zugeordnet werden.
func began(act: String, kind: String) -> void:
	recent.append([clock, act, kind])
	if recent.size() > 6:
		recent.pop_front()
	tried[key(act, kind)] = int(tried.get(key(act, kind), 0)) + 1


## Handlung geglückt: Bedürfnisse sinken, die Erleichterung wirkt als Belohnung.
func finished(act: String, kind: String, pos: Vector3, share := 1.0, fills := 0.0) -> void:
	var a: Dictionary = acts[act]
	var relief := 0.0
	for n in a.needs:
		var was: float = need[n]
		var by: float = -fills if n == "hunger" and fills > 0.0 else float(a.needs[n])
		need[n] = clampf(was + by * share, 0.0, 1.0)
		relief += (was - need[n]) * (0.4 + was)
	moral = clampf(moral + float(a.get("moral", 0.0)) * 0.03, -1.0, 1.0)
	feel("joy", relief * 0.35)
	_teach(act, kind, clampf(relief * 0.7, 0.0, 1.0), 0.12)
	remember(act, kind, pos, relief * 0.6)


## Lob (+) oder Strafe (-) vom Gott, wirkt auf das eben Getane; Älteres verblasst.
## `depth` sagt, wie tief die Lehre sitzt; nahe der Kreaturenschule lernt es sich leichter.
func reward(amount: float, pos: Vector3, depth := 1.0) -> void:
	for r in recent:
		var credit := exp(-(clock - r[0]) / 9.0)
		if credit > 0.05:
			_teach(r[1], r[2], signf(amount), absf(amount) * credit * 0.55 * depth)
	if amount > 0.0:
		feel("joy", amount * 0.5)
		feel("bond", amount * 0.10 * (0.5 + genes.affection))
		need.lonely = maxf(need.lonely - amount * 0.3, 0.0)
	else:
		feel("fear", -amount * (0.9 - genes.courage * 0.5))
		feel("stress", -amount * 0.25)
		feel("anger", -amount * genes.aggression * 0.5)
		mood.bond = maxf(mood.bond + amount * 0.05, 0.0)
	if recent.size() > 0:
		remember(recent[-1][1], recent[-1][2], pos, amount)


func _teach(act: String, kind: String, toward: float, rate: float) -> void:
	var k := key(act, kind)
	var r := clampf(rate * genes.learning, 0.0, 0.9)
	learned[k] = clampf(lerpf(learned.get(k, 0.0), toward, r), -1.0, 1.0)


## Der Gott tat etwas in Sichtweite: Nachahmung hängt an Bindung und Neugier.
func watch(act: String, amount := 0.25) -> void:
	seen[act] = clampf(seen.get(act, 0.0) + amount * (0.3 + mood.bond * 0.7) * (0.4 + genes.curiosity * 0.8), 0.0, 1.0)


func remember(act: String, kind: String, pos: Vector3, feel_: float) -> void:
	if absf(feel_) < 0.12:
		return
	episodes.append({"t": clock, "act": act, "kind": kind, "pos": pos, "feel": feel_})
	var room := int(30 * genes.memory)
	if episodes.size() > room:
		# Schwache, alte Erinnerungen verblassen zuerst.
		var worst := 0
		var low := 1e9
		for i in episodes.size() - 4:
			var e: Dictionary = episodes[i]
			var s: float = absf(e.feel) / (1.0 + (clock - e.t) / 600.0)
			if s < low:
				low = s
				worst = i
		episodes.remove_at(worst)


## Gefühl gegenüber einem Ort aus eigenen Erlebnissen.
func place_feeling(pos: Vector3, r := 25.0) -> float:
	var sum := 0.0
	for e in episodes:
		var d: float = e.pos.distance_to(pos)
		if d < r:
			sum += e.feel * (1.0 - d / r)
	return clampf(sum, -1.0, 1.0)


func pack() -> Dictionary:
	return {"need": need, "mood": mood, "learned": learned, "tried": tried, "seen": seen, "recent": recent, "episodes": episodes, "moral": moral, "clock": clock, "rng": rng.state}


func unpack(d: Dictionary) -> void:
	for k in ["need", "mood", "learned", "tried", "seen", "recent", "episodes", "moral", "clock"]:
		set(k, d[k])
	rng.state = d.rng
