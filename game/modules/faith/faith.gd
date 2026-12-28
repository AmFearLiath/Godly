extends OmgModule
## Wem die Dörfer glauben, und der Rivale Grollmar, der um denselben Glauben wirbt.
##
## Jede Tat vor Zeugen hebt den Einfluss des Gottes, der sie tat. Wiederholung nutzt sich ab.
## Der Rivale spielt nach denselben Regeln: eigene Kraft aus eigenen Gläubigen, dieselben
## Wunder zum selben Preis, eine Hand, die sichtbar über das Land zieht und sich stören lässt.

signal won(town: int, god: int)
signal spoke(key: String)

const NEAR := 140.0
const HOME_FLOOR := 0.35                ## so viel Glaube bleibt dem Stammdorf immer

var data: Dictionary = {}
var grip: Dictionary = {}               ## Dorf -> [Einfluss des Spielers, Einfluss des Rivalen]
var foe: Dictionary = {}
var view: Node3D
var parley := OmgParley.new(self)       ## Gespräche, Waffenruhe, Wetten
var _worn: Dictionary = {}              ## "Gott:Dorf:Tat" -> Abnutzung
var _rng := OmgRng.new()
var _town: OmgModule
var _build: OmgModule
var _ground: OmgModule


func setup() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://modules/faith/faith.json"))
	Omg.events.define("converted", {"town": TYPE_INT, "god": TYPE_INT, "from": TYPE_INT})
	Omg.events.define("raid", {"town": TYPE_INT, "target": TYPE_INT, "men": TYPE_INT})
	Omg.events.define("raid_over", {"town": TYPE_INT, "hits": TYPE_INT, "beaten": TYPE_BOOL})
	Omg.events.define("rival_hit", {"pos": TYPE_VECTOR3})
	Omg.events.define("rival_beaten", {})
	Omg.tools.add_command("rival", "faith.command", func(a: Array) -> String:
		match a[0] if a.size() > 0 else "":
			"wake": wake()
			"raid": _raid()
			"anger": foe.anger = 1.0
		return str(foe))


func start() -> void:
	_town = Omg.mod("settlement")
	_build = Omg.mod("structures")
	_ground = Omg.mod("terrain")
	Omg.events.on("deed", _on_deed)
	Omg.events.on("assault", _on_assault)
	Omg.events.on("miracle", _on_miracle)
	Omg.actions.define("parley", func(e: Dictionary, _who: int) -> bool: return parley.say(e.what), {"right": "miracle", "rate": 2.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("what") is String and (e.what in OmgParley.WAYS or e.what in ["yes", "no"])})


func world_begin(p: Dictionary) -> void:
	_rng = OmgRng.new(int(p.seed) + 71)
	grip.clear()
	_worn.clear()
	var r: Dictionary = data.rival
	foe = {"awake": false, "beaten": false, "wait": 900, "power": float(r.power), "anger": 0.0, "next": int(r.first), "pos": _ground.place("ruin") + Vector3.UP * 26.0, "plan": {}, "raid": {}, "rest": 0, "last": ""}


func world_ready() -> void:
	for t in _town.towns:
		grip[t.id] = [1.0 if t.god == 0 else 0.0, 1.0 if t.god == 1 else 0.0]


func world_end() -> void:
	parley.close()
	if view != null:
		view.queue_free()
		view = null


# ---------------------------------------------------------------- Einfluss

func _on_deed(e: Dictionary) -> void:
	var t: Dictionary = _town.town_at(e.pos, NEAR)
	if t.is_empty() or e.seen <= 0 or not grip.has(t.id):
		return
	var n: float = maxf(_town.people.summary(t.id)[0], 1.0)
	var key := "%d:%d:%s" % [e.god, t.id, e.kind]
	var worn: float = _worn.get(key, 0.0)
	_worn[key] = worn + 1.0
	push(t.id, e.god, float(data.impress.get(e.kind, 0.05)) * float(OmgFolks.of(t).likes.get(e.kind, 1.0)) * clampf(e.seen / (n * 0.35), 0.15, 1.0) / (1.0 + worn * 0.7) * _touch_of(e))
	if e.god == 0 and t.god != 0:
		foe.anger = minf(foe.anger + (0.2 if t.god == 1 and e.valence < 0.0 else 0.05), 1.0)
		if t.god == 1 and e.valence < 0.0:
			parley.broke()


## Ein geliebter Gott gewinnt fremde Dörfer leichter mit Güte, ein gefürchteter leichter mit Schrecken.
func _touch_of(e: Dictionary) -> float:
	var being := Omg.mod("alignment")
	if e.god != 0 or being == null or e.valence == 0.0:
		return 1.0
	return being.factor("charm" if e.valence > 0.0 else "terror")


