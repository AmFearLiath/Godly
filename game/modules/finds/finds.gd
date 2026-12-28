class_name OmgFinds
extends OmgModule
## Funde auf der Insel: Wrack, Heiligtum, Truhe, Gerippe, vergessener Gott und ein Lager von
## Wegelagerern. Jeder Fund stellt vor eine Wahl, die gut oder böse ausgehen kann. Wegelagerer
## überfallen Karren und Kundschafter, bis ein Wunder, ein Felsen oder die Kreatur sie vertreibt.

const APART := 85.0                     ## Abstand zwischen zwei Funden
const FAR := 125.0                      ## Abstand zu jedem Dorf
const GLADE := 7.0                      ## so breit ist der freie Rand um einen Fund
const LURK := 34.0                      ## so weit lauern Wegelagerer
const FIRST := 9000                     ## Takt des ersten Diebstahls
const EVERY := 5400                     ## Takte zwischen zwei Diebstählen
const REACH := 420.0                    ## so weit ziehen sie zum Stehlen
const SPRING := 600                     ## ein geweihtes Heiligtum gibt alle so viele Takte Kraft
const NERVE := 40                       ## so viele Takte halten sie einer Kreatur stand
const SCARED := 15.0
const RES := ["food", "wood", "stone"]

var list: Dictionary = {}               ## Nummer -> {id, kind, at, yaw, found, used, fear}
var info: Dictionary = {}
var _next := 1
var _theft := FIRST
var _checked := false
var _town: OmgModule
var _build: OmgModule
var _ground: OmgModule
var _map: OmgModule
var gang: OmgGang                       ## die Leute aus dem Lager
var _views: Dictionary = {}             ## Nummer -> [Knoten, gezeigter Zustand]


