extends OmgModule
## Geschichte und Aufgaben. Alles Inhaltliche steht in Büchern (`quests.json`, Kapitel der Kampagne);
## hier wird nur gezählt, geprüft und belohnt. Aufgaben mit `ends` enden je nach Tat verschieden.
##
## Es ist immer nur EINE Aufgabe offen. Die nächste folgt in der Reihenfolge des Buchs, sobald ihre
## Voraussetzungen (`needs`) erfüllt sind. Was `side` trägt, darf der Spieler zurückstellen.
##
## Schritt: `event` mit `where` und `n` zählt Ereignisse (`sum` addiert ein Feld), `check` fragt eine
## Prüfung ab, bis sie 1 liefert, `reach` mit `n` zeigt einen Stand und endet beim Zielwert, `show`
## zeigt nur einen Stand. `mark` ist das Ziel, `fetch` das, was man dorthin bringt.

signal changed
signal finished(id: String, end: String)
signal chapter(number: int)

const SOURCES := 5                      ## so viele Fundstellen zeigen die Zeiger
const SCOUT_REACH := 150.0

var data: Dictionary = {}               ## Aufgaben dieser Welt, in ihrer Reihenfolge
var open: Dictionary = {}               ## die offene Aufgabe -> {step, have, ...}
var done: Dictionary = {}               ## Aufgabe -> Ausgang
var later: Array = []                   ## vom Spieler zurückgestellt
var go := false                         ## die Geschichte läuft
var _held: Dictionary = {}              ## unterbrochene Aufgaben samt ihrem Stand
var _book: Dictionary = {}              ## das Buch der freien Welten
var _due: Dictionary = {}               ## Aufgabe -> Sekunden bis zum Beginn
var _rng := OmgRng.new()
var _checks: Dictionary = {}
var _signs: OmgSigns


func setup() -> void:
	_book = JSON.parse_string(FileAccess.get_file_as_string("res://modules/quests/quests.json"))
	data = _book
	Omg.events.define("quest_done", {"id": TYPE_STRING, "end": TYPE_STRING})
	Omg.tools.add_command("quest", "quests.command", func(a: Array) -> String:
		if a.size() > 0 and data.has(a[0]):
			go = true
			if open.has(a[0]):
				_finish(a[0], a[1] if a.size() > 1 else ("good" if data[a[0]].has("ends") else ""))
			else:
				_shelve()
				_begin(a[0])
		return "offen: %s  fertig: %s" % [str(open.keys()), str(done)])