## Verschiebt den Einfluss in einem Dorf; bei vollem Vorsprung wechselt es den Gott.
func push(id: int, god: int, amount: float) -> void:
	var g: Array = grip[id]
	var other := 1 - god
	g[other] = maxf(g[other] - amount * 0.7, HOME_FLOOR if id == 0 and other == 0 else 0.0)
	g[god] = minf(g[god] + amount, 1.0)
	var t: Dictionary = _town.town(id)
	if t.god != god and g[god] >= 1.0 and g[other] <= 0.3:
		if OmgFolks.of(t).has("owl") and not _owl_awake():
			if t.get("asks", -1) != god:
				t.asks = god
				Omg.events.send("notice", {"key": "faith.owl.waits", "args": {"town": t.name}, "tone": "good" if god == 0 else "bad"})
		else:
			_convert(t, god)


## Das Nebelvolk fragt vor jeder großen Entscheidung die Eule. Bei Tag schläft sie.
func _owl_awake() -> bool:
	var sky := Omg.mod("sky")
	return sky == null or sky.hour >= 20.0 or sky.hour < 6.0


## Abends antwortet die Eule: Wer dann noch klar vorn liegt, bekommt das Dorf.
func _ask_owl(t: Dictionary) -> void:
	var god: int = t.asks
	t.erase("asks")
	if t.god == god:
		return
	if grip[t.id][god] >= 0.7 and grip[t.id][1 - god] <= 0.45:
		Omg.events.send("notice", {"key": "faith.owl.yes", "args": {"town": t.name}, "tone": "good" if god == 0 else "bad"})
		_convert(t, god)
	else:
		Omg.events.send("notice", {"key": "faith.owl.no", "args": {"town": t.name}, "tone": "bad" if god == 0 else "good"})


func _convert(t: Dictionary, god: int) -> void:
	var was: int = t.god
	t.god = god
	grip[t.id] = [1.0 if god == 0 else 0.0, 1.0 if god == 1 else 0.0]
	_town.people.set_foreign(t.id, int(god != 0))
	_town.people.sway(t.id, 0.4, 0.35)
	if not foe.raid.is_empty() and foe.raid.from == t.id:
		_end_raid(true)
	won.emit(t.id, god)
	Omg.events.send("converted", {"town": t.id, "god": god, "from": was})
	Omg.events.send("notice", {"key": "faith.won" if god == 0 else "faith.lost", "args": {"town": t.name}, "tone": "good" if god == 0 else "bad"})
	if god == 0 and was == 1:
		if _own().is_empty():
			_say("beaten")
			foe.awake = false
			foe.beaten = true
			foe.plan = {}
			Omg.events.send("rival_beaten", {})
		else:
			_say("losing")


func _own() -> Array:
	return _town.towns.filter(func(t: Dictionary) -> bool: return t.god == 1)


# ---------------------------------------------------------------- Der Rivale

func wake() -> void:
	if not foe.awake and not foe.beaten:
		foe.awake = true
		_say("hello")


func _say(topic: String) -> void:
	spoke.emit("faith.say.%s.%d" % [topic, 1 + _rng.below(int(data.rival.says[topic]))])


func sim_tick(_dt: float) -> void:
	if Omg.tick % 10 != 5 or grip.is_empty():
		return
	for k in _worn.keys():
		_worn[k] *= 0.985
		if _worn[k] < 0.02:
			_worn.erase(k)
	for t in _town.towns:
		var g: Array = grip[t.id]
		for i in 2:
			g[i] = clampf(g[i] + (0.0025 if t.god == i else -0.0012), 0.0, 1.0)
		if t.has("asks") and _owl_awake():
			_ask_owl(t)
		# Ohne Tempel verblasst der Glaube an den fernen Gott.
		if t.god == 1 and _build.whole(int(t.get("temple", -1))) < 0.35:
			g[1] = maxf(g[1] - 0.008, 0.0)
	if Omg.rule("rival", true) and not foe.beaten:
		if not foe.awake:
			foe.wait -= 1
			if foe.wait <= 0:
				wake()
		else:
			_live()
			parley.tick()


func _live() -> void:
	var gain := 0.05
	for t in _own():
		var s: PackedFloat32Array = _town.people.summary(t.id)
		gain += _town.people.take_belief(t.id) * 4.0 + s[0] * 0.5 * 0.006
	foe.power = minf(foe.power + gain * float(Omg.rule("rival_power")), data.rival.limit)
	foe.anger = maxf(foe.anger - 0.0015, 0.0)
	foe.rest = maxi(foe.rest - 1, 0)
	if not foe.raid.is_empty():
		_lead_raid()
	if not foe.plan.is_empty():
		var to: Vector3 = foe.plan.at + Vector3.UP * 17.0
		foe.pos = foe.pos.move_toward(to, data.rival.reach)
		if foe.pos.distance_to(to) < 2.0:
			foe.plan.wait -= 1
			if foe.plan.wait <= 0:
				_perform()
		return
	foe.next -= 1
	if foe.next <= 0:
		foe.next = _rng.below(int(data.rival.pause[1]) - int(data.rival.pause[0])) + int(data.rival.pause[0])
		_choose()


