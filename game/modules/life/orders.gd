class_name OmgOrders
extends RefCounted
## Aufträge des Gottes an eine Kreatur. Ein Auftrag ist ein Wunsch, kein Befehl: Er geht als
## Möglichkeit mit Zuschlag in dieselbe Abwägung wie Hunger, Laune und Gelerntes. Wie groß der
## Zuschlag ist, hängt an Bindung und Erfahrung. Wer zu hungrig ist, sagt also auch einmal nein.

## Auftrag -> {tone, on: passende Ziele}. tone: good, bad, neutral.
const KINDS := {
	"wood": {"tone": "good"}, "stone": {"tone": "good"}, "field": {"tone": "good"}, "build": {"tone": "good"}, "douse": {"tone": "good"},
	"heal": {"tone": "good"}, "cheer": {"tone": "good"}, "greet": {"tone": "good"}, "guard": {"tone": "good"}, "plant": {"tone": "good"},
	"eat": {"tone": "neutral"}, "patrol": {"tone": "neutral"}, "rest": {"tone": "neutral"}, "train": {"tone": "neutral"}, "heave": {"tone": "neutral"}, "devour": {"tone": "bad"}, "feed": {"tone": "neutral"}, "show": {"tone": "good"},
	"chase": {"tone": "good"}, "hunt": {"tone": "neutral"},
	"scare": {"tone": "bad"}, "smash": {"tone": "bad"}, "tribute": {"tone": "bad"}, "attack": {"tone": "bad"},
	"cure": {"tone": "neutral"}, "lesson_work": {"tone": "good"}, "lesson_kind": {"tone": "good"}, "lesson_manners": {"tone": "neutral"}, "lesson_fear": {"tone": "bad"},
	"learn_water": {"tone": "neutral"}, "learn_nature": {"tone": "neutral"}, "learn_fire": {"tone": "neutral"}, "learn_storm": {"tone": "neutral"},
	"cast_water": {"tone": "good"}, "cast_nature": {"tone": "good"}, "cast_fire": {"tone": "bad"}, "cast_storm": {"tone": "bad"},
}
## Aufträge an einer Stätte: Wirkung des Gebäudes -> Aufträge
const AT_SITE := {
	"den": ["rest"], "feed": ["feed"], "train": ["train"], "show": ["show"], "nurture": ["cure"],
	"teach": ["lesson_work", "lesson_kind", "lesson_manners", "lesson_fear"], "spell": ["learn_water", "learn_nature", "learn_fire", "learn_storm"],
}
const MOST := 4
const PATIENCE := 40                    ## so viele Sekunden wartet ein Auftrag, bis das Tier sich erklärt
const AREA := 38.0

var life: OmgModule


func _init(owner: OmgModule) -> void:
	life = owner


## Aufträge, die zu einem Ziel unter der Hand passen; `c` ergänzt, was dieses Tier zaubern kann.
func choices(t: Dictionary, c: OmgCreature = null) -> Array[String]:
	var out: Array[String] = []
	var town := Omg.mod("settlement")
	match t.get("type", ""):
		"plant":
			var p: Dictionary = Omg.mod("flora").props(t.id)
			for e in [["wood", "wood"], ["stone", "stone"], ["food", "eat"]]:
				if p.has(e[0]):
					out.append(e[1])
			if c != null and not life.heavy(c, t.at, 0.0, t.id).is_empty():
				out.append("heave")
		"person":
			out.assign(["greet", "heal", "scare", "attack"])
			# Menschen frisst nur, wer grausam geworden ist.
			if c != null and OmgDiet.side(c.mind.moral) == "bad":
				out.append("devour")
		"building":
			var b: Object = Omg.mod("structures").list.get(t.id)
			if b == null:
				return out
			if b.fire > 0.02:
				out.append("douse")
			if town != null and town._projects.has(t.id):
				out.append("build")
			if town != null and town.town(b.town).get("store", 0) == t.id and town.town(b.town).god != 0:
				out.append("tribute")
			var works := Omg.mod("works")
			if works != null:
				for what: String in works.stages.offers(b.kind, build_grade(t.id)):
					out.append_array(AT_SITE.get(what, []))
			out.append_array(["cheer", "guard", "smash"])
		"creature":
			out.append("rest")
		"beast":
			var b: Dictionary = Omg.mod("wild").beasts.get(t.id, {}) if Omg.mod("wild") != null else {}
			if not b.is_empty():
				out.append("chase" if b.wolf else "hunt")
			return out
		"find":
			var f: Dictionary = Omg.mod("finds").list.get(t.id, {}) if Omg.mod("finds") != null else {}
			if f.get("kind", "") == "bandits" and f.used == "":
				out.append("chase")
			out.append("guard")
		"ground", "field":
			if town != null and town.fields.any(func(f: Dictionary) -> bool: return f.at.distance_to(t.at) < 14.0):
				out.append("field")
			else:
				out.append("plant")
			out.append_array(["patrol", "guard"])
	if t.has("at") and not "chase" in out and t.get("type", "") != "creature" and _quarry(-1, t.at, 18.0) != 0:
		out.push_front("chase")
	if c != null and t.get("type", "") in ["person", "building", "ground", "field", "find"]:
		for e: String in OmgMagic.ELEMENTS:
			if life.magic.able(c, e):
				out.append("cast_" + e)
	return out