func start() -> void:
	Omg.actions.define("story_go", func(_e: Dictionary, _who: int) -> bool:
		go = true
		return true, {"right": "act", "rate": 1.0, "check": func(e: Dictionary, _who: int) -> bool: return e.is_empty()})
	Omg.actions.define("quest_later", func(e: Dictionary, _who: int) -> bool: return postpone(e.id), {"right": "act", "rate": 2.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("id") is String})
	_checks = {
		"grip": func(_o: Dictionary, t: int) -> float: return Omg.mod("faith").grip[t][0],
		"loved": func(_o: Dictionary, t: int) -> float: return float(_town(t).god == 0 and _heart(t) >= 0.0),
		"feared": func(_o: Dictionary, t: int) -> float: return float(_town(t).god == 0 and _heart(t) < 0.0),
		"child_home": func(o: Dictionary) -> float:
			var p: Dictionary = _people(o.who)
			return float(not p.is_empty() and Omg.mod("settlement").people.info_i(o.who)[12] == 0 and p.pos.distance_to(_town(0).center) < 75.0),
		"child_gone": func(o: Dictionary) -> float: return float(_people(o.who).is_empty()),
		"fire_out": func(o: Dictionary) -> float:
			var b: Object = Omg.mod("structures").list.get(o.house)
			return float(b != null and b.fire < 0.02 and Omg.mod("structures").whole(o.house) >= 0.45),
		"house_lost": func(o: Dictionary) -> float: return float(Omg.mod("structures").whole(o.house) < 0.45),
		"egg_home": func(o: Dictionary) -> float:
			var t: OmgThing = Omg.mod("things").by_id(o.egg)
			return 1.0 if t == null or not t.held and Omg.mod("life").snug(t) else 0.0,
		"egg_warm": func(o: Dictionary) -> float:
			var t: OmgThing = Omg.mod("things").by_id(o.egg)
			return 1.0 if t == null else minf(float(t.data.warm), 0.99),
		"found": func(_o: Dictionary) -> float: return float(Omg.mod("finds") != null and Omg.mod("finds").open_one() != Vector3.INF),
		"offspring": func(_o: Dictionary) -> float: return float(Omg.mod("life").book.values().any(func(b: Dictionary) -> bool: return b.mother > 0 and b.father > 0)),
		# Für Kapitel: Größe des Volks, Vorräte, Dörfer, Wissen, Bauten, Jahreszeit, Frieden, Wesen
		"folk": func(_o: Dictionary) -> float: return float(_own().reduce(func(n: int, t: Dictionary) -> int: return n + int(Omg.mod("settlement").people.summary(t.id)[0]), 0)),
		"towns": func(_o: Dictionary) -> float: return float(_own().size()),
		"stock": func(_o: Dictionary, what: String) -> float: return Omg.mod("settlement").people.stock(0)[["food", "wood", "stone"].find(what)],
		"met": func(_o: Dictionary, t: int) -> float: return float(Omg.mod("discovery") == null or Omg.mod("discovery").knows(_town(t).center)),
		"built": func(_o: Dictionary, kind: String) -> float: return float(_own().any(func(t: Dictionary) -> bool: return Omg.mod("structures").list.values().any(func(b: Object) -> bool: return b.town == t.id and b.kind == kind and b.done))),
		"spring": func(_o: Dictionary) -> float: return float(Omg.mod("sky").quarter() == 0),
		"winter": func(_o: Dictionary) -> float: return float(Omg.mod("sky").quarter() == 3),
		"bond": func(_o: Dictionary) -> float:
			var best := 0.0
			for c in Omg.mod("life").list.values():
				best = maxf(best, c.mind.mood.bond)
			return best,
		"pact": func(_o: Dictionary) -> float: return float(Omg.mod("faith").parley.peace() > 0),
		# Geteilter Thron: Waffenruhe mit Grollmar, und mindestens zwei Dörfer folgen dir.
		"accord": func(_o: Dictionary) -> float: return float(Omg.mod("faith").parley.peace() > 0 and _own().size() >= 2),
		"foe_out": func(_o: Dictionary) -> float: return float(Omg.mod("faith").foe.get("beaten", false)),
	}
	var heard := {}
	var books: Array = [_book]
	if Omg.mod("campaign") != null:
		books.append_array(Omg.mod("campaign").books())
	for book: Dictionary in books:
		for q in book.values():
			for s in q.steps + q.get("ends", {}).values():
				if s.has("event"):
					heard[s.event] = true
	for e in heard:
		if Omg.events.schemas.has(e):
			Omg.events.on(e, _on_event.bind(e))


func world_begin(p: Dictionary) -> void:
	data = Omg.mod("campaign").tasks(str(p.campaign)) if p.has("campaign") and Omg.mod("campaign") != null else _book
	open.clear()
	done.clear()
	later.clear()
	_held.clear()
	_due.clear()
	go = p.get("story", false) and not p.get("guide", false) and not p.get("arrival", false)
	_rng = OmgRng.new(int(p.seed) + 5)
	if not Omg.is_headless():
		_signs = OmgSigns.new()
		_signs.quests = self
		add_child(_signs)


func world_end() -> void:
	if _signs != null:
		_signs.queue_free()
		_signs = null
	open.clear()


func _town(id: int) -> Dictionary:
	return Omg.mod("settlement").town(id)


func _own() -> Array:
	return Omg.mod("settlement").towns.filter(func(t: Dictionary) -> bool: return t.god == 0)


func _people(id: int) -> Dictionary:
	return Omg.mod("settlement").person(id)


## Liebe minus Furcht: folgt ein Dorf aus Zuneigung oder aus Angst?
func _heart(town: int) -> float:
	var s: PackedFloat32Array = Omg.mod("settlement").people.summary(town)
	return s[3] - s[4]


## Textschlüssel einer Aufgabe, je nach Buch.
func words(id: String, part: String) -> String:
	return "%s.%s" % [data[id].get("text", "quests." + id), part]