## Wägt ab, was gerade am meisten bringt. Jede Möglichkeit hat einen Grund und einen Preis.
func _choose() -> void:
	var out: Array = []
	var info: Dictionary = Omg.mod("miracles").info
	var add := func(why: String, kind: String, at: Vector3, score: float) -> void:
		var key := "1:%d:%s" % [_town.town_at(at).id, info[kind].deed[0]]
		out.append([score / (1.0 + float(_worn.get(key, 0.0)) * 0.5) + _rng.f() * 0.2, why, kind, at])
	for t in _town.towns:
		var s: PackedFloat32Array = _town.people.summary(t.id)
		var at := _ground.on(t.center.x + _rng.between(-14.0, 14.0), t.center.z + _rng.between(-14.0, 14.0)) as Vector3
		if t.god == 1:
			add.call("care", "food", at, clampf(1.4 - _town.people.stock(t.id)[0] / maxf(s[0], 1.0), 0.05, 1.2))
			add.call("care", "heal", at, 0.12)
			for id in _build.list:
				if _build.list[id].town == t.id and _build.list[id].fire > 0.1:
					add.call("care", "rain", _build.list[id].at.origin, 1.5)
					break
		elif t.id != 0:
			for k in ["food", "heal", "forest", "rain", "lightning"]:
				add.call("woo", k, at, 0.45 + grip[t.id][0] * 0.4 + (0.3 if foe.get("deal", {}).get("bet", {}).get("town", -1) == t.id else 0.0))
		if t.god == 0 and foe.anger > 0.25 and parley.peace() <= 0:
			var homes: Array = t.homes.filter(func(h: int) -> bool: return _build.list.has(h))
			if homes.size() > 0:
				add.call("punish", "lightning", _build.list[_rng.pick(homes)].at.origin, foe.anger * 1.1)
	if foe.anger > 0.45 and foe.rest == 0 and foe.raid.is_empty():
		out.append([foe.anger, "raid", "", Vector3.ZERO])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for o in out:
		if o[1] == "raid":
			if _raid():
				return
		elif o[0] > 0.2 and foe.power >= info[o[2]].cost:
			foe.plan = {"why": o[1], "kind": o[2], "at": o[3], "wait": 3}
			if o[1] != foe.last or _rng.chance(0.4):
				_say(o[1])
			foe.last = o[1]
			return


func _perform() -> void:
	var p: Dictionary = foe.plan
	foe.plan = {}
	foe.power -= Omg.mod("miracles").info[p.kind].cost
	if p.why == "punish":
		foe.anger = maxf(foe.anger - 0.35, 0.0)
	Omg.mod("miracles").cast(p.kind, p.at, true, 1)


## Wer die fremde Hand mit Blitz oder Feuer trifft, vertreibt sie.
func _on_miracle(e: Dictionary) -> void:
	if e.god != 0 or not foe.awake or not Omg.mod("miracles").element(e.kind) in ["lightning", "fireball"]:
		return
	if Vector2(e.pos.x - foe.pos.x, e.pos.z - foe.pos.z).length() < 18.0:
		foe.plan = {}
		foe.power = maxf(foe.power - 40.0, 0.0)
		foe.anger = minf(foe.anger + 0.12, 1.0)
		foe.next = 24
		foe.pos += Vector3.UP * 14.0
		_say("hit")
		parley.broke()
		Omg.events.send("rival_hit", {"pos": foe.pos})


# ---------------------------------------------------------------- Überfall

