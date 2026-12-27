class_name OmgYear
extends OmgModule
## Was die Jahreszeiten für die Dörfer bedeuten: kündigt sie an, merkt, wo gefroren oder gehungert
## wird, und lohnt Hilfe in der Not. Der Kalender steht in `sky`, Heizen und Ernten rechnet die
## Bewohnersimulation.

const BARE := 0.5                       ## darunter gilt ein Lager als leer
const RELIEF := 0.15                    ## Vorrat je Kopf, ab dem die Not vorbei ist
const STARVED := 0.8                    ## Hunger im Mittel, ab dem ein Dorf Not leidet

var frost: Dictionary = {}              ## Dorf -> Sekunden ohne Brennholz
var famine: Dictionary = {}             ## Dorf -> Sekunden ohne Nahrung
var _sky: OmgModule
var _town: OmgModule
var _was := -1                          ## zuletzt angekündigte Jahreszeit


func setup() -> void:
	Omg.events.define("season_changed", {"season": TYPE_STRING})
	Omg.events.define("hardship", {"town": TYPE_INT, "what": TYPE_STRING, "over": TYPE_BOOL})


func start() -> void:
	Omg.events.on("gift", _thank)


func world_begin(_p: Dictionary) -> void:
	_sky = Omg.mod("sky")
	_town = Omg.mod("settlement")
	frost = {}
	famine = {}
	_was = -1


func sim_tick(_dt: float) -> void:
	if Omg.tick % 10 != 7:
		return
	_turn()
	var cold: float = _sky.along(_sky.COLD)
	for t in _town.towns:
		var have: PackedFloat32Array = _town.people.stock(t.id)
		var sum: PackedFloat32Array = _town.people.summary(t.id)
		if sum[0] < 1.0:
			frost.erase(t.id)
			famine.erase(t.id)
			continue
		_watch(frost, "cold", t, cold > 0.3 and have[1] < BARE, cold < 0.2 or have[1] > sum[0] * RELIEF)
		_watch(famine, "hunger", t, have[0] < BARE and sum[2] > STARVED, have[0] > sum[0] * RELIEF)


## Eine Not beginnt, dauert an oder endet. Dazwischen liegt Abstand, damit sie nicht flackert.
func _watch(list: Dictionary, what: String, t: Dictionary, bad: bool, good: bool) -> void:
	if list.has(t.id):
		list[t.id] += 1
		if not good:
			return
		list.erase(t.id)
	elif bad:
		list[t.id] = 0
	else:
		return
	Omg.events.send("hardship", {"town": t.id, "what": what, "over": good})
	if t.god != 0:
		return
	if good:
		Omg.events.send("notice", {"key": "year.relief." + what, "args": {"town": t.name}, "tone": "good"})
	elif what == "cold" and Omg.mod("advisors") != null:
		Omg.mod("advisors").remark("bare")


func _turn() -> void:
	var now: int = _sky.quarter()
	if now == _was:
		return
	var fresh: bool = _was >= 0 and _sky.calendar_visible()
	_was = now
	if not fresh:
		return
	var kind: String = _sky.SEASONS[now]
	Omg.events.send("season_changed", {"season": kind})
	var mine: Dictionary = _town.town(0)
	if mine.is_empty():
		return
	var need := ceili(_town.firewood(0))
	var have := int(_town.people.stock(0)[1])
	Omg.events.send("notice", {"key": "year.begins." + kind, "args": {"town": mine.name, "need": need, "have": have}, "tone": ""})
	var guide := Omg.mod("advisors")
	if guide != null:
		guide.remark("bare" if now == 3 and have < need else kind)


## Wer einem Dorf in der Not hilft, den vergisst es nicht.
func _thank(e: Dictionary) -> void:
	var t: Dictionary = _town.town_at(e.pos, 140.0)
	if t.is_empty():
		return
	if e.what == "wood" and frost.has(t.id) or e.what == "food" and famine.has(t.id):
		_town.deed("rescue", e.pos, 90.0, 0.9, 0.8, 0.5)


## Hinweise in der Welt, siehe `alerts`.
func alerts() -> Array:
	var out: Array = []
	for q in [[frost, "cold", "wood"], [famine, "hunger", "food"]]:
		for id in q[0]:
			var t: Dictionary = _town.town(id)
			if not t.is_empty() and t.god == 0:
				out.append({"id": "%s:%d" % [q[1], id], "pos": _store(t), "sign": q[2], "tone": "bad", "level": 2, "text": "alerts." + q[1], "args": {"town": t.name}})
	return out


func _store(t: Dictionary) -> Vector3:
	var build := Omg.mod("structures")
	return build.list[t.store].at.origin if build != null and build.list.has(t.store) else t.center


## Zeile für die Uhr: was gerade gilt und was bald kommt.
func outlook() -> String:
	if not _sky.calendar_visible():
		return ""
	var now: int = _sky.quarter()
	return OmgLoc.t("year.outlook", {"about": OmgLoc.t("year.about." + _sky.SEASONS[now]), "next": OmgLoc.t("year." + _sky.SEASONS[(now + 1) % 4]), "days": ceili(_sky.until_next()), "need": ceili(_town.firewood(0))})


func save_state() -> Dictionary:
	return {"frost": frost, "famine": famine, "was": _was}


func load_state(s: Dictionary) -> void:
	frost = s.frost
	famine = s.famine
	_was = s.was