static func build_grade(id: int) -> int:
	return Omg.mod("structures").grade(id)


func give(c: OmgCreature, kind: String, ref: int, at: Vector3, again: bool) -> bool:
	if not KINDS.has(kind):
		return false
	if c.spent > 0.0:
		_refuse(c, kind, "spent")
		return false
	while c.orders.size() >= MOST:
		c.orders.pop_front()
	# An der Hand geführt, wird es für einen Auftrag losgelassen; am Pflock bleibt es.
	if not c.lead.is_empty() and not c.lead.tied:
		life.leash.off(c)
	if kind == "chase":
		ref = _quarry(ref, at, 60.0)
	c.orders.append({"kind": kind, "ref": ref, "at": at, "again": again or kind in ["guard", "patrol"], "wait": 0, "n": 0})
	# Es horcht auf: Ein begonnenes Vorhaben ohne Not wird neu bedacht.
	if c.phase == "go" and not c.goal.has("order"):
		life._end(c)
		c.pause = 0.5
	return true


## Wen es zu vertreiben gilt: die Nummer eines Lagers, ein Wolfsrudel als negative Zahl, sonst 0.
func _quarry(ref: int, at: Vector3, r: float) -> int:
	var finds := Omg.mod("finds")
	var wild := Omg.mod("wild")
	if finds != null and finds.list.has(ref):
		return ref
	if wild != null and wild.beasts.has(ref):
		return -int(wild.beasts[ref].herd)
	var gang: int = finds.hunted(at, r) if finds != null else 0
	return gang if gang > 0 or wild == null else -wild.wolves(at, r)


## Zuschlag, mit dem ein Auftrag in die Abwägung geht.
func pull(c: OmgCreature, act: String, kind: String) -> float:
	return 0.34 + 0.10 * OmgKin.frail(c) + c.mind.mood.bond * 0.75 + c.mind.value(act, kind) * 0.2 - c.mind.mood.anger * 0.5 - c.mind.mood.fear * 0.3


## Möglichkeiten aus den offenen Aufträgen. Erledigtes und Unmögliches fällt heraus.
func options(c: OmgCreature) -> Array:
	var out: Array = []
	for o in c.orders.duplicate():
		var a := _aim(c, o)
		if a.is_empty():
			c.orders.erase(o)
			continue
		var e := {"act": a[0], "kind": a[1], "pos": a[2], "ref": a[3], "dist": minf(c.pos.distance_to(a[2]), 90.0), "bonus": pull(c, a[0], a[1]), "order": o.kind}
		if o.kind == "heave":
			e.base = o.at
		out.append(e)
	return out


