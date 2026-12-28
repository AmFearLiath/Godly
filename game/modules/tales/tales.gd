class_name OmgTales
extends OmgModule
## Begebenheiten: kleine Geschichten im Dorf mit zwei bis drei Antworten, deren Folgen später
## wiederkommen. Alles Inhaltliche steht in `tales.json`; eine neue Geschichte braucht keinen Code.
##
## Geschichte: `sign` Zeichen, `needs` Bedingungen, `cast` wer und wo, `on` Auslöser statt Zufall,
## `steps` Schritt -> Antwort -> Wirkungen. Die letzte Antwort gilt, wenn niemand entscheidet.
## Texte: tales.<name>.title, .good und .bad (Berater), .<schritt>, .<schritt>.<antwort> und …end.

signal changed

const FIRST := 2400                     ## Takt der ersten Begebenheit
const GAP := [2600, 4300]               ## Takte zwischen zwei Begebenheiten
const TIME := 1800                      ## so viele Takte Bedenkzeit
const RES := ["food", "wood", "stone"]
const ORCHARD := "blossom"
## Wirkungen, die eine Zahl zeigen, und solche, die nur genannt werden
const COUNTED := ["join", "leave", "harm"]
const NAMED := ["love", "belief", "push", "bond", "might", "brave", "heal", "fire", "weather", "next"]

var info: Dictionary = {}
var running: Array = []                 ## {id, step, who, house, asked, due, until}
var past: Dictionary = {}               ## Geschichte -> Takt ihres Endes
var _next := FIRST
var _rng := OmgRng.new()
var _town: OmgModule
var _window: OmgTaleWindow
var _greeted := false