# ---------------------------------------------------------------- Ablauf

func sim_tick(_dt: float) -> void:
	if not go or Omg.tick % 10 != 8:
		return
	if open.is_empty():
		_call_next()
	for id in open.keys():
		var o: Dictionary = open[id]
		if _moot(id):
			open.erase(id)
			done[id] = "skipped"
			changed.emit()
			continue
		var s: Dictionary = data[id].steps[o.step]
		for k in ["check", "show", "reach"]:
			if s.has(k):
				var v := _ask(s[k], o)
				if not is_equal_approx(v, o.have):
					o.have = v
					changed.emit()
				if k == "check" and v >= 1.0 or k == "reach" and v >= float(s.n):
					_advance(id)
		for e in data[id].get("ends", {}):
			if open.has(id) and data[id].ends[e].has("check") and _ask(data[id].ends[e].check, o) >= 1.0:
				_finish(id, e)


## Die nächste Aufgabe des Buchs; Zurückgestelltes kommt erst, wenn sonst nichts mehr ansteht.
func upcoming() -> String:
	for group: Array in [data.keys().filter(func(id: String) -> bool: return not id in later), later]:
		for id: String in group:
			if not done.has(id) and data[id].get("needs", []).all(func(n: String) -> bool: return done.has(n)):
				return id
	return ""


func _call_next() -> void:
	var id := upcoming()
	# Fehlt dieser Welt das Dorf oder der Gegenspieler, geht die Geschichte ohne diese Aufgabe weiter.
	while id != "" and (data[id].has("town") and _town(int(data[id].town)).is_empty() or data[id].has("rule") and not Omg.rule(data[id].rule, true) or _moot(id)):
		done[id] = "skipped"
		later.erase(id)
		id = upcoming()
	if id == "":
		return
	_due[id] = int(_due.get(id, data[id].get("after", 5))) - 1
	if _due[id] <= 0:
		_due.erase(id)
		_begin(id)


## Aufgaben gegen Grollmar (`foe`) sind hinfällig, wenn er geschlagen ist; ein Überfall auch, solange Waffenruhe herrscht.
func _moot(id: String) -> bool:
	if not data[id].get("foe", false) or Omg.mod("faith") == null:
		return false
	return Omg.mod("faith").foe.get("beaten", false) or data[id].get("start", "") == "raid" and not open.has(id) and Omg.mod("faith").parley.peace() > 0


## Sind es noch die ersten Schritte? Solange kommt sonst nichts dazwischen.
func early() -> bool:
	return Omg.world.get("story", false) and upcoming() != "" and done.size() < 4


func _ask(c: Array, o: Dictionary) -> float:
	return _checks[c[0]].callv([o] + c.slice(1).map(func(x: Variant) -> Variant: return int(x) if x is float else x))


func _begin(id: String) -> void:
	var o := {"step": 0, "have": 0.0}
	if _held.has(id):
		o = _held[id]
		_held.erase(id)
	elif data[id].has("start") and not _set_stage(data[id].start, o):
		_due[id] = 20
		return
	later.erase(id)
	open[id] = o
	if o.step == 0:
		_tell(id, "intro", data[id].get("intro", []))
	changed.emit()


## Legt die offene Aufgabe samt ihrem Stand zur Seite.
func _shelve() -> void:
	for id in open:
		_held[id] = open[id]
	open.clear()


## Zurückstellen darf man, was nicht zur Hauptgeschichte gehört und nicht gerade brennt.
func can_wait(id: String) -> bool:
	return open.has(id) and data[id].get("side", false) and not data[id].get("urgent", false)


func postpone(id: String) -> bool:
	if not can_wait(id):
		return false
	_shelve()
	later.erase(id)
	later.append(id)
	# Ist sonst nichts mehr übrig, kommt sie nach einer Pause von selbst wieder.
	_due[id] = 90
	changed.emit()
	return true


func _on_event(e: Dictionary, event: String) -> void:
	if not go or int(e.get("god", 0)) != 0:
		return
	for id in open.keys():
		var o: Dictionary = open[id]
		var s: Dictionary = data[id].steps[o.step]
		if _fits(s, event, e):
			o.have += float(e[s.sum]) if s.has("sum") else 1.0
			changed.emit()
			if o.have >= float(s.n):
				_advance(id)
				continue
		var ends: Dictionary = data[id].get("ends", {})
		for k in ends:
			if _fits(ends[k], event, e):
				o[k] = float(o.get(k, 0.0)) + 1.0
				changed.emit()
				if o[k] >= float(ends[k].n):
					_finish(id, k)
					break


