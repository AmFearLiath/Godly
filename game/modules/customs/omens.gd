class_name OmgOmens
extends RefCounted
## Aberglaube: Das Dorf sieht etwas, deutet es und wartet, was geschieht. Trifft es ein, glaubt es beim
## nächsten Mal fester daran. Dieselbe Wolke ist für das eine Volk ein Gruß und für das andere das Ende.
##
## Ein schlechtes Zeichen macht unruhig, bis es verblasst oder der Gott dem Dorf etwas Gutes tut.

const SOURCES := ["fog", "storm", "rainbow", "sun", "howl", "wedding", "lightning"]
const LAST := 2400                      ## Takte, die ein Zeichen in der Luft liegt
const REST := 6000                      ## Takte bis zum nächsten
const FIRST := 0.4                      ## so fest glaubt ein Dorf anfangs an jedes Zeichen
const NEAR := 170.0

var list: Dictionary = {}               ## Dorf -> {sign, tone, until}
var unease: Dictionary = {}             ## Dorf -> 0..1
var faith: Dictionary = {}              ## "Dorf:Zeichen" -> wie fest es daran glaubt
var _rest: Dictionary = {}              ## Dorf -> Takt, ab dem es wieder etwas sieht
var _wet := false                       ## Hat es eben noch geregnet?
var _m: OmgCustoms


func _init(home: OmgCustoms) -> void:
	_m = home


func clear() -> void:
	for d in [list, unease, faith, _rest]:
		d.clear()
	_wet = false


func start() -> void:
	Omg.events.on("weather", func(e: Dictionary) -> void:
		match e.kind:
			"fog": hear("fog")
			"storm": hear("storm")
			"clear": hear("rainbow" if _wet else "sun")
		_wet = e.kind in ["rain", "storm"])
	if Omg.mod("wild") != null:
		Omg.events.on("howl", func(e: Dictionary) -> void: hear("howl", e.pos))
	Omg.events.on("wedding", func(e: Dictionary) -> void:
		var p: Dictionary = _m.town.person(e.a)
		if not p.is_empty():
			hear("wedding", _m.town.town(p.town).get("center", Vector3.INF))
			_fulfil(p.town, 1))
	# Was ein Zeichen wahr macht
	Omg.events.on("person_born", func(e: Dictionary) -> void:
		var p: Dictionary = _m.town.person(e.id)
		if not p.is_empty():
			_fulfil(p.town, 1))
	for k: String in ["raid", "wolves_near", "gang_near"]:
		if Omg.events.schemas.has(k):
			Omg.events.on(k, func(e: Dictionary) -> void: _fulfil(e.town, -1))
	if Omg.events.schemas.has("hardship"):
		Omg.events.on("hardship", func(e: Dictionary) -> void:
			if not e.over:
				_fulfil(e.town, -1))
	for k: String in ["fire", "ruin"]:
		if Omg.events.schemas.has(k):
			Omg.events.on(k, func(e: Dictionary) -> void: _fulfil(_m.town.town_at(e.pos, 110.0).get("id", -1), -1))
	Omg.events.on("deed", func(e: Dictionary) -> void:
		var t: Dictionary = _m.town.town_at(e.pos, 140.0)
		if t.is_empty() or e.seen < 3 or absf(e.valence) < 0.12 or not list.has(t.id):
			return
		if e.valence < 0.0:
			_fulfil(t.id, -1)
		elif list[t.id].tone > 0:
			_fulfil(t.id, 1)
		elif e.god == 0:
			_close(t, "calmed"))


## Etwas geschieht: Welche Dörfer halten es für ein Zeichen?
func hear(source: String, at := Vector3.INF) -> void:
	if not _m.active() or _m.town.people == null:
		return
	for t: Dictionary in _m.town.towns:
		if list.has(t.id) or _rest.get(t.id, 0) > Omg.tick or at.is_finite() and t.center.distance_to(at) > NEAR:
			continue
		var all := _m.ways(t.id, "signs")
		for s: String in all:
			if all[s].on == source and _m.rng.chance(faith.get(_key(t, s), FIRST)):
				begin(t, s, int(all[s].tone))
				break


func begin(t: Dictionary, sign: String, tone: int) -> void:
	list[t.id] = {"sign": sign, "tone": tone, "until": Omg.tick + LAST}
	_rest[t.id] = Omg.tick + REST
	_send(t, "start")
	if tone < 0:
		unease[t.id] = maxf(unease.get(t.id, 0.0), 0.3 + 0.5 * faith.get(_key(t, sign), FIRST))
		Omg.events.send("custom", {"town": t.id, "what": OmgFolks.of(t).get("charm", "knock"), "step": "start", "pos": _m.ground(t), "tone": -1})
		if t.god == 0:
			_m.remark(t, "omen_bad")
	if t.god == 0 and not sign.begins_with("owl_"):
		_m.tell(t, "customs.sign." + sign, {}, "good" if tone > 0 else "bad")


func tick(t: Dictionary) -> void:
	if unease.has(t.id):
		unease[t.id] -= 0.6 / 480.0
		if unease[t.id] <= 0.02:
			unease.erase(t.id)
	if list.has(t.id) and Omg.tick >= list[t.id].until:
		_close(t, "faded")


## Es kam wirklich so. Oder jedenfalls ungefähr.
func _fulfil(id: int, tone: int) -> void:
	if list.has(id) and list[id].tone == tone:
		_close(_m.town.town(id), "true")


func _close(t: Dictionary, how: String) -> void:
	var e: Dictionary = list[t.id]
	var key := _key(t, e.sign)
	faith[key] = clampf(faith.get(key, FIRST) + {"true": 0.2, "calmed": -0.12, "faded": -0.06}[how], 0.1, 1.0)
	_send(t, how)
	list.erase(t.id)
	match how:
		"true":
			if e.tone < 0:
				unease[t.id] = minf(unease.get(t.id, 0.0) + 0.3, 1.0)
			else:
				_m.town.people.sway(t.id, 0.01, 0.01)
		"calmed":
			unease.erase(t.id)
			_m.town.people.sway(t.id, 0.03, 0.03)
	if t.god == 0 and how != "faded":
		_m.tell(t, "customs.omen.%s.%s" % [how, "good" if e.tone > 0 else "bad"], {}, "bad" if how == "true" and e.tone < 0 else "good")


func _send(t: Dictionary, step: String) -> void:
	Omg.events.send("omen", {"town": t.id, "sign": list[t.id].sign, "step": step, "pos": _m.ground(t), "tone": list[t.id].tone})


func _key(t: Dictionary, sign: String) -> String:
	return "%d:%s" % [t.id, sign]


func mood(id: int) -> float:
	return (0.03 if list.has(id) and list[id].tone > 0 else 0.0) - 0.06 * unease.get(id, 0.0)


func about(id: int) -> Array[String]:
	var out: Array[String] = []
	if list.has(id):
		out.append(OmgLoc.t("customs.omen.%s" % ("good" if list[id].tone > 0 else "bad"), {"sign": OmgLoc.t("customs.sign.%s.name" % list[id].sign)}))
	return out


func save() -> Dictionary:
	return {"list": list.duplicate(true), "unease": unease.duplicate(), "faith": faith.duplicate(), "rest": _rest.duplicate(), "wet": _wet}


func load(s: Dictionary) -> void:
	list = s.get("list", {}).duplicate(true)
	unease = s.get("unease", {}).duplicate()
	faith = s.get("faith", {}).duplicate()
	_rest = s.get("rest", {}).duplicate()
	_wet = s.get("wet", false)