func setup() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://modules/tales/tales.json"))
	Omg.events.define("tale", {"id": TYPE_STRING, "step": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("tale_told", {"id": TYPE_STRING, "step": TYPE_STRING, "choice": TYPE_STRING})
	Omg.actions.define("tale_pick", func(e: Dictionary, _who: int) -> bool: return pick(e.tale, e.step, e.choice), {"right": "miracle", "rate": 2.0, "check":
		func(e: Dictionary, _who: int) -> bool: return e.get("tale") is String and e.get("step") is String and e.get("choice") is String and e.choice in choices(e.tale) and _entry(e.tale).step == e.step})
	Omg.tools.add_command("tale", "tales.command", func(a: Array) -> String:
		if a.size() > 0 and info.has(a[0]):
			return "ok" if begin(a[0], {"who": _grown()} if info[a[0]].get("cast", {}).get("who", "") == "given" else {}) else "-"
		return ", ".join(PackedStringArray(info.keys())))


func start() -> void:
	_town = Omg.mod("settlement")
	Omg.events.on("find_used", _on_find)


func world_begin(p: Dictionary) -> void:
	running = []
	past = {}
	_next = FIRST
	_greeted = false
	_rng = OmgRng.new(int(p.seed) + 907)


func world_end() -> void:
	close()
	running = []


# ---------------------------------------------------------------- Ablauf

func sim_tick(_dt: float) -> void:
	if Omg.tick % 10 != 4 or _town.towns.is_empty():
		return
	for e in running.duplicate():
		if e.who > 0 and _town.person(e.who).is_empty():
			_drop(e)
		elif not e.asked and Omg.tick >= e.due:
			_ask(e)
		elif e.asked and Omg.tick >= e.until:
			# Niemand hat entschieden: Das Dorf nimmt die letzte Antwort, die es sich leisten kann.
			var all := choices(e.id)
			all.reverse()
			for c in all:
				if affordable(e.id, c):
					_notice("tales.missed", {"title": Omg.loc.text("tales.%s.title" % e.id)}, "bad")
					pick(e.id, e.step, c)
					break
			if running.has(e) and e.asked and Omg.tick >= e.until:
				e.until = Omg.tick + TIME
	# Während der ersten Aufgaben kommt nichts dazwischen.
	if Omg.tick >= _next and Omg.rule("tales", true) and not (Omg.mod("quests") != null and Omg.mod("quests").early()):
		_next = Omg.tick + int(GAP[0]) + _rng.below(GAP[1] - GAP[0])
		if not running.any(func(e: Dictionary) -> bool: return e.asked):
			_draw_one()


## Zieht eine Geschichte, die gerade passt: zuerst neue, dann die, die am längsten her sind.
func _draw_one() -> void:
	var fit: Array = []
	for id in info:
		if info[id].has("on") or not _entry(id).is_empty() or not _fits(info[id].get("needs", {})):
			continue
		fit.append([past.get(id, -1), id])
	if fit.is_empty():
		return
	fit.sort()
	var fresh := fit.filter(func(f: Array) -> bool: return f[0] < 0)
	begin(_rng.pick(fresh if not fresh.is_empty() else fit.slice(0, 4))[1])


func _fits(n: Dictionary) -> bool:
	var people: Object = _town.people
	var have: PackedFloat32Array = people.stock(0)
	var sky := Omg.mod("sky")
	for k in n:
		var good := true
		match k:
			"people": good = people.summary(0)[0] >= n[k]
			"day": good = sky != null and sky.day >= n[k]
			"food": good = have[0] >= n[k]
			"stone": good = have[2] >= n[k]
			"food_below": good = have[0] < n[k]
			"temple": good = _town.town(0).get("temple", 0) > 0 or _town.town(0).has("shrine")
			"miracles": good = Omg.mod("miracles") != null
			"creature": good = _beast() != null
			"night": good = sky != null and (sky.hour > 20.0 or sky.hour < 5.0)
		if not good:
			return false
	return true


## Beginnt eine Geschichte. `o.who` gibt die Hauptperson vor, `o.after` verschiebt den Anfang um Sekunden.
func begin(id: String, o: Dictionary = {}) -> bool:
	if not info.has(id) or not _entry(id).is_empty():
		return false
	var cast: Dictionary = info[id].get("cast", {})
	var who := int(o.get("who", 0))
	match cast.get("who", ""):
		"adult": who = _grown()
		"child": who = _someone(5.0, 13.0)
	if cast.has("who") and who <= 0:
		return false
	running.append({"id": id, "step": "start", "who": who, "away": false, "asked": false, "due": Omg.tick + int(float(o.get("after", 0.0)) * Omg.SIM_HZ), "until": 0})
	if not o.has("after"):
		_ask(running.back())
	return true


func _grown() -> int:
	return _someone(20.0, 56.0)


func _someone(from: float, to: float) -> int:
	var fit: Array[int] = []
	for id in _town.people.ids():
		var p: Dictionary = _town.person(id)
		if p.town == 0 and p.age >= from and p.age < to and _town.people.info_i(id)[12] == 0:
			fit.append(id)
	return fit[_rng.below(fit.size())] if not fit.is_empty() else 0


func _on_find(e: Dictionary) -> void:
	for id in info:
		var on: Dictionary = info[id].get("on", {})
		if on.get("find", "") == e.kind and on.get("use", "") == e.use and e.folk > 0 and Omg.rule("tales", true):
			begin(id, {"who": e.folk, "after": on.after})


func _ask(e: Dictionary) -> void:
	if e.away:
		# Wer verreist war, steht wieder auf dem Platz.
		e.away = false
		var c: Vector3 = _town.towns[0].center
		_town.people.release(e.who, c.x + 7.0, c.z + 7.0, 0.0, 0.0)
	e.asked = true
	e.until = Omg.tick + TIME
	var harm: Array = info[e.id].get("cast", {}).get("harm", [])
	if e.step == "start" and not harm.is_empty():
		_town.people.ail(0, int(harm[0]), float(harm[1]))
	Omg.events.send("tale", {"id": e.id, "step": e.step, "pos": place(e.id)})
	var a := Omg.mod("advisors")
	if not _greeted and a != null and a.guide < 0:
		a.tell([["good", "point", "tales.hint"]])
	_greeted = true
	changed.emit()


func _drop(e: Dictionary) -> void:
	running.erase(e)
	past[e.id] = Omg.tick
	changed.emit()


func _entry(id: String) -> Dictionary:
	for e in running:
		if e.id == id:
			return e
	return {}


# ---------------------------------------------------------------- Entscheiden

## Antworten des laufenden Schritts, leer, wenn gerade nichts zu entscheiden ist.
func choices(id: String) -> Array:
	var e := _entry(id)
	if e.is_empty() or not e.asked:
		return []
	var all: Dictionary = info[id].steps[e.step]
	return all.keys().filter(func(c: String) -> bool: return not all[c].has("beast") or _beast() != null)


func affordable(id: String, choice: String) -> bool:
	var u: Dictionary = info[id].steps[_entry(id).step][choice]
	var have: PackedFloat32Array = _town.people.stock(0)
	for i in 3:
		if have[i] < -float(u.get(RES[i], 0)):
			return false
	var m := Omg.mod("miracles")
	return u.get("power", 0) >= 0 or m != null and m.power >= -float(u.power)


func pick(id: String, step: String, choice: String) -> bool:
	var e := _entry(id)
	if e.is_empty() or e.step != step or not choice in choices(id):
		return false
	if not affordable(id, choice):
		_notice("finds.no_food" if Omg.mod("finds") != null else "miracles.too_weak", {}, "bad")
		return false
	var u: Dictionary = info[id].steps[step][choice]
	var args := words(id)
	var at := place(id)
	_apply(e, u, at)
	_notice("tales.%s.%s.%s.end" % [id, step, choice], args, u.get("tone", "good"))
	e.asked = false
	if u.has("next") and running.has(e):
		e.step = u.next
		e.due = Omg.tick + int(float(u.get("in", 60)) * Omg.SIM_HZ)
	else:
		_drop(e)
	Omg.events.send("tale_told", {"id": id, "step": step, "choice": choice})
	changed.emit()
	return true


func _apply(e: Dictionary, u: Dictionary, at: Vector3) -> void:
	var people: Object = _town.people
	for i in 3:
		if u.has(RES[i]):
			people.add_stock(0, i, float(u[RES[i]]))
	if u.has("power") and Omg.mod("miracles") != null:
		Omg.mod("miracles").add_power(float(u.power))
	if u.has("love") or u.has("belief"):
		people.sway(0, float(u.get("belief", 0.0)), float(u.get("love", 0.0)))
	if u.has("push") and Omg.mod("faith") != null:
		for t in _town.towns:
			if t.id > 0:
				Omg.mod("faith").push(t.id, 0 if u.push > 0.0 else 1, absf(u.push))
	if u.has("harm"):
		people.ail(0, int(u.harm[0]), float(u.harm[1]))
	if u.has("heal"):
		people.heal(_town.towns[0].center.x, _town.towns[0].center.z, 160.0, float(u.heal))
		_burst("heal", at + Vector3.UP * 1.5, 5.0)
	if u.has("brave"):
		people.hearten(0, float(u.brave))
	if u.has("join"):
		_town.join(int(u.join[0]), int(u.join[1]))
	if u.has("leave"):
		_send_off(e, int(u.leave))
	if u.has("away") and e.who > 0:
		e.away = people.hold(e.who) == 1
	if u.has("weather") and Omg.mod("sky") != null:
		Omg.mod("sky").set_weather(u.weather)
	if u.has("fire"):
		_kindle(float(u.fire))
	if u.has("trees") and Omg.mod("flora") != null:
		for i in int(u.trees):
			var a := _rng.f() * TAU
			var spot: Vector3 = Omg.mod("terrain").on(at.x + cos(a) * 6.0, at.z + sin(a) * 6.0)
			if _town._free(spot, 1.2):
				Omg.mod("flora").plant(ORCHARD, spot, 0.9, 0.4, a)
	if u.has("calm_raids") and Omg.mod("finds") != null:
		Omg.mod("finds")._theft = maxi(Omg.mod("finds")._theft, Omg.tick + int(u.calm_raids))
	var c: Object = _beast()
	if c != null:
		if u.has("bond"):
			c.mind.mood.bond = clampf(c.mind.mood.bond + float(u.bond), 0.0, 1.0)
		if u.has("might"):
			c.might = minf(c.might + float(u.might), 1.0)
	if u.has("deed"):
		var cruel: bool = u.deed in ["plunder", "sacrifice", "wrath", "creature_bad"]
		_town.deed(u.deed, at, 90.0, -0.4 if cruel else 0.4, 0.4, 0.4)


## Wer geht, zieht zu den Nachbarn; ohne Nachbarn verlässt er die Insel.
func _send_off(e: Dictionary, n: int) -> void:
	var first: int = e.who if e.who > 0 and n == 1 else 0
	for i in n:
		var id: int = first if first > 0 else _town.people.restless(0)
		if id > 0:
			_town.people.banish(id)
	if first > 0:
		e.who = 0


func _kindle(amount: float) -> void:
	var build := Omg.mod("structures")
	var homes: Array = _town.towns[0].homes.filter(func(h: int) -> bool: return build.list.has(h) and build.list[h].done and build.STYLES[build.list[h].style].burn > 0.0)
	if not homes.is_empty():
		build.ignite(homes[_rng.below(homes.size())], amount)


func _beast() -> Object:
	var life := Omg.mod("life")
	return life.list.values()[0] if life != null and not life.list.is_empty() else null


# ---------------------------------------------------------------- Auskunft

## Wo die Geschichte spielt.
func place(id: String) -> Vector3:
	var e := _entry(id)
	var t: Dictionary = _town.towns[0]
	match info[id].get("cast", {}).get("place", "square"):
		"who":
			var p: Dictionary = _town.person(e.get("who", 0))
			if not p.is_empty() and not e.away:
				return p.pos
		"creature":
			if _beast() != null:
				return _beast().pos
		"temple":
			if t.has("shrine"):
				return t.shrine
		"store":
			var b: Object = Omg.mod("structures").list.get(t.get("store", 0))
			if b != null:
				return b.at.origin
	return t.center


## Namen für die Texte einer laufenden Geschichte.
func words(id: String) -> Dictionary:
	var e := _entry(id)
	var p: Dictionary = _town.person(e.who) if e.get("who", 0) > 0 else {}
	var c: Object = _beast()
	return {"name": p.get("name", "?"), "g": "f" if p.get("female", false) else "m", "town": _town.towns[0].name, "beast": c.name if c != null else "?", "n": 2}


## Preis und Folgen einer Antwort in einer Zeile: "−20 Nahrung, Zuneigung".
func price(id: String, choice: String) -> String:
	var u: Dictionary = info[id].steps[_entry(id).step][choice]
	var out: Array[String] = []
	for k in ["power"] + RES:
		if u.has(k):
			out.append("%s%d %s" % ["+" if u[k] > 0 else "−", absi(int(u[k])), Omg.loc.text("finds.unit." + k)])
	for k in COUNTED:
		if u.has(k):
			out.append("%d %s" % [int(u[k][0] if u[k] is Array else u[k]), Omg.loc.text("tales.gain." + k)])
	for k in NAMED:
		if u.has(k):
			var sign_: String = ("+" if u[k] > 0.0 else "−") if u[k] is float and k in ["love", "belief", "push", "bond"] else ""
			out.append(sign_ + Omg.loc.text("tales.gain." + k))
	return ", ".join(out)


## Zeilen für die Aufgabentafel.
func view() -> Array:
	var out: Array = []
	for e in running:
		if e.asked:
			out.append({"id": "tale:" + e.id, "tale": e.id, "sign": info[e.id].sign, "side": true, "title": "tales.%s.title" % e.id, "text": "tales.open", "have": float(e.until - Omg.tick), "need": float(TIME), "count": false, "bar": true})
	return out


## Hinweise in der Welt: Wo jemand auf eine Antwort wartet, siehe OmgAlerts.
func alerts() -> Array:
	return running.filter(func(e: Dictionary) -> bool: return e.asked).map(func(e: Dictionary) -> Dictionary:
		return {"id": "tale:" + e.id, "pos": place(e.id), "sign": info[e.id].sign, "tone": "", "level": 1, "text": "tales.%s.title" % e.id, "args": {}, "open": open.bind(e.id)})


# ---------------------------------------------------------------- Fenster

func open(id: String) -> void:
	close()
	if choices(id).is_empty():
		return
	var at := place(id)
	if Omg.mod("discovery") != null and not Omg.mod("discovery").knows(at):
		at = _town.towns[0].center      # wer im Nebel steckt, wird nicht gezeigt
	if Omg.mod("camera") != null:
		Omg.mod("camera").fly(Omg.mod("terrain").on(at.x, at.z), 38.0, 1.4)
	_window = OmgTaleWindow.new()
	_window.setup(self, id)
	add_child(_window)


func close() -> void:
	if _window != null:
		_window.queue_free()
		_window = null


func _unhandled_input(e: InputEvent) -> void:
	if _window != null and e.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _notice(key: String, args: Dictionary, tone: String) -> void:
	Omg.events.send("notice", {"key": key, "args": args, "tone": tone})


func _burst(kind: String, at: Vector3, size: float) -> void:
	if Omg.mod("fx") != null:
		Omg.mod("fx").burst(kind, at, size)


func save_state() -> Dictionary:
	return {"running": running, "past": past, "next": _next, "greeted": _greeted, "rng": _rng.state}


func load_state(s: Dictionary) -> void:
	close()
	running = s.running.filter(func(e: Dictionary) -> bool: return info.has(e.id) and info[e.id].steps.has(e.step))
	past = s.past
	_next = s.next
	_greeted = s.greeted
	_rng.state = s.rng
	changed.emit()
