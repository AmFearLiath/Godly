class_name OmgCustoms
extends OmgModule
## Sitten der Völker: was mittags im Kessel ist, welche Zeichen das Dorf deutet und welche Feste
## es feiert. Jedes Fest hat einen Wunsch an den Gott; wer ihn erfüllt, gewinnt auch fremde Dörfer.
##
## Alles Inhaltliche steht je Volk in `settlement/folks.json` (`dishes`, `signs`, `feasts`, `own`,
## `charm`). Lebt genug vom anderen Volk im Dorf, übernimmt es dessen Sitten für immer.

const FEAST := 1200                     ## Takte, die ein Fest dauert
const WAIT := 80                        ## Takte, bevor ein Wunsch in Erfüllung gehen kann
const PLACE := 950000                   ## Nummern der Festplätze in der Bewohnersimulation
const FOLK := 20                        ## so viele Leute braucht ein Fest
const SHARE := 0.15                     ## Anteil Zugezogener, ab dem ein Dorf ihre Sitten übernimmt
const EAR := 220.0                      ## so weit stört Lärm die Stille
const SKY := {"sun": "clear", "fog": "fog"}
const PLACES := ["dancelinden", "owlwatch", "festival", "plaza"]

var feasts: Dictionary = {}             ## Dorf -> {what, pos, from, until, step}
var learned: Dictionary = {}            ## Dorf -> [Völker, deren Sitten es übernommen hat]
var glad: Dictionary = {}               ## Dorf -> [Takt bis, Stimmung]
var kitchen := OmgKitchen.new(self)
var omens := OmgOmens.new(self)
var rng := OmgRng.new()
var town: OmgModule
var sky: OmgModule
var _last: Dictionary = {}              ## "Dorf:Fest" -> Tag der letzten Feier