func _fits(s: Dictionary, event: String, e: Dictionary) -> bool:
	return s.get("event", "") == event and s.get("where", {}).keys().all(func(k: String) -> bool: return s.where[k].has(e.get(k)) if s.where[k] is Array else e.get(k) == s.where[k])


func _advance(id: String) -> void:
	open[id].step += 1
	open[id].have = 0.0
	if open[id].step >= data[id].steps.size():
		_finish(id, "")
	changed.emit()


func _finish(id: String, end: String) -> void:
	open.erase(id)
	done[id] = end
	var from: Dictionary = data[id].ends[end] if data[id].has("ends") else data[id]
	_reward(from.get("reward", {}))
	_tell(id, "outro" + ("." + end if end != "" else ""), from.get("outro", []))
	changed.emit()
	finished.emit(id, end)
	Omg.events.send("quest_done", {"id": id, "end": end})
	if from.has("chapter"):
		chapter.emit(int(from.chapter))


func _reward(r: Dictionary) -> void:
	var m := Omg.mod("miracles")
	if m != null and r.has("power"):
		m.add_power(r.power)
	for i in 3:
		var k: String = ["food", "wood", "stone"][i]
		if r.has(k):
			Omg.mod("settlement").people.add_stock(0, i, r[k])
	if r.has("deed") and Omg.mod("alignment") != null:
		Omg.mod("alignment").judge(r.deed)


## Belohnung einer Aufgabe für die Anzeige: [[Zeichen, Menge], ...].
func prize(id: String) -> Array:
	var out: Array = []
	var from: Array = data[id].ends.values() if data[id].has("ends") else [data[id]]
	for k: String in ["power", "food", "wood", "stone"]:
		var most := 0
		for f: Dictionary in from:
			most = maxi(most, int(f.get("reward", {}).get(k, 0)))
		if most > 0:
			out.append(["faith" if k == "power" else k, most])
	return out


func _tell(id: String, part: String, who: Array) -> void:
	var a := Omg.mod("advisors")
	if a == null or who.is_empty():
		return
	var out: Array = []
	for i in who.size():
		out.append([who[i][0], who[i][1], words(id, "%s.%d" % [part, i + 1])])
	a.tell(out)


# ---------------------------------------------------------------- Schauplätze

## Richtet her, was eine Aufgabe braucht. Falsch, wenn es gerade nicht geht.
func _set_stage(what: String, o: Dictionary) -> bool:
	var town := Omg.mod("settlement")
	var build := Omg.mod("structures")
	match what:
		"berries":
			# Rund ums Lager sollen genug Beeren stehen, damit niemand lange sucht.
			var flora := Omg.mod("flora")
			var store := _store(0)
			for i in maxi(SOURCES - _plants("berry", store, 48.0).size(), 0):
				for k in 40:
					var a := (i + _rng.between(-0.4, 0.4)) * TAU / SOURCES if k < 15 else _rng.between(0.0, TAU)
					var d := _rng.between(20.0, 34.0) + k * 0.3
					var at: Vector3 = Omg.mod("terrain").on(store.x + cos(a) * d, store.z + sin(a) * d)
					if town.people.passable(at.x, at.z) == 0 or not build.near(at, 3.0).is_empty() or town.way_under(at, 2.0) or not flora.around(at, 2.0).is_empty():
						continue
					flora.plant("berry", at, _rng.between(0.95, 1.2), 1.0, _rng.between(0.0, TAU))
					break
		"lose_child":
			var kids: Array = Array(town.people.ids()).filter(func(i: int) -> bool:
				var p: Dictionary = town.person(i)
				return p.town == 0 and p.age > 5.0 and p.age < 13.0)
			if kids.is_empty():
				return false
			o.who = _rng.pick(kids)
			var at: Vector3 = Omg.mod("terrain").place("nest")
			town.people.strand(o.who, at.x + 9.0, at.z - 6.0)
		"set_fire":
			var homes: Array = _town(0).homes.filter(func(h: int) -> bool: return build.list.has(h) and build.whole(h) > 0.9 and build.STYLES[build.list[h].style].burn > 0.0)
			if homes.is_empty():
				return false
			o.house = _rng.pick(homes)
			build.ignite(o.house, 0.35)
		"place_egg":
			var life := Omg.mod("life")
			if life == null or life.list.is_empty():
				return false
			var c: OmgCreature = life.list.values()[0]
			var at: Vector3 = Omg.mod("terrain").place("quarry")
			o.egg = life.lay(OmgGenome.wild(_rng, c.genome.kind), at, {"female": not c.female, "age": 0.75}).id
		"wake_rival":
			Omg.mod("faith").wake()
		"raid":
			var f := Omg.mod("faith")
			f.wake()
			if f.foe.raid.is_empty() and not f._raid():
				return false
			o.house = f.foe.raid.house
		"wolves":
			# Ein Rudel zieht vor das Dorf; fehlt der Insel eines, wandert es zu.
			var w := Omg.mod("wild")
			if w == null or not Omg.rule("wolves", true):
				return false
			var packs: Array = w.herds.values().filter(func(h: Dictionary) -> bool: return h.kind == "wolf")
			if packs.is_empty():
				var at: Vector3 = town._flat(_town(0).center, 90.0, 140.0, 4.0)
				w.settle("wolf", Vector2(at.x, at.z), 5, 0)
				packs = w.herds.values().filter(func(h: Dictionary) -> bool: return h.kind == "wolf")
			w.acts.raid(packs[0], 0)
	return true


