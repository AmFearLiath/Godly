class_name OmgKitchen
extends RefCounted
## Der Dorfkessel: Mittags kocht jedes Dorf, was es am längsten nicht gab und wofür es die Zutaten hat.
## Abwechslung hebt die Laune, dreimal dasselbe drückt sie.
##
## Zutaten (`from`, eine genügt): eine Feldfrucht, ein fertiger Bau oder eine Jahreszeit. Ohne Angabe geht es immer.

const KEEP := 6                         ## so viele Tage merkt sich das Dorf den Speiseplan
const HUNGER := 0.4                     ## Vorrat je Kopf, unter dem der Kessel kalt bleibt

var past: Dictionary = {}               ## Dorf -> [Gericht je Tag], das heutige zuletzt; "" heißt kalt
var _day: Dictionary = {}               ## Dorf -> Tag, an dem zuletzt gekocht wurde
var _tried: Dictionary = {}             ## Dorf -> [Gerichte, die es schon gab]
var _m: OmgCustoms


func _init(home: OmgCustoms) -> void:
	_m = home


func clear() -> void:
	past.clear()
	_day.clear()
	_tried.clear()


func due(id: int) -> bool:
	return _day.get(id, 0) != _m.sky.day


## Was das Dorf heute kochen könnte.
func menu(id: int) -> Array:
	var all := _m.ways(id, "dishes")
	return all.keys().filter(func(d: String) -> bool: return all[d].get("from", []).is_empty() or all[d].from.any(func(f: String) -> bool: return _has(id, f)))


func _has(id: int, from: String) -> bool:
	if from in _m.sky.SEASONS:
		return _m.sky.SEASONS[_m.quarter()] == from
	if from in OmgFields.KINDS:
		return _m.town.fields.any(func(f: Dictionary) -> bool: return f.town == id and f.get("kind", "") == from)
	return Omg.mod("works") != null and Omg.mod("works").has(id, from)


func cook(t: Dictionary) -> void:
	_day[t.id] = _m.sky.day
	var was: Array = past.get(t.id, [])
	var dish := ""
	if _m.town.people.stock(t.id)[0] >= _m.town.people.summary(t.id)[0] * HUNGER:
		var low := KEEP + 2
		for d: String in menu(t.id):
			var ago := was.rfind(d) + 1
			if ago < low:
				low = ago
				dish = d
	past[t.id] = (was + [dish]).slice(-KEEP)
	if dish == "" or t.god != 0:
		return
	if not _tried.has(t.id):
		_tried[t.id] = menu(t.id)           # was es von Anfang an gibt, ist nichts Neues
	if not dish in _tried[t.id]:
		_tried[t.id].append(dish)
		_m.tell(t, "customs.first", {"dish": OmgLoc.t("customs.dish." + dish)}, "good")
	elif _dull(t.id) == 3:
		_m.tell(t, "customs.dull", {"dish": OmgLoc.t("customs.dish." + dish)}, "bad")


## Wie oft hintereinander gab es schon dasselbe?
func _dull(id: int) -> int:
	var all: Array = past.get(id, [])
	var n := 0
	for i in range(all.size() - 1, -1, -1):
		if all[i] == "" or all[i] != all[-1]:
			break
		n += 1
	return n


## Verschiedene Gerichte der letzten Tage.
func variety(id: int) -> int:
	var seen: Dictionary = {}
	for d: String in past.get(id, []):
		if d != "":
			seen[d] = true
	return seen.size()


func mood(id: int) -> float:
	if not past.has(id):
		return 0.0
	var out := 0.012 * maxi(variety(id) - 1, 0)
	if _dull(id) >= 3:
		out -= 0.03
	var today: String = past[id][-1]
	if today != "" and _m.ways(id, "dishes").get(today, {}).get("fond", false):
		out += 0.02
	return out


func about(id: int) -> Array[String]:
	var out: Array[String] = []
	if not past.has(id):
		return out
	var today: String = past[id][-1]
	if today == "":
		out.append(OmgLoc.t("customs.cold"))
		return out
	out.append(OmgLoc.t("customs.today", {"dish": OmgLoc.t("customs.dish." + today), "about": OmgLoc.t("customs.dish.%s.about" % today)}))
	var more := missing(id)
	if not more.is_empty() and variety(id) < 4:
		out.append(OmgLoc.t("customs.could", {"kind": OmgLoc.t("structures.kind." + more[1]), "dish": OmgLoc.t("customs.dish." + more[0])}))
	return out


## Ein Gericht, für das nur ein Bau fehlt: [Gericht, Bau] oder [].
func missing(id: int) -> Array:
	var all := _m.ways(id, "dishes")
	var can := menu(id)
	for d: String in all:
		if d in can or Omg.mod("works") == null:
			continue
		for f: String in all[d].from:
			if Omg.mod("works").info.has(f):
				return [d, f]
	return []


func save() -> Dictionary:
	return {"past": past.duplicate(true), "day": _day.duplicate(), "tried": _tried.duplicate(true)}


func load(s: Dictionary) -> void:
	past = s.get("past", {}).duplicate(true)
	_day = s.get("day", {}).duplicate()
	_tried = s.get("tried", {}).duplicate(true)
	# Ein Gericht, das es nicht mehr gibt, gilt als kalter Kessel.
	for id: int in past:
		var all := _m.ways(id, "dishes")
		past[id] = past[id].map(func(d: String) -> String: return d if all.has(d) else "")
