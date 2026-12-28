class_name OmgStages
extends RefCounted
## Ausbaustufen der Kreaturengebäude: was jede Stufe kann, was sie braucht, und wie sie bestellt wird.
##
## `works.json` beschreibt unter `stages` je Stufe Arbeit, Bedarf und Zuschläge; `brings` nennt neue Wirkungen.
## `stages.json` nennt die Teile und ihre Plätze. Gebaut wird im Tragwerk (`OmgStructures.extend`), Stück für
## Stück von Bewohnern. Eine beschädigte Stufe ruht, die darunter wirkt weiter.

const LARDER := 60.0                    ## so viel fasst die Vorratskammer eines Versorgungshofs
const LEAN := 0.3                       ## ab dieser Gesinnung wandelt sich die Gestalt

var works: OmgModule
var _facts: Dictionary = {}             ## Bau -> Angaben je Stufe
var _offers: Dictionary = {}            ## Bau -> Wirkungen je Stufe


func _init(owner: OmgModule) -> void:
	works = owner


## Alle Angaben eines Baus, wie sie auf dieser Stufe gelten: Zuschläge addiert, der Rest überschrieben.
func facts(kind: String, grade: int) -> Dictionary:
	if not works.info.has(kind):
		return Omg.mod("structures").info[kind]
	if not _facts.has(kind):
		var all: Array = [works.info[kind]]
		for s: Dictionary in works.info[kind].get("stages", []):
			var next: Dictionary = all[-1].duplicate(true)
			for k: String in s:
				if k == "gifts":
					for g: String in s.gifts:
						if not next.has("gifts"):
							next.gifts = {}
						next.gifts[g] = float(next.gifts.get(g, 0.0)) + float(s.gifts[g])
				elif not k in ["work", "needs", "brings"]:
					next[k] = s[k]
			all.append(next)
		_facts[kind] = all
	return _facts[kind][clampi(grade, 1, _facts[kind].size()) - 1]


## Wirkungen eines Baus auf dieser Stufe, die eigene zuerst.
func offers(kind: String, grade: int) -> Array:
	if grade < 1 or not works.info.has(kind):
		return []
	if not _offers.has(kind):
		var all: Array = [[works.info[kind].does] if works.info[kind].has("does") else []]
		for s: Dictionary in works.info[kind].get("stages", []):
			all.append(all[-1] + s.get("brings", []))
		_offers[kind] = all
	return _offers[kind][mini(grade, _offers[kind].size()) - 1]


## Vergisst Berechnetes, etwa wenn ein Mod einen Bau ändert.
func forget(kind: String) -> void:
	_facts.erase(kind)
	_offers.erase(kind)


# ---------------------------------------------------------------- Ausbau

## Nächste Stufe oder 0, wenn es keine gibt oder gerade gebaut wird.
func next(id: int) -> int:
	var b: Object = works._build.list.get(id)
	if b == null or not b.done or b.town < 0 or b.level >= works._build.stages(b.kind):
		return 0
	return b.level + 1


## Kosten aus dem Lager: [Nahrung, Holz, Stein].
func cost(kind: String, level: int) -> Array:
	var work: float = works.info[kind].stages[level - 2].work
	return [0.0, work * works.PRICE, work * works.PRICE * 0.5]


## Warum der Ausbau noch nicht geht: [Textschlüssel, Angaben] oder [].
func missing(id: int) -> Array:
	var b: Object = works._build.list.get(id)
	var to := next(id)
	if to == 0:
		return ["works.grow.done", {}]
	var lack: Array = works.lacks(works.info[b.kind].stages[to - 2].get("needs", {}), b.town)
	if not lack.is_empty():
		return lack
	var have: PackedFloat32Array = works._town.people.stock(b.town)
	var price := cost(b.kind, to)
	for i in 3:
		if have[i] < price[i]:
			return ["works.grow.poor", {"n": ceili(price[i]), "what": OmgLoc.t("hud.res.%d" % i)}]
	return [] if _room(b, to) else ["works.grow.room", {}]


## Steht dort, wo Neues hinkommt, schon etwas anderes, oder ist es nass?
func _room(b: Object, level: int) -> bool:
	for p: Dictionary in works._build.stage(b.kind, b.style, level):
		var at: Vector3 = b.at * p.p
		if works._ground.is_wet(at.x, at.z):
			return false
		for id: int in works._build.near(at, 0.0):
			var o: Object = works._build.list[id]
			if id != b.id and o.kind != "bridge" and Vector2(o.at.origin.x - at.x, o.at.origin.z - at.z).length() < o.radius * 0.7:
				return false
	return true