# ---------------------------------------------------------------- Ziele und Fundstellen

func _store(n: int) -> Vector3:
	var b: Object = Omg.mod("structures").list.get(_town(n).get("store", 0))
	return b.at.origin if b != null else _town(n).center


## Bekannte Pflanzen oder Felsen einer Art um einen Ort, die nächsten zuerst. `what` ist eine Art oder Eigenschaft.
func _plants(what: String, at: Vector3, r: float) -> Array:
	var flora := Omg.mod("flora")
	var map := Omg.mod("discovery")
	if flora == null:
		return []
	var out: Array = []
	var kind: int = flora.kinds.find(what)
	for id in flora.around(at, r, "" if kind >= 0 else what):
		if (kind < 0 or flora.kind[id] == kind) and flora.size[id] > 0.35 and (map == null or map.knows(flora.pos[id])):
			out.append([Vector2(flora.pos[id].x - at.x, flora.pos[id].z - at.z).length_squared(), flora.pos[id]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out.map(func(e: Array) -> Vector3: return e[1])


## Wo liegt, was man bringen soll? Leer, sobald die Hand es trägt.
func sources(what: String) -> Array:
	if what == "" or Omg.world.is_empty() or _town(0).is_empty():
		return []
	var hand := Omg.mod("hand")
	if hand != null and hand.held != null and is_instance_valid(hand.held):
		return []
	match what:
		"egg":
			var at := _egg()
			return [at] if at != Vector3.INF else []
		"stone":
			var near := _plants("stone", _store(0), 110.0)
			return (near if not near.is_empty() else _plants("stone", _town(0).quarry, 60.0)).slice(0, SOURCES)
	# Weit entfernte Fundstellen nur, wenn es in der Nähe kaum welche gibt.
	var near := _plants(what, _store(0), 60.0)
	return (near if near.size() >= 3 else _plants(what, _store(0), SCOUT_REACH)).slice(0, SOURCES)


func _egg() -> Vector3:
	for id in open:
		if open[id].has("egg"):
			var t: OmgThing = Omg.mod("things").by_id(open[id].egg)
			return t.global_position if t != null else Vector3.INF
	return Vector3.INF


## Ort des Wegweisers einer offenen Aufgabe, sonst INF.
func mark(id: String) -> Vector3:
	var o: Dictionary = open.get(id, {})
	if o.is_empty():
		return Vector3.INF
	var m: PackedStringArray = str(data[id].steps[o.step].get("mark", "")).split(":")
	var n := int(m[1]) if m.size() > 1 else 0
	match m[0]:
		"store": return _store(n)
		"quarry": return _town(n).quarry
		"fields": return Omg.mod("terrain").place("fields")
		"festival":
			for b in Omg.mod("structures").list.values():
				if b.kind == "festival" and b.done and _town(b.town).get("god", -1) == 0:
					return b.at.origin
		"center": return _town(n).center if not _town(n).is_empty() else Vector3.INF
		"nest": return Omg.mod("terrain").place("nest")
		"who":
			var p: Dictionary = _people(o.who)
			for t in Omg.mod("things").list:
				if is_instance_valid(t) and t.kind == "person" and int(t.data.id) == int(o.who):
					return _town(0).center if t.held else t.global_position
			return p.pos if not p.is_empty() else Vector3.INF
		"house":
			var b: Object = Omg.mod("structures").list.get(o.house)
			return b.at.origin if b != null else Vector3.INF
		"egg": return _egg()
		"creature":
			for c in Omg.mod("life").list.values():
				return c.pos
		"wolves": return _pack()
		"rival": return Omg.mod("faith").foe.pos
		"temple":
			var b: Object = Omg.mod("structures").list.get(_town(n).get("temple", 0))
			return b.at.origin if b != null else Vector3.INF
		"find": return Omg.mod("finds").open_one()
	return Vector3.INF


## Das Rudel, das dem Dorf am nächsten steht.
func _pack() -> Vector3:
	var best := Vector3.INF
	var mid: Vector3 = _town(0).center
	if Omg.mod("wild") != null:
		for h in Omg.mod("wild").herds.values():
			var at: Vector3 = Omg.mod("wild").pack_at(h.id) if h.kind == "wolf" else Vector3.INF
			if at.is_finite() and (not best.is_finite() or at.distance_to(mid) < best.distance_to(mid)):
				best = at
	return best


## Was die offene Aufgabe gerade holen lässt.
func fetch(id: String) -> String:
	return str(data[id].steps[open[id].step].get("fetch", "")) if open.has(id) else ""


## Der Ort, zu dem es jetzt geht: erst zur nächsten Fundstelle, mit voller Hand zum Ziel.
func way(id: String) -> Vector3:
	var from := sources(fetch(id))
	return from[0] if not from.is_empty() else mark(id)


## Zeigt für eine Weile, wo es Beeren gibt, etwa wenn das Lager leer wird.
func show_food(seconds := 60.0) -> void:
	if _signs != null:
		_signs.food = seconds


## Die offene Aufgabe für die Anzeige.
func view() -> Array:
	var out: Array = []
	for id in open:
		var o: Dictionary = open[id]
		var s: Dictionary = data[id].steps[o.step]
		var e := {"id": id, "side": data[id].get("side", false), "sign": data[id].get("sign", "star"), "title": words(id, "title"), "text": words(id, "step.%d" % (o.step + 1)), "have": o.have, "need": float(s.get("n", 1.0)),
			"count": s.has("n"), "bar": s.has("check") and s.check[0] == "egg_warm" or s.has("show"), "way": mark(id) != Vector3.INF or fetch(id) != "", "wait": can_wait(id), "open": s.get("open", "")}
		if data[id].has("ends") and data[id].ends.values()[0].has("n") and data[id].ends.values()[0].n > 1:
			var k: Dictionary = data[id].ends
			e.duel = [float(o.get("good", 0.0)) / k.good.n, float(o.get("bad", 0.0)) / k.bad.n]
		out.append(e)
	return out


func save_state() -> Dictionary:
	return {"go": go, "open": open, "done": done, "due": _due, "rng": _rng.state, "held": _held, "later": later}


func load_state(s: Dictionary) -> void:
	go = s.go
	open = s.open
	done = s.done
	_due = s.due
	_rng.state = s.rng
	_held = s.get("held", {})
	later = s.get("later", [])
	# Ältere Stände hatten mehrere Aufgaben zugleich offen. Die erste bleibt, die anderen kommen danach wieder.
	for id in open.keys():
		if not data.has(id):
			open.erase(id)
	var first := ""
	for id: String in data:
		if open.has(id) and (first == "" or data[first].get("side", false) and data[id].get("urgent", false)):
			first = id
	for id in open.keys():
		if id != first:
			_held[id] = open[id]
			open.erase(id)
	changed.emit()