## Ruft die Männer eines Rivalendorfs zu den Waffen und schickt sie zum nächsten Haus des Spielers.
func _raid() -> bool:
	var own := _own()
	if parley.peace() > 0:
		return false                         # Grollmar hält sein Wort
	# Im dichten Nebel verläuft sich jeder Überfall, bevor er beginnt.
	if Omg.mod("sky") != null and Omg.mod("sky").fog > 0.5 or own.is_empty() or not foe.raid.is_empty():
		return false
	var from: Dictionary = own[0]
	var goal := 0
	var best := 1e9
	for t in _town.towns:
		if t.god != 0:
			continue
		for h in t.homes:
			if _build.list.has(h) and _build.whole(h) > 0.5:
				var d: float = _build.list[h].at.origin.distance_to(from.center)
				if d < best:
					best = d
					goal = h
	var r: Dictionary = data.rival.raid
	if goal == 0:
		return false
	var men: int = _town.people.draft(from.id, clampi(int(r.min) + int(foe.anger * 10.0), int(r.min), int(r.max)))
	if men < 4:
		_town.people.draft(from.id, -99)
		return false
	var b: Object = _build.list[goal]
	var id: int = _town.site(_town.TARGET, b.at.origin, b.radius + 1.5, 40, 0.0, from.id)
	_town.people.set_target(from.id, id)
	foe.raid = {"from": from.id, "town": b.town, "house": goal, "site": id, "left": int(r.time), "hits": 0, "men": men}
	foe.anger = maxf(foe.anger - 0.3, 0.0)
	_say("raid")
	Omg.events.send("raid", {"town": b.town, "target": goal, "men": men})
	return true


func _lead_raid() -> void:
	var r: Dictionary = foe.raid
	r.left -= 1
	r.men = _town.people.jobs(r.from)[8]
	if r.men <= 1:
		_end_raid(true)
	elif r.left <= 0 or r.hits >= data.rival.raid.hits or not _build.list.has(r.house) or _build.whole(r.house) < 0.3:
		_end_raid(r.hits == 0)


func _on_assault(e: Dictionary) -> void:
	if foe.raid.is_empty() or e.town != foe.raid.from:
		return
	foe.raid.hits += 1
	var safe: float = Omg.mod("works").guard.get(foe.raid.town, 0.0) if Omg.mod("works") != null else 0.0
	_build.strike(e.pos + Vector3.UP * 1.2, 5.0 * (1.0 - safe), 2.2)
	var loot: float = minf(_town.people.stock(foe.raid.town)[0], 9.0 * (1.0 - safe))
	_town.people.add_stock(foe.raid.town, 0, -loot)
	_town.people.add_stock(foe.raid.from, 0, loot)


func _end_raid(beaten: bool) -> void:
	var r: Dictionary = foe.raid
	foe.raid = {}
	foe.rest = int(data.rival.raid.rest)
	_town.people.set_target(r.from, 0)
	_town.people.draft(r.from, -99)
	_town.people.remove_site(r.site)
	if foe.awake:
		_say("raid_lost" if beaten else "raid_won")
	Omg.events.send("raid_over", {"town": r.town, "hits": r.hits, "beaten": beaten})


# ---------------------------------------------------------------- Die fremde Hand

func _process(delta: float) -> void:
	if Omg.is_headless() or foe.is_empty() or not foe.awake:
		if view != null:
			view.visible = false
		return
	if view == null:
		view = OmgHandView.make("", Color.WHITE, 1.0)
		view.scale = Vector3.ONE * 7.0
		add_child(view)
		view.global_position = foe.pos
	view.visible = true
	var to: Vector3 = foe.pos + Vector3(sin(Time.get_ticks_msec() * 0.0009) * 1.2, sin(Time.get_ticks_msec() * 0.0016) * 0.8, 0)
	var way := to - view.global_position
	view.global_position = view.global_position.move_toward(to, delta * data.rival.reach * maxf(Omg.speed, 1.0))
	if Vector2(way.x, way.z).length() > 3.0:
		view.rotation.y = lerp_angle(view.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-delta * 4.0))
	var pose := "rest"
	if not foe.plan.is_empty():
		pose = "cast" if way.length() < 6.0 else ("fist" if foe.plan.why == "punish" else "point")
	view.get_meta("pose").toward(pose, 1.0 - exp(-delta * 6.0))


func save_state() -> Dictionary:
	return {"grip": grip.duplicate(true), "foe": foe.duplicate(true), "worn": _worn, "rng": _rng.state}


func load_state(s: Dictionary) -> void:
	grip = s.grip
	foe = s.foe
	_worn = s.worn
	_rng.state = s.rng


## Hinweise in der Welt: laufender Überfall auf ein eigenes Dorf, siehe OmgAlerts.
func alerts() -> Array:
	if foe.get("raid", {}).is_empty() or not _build.list.has(foe.raid.house):
		return []
	var t: Dictionary = _town.town(foe.raid.town)
	return [{"id": "raid:%d" % foe.raid.site, "pos": _build.list[foe.raid.house].at.origin, "sign": "sword", "tone": "bad", "level": 3, "text": "alerts.raid", "args": {"town": t.name}}] if not t.is_empty() and t.god == 0 else []


func _unhandled_input(e: InputEvent) -> void:
	if parley.is_shown() and e.is_action_pressed("ui_cancel"):
		parley.close()
		get_viewport().set_input_as_handled()