## Übersetzt einen Auftrag in [Tat, Zielart, Ort, Verweis] und sucht im Umkreis das nächste passende Ziel.
func _aim(c: OmgCreature, o: Dictionary) -> Array:
	var flora := Omg.mod("flora")
	var build := Omg.mod("structures")
	var town := Omg.mod("settlement")
	var at: Vector3 = o.at
	match o.kind:
		"wood", "stone", "eat":
			var what: String = "food" if o.kind == "eat" else o.kind
			var act: String = {"wood": "bring_wood", "stone": "bring_stone", "eat": "eat_bush"}[o.kind]
			var id: int = o.ref
			if id < 0 or id >= flora.alive.size() or not flora.alive[id] or not flora.props(id).has(what):
				id = -1
				var low := 1e9
				for n in flora.around(at, AREA, what):
					if o.kind == "stone" and flora.props(n).get("stone", 0) > 12:
						continue
					var d: float = flora.pos[n].distance_squared_to(at)
					if d < low:
						low = d
						id = n
			return [act, "bush" if o.kind == "eat" else "tree", (flora.xform(id) as Transform3D).origin, id] if id >= 0 else []
		"field": return ["help_field", "field", at, 0]
		"build": return ["build", "house", build.list[o.ref].at.origin, o.ref] if build.list.has(o.ref) and town._projects.has(o.ref) else []
		"douse": return ["douse", "house", build.list[o.ref].at.origin, o.ref] if build.list.has(o.ref) and build.list[o.ref].fire > 0.02 else []
		"smash": return ["smash", "house", build.list[o.ref].at.origin, o.ref] if build.list.has(o.ref) and build.whole(o.ref) > 0.15 else []
		"cheer": return ["dance", "square", town.town_at(at).center + Vector3(4, 0, 12), 0] if not town.town_at(at).is_empty() else []
		"tribute": return ["tribute", "house", build.list[o.ref].at.origin, o.ref] if build.list.has(o.ref) and town.town(build.list[o.ref].town).get("god", 0) != 0 else []
		"heave":
			# Zuerst genau dieses Stück, danach was in der Nähe liegt.
			var w: Dictionary = life.heavy(c, at, AREA, o.ref) if o.get("n", 0) == 0 and o.ref >= 0 else {}
			if w.is_empty():
				w = life.heavy(c, at, AREA)
			return ["heave", w.kind, w.pos, w.ref] if not w.is_empty() else []
		"greet", "heal", "scare", "attack", "devour":
			var p: Dictionary = town.person(o.ref)
			if p.is_empty() or o.kind == "devour" and not OmgDiet.eats(c, "eat_person"):
				return []
			return [{"greet": "greet", "heal": "comfort", "scare": "scare", "attack": "fight", "devour": "eat_person"}[o.kind], "person", p.pos, o.ref]
		"guard":
			var foe := raider(at, 55.0)
			if foe > 0:
				return ["fight", "person", town.person(foe).pos, foe]
			var gang: int = Omg.mod("finds").hunted(at, 70.0) if Omg.mod("finds") != null else 0
			if gang > 0:
				return ["chase", "gang", Omg.mod("finds").prey(gang), gang]
			var pack: int = Omg.mod("wild").wolves(at, 80.0) if Omg.mod("wild") != null else 0
			if pack > 0:
				return ["chase", "wolf", Omg.mod("wild").pack_at(pack), pack]
			return ["patrol", "place", _near(c, at, 9.0), 0]
		"hunt":
			var wild := Omg.mod("wild")
			var id: int = 0 if wild == null else (o.ref if wild.beasts.has(o.ref) else wild.game(at, 140.0))
			return ["hunt", "deer", wild.place(id), id] if id > 0 else []
		"chase" when o.ref < 0:
			var den: Vector3 = Omg.mod("wild").pack_at(-o.ref) if Omg.mod("wild") != null else Vector3.INF
			return ["chase", "wolf", den, -o.ref] if den != Vector3.INF else []
		"chase":
			var prey: Vector3 = Omg.mod("finds").prey(o.ref) if Omg.mod("finds") != null else Vector3.INF
			return ["chase", "gang", prey, o.ref] if prey != Vector3.INF else []
		"patrol": return ["patrol", "place", _near(c, at, 22.0), 0]
		"plant": return ["plant", "place", _near(c, at, 9.0), 0]
		"rest" when build.list.has(o.ref) and build.list[o.ref].kind == "den": return ["sleep", "den", build.list[o.ref].at.origin, o.ref]
		"cast_water", "cast_nature", "cast_fire", "cast_storm": return ["spell_" + o.kind.trim_prefix("cast_"), "place", at, 0]
		"rest": return ["sleep" if c.mind.need.fatigue > 0.35 else "rest", "self", c.pos, 0]
	# Alles Übrige geschieht an einer Stätte.
	if build.list.has(o.ref) and build.whole(o.ref) > 0.4:
		for s in life.PLACES:
			if o.kind in AT_SITE.get(s[0], []) and s[0] in Omg.mod("works").stages.offers(build.list[o.ref].kind, build.grade(o.ref)):
				return [s[1], s[2], build.list[o.ref].at * Vector3(0, 0, 5.0 if s[1] == "practice" and build.list[o.ref].kind != "spellyard" else s[3]), o.ref]
	return []


