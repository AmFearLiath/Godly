class_name OmgWorks
extends OmgModule
## Göttliche Stätten, Werkstätten und Bauten der Kreatur.
##
## Der Katalog works.json beschreibt jedes Gebäude: Bauform, Beiwerk, Aufgabe der Bewohner,
## Bedarf und Wirkung. Laufend wirken Zuschläge (`gifts`) je Dorf, die in die Bewohnersimulation
## gehen. Besondere Wirkungen (`does`) stehen hier als Funktionen `_do_<name>`. Mods ergänzen
## eigene Bauten mit `define`.

const GIFTS := ["food", "wood", "stone", "craft", "build", "pray", "cheer", "heal", "calm", "learn", "social", "warm"]
const GROUPS := ["faith", "craft", "life", "guard", "beast"]
const BODY := 400000
const PRICE := 0.5                      ## Holz je Arbeitseinheit, siehe Simulation

var info: Dictionary = {}
var order: Array = []
var busy: Dictionary = {}               ## Gebäude -> geglättete Besetzung 0..1
var rest: Dictionary = {}               ## Gebäude -> Takt, ab dem es wieder benutzbar ist
var gifts: Dictionary = {}              ## Dorf -> Zuschläge
var power := {"gain": 1.0, "cost": 1.0, "limit": 0.0}
var guard: Dictionary = {}              ## Dorf -> Schutz 0..0.8
var bouts: Dictionary = {}              ## Arena -> ausstehender Wettkampf, siehe OmgContest
var fame: Array = []                    ## Siege für die Ruhmeshalle, die neuesten zuletzt
var larder: Dictionary = {}             ## Versorgungshof -> Vorrat
var stages := OmgStages.new(self)
var contest := OmgContest.new(self)
var cheer: Dictionary = {}              ## Dorf -> [Takt bis, Stimmung] nach einem Fest
var _spots: Dictionary = {}             ## Wirkung -> [Gebäude]
var _rng := OmgRng.new()
var _build: OmgModule
var _town: OmgModule
var _ground: OmgModule
var fishers: OmgFishers                  ## Angelplätze und Laune der Fische
var _turning: Array = []                ## [Gebäude, Teil, Grundlage] für sich drehende Teile