func grow(id: int) -> bool:
	var lack := missing(id)
	if not lack.is_empty():
		Omg.events.send("notice", {"key": lack[0], "args": lack[1], "tone": "bad"})
		return false
	var b: Object = works._build.list[id]
	works._build.extend(id)
	for p: Dictionary in works._build.stage(b.kind, b.style, b.level):
		var at: Vector3 = b.at * p.p
		for f in Omg.mod("flora").around(at, 2.2):
			Omg.mod("flora").take(f)
	works._town._on_building(id)
	Omg.events.send("work_grow", {"id": id, "level": b.level, "pos": b.at.origin})
	return true


## Sofort fertig ausbauen; für Werkzeuge und Prüfungen.
func finish(id: int, level: int) -> void:
	var build: OmgModule = works._build
	while build.list.has(id) and build.list[id].level < mini(level, build.stages(build.list[id].kind)):
		if not build.list[id].done:
			build.build_to(id, 1.0)
		build.extend(id)
		build.build_to(id, 1.0)


## Haben die Bewohner Material übrig, bauen sie die Häuser der Kreatur von selbst aus.
func wish(t: Dictionary) -> bool:
	if Omg.mod("life") == null or Omg.mod("life").list.is_empty():
		return false
	var have: PackedFloat32Array = works._town.people.stock(t.id)
	for id: int in works._build.list:
		var b: Object = works._build.list[id]
		if b.town != t.id or not works.info.has(b.kind) or not works.info[b.kind].has("stages"):
			continue
		var to := next(id)
		if to == 0:
			continue
		var price := cost(b.kind, to)
		if have[1] < price[1] * 2.5 + 20.0 + works._town.firewood(t.id) or have[2] < price[2] * 2.5 + 10.0 or not missing(id).is_empty():
			continue
		if grow(id):
			if t.god == 0:
				Omg.events.send("notice", {"key": "works.grow.wish", "args": {"kind": OmgLoc.t("structures.kind." + b.kind), "town": t.name}, "tone": "good"})
			return true
	return false


## Gestalt nach Gesinnung: Eigene Dörfer folgen ihrem Gott, die des Rivalen sind immer finster.
func lean(b: Object) -> int:
	var god: int = works._town.town(b.town).get("god", -1)
	if god != 0:
		return 2 if god == 1 else 0
	var side: float = Omg.mod("alignment").lean() if Omg.mod("alignment") != null else 0.0
	return 1 if side > LEAN else (2 if side < -LEAN else 0)


# ---------------------------------------------------------------- Wirkungen, alle zehn Sekunden

## Besuch: Wer hier liegt oder spielt, bekommt Gesellschaft, und aus Neugier wird Freundschaft.
func visit(b: Object) -> void:
	var life := Omg.mod("life")
	if life == null:
		return
	for c: OmgCreature in life.list.values():
		if c.pos.distance_to(b.at.origin) > 16.0 or c.mind.mood.anger > 0.5:
			continue
		var who: int = works._town.people.pick(b.at.origin.x, b.at.origin.z, 16.0)
		if who > 0:
			c.mind.need.lonely = maxf(c.mind.need.lonely - 0.12, 0.0)
			life.soul.like(c, "p", who, 0.05)


## Vorrat: Was das Dorf übrig hat, wandert in die Kammer und füttert das Tier in mageren Zeiten.
func fill(b: Object) -> void:
	var have: float = works._town.people.stock(b.town)[0]
	var got: float = works.larder.get(b.id, 0.0)
	if got < LARDER and have > works._town.people.summary(b.town)[0] * 4.0:
		works._town.people.add_stock(b.town, 0, -5.0)
		works.larder[b.id] = minf(got + 5.0, LARDER)


## Ruhe: Stress und alte Kränkungen verfliegen im Garten hinter dem Bad.
func quiet(b: Object) -> void:
	var life := Omg.mod("life")
	if life == null:
		return
	for c: OmgCreature in life.list.values():
		if c.pos.distance_to(b.at.origin) < 14.0:
			c.mind.mood.stress = maxf(c.mind.mood.stress - 0.12, 0.0)
			c.soul.sulk = maxf(c.soul.sulk - 25.0, 0.0)


## Kinderstube: Junge schauen sich ab, was ihre Eltern gern tun, auch wenn die gerade woanders sind.
func nursery(b: Object) -> void:
	var life := Omg.mod("life")
	if life == null:
		return
	for c: OmgCreature in life.list.values():
		if c.age >= life.ADULT or c.pos.distance_to(b.at.origin) > 40.0:
			continue
		for p: int in [c.mother, c.father]:
			if life.list.has(p) and not life.list[p].mind.recent.is_empty():
				c.mind.watch(life.list[p].mind.recent[-1][1])