func _near(c: OmgCreature, at: Vector3, r: float) -> Vector3:
	var a := c.mind.rng.f() * TAU
	var d := c.mind.rng.f() * r
	var ground := Omg.mod("terrain")
	var p: Vector3 = ground.on(at.x + cos(a) * d, at.z + sin(a) * d)
	return at if ground.is_wet(p.x, p.z) or not ground.inside(p.x, p.z) else p


## Nächster Angreifer eines laufenden Überfalls.
func raider(at: Vector3, reach: float) -> int:
	var f := Omg.mod("faith")
	if f == null or f.foe.get("raid", {}).is_empty():
		return 0
	var town := Omg.mod("settlement")
	var best := 0
	for id in town.people.ids():
		var i: PackedInt32Array = town.people.info_i(id)
		if i[10] == f.foe.raid.from and i[3] == 8:
			var x: PackedFloat32Array = town.people.info_f(id)
			var d := Vector2(x[0] - at.x, x[2] - at.z).length()
			if d < reach:
				reach = d
				best = id
	return best


## Eine Tat aus einem Auftrag ist geglückt.
func finished(c: OmgCreature) -> void:
	if not c.goal.has("order"):
		return
	for o in c.orders:
		if o.kind == c.goal.order:
			o.wait = 0
			o.n += 1
			if not o.again:
				c.orders.erase(o)
			c.mind.feel("joy", 0.05)
			Omg.events.send("order_done", {"id": c.id, "kind": o.kind, "tone": KINDS[o.kind].tone})
			return


func _refuse(c: OmgCreature, kind: String, why: String) -> void:
	Omg.events.send("order_refused", {"id": c.id, "kind": kind, "why": why})
	Omg.events.send("notice", {"key": "life.refused", "args": {"name": c.name, "what": Omg.loc.text("life.order." + kind), "why": Omg.loc.text("life.why." + why)}, "tone": ""})


## Einmal je Sekunde: Bleibt ein Auftrag liegen, sagt das Tier, was ihm gerade wichtiger ist.
func tick(c: OmgCreature) -> void:
	for o in c.orders:
		if c.goal.get("order", "") == o.kind and c.phase != "think":
			o.wait = 0
			continue
		o.wait += 1
		# Wer schmollt, sagt es gleich. Sonst wartet ein Auftrag erst eine Weile.
		if o.wait == (6 if c.soul.sulk > 0.0 else PATIENCE):
			var why := "need.fatigue" if c.act == "sleep" else "learned"
			if c.act != "sleep" and c.mind.last.size() > 0 and c.mind.last[0].has("why") and c.mind.last[0].why.size() > 0:
				var w: Array = c.mind.last[0].why.duplicate()
				w.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
				why = w[0][0]
				# Steht dem Auftrag selbst etwas im Weg, ist das der ehrlichere Grund.
				for e in c.mind.last:
					if e.get("order", "") == o.kind:
						for r: Array in e.get("soul", []):
							if float(r[1]) < -0.2:
								why = r[0]
								if r[0] in ["stubborn", "yuck", "shy"]:
									life.soul.reveal(c, r[0])
			if not c.lead.is_empty() and Vector2(o.at.x - c.lead.at.x, o.at.z - c.lead.at.z).length() > life.leash.room(c):
				why = "leash"
			o.wait = -60
			_refuse(c, o.kind, why)
			return