func setup() -> void:
	_learn()
	use_content("works", func(_d: Dictionary) -> void: _learn(), false)
	use_content("stages", func(_d: Dictionary) -> void: _learn(), false)
	Omg.events.define("work_used", {"id": TYPE_INT, "use": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("work_grow", {"id": TYPE_INT, "level": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("contest", {"id": TYPE_INT, "who": TYPE_INT, "game": TYPE_STRING, "won": TYPE_BOOL, "grand": TYPE_BOOL, "pos": TYPE_VECTOR3})
	Omg.tools.add_command("stage", "works.command", func(a: Array) -> String:
		var n := clampi(int(a[0]) if a.size() > 0 else 3, 1, 3)
		var out: Array[String] = []
		for k: String in info:
			if not info[k].has("stages") or a.size() > 1 and a[1] != k:
				continue
			var id := 0
			for i: int in _build.list:
				if _build.list[i].kind == k and _build.list[i].town == 0:
					id = i
			if id == 0:
				id = place(k, _town.town(0))
			stages.finish(id, n)
			out.append("%s %d" % [k, _build.grade(id)])
		return ", ".join(out))
	Omg.events.define("feast", {"town": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("pilgrims", {"town": TYPE_INT, "from": TYPE_INT})


## Katalog und Aufstellungen der Ausbaustufen einlesen.
func _learn() -> void:
	var data: Dictionary = Omg.content.copy("works/works")
	order = data.order
	var parts: Dictionary = Omg.content.copy("works/stages")
	for k in parts:
		if data.kinds.has(k):
			data.kinds[k].parts = parts[k]
	for k in data.kinds:
		var kind: Dictionary = data.kinds[k]
		# Solange die eigenen Modelle fehlen, steht dort Vorhandenes.
		if kind.has("until") and kind.with.any(func(e: Array) -> bool: return not str(e[0]).begins_with("@") and not ResourceLoader.exists("res://assets/models/decor/%s.glb" % e[0])):
			kind.with = kind.until
		define(k, kind)


## Nimmt ein Gebäude in den Baukasten auf; auch für Mods.
func define(kind: String, about: Dictionary) -> void:
	info[kind] = about
	stages.forget(kind)
	Omg.mod("structures").info[kind] = about
	var plans := Omg.mod("plans")
	if plans != null and not about.get("old", false):
		plans.info[kind] = {"size": maxf(maxf(about.w, about.d) + 1.0, about.get("room", 0.0)), "group": about.group}


func start() -> void:
	_build = Omg.mod("structures")
	_town = Omg.mod("settlement")
	_ground = Omg.mod("terrain")
	Omg.actions.define("work_use", func(e: Dictionary, _who: int) -> bool: return use(int(e.id), str(e.use)), {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool:
		return e.get("id") is int and e.get("use") is String and e.use in uses(e.id)})
	Omg.actions.define("work_grow", func(e: Dictionary, _who: int) -> bool: return stages.grow(int(e.id)), {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool:
		return e.get("id") is int and _build.list.has(e.id) and _town.town(_build.list[e.id].town).get("god", -1) == 0})
	Omg.events.on("creature_act", func(e: Dictionary) -> void:
		if e.act == "show" and not bouts.is_empty():
			var c: OmgCreature = Omg.mod("life").list.get(int(e.id))
			if c != null and bouts.has(int(c.goal.get("ref", 0))):
				contest.perform(c, int(c.goal.ref)))
	Omg.events.on("raid", _on_raid)
	Omg.events.on("raid_over", func(_e: Dictionary) -> void: _town.people.set_target(0, 0))


func world_begin(p: Dictionary) -> void:
	_rng = OmgRng.new(int(p.seed) + 907)
	for d in [busy, rest, gifts, guard, cheer, _spots, bouts, larder]:
		d.clear()
	fame.clear()
	power = {"gain": 1.0, "cost": 1.0, "limit": 0.0}
	_turning.clear()
	fishers = OmgFishers.new(_town, _build, _ground)


func world_ready() -> void:
	_count()
	fishers.tick(_spots.get("fish", []), 0)


# ---------------------------------------------------------------- Bedarf und Preis

## Was einem Dorf für ein Gebäude noch fehlt: [Textschlüssel, Angaben] oder [].
func missing(kind: String, town: int) -> Array:
	return lacks(info[kind].get("needs", {}) if info.has(kind) else {}, town)


func lacks(n: Dictionary, town: int) -> Array:
	if n.has("people") and _town.people.summary(town)[0] < n.people:
		return ["works.need.people", {"n": int(n.people)}]
	for k in n.get("has", []):
		if not has(town, k):
			return ["works.need.has", {"kind": OmgLoc.t("structures.kind." + k)}]
	if n.has("folk") and not n.folk in (Omg.mod("customs").folks(town) if Omg.mod("customs") != null else [_town.town(town).get("folk", "vale")]):
		return ["works.need.folk", {"folk": OmgLoc.t("settlement.folk." + n.folk)}]
	if n.has("towns") and _town.towns.filter(func(t: Dictionary) -> bool: return t.god == 0).size() < n.towns:
		return ["works.need.towns", {"n": int(n.towns)}]
	return []


func has(town: int, kind: String, any := false) -> bool:
	for id in _build.list:
		var b: Object = _build.list[id]
		if b.town == town and b.kind == kind and (any or b.done or b.used > 0):
			return true
	return false


## Liegt der Steg eines Hafens im Wasser?
func at_shore(at: Vector3, yaw: float) -> bool:
	var out := at + Vector3(sin(yaw), 0, cos(yaw)) * 11.0
	return _ground.is_wet(out.x, out.z) and not _ground.is_wet(at.x, at.z)


## Reicht eine Stätte des Spielers bis hierher? Monumente tragen den Einfluss weit hinaus.
func reaches(at: Vector3) -> int:
	for id in _spots.get("reach", []):
		var b: Object = _build.list.get(id)
		if b != null and _town.town(b.town).get("god", -1) == 0 and b.at.origin.distance_to(at) < 150.0:
			return b.town
	return -1


# ---------------------------------------------------------------- Laufende Wirkung

func sim_tick(_dt: float) -> void:
	if Omg.tick % 10 != 6 or _town.people == null:
		return
	_count()
	var beat: int = Omg.tick / 10
	fishers.tick(_spots.get("fish", []), beat)
	for id in _build.list.keys():
		var b: Object = _build.list.get(id)
		# Jedes Gebäude wirkt alle zehn Sekunden, versetzt nach seiner Nummer.
		if b == null or b.town < 0 or (beat + id) % 10 != 0 or not info.has(b.kind) or _build.sound(id) <= 0.5:
			continue
		for what: String in stages.offers(b.kind, _build.grade(id)):
			if has_method("_do_" + what):
				call("_do_" + what, b, _town.town(b.town))
		if info[b.kind].group == "beast":
			_build.dress(id, stages.lean(b))
	contest.tick()
	for t in _town.towns:
		# Jedes Dorf in einer anderen Sekunde: Die Platzsuche ist der längste Schritt hier.
		if (beat + int(t.id) * 5) % 24 == 11:
			_wish(t)


## Zählt zusammen, was die Gebäude jedes Dorfs beitragen.
func _count() -> void:
	var now: Dictionary = {}
	var seen: Dictionary = {}
	_spots.clear()
	guard.clear()
	power = {"gain": 1.0, "cost": 1.0, "limit": 0.0}
	for id in _build.list:
		var b: Object = _build.list[id]
		if b.town < 0 or not info.has(b.kind):
			continue
		var grade: int = _build.grade(id)
		if grade == 0:
			continue
		var k: Dictionary = stages.facts(b.kind, grade)
		var good := smoothstep(0.35, 0.8, _build.sound(id))
		if good <= 0.0:
			continue
		if k.has("staff"):
			busy[id] = lerpf(busy.get(id, 0.5), minf(float(_town.people.site_use(id)) / k.staff, 1.0), 0.02)
			good *= 0.4 + 0.6 * busy[id]
		# Das zweite Haus gleicher Art bringt nur noch die Hälfte, das dritte ein Viertel.
		var key := "%d:%s" % [b.town, b.kind]
		good *= pow(0.75 if k.get("many", false) else 0.5, seen.get(key, 0))
		seen[key] = seen.get(key, 0) + 1
		if not now.has(b.town):
			now[b.town] = PackedFloat32Array()
			now[b.town].resize(GIFTS.size())
		for g in k.get("gifts", {}):
			now[b.town][GIFTS.find(g)] += float(k.gifts[g]) * good
		if k.has("guard"):
			guard[b.town] = minf(guard.get(b.town, 0.0) + k.guard * good, 0.8)
		for what: String in stages.offers(b.kind, grade):
			if not _spots.has(what):
				_spots[what] = []
			_spots[what].append(id)
		if _town.town(b.town).get("god", -1) == 0:
			if k.has("gain") and (k.does != "stars" or _night() > 0.5):
				power.gain += k.gain * good
			if k.has("cheap"):
				power.cost -= k.cheap * good
			if k.has("vessel"):
				power.limit += k.vessel * good
	for t in _town.towns:
		t.govern = 0
		for id in _spots.get("govern", []):
			if _build.list[id].town == t.id:
				t.govern = maxi(t.govern, int(info[_build.list[id].kind].govern))
		if not now.has(t.id):
			now[t.id] = PackedFloat32Array()
			now[t.id].resize(GIFTS.size())
		if cheer.has(t.id):
			if cheer[t.id][0] < Omg.tick:
				cheer.erase(t.id)
			else:
				now[t.id][6] += cheer[t.id][1]
		if Omg.mod("customs") != null:
			now[t.id][6] += snappedf(Omg.mod("customs").mood(t.id), 0.002)
		if Omg.mod("mishaps") != null:
			now[t.id][6] += Omg.mod("mishaps").mood(t.id)
		if Omg.mod("wild") != null:
			now[t.id][11] = Omg.mod("wild").hunters.warm(t.id)
		if gifts.get(t.id) != now[t.id]:
			gifts[t.id] = now[t.id]
			_town.people.set_gifts(t.id, now[t.id])


func _night() -> float:
	var sky := Omg.mod("sky")
	return sky.night if sky != null else 0.0


## Alle fertigen Stätten einer Wirkung.
func all(what: String) -> Array:
	return _spots.get(what, [])


## Nächste fertige Stätte einer Art im Umkreis oder null.
func spot(what: String, at: Vector3, reach: float) -> Object:
	var best: Object = null
	for id in _spots.get(what, []):
		var b: Object = _build.list.get(id)
		if b != null and b.at.origin.distance_to(at) < reach:
			reach = b.at.origin.distance_to(at)
			best = b
	return best


## Stufe der nächsten Stätte dieser Wirkung im Umkreis, 0 wenn keine da ist.
func grade(what: String, at: Vector3, reach: float) -> int:
	var b := spot(what, at, reach)
	return _build.grade(b.id) if b != null else 0


## Wunder in der Nähe einer Wunderstätte sind billiger und reichen weiter.
func boost(at: Vector3) -> bool:
	var b := spot("boost", at, 70.0)
	return b != null and _town.town(b.town).get("god", -1) == 0


# ---------------------------------------------------------------- Besondere Wirkungen, alle zehn Sekunden

## Freiwillige Gaben, solange genug im Lager liegt.
func _do_offer(_b: Object, t: Dictionary) -> void:
	var miracles := Omg.mod("miracles")
	if t.god != 0 or miracles == null or _town.people.stock(t.id)[0] < _town.people.summary(t.id)[0] * 5.0:
		return
	_town.people.add_stock(t.id, 0, -3.0)
	miracles.add_power(1.5)


func _do_heal(b: Object, _t: Dictionary) -> void:
	_town.people.heal(b.at.origin.x, b.at.origin.z, 28.0, 0.25)
	_build.douse(b.at.origin, 28.0)
	_mend(b.at.origin, 45.0, 0.12)


## Das Heilbad der Kreatur dampft bis in die Nachbarschaft.
func _do_nurture(b: Object, _t: Dictionary) -> void:
	_mend(b.at.origin, 40.0, 0.05)


func _do_visit(b: Object, _t: Dictionary) -> void:
	stages.visit(b)


func _do_larder(b: Object, _t: Dictionary) -> void:
	stages.fill(b)


func _do_quiet(b: Object, _t: Dictionary) -> void:
	stages.quiet(b)


func _do_nursery(b: Object, _t: Dictionary) -> void:
	stages.nursery(b)


func _do_nurse(b: Object, _t: Dictionary) -> void:
	_mend(b.at.origin, 60.0, 0.06)


func _mend(at: Vector3, r: float, amount: float) -> void:
	var life := Omg.mod("life")
	if life != null:
		for c in life.list.values():
			if c.pos.distance_to(at) < r:
				c.health = minf(c.health + amount, 1.0)


## Pilger tragen den Glauben in fremde Dörfer; ab und zu bleibt einer für immer.
func _do_pilgrims(b: Object, t: Dictionary) -> void:
	var faith := Omg.mod("faith")
	if t.god < 0:
		return
	for o in _town.towns:
		if o.id == t.id or o.god == t.god:
			continue
		if faith != null:
			faith.push(o.id, t.god, 0.012)
		if _rng.chance(0.04) and _town.people.summary(o.id)[0] > 24.0 and _room(t) > 0:
			var from: Vector3 = b.at.origin + b.at.basis.z * 7.0
			var id: int = _town.people.add(t.id, from.x, from.z, _rng.between(18.0, 34.0), _rng.below(2), _rng.below(64), OmgFolks.family(o.get("folk", "vale"), _rng.below(64)))
			_town.people.sway(t.id, 0.01, 0.01)
			Omg.events.send("pilgrims", {"town": t.id, "from": o.id})
			if t.god == 0 and id > 0:
				Omg.events.send("notice", {"key": "works.pilgrim_stays", "args": {"name": _town.person(id).name, "town": o.name}, "tone": "good"})


func _room(t: Dictionary) -> int:
	var n := 0
	for h in t.homes:
		if _build.list.has(h):
			n += int(_build.info[_build.list[h].kind].cap)
	return n - int(_town.people.summary(t.id)[0])


## Handel: Waren gegen das, woran es am meisten fehlt.
func _do_trade(b: Object, t: Dictionary) -> void:
	var have: PackedFloat32Array = _town.people.stock(t.id)
	if have[3] < 2.0:
		return
	var n: float = maxf(_town.people.summary(t.id)[0], 1.0)
	var want := 0
	var low := 1e9
	for i in 3:
		var full: float = have[i] / (n * [5.0, 1.2, 0.8][i])
		if full < low:
			low = full
			want = i
	_town.people.add_stock(t.id, 3, -2.0)
	_town.people.add_stock(t.id, want, [9.0, 6.0, 4.0][want])
	if Omg.mod("fx") != null and _rng.chance(0.3):
		Omg.mod("fx").play("place", b.at.origin, 0.4, 4.0)


## Ein Aquädukt hält Brände klein.
func _do_quench(b: Object, _t: Dictionary) -> void:
	_build.douse(b.at.origin, 60.0, 0.3)


## Das Orakel sieht, was der Rivale vorhat.
func _do_foresee(b: Object, t: Dictionary) -> void:
	var faith := Omg.mod("faith")
	if t.god != 0 or faith == null or faith.foe.is_empty() or not faith.foe.awake or rest.get(b.id, 0) > Omg.tick:
		return
	if faith.foe.anger > 0.38 and faith.foe.raid.is_empty() and faith.foe.rest < 30 and faith.parley.peace() <= 0:
		rest[b.id] = Omg.tick + 1800
		Omg.events.send("notice", {"key": "works.omen.raid", "args": {}, "tone": "bad"})
	elif not faith.foe.plan.is_empty() and faith.foe.plan.kind != "":
		rest[b.id] = Omg.tick + 900
		Omg.events.send("notice", {"key": "works.omen.plan", "args": {"town": _town.town_at(faith.foe.plan.at).name, "miracle": OmgLoc.t("miracles.kind.%s" % faith.foe.plan.kind)}, "tone": ""})


## Die Kaserne hält eine kleine Wache unter Waffen.
func _do_guard(b: Object, t: Dictionary) -> void:
	var men := int(info[b.kind].get("men", 0))
	if men == 0 or t.god != 0:
		return
	var have: int = _town.people.jobs(t.id)[8]
	if have < men:
		_town.people.draft(t.id, men - have)


## Bei einem Überfall stellt sich die Wache den Angreifern entgegen.
func _on_raid(e: Dictionary) -> void:
	if spot("guard", _town.town(e.town).center, 400.0) != null:
		var faith := Omg.mod("faith")
		if _town.people.jobs(e.town)[8] > 0:
			_town.people.set_target(e.town, int(faith.foe.raid.site))
		Omg.events.send("notice", {"key": "works.alarm", "args": {"town": _town.town(e.town).name}, "tone": "bad"})


# ---------------------------------------------------------------- Benutzen mit der Hand

const USES := {
	"offer": ["offer", "force"], "feast": ["feast"], "dance": ["dance"], "owl": ["owl"], "foresee": ["ask"], "boost": ["awe"], "show": ["show"], "tourney": ["tourney"], "fame": ["grand"],
	"genome": ["read", "egg", "bless_kind", "bless_strong", "bless_wild", "bless_magic"],
}
const LOCAL := ["read"]                 ## zeigt nur etwas an und greift nicht in die Welt ein
const BLESS := 40.0                     ## Kraft für einen Segen
const EGG := 120.0                      ## Kraft für ein Ei der Ahnen


## Was der Gott mit einem Gebäude tun kann.
func uses(id: int) -> Array:
	var b: Object = _build.list.get(id)
	if b == null or not info.has(b.kind) or _build.grade(id) == 0 or _town.town(b.town).get("god", -1) != 0:
		return []
	if info[b.kind].get("does", "") == "hunt":
		var band: Dictionary = Omg.mod("wild").hunters.bands.get(id, {}) if Omg.mod("wild") != null else {}
		return [] if band.is_empty() else ["hunt_all" if band.spare else "hunt_spare"]
	var out: Array = []
	for what: String in stages.offers(b.kind, _build.grade(id)):
		out.append_array(USES.get(what, []))
	return out


## Zeilen für die Infokarte: Ausbaustufe, was sie bringt, Vorrat und Ruhmeshalle.
func about(id: int) -> Array[String]:
	var out: Array[String] = []
	var b: Object = _build.list.get(id)
	if b != null and Omg.mod("chronicle") != null:
		out = Omg.mod("chronicle").about(id)
	if b != null and Omg.mod("customs") != null:
		out.append_array(Omg.mod("customs").about(id))
	if b != null and Omg.mod("mishaps") != null:
		out.append_array(Omg.mod("mishaps").about(id))
	if b == null or not info.has(b.kind) or not info[b.kind].has("stages"):
		return out
	var most: int = _build.stages(b.kind)
	var now: int = _build.grade(id)
	if not b.done and b.level > b.used:
		out.append(OmgLoc.t("works.stage.building", {"n": b.level, "of": most}))
	else:
		out.append(OmgLoc.t("works.stage", {"n": b.level, "of": most}))
	if now > 0:
		out.append(OmgLoc.t("works.stage.%s.%d" % [b.kind, now]))
	if now < mini(b.level, maxi(b.used, 1)):
		out.append(OmgLoc.t("works.stage.broken"))
	if b.kind == "feeder" and now >= 3:
		out.append(OmgLoc.t("works.larder", {"n": roundi(larder.get(id, 0.0))}))
	if bouts.has(id):
		out.append(OmgLoc.t("works.bout.waiting", {"name": Omg.mod("life").label(int(bouts[id].who)), "foe": contest.foe(bouts[id])}))
	if b.kind == "arena" and now >= 3:
		for e: Dictionary in fame.slice(-3):
			out.append(OmgLoc.t("works.fame.line", {"name": e.name, "foe": e.foe, "n": int(e.day)}))
	return out


## Sekunden, bis ein Gebäude wieder benutzbar ist.
func wait(id: int) -> int:
	return maxi(ceili((int(rest.get(id, 0)) - Omg.tick) * 0.1), 0)


func use(id: int, how: String) -> bool:
	if not how in uses(id):
		return false
	var b: Object = _build.list[id]
	var t: Dictionary = _town.town(b.town)
	var at: Vector3 = b.at.origin
	var no := func(key: String, args := {}) -> bool:
		Omg.events.send("notice", {"key": key, "args": args, "tone": "bad"})
		return false
	if how in LOCAL:
		return true
	if how != "ask" and not how.begins_with("bless_") and wait(id) > 0:
		return no.call("works.wait", {"n": wait(id)})
	var people: float = _town.people.summary(t.id)[0]
	var food: float = _town.people.stock(t.id)[0]
	var miracles := Omg.mod("miracles")
	var fx := Omg.mod("fx")
	match how:
		"offer", "force":
			var part := 0.6 if how == "offer" else 1.2
			if food < people * part:
				return no.call("works.no_food")
			_town.people.add_stock(t.id, 0, -people * part)
			if miracles != null:
				miracles.add_power(30.0 if how == "offer" else 75.0)
			_town.deed("offering" if how == "offer" else "sacrifice", at, 60.0, 0.15 if how == "offer" else -0.5, 0.5, 0.25 if how == "offer" else 0.6)
			rest[id] = Omg.tick + (1200 if how == "offer" else 2400)
		"hunt_all", "hunt_spare":
			Omg.mod("wild").hunters.law(id, how == "hunt_spare")
		"feast":
			if food < people * 0.8:
				return no.call("works.no_food")
			_town.people.add_stock(t.id, 0, -people * 0.8)
			cheer[t.id] = [Omg.tick + 2400, 0.22]
			_town.deed("feast", at, 80.0, 0.5, 0.35, 0.3)
			rest[id] = Omg.tick + 4800
			Omg.events.send("feast", {"town": t.id, "pos": at})
			if fx != null:
				for i in 5:
					fx.burst("magic", at + Vector3(cos(i * 1.26) * 6.0, 7.0 + i, sin(i * 1.26) * 6.0), 2.5, Color.from_hsv(i * 0.19, 0.6, 1.0))
		"dance":
			if food < people * 0.4:
				return no.call("works.no_food")
			_town.people.add_stock(t.id, 0, -people * 0.4)
			Omg.mod("customs").dance(t, at)
			rest[id] = Omg.tick + 3600
		"owl":
			Omg.mod("customs").ask(t, at)
			rest[id] = Omg.tick + 2400
		"ask":
			Omg.events.send("notice", {"key": advice(t), "args": {"town": t.name}, "tone": ""})
		"awe":
			if miracles == null or miracles.power < 40.0:
				return no.call("miracles.too_weak")
			miracles.add_power(-40.0)
			_town.deed("wonder", at, 140.0, 0.4, 1.0, 0.8)
			rest[id] = Omg.tick + 1800
			if fx != null:
				fx.burst("magic", at + Vector3.UP * 4.0, 6.0, Color(0.6, 0.8, 1.0))
		"tourney", "grand":
			var life := Omg.mod("life")
			var c: Object = life.closest(at) if life != null else null
			if c == null or c.pos.distance_to(at) > 160.0:
				return no.call("works.no_beast")
			if bouts.has(id):
				return no.call("works.bout.already")
			contest.call_(id, c, how == "grand")
			rest[id] = Omg.tick + 1800
		"show":
			var life := Omg.mod("life")
			var c: Object = life.closest(at) if life != null else null
			if c == null or c.pos.distance_to(at) > 160.0:
				return no.call("works.no_beast")
			life.orders.give(c, "show", id, at, false)
			rest[id] = Omg.tick + 600
		"egg":
			if miracles == null or miracles.power < EGG:
				return no.call("miracles.too_weak")
			if Omg.mod("life") == null or not Omg.mod("life").call_egg(at + b.at.basis.z * 3.4):
				return no.call("works.herd_full")
			miracles.add_power(-EGG)
			rest[id] = Omg.tick + 6000
			if fx != null:
				fx.burst("magic", at + b.at.basis.z * 3.4 + Vector3.UP, 3.0, Color(1.0, 0.85, 0.5))
		"bless_kind", "bless_strong", "bless_wild", "bless_magic":
			var life := Omg.mod("life")
			var which := how.trim_prefix("bless_")
			if life == null or life.blessing == which:
				return no.call("works.blessed")
			if miracles == null or miracles.power < BLESS:
				return no.call("miracles.too_weak")
			miracles.add_power(-BLESS)
			life.blessing = which
			Omg.events.send("notice", {"key": "works.blessing." + which, "args": {}, "tone": "good"})
			if fx != null:
				fx.burst("magic", at + Vector3.UP * 4.0, 3.0, Color(0.7, 0.9, 1.0))
	Omg.events.send("work_used", {"id": id, "use": how, "pos": at})
	return true


## Rat des Orakels: woran es dem Dorf gerade am meisten fehlt.
func advice(t: Dictionary) -> String:
	var s: PackedFloat32Array = _town.people.summary(t.id)
	var have: PackedFloat32Array = _town.people.stock(t.id)
	var n := maxf(s[0], 1.0)
	var bad := [
		[1.2 - have[0] / (n * 3.0), "food"], [0.9 - have[1] / (n * 0.8), "wood"], [0.8 - have[2] / (n * 0.5), "stone"],
		[s[6] / n * 3.0, "homes"], [s[4] * 1.4 - s[3] * 0.4, "fear"], [0.9 - s[5] * 1.6, "belief"], [0.95 - s[1] * 1.5, "mood"],
	]
	bad.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return "works.advice." + (bad[0][1] if bad[0][0] > 0.15 else "fine")


# ---------------------------------------------------------------- Eigene Wünsche der Bewohner

## Liegt genug im Lager, bauen die Bewohner von selbst, was ihnen fehlt. Heiligtümer überlassen sie dem Gott.
func _wish(t: Dictionary) -> void:
	if not Omg.rule("self_build", true) or _town.busy(t.id) > 0:
		return
	var have: PackedFloat32Array = _town.people.stock(t.id)
	var keep: float = _town.firewood(t.id)
	for k in order:
		var work: float = info[k].work
		if has(t.id, k, true) or not missing(k, t.id).is_empty():
			continue
		if have[1] < work * PRICE * 1.5 + 10.0 + keep or have[2] < work * PRICE * 0.75 + 5.0:
			return
		if place(k, t, false) > 0 and t.god == 0:
			Omg.events.send("notice", {"key": "works.wish", "args": {"kind": OmgLoc.t("structures.kind." + k), "town": t.name}, "tone": ""})
		return
	stages.wish(t)


## Sucht einen Bauplatz im Dorf und errichtet dort ein Gebäude; 0, wenn nichts frei ist.
func place(kind: String, t: Dictionary, done := true) -> int:
	var k: Dictionary = info[kind]
	var plot: Dictionary = _town._take_plot(t, maxf(maxf(k.w, k.d) + (2.6 if k.has("with") else 0.8), k.get("room", 0.0)), k.get("edge", false))
	if plot.is_empty():
		return 0
	return _town._raise(plot.at, plot.yaw, kind, k.get("style", t.style), t.id, done)


# ---------------------------------------------------------------- Bild: Mühlenflügel

func _process(delta: float) -> void:
	if _build == null or _build.draw == null:
		return
	if Engine.get_process_frames() % 60 == 0:
		_turning.clear()
		for id in _build.list:
			var b: Object = _build.list[id]
			if info.has(b.kind) and info[b.kind].has("spins"):
				for p in b.pieces:
					if p.type == "decor_" + str(info[b.kind].spins):
						_turning.append(p)
	var turn := Time.get_ticks_msec() * 0.0006
	for p in _turning:
		if p.draw:
			_build.draw.set_xform(p.draw, p.xf * Transform3D(Basis(Vector3.BACK, turn), Vector3.ZERO))


func save_state() -> Dictionary:
	return {"busy": busy, "rest": rest, "gifts": gifts, "guard": guard, "cheer": cheer, "power": power, "rng": _rng.state, "bouts": bouts, "fame": fame, "larder": larder}


func load_state(s: Dictionary) -> void:
	busy = s.busy
	rest = s.rest
	gifts = s.gifts
	guard = s.guard
	cheer = s.cheer
	power = s.power
	_rng.state = s.rng
	bouts = s.get("bouts", {})
	fame = s.get("fame", [])
	larder = s.get("larder", {})
	fishers.recall()
	for t in gifts:
		_town.people.set_gifts(t, gifts[t])
	_spots.clear()
	for id in _build.list:
		var b: Object = _build.list[id]
		if b.done and info.has(b.kind) and info[b.kind].has("does"):
			if not _spots.has(info[b.kind].does):
				_spots[info[b.kind].does] = []
			_spots[info[b.kind].does].append(id)