func setup() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://modules/finds/finds.json"))
	for k in info:
		if info[k].has("is"):
			info[k] = info[info[k]["is"]]
	Omg.events.define("found", {"id": TYPE_INT, "kind": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("find_used", {"id": TYPE_INT, "kind": TYPE_STRING, "use": TYPE_STRING, "pos": TYPE_VECTOR3, "folk": TYPE_INT})
	Omg.events.define("gang_fight", {"id": TYPE_INT, "town": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("gang_near", {"id": TYPE_INT, "town": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("gang_over", {"id": TYPE_INT, "town": TYPE_INT, "beaten": TYPE_BOOL})
	gang = OmgGang.new(self)
	add_child(gang)
	Omg.actions.define("find_use", func(e: Dictionary, _who: int) -> bool: return use(e.id, e.use), {"right": "miracle", "rate": 2.0, "check":
		func(e: Dictionary, _who: int) -> bool: return e.get("id") is int and list.has(e.id) and e.get("use") is String and e.use in uses(e.id)})
	Omg.tools.add_command("find", "finds.command", func(a: Array) -> String:
		var out := ""
		for f in list.values():
			if a.is_empty() or f.kind == a[0]:
				if _map != null:
					_map.reveal(f.at, 40.0)
				out += "%s %d %d\n" % [f.kind, f.at.x, f.at.z]
		return out)


func start() -> void:
	_town = Omg.mod("settlement")
	_build = Omg.mod("structures")
	_ground = Omg.mod("terrain")
	_map = Omg.mod("discovery")
	if Omg.mod("miracles") != null:
		Omg.events.on("miracle", _on_miracle)
	if Omg.mod("things") != null:
		Omg.mod("things").hit.connect(_on_hit)


func world_begin(_p: Dictionary) -> void:
	list = {}
	_next = 1
	_theft = FIRST
	_checked = false


func world_ready() -> void:
	if not Omg.rule("finds", true):
		return
	var rng := OmgRng.new(int(Omg.world.seed) + 4211)
	for k in info:
		var at := _spot(rng, info[k])
		if at != Vector3.INF:
			_put(k.trim_suffix("2"), at, rng.between(0.0, TAU))


func world_end() -> void:
	for id in _views:
		_views[id][0].queue_free()
	_views.clear()
	gang.clear()
	list = {}


# ---------------------------------------------------------------- Orte

## Ebener, trockener Platz fernab der Dörfer; auf kleinen Inseln darf es enger werden.
func _spot(rng: OmgRng, k: Dictionary) -> Vector3:
	for i in 900:
		var ease_ := 1.0 - i / 900.0 * 0.55
		var x: float = rng.between(-1.0, 1.0) * _ground.half * 0.94
		var z: float = rng.between(-1.0, 1.0) * _ground.half * 0.94
		var at: Vector3 = _ground.on(x, z)
		if not (at.y > 0.7 and at.y < 2.6 if k.get("shore", false) else at.y > 3.0):
			continue
		if _town.people.passable(x, z) == 0 or not _even(at, k.size, k.get("shore", false)):
			continue
		if _town.towns.any(func(t: Dictionary) -> bool: return _flat(t.center, at) < FAR * ease_ or _flat(t.quarry, at) < 45.0):
			continue
		if list.values().any(func(f: Dictionary) -> bool: return _flat(f.at, at) < APART * ease_):
			continue
		if _ground.info.places.values().any(func(p: Array) -> bool: return Vector2(p[0] - x, p[2] - z).length() < 38.0) or _town.way_under(at, k.size + 2.0):
			continue
		return at
	return Vector3.INF


func _even(at: Vector3, r: float, shore: bool) -> bool:
	var lo := 1e9
	var hi := -1e9
	for i in 8:
		var q := at + Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * r
		var h: float = _ground.height(q.x, q.z)
		if not shore and _ground.is_wet(q.x, q.z):
			return false
		lo = minf(lo, h)
		hi = maxf(hi, h)
	return hi - lo < r * 0.55


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _put(kind: String, at: Vector3, yaw: float) -> void:
	list[_next] = {"id": _next, "kind": kind, "at": at, "yaw": yaw, "found": false, "used": "", "fear": 0}
	_next += 1


## Räumt den Platz; bei alten Spielständen weicht ein Fund, wo inzwischen ein Haus steht.
func _settle() -> void:
	_checked = true
	for f in list.values():
		var r: float = info[f.kind].size
		if not _build.near(f.at, r + 4.0).is_empty():
			list.erase(f.id)
			continue
		_ground.flatten(f.at, r, f.at.y, 4.0)
		var flora := Omg.mod("flora")
		if flora != null:
			# Eine Lichtung, damit man den Fund auch von oben sieht.
			for id in flora.around(f.at, r + GLADE):
				flora.take(id)
		_town.people.mark_block(f.at.x, f.at.z, r * 0.7, 1)


## Steht hier etwas, das keinem Neubau weichen soll?
func near(at: Vector3, r: float) -> bool:
	return list.values().any(func(f: Dictionary) -> bool: return _flat(f.at, at) < r + info[f.kind].size)


## Nächster bekannter Fund, über den noch nicht entschieden ist, sonst INF.
func open_one() -> Vector3:
	for f in list.values():
		if f.found and f.used == "":
			return f.at
	return Vector3.INF


# ---------------------------------------------------------------- Ablauf

func sim_tick(dt: float) -> void:
	if not _checked:
		_settle()
	for f in list.values():
		if f.kind == "bandits":
			gang.step(f, dt)
	if Omg.tick % 10 != 6:
		return
	for f in list.values():
		if not f.found and (_map == null or _map.knows(f.at)):
			_reveal(f)
		if f.used == "restore" and Omg.tick % SPRING == 6 and Omg.mod("miracles") != null:
			Omg.mod("miracles").add_power(8.0)
			_burst("magic", f.at + Vector3.UP * 2.0, 1.6)
		if f.kind == "bandits":
			_watch(f)
	if Omg.tick >= _theft:
		_theft = Omg.tick + EVERY
		for f in list.values():
			if f.kind == "bandits":
				_plot(f)


func _reveal(f: Dictionary) -> void:
	f.found = true
	# Ist die ganze Insel von Anfang an bekannt, gibt es nichts zu melden.
	if _map != null and _map._open:
		return
	Omg.events.send("found", {"id": f.id, "kind": f.kind, "pos": f.at})
	_say("finds.found." + f.kind, {}, "bad" if f.kind == "bandits" else "good")
	_chat("finds.talk.%s" % f.kind, [["good", "point"], ["bad", "laugh"]])


## Vor einer Kreatur halten auch Wegelagerer nicht lange stand.
func _watch(f: Dictionary) -> void:
	var life := Omg.mod("life")
	if life == null:
		return
	var c: Object = life.closest(f.at)
	var there: bool = c != null and _flat(c.pos, f.at) < SCARED + 2.0 * c.size()
	f.fear = f.fear + 10 if there else maxi(f.fear - 5, 0)
	if f.fear >= NERVE:
		_rout(f, "finds.routed.creature", {"name": c.name})


## Wegelagerer ziehen los und holen sich Essen aus dem nächsten Dorf ohne Wachturm.
func _plot(f: Dictionary) -> void:
	if not f.get("gang", {}).is_empty():
		return
	var best: Dictionary = {}
	var near_ := REACH
	for t in _town.towns:
		var d := _flat(t.center, f.at)
		if f.used == "hire" and t.god == 0 or d >= near_ or _guarded(t.id):
			continue
		near_ = d
		best = t
	if not best.is_empty():
		gang.set_out(f, best)


## Der Zug steht am Vorratsplatz: Wie viel nimmt er mit?
func grab(f: Dictionary, town: int, greed := 1.0) -> float:
	var t: Dictionary = _town.town(town)
	if _guarded(town):
		if t.god == 0:
			_say("finds.watched", {"town": t.name}, "good")
		return 0.0
	var n: float = minf(_town.people.stock(town)[0] * 0.15, 40.0) * greed
	if n < 3.0:
		return 0.0
	_town.people.add_stock(town, 0, -n)
	if f.used != "hire" and t.god == 0:
		_say("finds.stolen", {"n": roundi(n), "town": t.name}, "bad")
		# Die Spur führt zum Lager: So weiß der Spieler, wo er ansetzen kann.
		if _map != null:
			_map.reveal(f.at, 44.0)
	return n


## Der Zug ist zurück am Lager.
func home(f: Dictionary, g: Dictionary) -> void:
	if f.get("lost", 0) >= gang.ENOUGH and f.used == "":
		_rout(f, "finds.gave_up", {})
		return
	if g.loot <= 0.0:
		return
	if f.used == "hire":
		_town.people.add_stock(0, 0, g.loot)
		_say("finds.shared", {"n": roundi(g.loot), "town": _town.town(g.town).name}, "good")
	else:
		f.loot = f.get("loot", 0.0) + g.loot


func _guarded(town: int) -> bool:
	return _build.list.values().any(func(b: Object) -> bool: return b.kind == "watchtower" and b.town == town and b.done)


## Lauern an dieser Stelle Wegelagerer, die dem eigenen Volk nicht gehorchen? Dann springen sie auf.
func danger(at: Vector2) -> bool:
	for f in list.values():
		if f.kind == "bandits" and f.used == "" and Vector2(f.at.x, f.at.z).distance_to(at) < LURK:
			f.ambush = [at, Omg.tick]
			return true
	return false


func _on_miracle(e: Dictionary) -> void:
	if not Omg.mod("miracles").element(e.kind) in ["fireball", "lightning"]:
		return
	for f in list.values():
		if f.kind != "bandits" or gang.struck(f, e.pos, gang.HIT):
			continue
		if _flat(f.at, e.pos) < 10.0:
			_burst("smoke", f.at + Vector3.UP, 3.0)
			_rout(f, "finds.routed.wrath", {})


func _on_hit(_t: OmgThing, _other: RID, at: Vector3, energy: float) -> void:
	if energy < 25.0:
		return
	for f in list.values():
		if f.kind != "bandits" or gang.struck(f, at, 5.0):
			continue
		if _flat(f.at, at) < info.bandits.size + 1.0:
			_rout(f, "finds.routed.wrath", {})


## Das Lager ist aufgegeben; die Beute kommt dem eigenen Dorf zugute.
func _rout(f: Dictionary, key: String, args: Dictionary) -> void:
	_burst("splinters", f.at + Vector3.UP, 3.0)
	_town.people.add_stock(0, 0, 40.0 + f.get("loot", 0.0) + f.get("gang", {}).get("loot", 0.0))
	_town.people.add_stock(0, 1, 30.0)
	_say(key, args, "good")
	_drop(f)
	Omg.events.send("find_used", {"id": f.id, "kind": f.kind, "use": "rout", "pos": f.at, "folk": 0})


func _drop(f: Dictionary) -> void:
	gang.over(f, true)
	list.erase(f.id)
	_town.people.mark_block(f.at.x, f.at.z, info[f.kind].size * 0.7, 0)


# ---------------------------------------------------------------- Entscheiden

func uses(id: int) -> Array:
	var f: Dictionary = list.get(id, {})
	return info[f.kind].uses.keys() if not f.is_empty() and f.found and f.used == "" else []


## Was eine Wahl kostet oder bringt, als Text: "−40 Glaubenskraft".
func price(kind: String, how: String) -> String:
	var u: Dictionary = info[kind].uses[how]
	var out: Array[String] = []
	for k in ["power"] + RES:
		if u.has(k):
			out.append("%s%d %s" % ["+" if u[k] > 0 else "−", absi(int(u[k])), Omg.loc.text("finds.unit." + k)])
	return ", ".join(out)


func use(id: int, how: String) -> bool:
	if not how in uses(id):
		return false
	var f: Dictionary = list[id]
	var u: Dictionary = info[f.kind].uses[how]
	var miracles := Omg.mod("miracles")
	if u.get("power", 0) < 0 and (miracles == null or miracles.power < -u.power):
		_say("miracles.too_weak", {}, "bad")
		return false
	for i in 3:
		if _town.people.stock(0)[i] < -float(u.get(RES[i], 0)):
			_say("finds.no_food", {}, "bad")
			return false
	if miracles != null and u.has("power"):
		miracles.add_power(float(u.power))
	for i in 3:
		if u.has(RES[i]):
			_town.people.add_stock(0, i, float(u[RES[i]]))
	f.used = how
	var args := {}
	var life := Omg.mod("life")
	match how:
		"rescue": args.n = _welcome(f, 3, 1)
		"settle": args.n = _welcome(f, 4, 0)
		"restore", "honour", "share":
			_town.people.sway(0, 0.06, 0.05)
			_burst("heal", f.at + Vector3.UP * 2.0, 4.0)
			if how == "honour" and Omg.mod("faith") != null:
				for t in _town.towns:
					if t.id > 0:
						Omg.mod("faith").push(t.id, 0, 0.08)
		"hire", "keep", "drain": _town.people.sway(0, 0.02, -0.05)
		"bury":
			if life != null:
				life.blessing = "strong"
		"grind":
			var c: Object = life.closest(f.at) if life != null else null
			if c != null:
				c.might = minf(c.might + 0.3, 1.0)
				args.name = c.name
			else:
				args.name = "?"
	_burst("splinters" if u.get("gone", false) else "magic", f.at + Vector3.UP * 1.5, 3.0)
	_town.deed(u.deed, f.at, 90.0, -0.4 if u.deed == "plunder" else 0.4, 0.4, 0.4)
	_say("finds.done." + how, args, "bad" if u.deed == "plunder" else "good")
	_chat("finds.after." + how, [["bad", "laugh"] if u.deed == "plunder" else ["good", "cheer"]])
	if u.get("gone", false):
		_drop(f)
	Omg.events.send("find_used", {"id": id, "kind": f.kind, "use": how, "pos": f.at, "folk": int(f.get("folk", 0))})
	return true


## Neue Bürger; der erste von ihnen bleibt am Fund vermerkt, seine Geschichte geht vielleicht weiter.
func _welcome(f: Dictionary, n: int, kids: int) -> int:
	var ids: Array[int] = _town.join(n, kids)
	f.folk = ids[0]
	return n


func _say(key: String, args: Dictionary, tone: String) -> void:
	Omg.events.send("notice", {"key": key, "args": args, "tone": tone})


func _chat(key: String, who: Array) -> void:
	var a := Omg.mod("advisors")
	if a == null or a.guide >= 0:
		return
	var out: Array = []
	for i in who.size():
		out.append([who[i][0], who[i][1], "%s.%d" % [key, i + 1]])
	a.tell(out)


func _burst(kind: String, at: Vector3, size: float) -> void:
	if Omg.mod("fx") != null:
		Omg.mod("fx").burst(kind, at, size)


# ---------------------------------------------------------------- Bild

func label(id: int) -> String:
	return Omg.loc.text("finds.kind." + list[id].kind) if list.has(id) else ""


func _process(delta: float) -> void:
	if Omg.is_headless() or _town == null or _build.draw == null:
		return
	gang.show_(delta)
	for id in _views.keys():
		if not list.has(id):
			_views[id][0].queue_free()
			_views.erase(id)
	for f in list.values():
		if not f.found:
			continue
		if not _views.has(f.id) or _views[f.id][1] != f.used:
			if _views.has(f.id):
				_views[f.id][0].queue_free()
			_views[f.id] = [_make(f), f.used]


func _make(f: Dictionary) -> Node3D:
	var n := StaticBody3D.new()
	n.collision_layer = 16
	n.collision_mask = 0
	n.set_meta("omg_target", "find")
	n.set_meta("omg_id", f.id)
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, f.yaw), _ground.on(f.at.x, f.at.z))
	var m := MeshInstance3D.new()
	m.mesh = _build.mesh("decor_" + ("hoard_open" if f.kind == "hoard" and f.used != "" else str(info[f.kind].model)))
	n.add_child(m)
	var box: AABB = m.mesh.get_aabb()
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = Vector3(box.size.x, box.size.y * 0.8, box.size.z) * 0.9
	s.position = box.get_center() * Vector3(1, 0.8, 1)
	n.add_child(s)
	if f.used in ["restore", "honour"]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 3.0, 0)
		l.omni_range = 14.0
		l.light_color = Color(0.6, 0.85, 1.0)
		l.light_energy = 1.6
		n.add_child(l)
	return n


func save_state() -> Dictionary:
	return {"list": list, "next": _next, "theft": _theft, "checked": _checked}


func load_state(s: Dictionary) -> void:
	list = s.list
	_next = s.next
	_theft = s.theft
	_checked = s.checked


## Wo eine Kreatur die Wegelagerer packen kann: beim Zug, solange er etwas zu verlieren hat, sonst am Lager. INF, wenn es nichts zu jagen gibt.
func prey(id: int) -> Vector3:
	var f: Dictionary = list.get(id, {})
	if f.get("kind", "") != "bandits" or f.used != "":
		return Vector3.INF
	var g: Dictionary = f.get("gang", {})
	if g.is_empty():
		return f.at
	var p := gang.here(f)
	return Vector3.INF if g.back and g.loot <= 0.0 else _ground.on(p.x, p.y)


## Nächster Zug der Wegelagerer im Umkreis, 0 wenn keiner unterwegs ist.
func hunted(at: Vector3, r: float) -> int:
	var best := 0
	for f in list.values():
		if f.get("gang", {}).is_empty():
			continue
		var d := _flat(prey(f.id), at) if prey(f.id) != Vector3.INF else 1e9
		if d < r:
			r = d
			best = f.id
	return best


## Hinweise in der Welt: Züge der Wegelagerer gegen das eigene Dorf, siehe OmgAlerts.
func alerts() -> Array:
	var out: Array = []
	for f in list.values():
		var g: Dictionary = f.get("gang", {})
		if g.is_empty() or f.used == "hire" or not (g.seen or g.back):
			continue
		var t: Dictionary = _town.town(g.town)
		var p := gang.here(f)
		var at: Vector3 = _ground.on(p.x, p.y)
		if t.is_empty() or t.god != 0 or _map != null and not _map.knows(at):
			continue
		var a := {"id": "gang:%d" % f.id, "pos": at, "sign": "sword", "tone": "bad", "level": 2, "text": "alerts.gang", "args": {"town": t.name, "n": roundi(g.loot)}}
		if g.has("stand") and g.stand.on:
			a.merge({"id": "fight:%d" % f.id, "level": 3, "text": "alerts.fight"}, true)
		elif g.back:
			if g.loot <= 0.0:
				continue
			a.merge({"id": "loot:%d" % f.id, "sign": "food", "text": "alerts.loot"}, true)
		out.append(a)
	return out