func setup() -> void:
	town = Omg.mod("settlement")
	Omg.events.define("custom", {"town": TYPE_INT, "what": TYPE_STRING, "step": TYPE_STRING, "pos": TYPE_VECTOR3, "tone": TYPE_INT})
	Omg.events.define("omen", {"town": TYPE_INT, "sign": TYPE_STRING, "step": TYPE_STRING, "pos": TYPE_VECTOR3, "tone": TYPE_INT})
	Omg.events.define("custom_learned", {"town": TYPE_INT, "folk": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.tools.add_command("custom", "customs.command", _command)


func start() -> void:
	sky = Omg.mod("sky")
	Omg.events.on("gift", func(e: Dictionary) -> void:
		if e.what == "food" and e.amount > 0.0:
			_offered(e.pos))
	Omg.events.on("miracle", func(e: Dictionary) -> void:
		var what: String = Omg.mod("miracles").element(e.kind)
		if e.god == 0:
			_noise(e.pos)
			if what == "food":
				_offered(e.pos)
		if what == "lightning":
			omens.hear("lightning", e.pos))
	Omg.events.on("weather", func(e: Dictionary) -> void:
		if e.kind == "storm":
			_noise(Vector3.INF))
	if Omg.mod("hand") != null:
		Omg.events.on("hand_throw", func(e: Dictionary) -> void: _noise(e.pos))
	omens.start()


func world_begin(p: Dictionary) -> void:
	rng = OmgRng.new(int(p.seed) + 1313)
	for d in [feasts, learned, glad, _last]:
		d.clear()
	kitchen.clear()
	omens.clear()


# ---------------------------------------------------------------- Auskunft

func active() -> bool:
	return Omg.rule("customs", true)


## Völker, deren Sitten in einem Dorf gelten: das eigene zuerst.
func folks(id: int) -> Array:
	var t: Dictionary = town.town(id)
	return [] if t.is_empty() else [t.get("folk", "vale")] + learned.get(id, [])


## Angaben eines Dorfs, die aus mehreren Völkern zusammenkommen: `dishes`, `signs` oder `feasts`.
func ways(id: int, what: String) -> Dictionary:
	var out: Dictionary = {}
	for f: String in folks(id):
		out.merge(OmgFolks.info[f].get(what, {}))
	return out


## Zuschlag zur Zufriedenheit, den Küche, Zeichen und Feste einem Dorf bringen.
func mood(id: int) -> float:
	if not active():
		return 0.0
	return kitchen.mood(id) + omens.mood(id) + (float(glad[id][1]) if glad.has(id) else 0.0)


## 0 bis 1: wie sehr das Dorf ein schlechtes Zeichen fürchtet. So viele Türen tragen einen Abwehrzauber.
func dread(id: int) -> float:
	return omens.unease.get(id, 0.0)


## Weiß der Spieler, was in diesem Dorf geschieht?
func known(t: Dictionary) -> bool:
	return t.god == 0 or Omg.mod("discovery") == null or Omg.mod("discovery").knows(t.center)


func tell(t: Dictionary, key: String, args := {}, tone := "") -> void:
	if known(t):
		Omg.events.send("notice", {"key": key, "args": {"town": t.name}.merged(args), "tone": tone})


func remark(t: Dictionary, topic: String) -> void:
	if Omg.mod("advisors") != null and known(t):
		Omg.mod("advisors").remark(topic)


## Ort, an dem ein Dorf feiert: der eigene Bau seines Volks, sonst ein Platz, sonst die Dorfmitte.
func ground(t: Dictionary) -> Vector3:
	var b := hall(t)
	return b.at.origin if b != null else t.center


func hall(t: Dictionary) -> Object:
	var build := Omg.mod("structures")
	var best: Object = null
	var rank := PLACES.size()
	for id: int in build.list if build != null else {}:
		var b: Object = build.list[id]
		if b.town == t.id and b.done and PLACES.find(b.kind) in range(rank) and build.sound(id) > 0.5:
			best = b
			rank = PLACES.find(b.kind)
	return best


## Zeilen für die Infokarte eines Gebäudes.
func about(id: int) -> Array[String]:
	var out: Array[String] = []
	var b: Object = Omg.mod("structures").list.get(id)
	var t: Dictionary = town.town(b.town) if b != null and b.town >= 0 else {}
	if t.is_empty() or not active():
		return out
	if id == t.get("store", 0) or b.kind == "tavern":
		out.append_array(kitchen.about(t.id))
	if b.kind in PLACES:
		out.append(wish_line(t.id) if feasts.has(t.id) else next_line(t.id))
	if b.kind == "owlwatch":
		out.append(OmgLoc.t("customs.owl." + ("awake" if owl_awake() else "asleep")))
	if id in t.homes and dread(t.id) > 0.12 and id % 100 < int(dread(t.id) * 100.0):
		out.append(OmgLoc.t("customs.charm." + str(t.get("folk", "vale"))))
	return out


## Das Wichtigste über die Sitten eines Dorfs in wenigen Zeilen, etwa für die Karte.
func describe(id: int) -> String:
	var lines: Array[String] = [OmgLoc.t("settlement.folk." + str(folks(id)[0]))]
	for f: String in learned.get(id, []):
		lines.append(OmgLoc.t("customs.also", {"folk": OmgLoc.t("settlement.folk." + f)}))
	if active():
		lines.append_array(kitchen.about(id))
		lines.append(wish_line(id) if feasts.has(id) else next_line(id))
		lines.append_array(omens.about(id))
	return "\n".join(PackedStringArray(lines.filter(func(l: String) -> bool: return l != "")))


func wish_line(id: int) -> String:
	var e: Dictionary = feasts[id]
	return OmgLoc.t("customs.now." + e.step, {"feast": OmgLoc.t("customs.feast." + e.what), "wish": OmgLoc.t("customs.wish." + _way(e.what).wish)})


func next_line(id: int) -> String:
	var all := ways(id, "feasts")
	var best := ""
	var low := 9
	for w: String in all:
		var away := posmod(sky.SEASONS.find(all[w].season) - quarter(), 4)
		if away == 0 and _done(id, w):
			away = 4
		if away < low:
			low = away
			best = w
	return "" if best == "" else OmgLoc.t("customs.next", {"feast": OmgLoc.t("customs.feast." + best), "season": OmgLoc.t("year." + all[best].season), "wish": OmgLoc.t("customs.wish." + all[best].wish)})


# ---------------------------------------------------------------- Ablauf

func sim_tick(_dt: float) -> void:
	if Omg.tick % 10 != 3 or town.people == null or not active():
		return
	for t: Dictionary in town.towns:
		if glad.has(t.id) and glad[t.id][0] < Omg.tick:
			glad.erase(t.id)
		omens.tick(t)
		if feasts.has(t.id):
			_lead(t)
		else:
			_call(t)
		if sky.hour >= 12.0 and kitchen.due(t.id):
			kitchen.cook(t)
			_mingle(t)


## Jahreszeit; ohne Jahreszeiten wandert der Festkalender mit den Tagen.
func quarter() -> int:
	return sky.quarter() if sky.calendar_visible() else int((sky.day - 1) / maxf(sky.length() / 4.0, 1.0)) % 4


func _way(what: String) -> Dictionary:
	for f in OmgFolks.info:
		if OmgFolks.info[f].get("feasts", {}).has(what):
			return OmgFolks.info[f].feasts[what]
	return {}


func _done(id: int, what: String) -> bool:
	return sky.day - int(_last.get("%d:%s" % [id, what], -9999)) < sky.length() * 0.5


## Ist heute ein Fest fällig, und lässt die Lage es zu?
func _call(t: Dictionary) -> void:
	for what: String in ways(t.id, "feasts"):
		var w := _way(what)
		if sky.SEASONS.find(w.season) != quarter() or sky.hour < w.hour or sky.hour > w.hour + 1.5 or _done(t.id, what):
			continue
		if town.people.summary(t.id)[0] >= FOLK and peaceful(t):
			begin(t, what)
			return


## Lässt die Lage Unfug zu? Kein Hunger, kein Überfall, kein anderes Fest, keine ersten Aufgaben.
func peaceful(t: Dictionary) -> bool:
	var year := Omg.mod("year")
	if year != null and (year.famine.has(t.id) or year.frost.has(t.id)):
		return false
	var faith := Omg.mod("faith")
	if faith != null and not faith.foe.raid.is_empty() and t.id in [faith.foe.raid.town, faith.foe.raid.from]:
		return false
	var book := Omg.mod("chronicle")
	if book != null and book.parties.keys().any(func(n: int) -> bool: return book.entry(n).get("town", -1) == t.id):
		return false
	# Während der ersten Aufgaben kommt dem Spieler nichts dazwischen.
	return t.god != 0 or Omg.mod("quests") == null or not Omg.mod("quests").early()


func begin(t: Dictionary, what: String) -> void:
	if feasts.has(t.id):
		_end(t)
	var at := ground(t)
	_last["%d:%s" % [t.id, what]] = sky.day
	feasts[t.id] = {"what": what, "pos": at, "from": Omg.tick, "until": Omg.tick + FEAST, "step": "start"}
	town.people.set_site(PLACE + int(t.id), town.ROLE.square, at.x, at.z, 9.0, clampi(int(town.people.summary(t.id)[0] * 0.6), 8, 70), 1.0, t.id)
	_send(t, "start", 1)
	# Die eigentlichen Auftritte zeichnet `fx` über das Ereignis `custom`. Bis es sie gibt, spielt die vorhandene Festgruppe.
	var fx := Omg.mod("fx")
	if fx != null and not fx.has_method("custom") and not Omg.is_headless() and known(t):
		fx.festival(at, folks(t.id)[0] == "mist", "owl" if _way(what).wish == "silence" else "feast")
	tell(t, "customs.feast.%s.start" % what, {}, "")
	remark(t, "custom_" + _way(what).wish)


## Ein laufendes Fest: Hat der Gott den Wunsch erfüllt?
func _lead(t: Dictionary) -> void:
	var e: Dictionary = feasts[t.id]
	var wish: String = _way(e.what).get("wish", "")
	var over: bool = Omg.tick >= e.until
	if e.step == "start" and Omg.tick >= e.from + WAIT:
		if SKY.has(wish) and sky.called == SKY[wish]:
			_grant(t, 1.0)
		elif over and wish == "silence":
			_grant(t, 1.0)
		elif over and SKY.has(wish) and sky.weather == SKY[wish]:
			_grant(t, 0.5)                  # Das Wetter spielte von selbst mit: Glück gehabt.
		elif over:
			_miss(t, false)
	if over:
		_end(t)


func _grant(t: Dictionary, part: float) -> void:
	var e: Dictionary = feasts[t.id]
	e.step = "granted"
	var b := hall(t)
	if b != null and b.kind == OmgFolks.of(t).get("own", ""):
		part *= 1.5
	town.people.sway(t.id, 0.06 * part, 0.10 * part)
	glad[t.id] = [Omg.tick + 3600, 0.2 * part]
	if Omg.mod("faith") != null:
		Omg.mod("faith").push(t.id, 0, 0.22 * part)
	if Omg.mod("miracles") != null:
		Omg.mod("miracles").add_power(20.0 * part)
	omens.unease.erase(t.id)
	_send(t, "granted", 1)
	tell(t, "customs.feast.%s.granted" % e.what, {}, "good")


## Der Wunsch blieb offen. Hat der Gott das Fest selbst gestört, nehmen sie es ihm übel.
func _miss(t: Dictionary, spoiled: bool) -> void:
	var e: Dictionary = feasts[t.id]
	e.step = "missed"
	glad[t.id] = [Omg.tick + 1800, -0.04]
	if spoiled:
		town.people.sway(t.id, 0.0, -0.05)
	_send(t, "missed", -1)
	tell(t, "customs.feast.%s.missed" % e.what, {}, "bad")


func _end(t: Dictionary) -> void:
	_send(t, "over", 0)
	town.people.remove_site(PLACE + int(t.id))
	feasts.erase(t.id)


func _send(t: Dictionary, step: String, tone: int) -> void:
	Omg.events.send("custom", {"town": t.id, "what": feasts[t.id].what, "step": step, "pos": feasts[t.id].pos, "tone": tone})


## Essen vom Gott auf den Festtisch.
func _offered(at: Vector3) -> void:
	for id: int in feasts.keys():
		var e: Dictionary = feasts[id]
		if e.step == "start" and _way(e.what).wish == "food" and e.pos.distance_to(at) < 75.0:
			_grant(town.town(id), 1.0)


## Wunder, Würfe und Donner stören die Stille.
func _noise(at: Vector3) -> void:
	for id: int in feasts.keys():
		var e: Dictionary = feasts[id]
		if e.step == "start" and _way(e.what).wish == "silence" and Omg.tick >= e.from + WAIT and (not at.is_finite() or e.pos.distance_to(at) < EAR):
			_miss(town.town(id), at.is_finite())


## Leben genug Zugezogene im Dorf, gehören ihre Sitten bald allen.
func _mingle(t: Dictionary) -> void:
	var ids: PackedInt32Array = town.people.ids()
	var step := maxi(ids.size() / 1500, 1)
	var count: Dictionary = {}
	var all := 0
	for i in range(0, ids.size(), step):
		var p: PackedInt32Array = town.people.info_i(ids[i])
		if p[10] == t.id:
			all += 1
			var f := OmgFolks.of_family(p[1])
			count[f] = count.get(f, 0) + 1
	for f: String in OmgFolks.names():
		if count.get(f, 0) < maxf(all * SHARE, 4.0) or f in folks(t.id):
			continue
		if not learned.has(t.id):
			learned[t.id] = []
		learned[t.id].append(f)
		Omg.events.send("custom_learned", {"town": t.id, "folk": f, "pos": t.center})
		tell(t, "customs.learned." + f, {}, "good")


# ---------------------------------------------------------------- Die Eule und die Linde

func owl_awake() -> bool:
	return sky.hour >= 20.0 or sky.hour < 6.0


## Der Gott fragt die Eule. Nachts deutet sie die Zukunft, tagsüber hat sie eine Meinung zum Fragen.
func ask(t: Dictionary, at: Vector3) -> void:
	var says := "annoyed" if not owl_awake() else "yes" if rng.chance(0.65) else "no"
	Omg.events.send("custom", {"town": t.id, "what": "owl", "step": says, "pos": at, "tone": 1 if says == "yes" else -1})
	tell(t, "customs.owl." + says, {}, "good" if says == "yes" else "bad")
	if says != "annoyed":
		omens.begin(t, "owl_" + says, 1 if says == "yes" else -1)


func dance(t: Dictionary, at: Vector3) -> void:
	glad[t.id] = [Omg.tick + 2400, 0.16]
	town.deed("feast", at, 60.0, 0.4, 0.3, 0.2)
	Omg.events.send("feast", {"town": t.id, "pos": at})


# ---------------------------------------------------------------- Hinweise, Speichern, Werkzeuge

func alerts() -> Array:
	var out: Array = []
	for id: int in feasts:
		var t: Dictionary = town.town(id)
		var e: Dictionary = feasts[id]
		if e.step == "start" and known(t):
			var wish: String = _way(e.what).wish
			out.append({"id": "custom:%d" % id, "pos": e.pos, "sign": {"sun": "sun", "fog": "fog", "food": "food", "silence": "mood"}[wish], "tone": "", "level": 1, "text": "customs.alert." + wish, "args": {"town": t.name, "feast": OmgLoc.t("customs.feast." + e.what)}})
	return out


func save_state() -> Dictionary:
	return {"feasts": feasts.duplicate(true), "learned": learned.duplicate(true), "glad": glad.duplicate(true), "last": _last.duplicate(), "kitchen": kitchen.save(), "omens": omens.save(), "rng": rng.state}


func load_state(s: Dictionary) -> void:
	feasts = s.get("feasts", {}).duplicate(true)
	learned = s.get("learned", {}).duplicate(true)
	glad = s.get("glad", {}).duplicate(true)
	_last = s.get("last", {}).duplicate()
	kitchen.load(s.get("kitchen", {}))
	omens.load(s.get("omens", {}))
	rng.state = int(s.get("rng", rng.state))
	for id: int in feasts.keys():
		if _way(feasts[id].what).is_empty():
			feasts.erase(id)


## custom feast <fest> [dorf], custom omen [zeichen] [dorf], custom cook, custom build, custom learn
func _command(a: Array) -> String:
	if a.is_empty() or town.towns.is_empty():
		return describe(0)
	var at := int(a[2]) if a.size() > 2 else 0
	var t: Dictionary = town.town(at)
	if t.is_empty():
		return "-"
	match a[0]:
		"feast":
			var all := ways(at, "feasts").keys()
			var what: String = a[1] if a.size() > 1 else all[0]
			if _way(what).is_empty():
				return ", ".join(PackedStringArray(all))
			begin(t, what)
		"omen":
			var all := ways(at, "signs")
			var what: String = a[1] if a.size() > 1 else all.keys()[0]
			if not all.has(what):
				return ", ".join(PackedStringArray(all.keys()))
			omens.begin(t, what, int(all[what].tone))
		"cook":
			kitchen.cook(t)
		"build":
			return str(Omg.mod("works").place(OmgFolks.of(t).own, t))
		"learn":
			learned[at] = OmgFolks.names().filter(func(f: String) -> bool: return f != t.folk)
	return describe(at)
