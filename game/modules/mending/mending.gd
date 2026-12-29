class_name OmgMending
extends OmgModule
## Wiedergutmachung: Der Gott setzt wieder zusammen, was in Trümmern liegt (Taste U oder Menü am Haus).
## Jedes Trümmerstück weiß, woher es stammt, und fliegt an genau diesen Platz zurück. Ein Teil, das noch
## in der Hand liegt, rastet am Haus von selbst wieder ein.
##
## Es kostet Kraft je Teil: weniger für einen guten Gott, mehr für einen bösen, und für eigenen Schaden
## nur einen Teil. Die Gesinnung erholt sich dabei höchstens um das, was der Schaden sie gekostet hat.

const FLY := 7                          ## Takte vom Boden bis an den Platz
const CROWD := 60                       ## so viele Teile je Takt und Schub, damit auch ein Dom in Sekunden steht
const SNAP := 5.0                       ## so nah am alten Platz rastet ein gehaltenes Teil ein
const SEEN := 70.0                      ## so weit sehen die Leute das Wunder
const PRAISE := 3.0                     ## Kraft, ab der ein fertiges Haus als Tat zählt

var jobs: Dictionary = {}               ## Haus -> {n, own, debt, due, spent, pace, wait}
var flights: Array = []                 ## [Takt, Haus, Teil]
var prices: Dictionary = {}
var _build: OmgModule
var _things: OmgModule
var _town: OmgModule
var _ghosts: Array = []                 ## fliegende Teile, nur Bild: [Knoten, von, nach, Zeit, Dauer, Haus]
var _pitch := 0.0
var _told := false                      ## der Hinweis auf U ist in dieser Welt schon fällig gewesen
var _hint := 0.0                        ## Sekunden, bis er kommt


func setup() -> void:
	use_content("prices", func(d: Dictionary) -> void: prices = d.wonder)
	Omg.events.define("mended", {"id": TYPE_INT, "kind": TYPE_STRING, "pos": TYPE_VECTOR3, "count": TYPE_INT, "own": TYPE_BOOL, "whole": TYPE_BOOL})
	Omg.tools.add_command("mend", "mending.command", _command, true)


func start() -> void:
	_build = Omg.mod("structures")
	_things = Omg.mod("things")
	_town = Omg.mod("settlement")
	_build.broke.connect(_on_broke)
	Omg.actions.define("mend", func(e: Dictionary, _who: int) -> bool: return mend(e.id), {"right": "miracle", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("id") is int and _build.list.has(e.id)})


func world_begin(_p: Dictionary) -> void:
	_told = false
	_hint = 0.0
	jobs = {}
	flights = []


func world_end() -> void:
	jobs = {}
	flights = []
	for g in _ghosts:
		g[0].queue_free()
	_ghosts.clear()


# ---------------------------------------------------------------- Auskunft

## Teile, die noch zurückmüssen und nicht schon unterwegs sind.
func open(id: int) -> Array[int]:
	var there := {}
	for f in flights:
		if f[1] == id:
			there[f[2]] = true
	return _build.fallen(id).filter(func(i: int) -> bool: return not there.has(i))


## Kraft für ein einzelnes Teil. Eigener Schaden ist billiger.
func price(id: int, own: bool) -> float:
	var b: Object = _build.list[id]
	var work := 0.0
	var n := 0
	for s in range(1, b.used + 1):
		work += float(_build.info[b.kind].get("work", 10.0) if s == 1 else _build.info[b.kind].stages[s - 2].work)
	for p in b.pieces:
		n += int(p.stage <= b.used)
	var being := Omg.mod("miracles")
	return clampf(work * prices.per_work, prices.least, prices.most) / maxi(n, 1) * (being.share(1.0) if being != null else 1.0) * (prices.own if own else 1.0)


## Kraft, bis alles wieder steht.
func cost(id: int) -> float:
	var n := open(id).size()
	var own: int = mini(_build.list[id].own, n) if n > 0 else 0
	return own * price(id, true) + (n - own) * price(id, false) if n > 0 else 0.0


## Haus, zu dem ein Trümmerstück gehört und in dem es noch fehlt, sonst 0.
func origin(t: Object) -> int:
	if t is OmgThing and is_instance_valid(t) and t.kind == "piece":
		var id := int(t.data.get("of", 0))
		if _build.fallen(id).size() > 0:
			return id
	return 0


## Haus, das der Gott meint: das unter der Hand, das zu dem Trümmerstück unter ihr, oder die Ruine, vor
## der sie schwebt. 0, wenn dort alles steht.
func aimed(t: Dictionary) -> int:
	if t.get("type", "") == "thing":
		var home := origin(t.get("ref"))
		if home > 0:
			return home
	if t.get("type", "") == "building" and _build.fallen(t.id).size() > 0:
		return t.id
	var best := 0
	var near := INF
	if t.get("at") is Vector3:
		for id: int in _build.near(t.at, 2.0):
			var b: Object = _build.list[id]
			var d := Vector2(b.at.origin.x - t.at.x, b.at.origin.z - t.at.z).length()
			if not b.done and d < near and _build.fallen(id).size() > 0:
				near = d
				best = id
	return best


## Zeilen für die Karte am Haus.
func about(id: int) -> Array[String]:
	var out: Array[String] = []
	var b: Object = _build.list.get(id)
	if b == null or b.done:
		return out
	if jobs.has(id):
		out.append(OmgLoc.t("mending.busy"))
		return out
	if _build.fallen(id).size() > 0:
		out.append(OmgLoc.t("mending.key", {"n": ceili(cost(id))}))
	if _town != null and b.town >= 0:
		# Ohne Holz und Stein warten auch die Bauleute.
		var have: PackedFloat32Array = _town.people.stock(b.town)
		for r in [1, 2]:
			if have[r] < 0.5:
				out.append(OmgLoc.t("mending.lack", {"what": OmgLoc.t("settlement.stock.%d" % r)}))
	return out


func alerts() -> Array:
	var out: Array = []
	for id: int in _build.list:
		var b: Object = _build.list[id]
		if b.done or b.used == 0 or b.town < 0 or _build.info[b.kind].get("role", "") == "" or jobs.has(id) or _town == null or _town.town(b.town).get("god", -1) != 0 or _build.whole(id) > 0.6 or _build.fallen(id).is_empty():
			continue
		out.append({"id": "ruin:%d" % id, "pos": b.at.origin, "sign": "build", "tone": "bad", "level": 1, "text": "mending.alert", "args": {"kind": OmgLoc.t("structures.kind." + b.kind), "town": _town.town(b.town).name}})
		if out.size() >= 3:
			break
	return out


# ---------------------------------------------------------------- Zusammensetzen

## Beginnt mit dem Wiederaufbau; ein zweiter Ruf hält ihn an. Was fliegt, kommt trotzdem an.
func mend(id: int) -> bool:
	if jobs.has(id):
		_close(id)
		return true
	var todo := open(id)
	if todo.is_empty():
		return false
	var b: Object = _build.list[id]
	if _power() < price(id, b.own > 0):
		_say("mending.weak", {}, "bad")
		return false
	b.fire = 0.0
	jobs[id] = {"n": 0, "own": 0, "debt": b.guilt, "due": b.own, "spent": 0.0, "pace": ceili(todo.size() / float(CROWD)), "wait": 2 if todo.size() <= 20 else 1}
	return true


func sim_tick(_dt: float) -> void:
	while flights.size() > 0 and flights[0][0] <= Omg.tick:
		var f: Array = flights.pop_front()
		_build.put_back(f[1], f[2])
	for id: int in jobs.keys():
		var j: Dictionary = jobs[id]
		if not _build.list.has(id):
			jobs.erase(id)
		elif Omg.tick % int(j.wait) == 0:
			_lift(id, j)


## Hebt den nächsten Schub Trümmer vom Boden auf.
func _lift(id: int, j: Dictionary) -> void:
	var todo := open(id)
	if todo.is_empty():
		# Erst abrechnen, wenn das letzte Teil sitzt.
		if not flights.any(func(f: Array) -> bool: return f[1] == id):
			_close(id)
		return
	var b: Object = _build.list[id]
	var rubble := _rubble(id)
	for i: int in todo.slice(0, j.pace):
		var own: bool = b.own > 0
		var c := price(id, own)
		if _power() < c:
			_say("mending.weak", {}, "bad")
			_close(id)
			return
		if Omg.mod("miracles") != null:
			Omg.mod("miracles").add_power(-c)
		j.spent += c
		j.n += 1
		if own:
			j.own += 1
			b.own -= 1
		flights.append([Omg.tick + FLY, id, i])
		var t: OmgThing = rubble.get(i)
		_show(b, i, t)
		_things.remove(t)


## Trümmer dieses Hauses, die niemand in der Hand hält: Teil -> Ding.
func _rubble(id: int) -> Dictionary:
	var out: Dictionary = {}
	for t: OmgThing in _things.list:
		if is_instance_valid(t) and t.kind == "piece" and not t.held and int(t.data.get("of", 0)) == id:
			out[int(t.data.get("no", -1))] = t
	return out


## Rechnet ab: Die Leute staunen, und ein Teil der Schuld ist vergeben.
func _close(id: int) -> void:
	var j: Dictionary = jobs[id]
	jobs.erase(id)
	var b: Object = _build.list[id]
	var all: bool = open(id).is_empty()
	if all:
		_build.freshen(id)
	if j.n == 0:
		return
	var own: bool = j.own * 2 >= j.n
	if own:
		var pardon: float = j.debt * minf(float(j.own) / maxi(j.due, 1), 1.0)
		if pardon > 0.0 and Omg.mod("alignment") != null:
			Omg.mod("alignment").judge("pardon", pardon)
		b.guilt = maxf(b.guilt - pardon, 0.0)
	# Nur das fertige Haus zählt als Tat, sonst brächte jedes Anhalten neues Lob.
	if _town != null and all and j.spent >= PRAISE:
		_town.deed("amends" if own else "repair", b.at.origin, SEEN, 0.5 if own else 0.8, clampf(j.spent / 30.0, 0.1, 0.8), 0.5)
	if not all:
		_build.changed.emit(id)
	Omg.events.send("mended", {"id": id, "kind": b.kind, "pos": b.at.origin, "count": j.n, "own": own, "whole": all})


## Ein Teil in der Hand, das nahe an seinem alten Platz losgelassen wird, gehört wieder dorthin.
func snap(t: OmgThing) -> bool:
	var b: Object = _build.list.get(int(t.data.get("of", 0)))
	var i := int(t.data.get("no", -1))
	if b == null or i < 0 or i >= b.pieces.size() or b.pieces[i].type != t.data.type:
		return false
	var home: Vector3 = b.pieces[i].xf.origin
	var p := t.global_position
	if Vector2(home.x - p.x, home.z - p.z).length() > SNAP or not _build.put_back(b.id, i, true):
		return false
	b.own = maxi(b.own - 1, 0)
	if not Omg.is_headless() and Omg.mod("fx") != null:
		Omg.mod("fx").play("planks", home, 1.35, -4.0)
	return true


## Zerbricht der Gott zum ersten Mal selbst ein Haus, erfährt er kurz darauf, wie er es zurückholt.
func _on_broke(id: int, _at: Vector3, _mat: String, n: int) -> void:
	var b: Object = _build.list.get(id)
	if not _told and b != null and b.town >= 0 and Omg.tick <= b.blame and b.own + n >= 3:
		_told = true
		_hint = 3.0


## Pip erklärt es selbst. Solange die Berater reden, schweigen sollen oder durch die Einführung führen,
## übernimmt das eine Meldung.
func _explain() -> void:
	var talk := Omg.mod("advisors")
	if talk != null and talk.heard("mend_hint"):
		return
	if talk != null and talk.at_ease():
		talk.remark("mend_hint")
	else:
		_say("mending.hint", {}, "")


func _power() -> float:
	var m := Omg.mod("miracles")
	return m.power if m != null else INF


func _say(key: String, args: Dictionary, tone: String) -> void:
	if Omg.events.schemas.has("notice"):
		Omg.events.send("notice", {"key": key, "args": args, "tone": tone})


# ---------------------------------------------------------------- Bild und Bedienung

func _unhandled_input(e: InputEvent) -> void:
	var hand := Omg.mod("hand")
	if hand == null or not hand.enabled or Omg.world.is_empty() or not (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_U):
		return
	var id := aimed(hand.target)
	if id > 0:
		Omg.actions.request("mend", {"id": id})
	else:
		_say("mending.nothing", {}, "")
	get_viewport().set_input_as_handled()


func _show(b: Object, i: int, t: OmgThing) -> void:
	if Omg.is_headless() or Omg.config.get_value("access/reduced_motion"):
		return
	var p: Object = b.pieces[i]
	var m := MeshInstance3D.new()
	m.mesh = _build.mesh(p.type)
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	# Zerfallene Trümmer kommen als kleines Licht von oben zurück.
	var from: Transform3D = t.global_transform if t != null else Transform3D(p.xf.basis.scaled(Vector3.ONE * 0.05), p.xf.origin + Vector3.UP * 4.0)
	m.global_transform = from
	_ghosts.append([m, from, p.xf, 0.0, FLY / float(Omg.SIM_HZ), b.id])


func _process(delta: float) -> void:
	if _hint > 0.0:
		_hint -= delta
		if _hint <= 0.0:
			_explain()
	_pitch = maxf(_pitch - delta * 0.15, 0.0)
	for g in _ghosts.duplicate():
		g[3] += delta * Omg.speed
		var k := clampf(g[3] / g[4], 0.0, 1.0)
		var s := k * k * (3.0 - 2.0 * k)
		var x: Transform3D = (g[1] as Transform3D).interpolate_with(g[2], s)
		x.origin.y += sin(k * PI) * clampf(g[1].origin.distance_to(g[2].origin) * 0.25, 0.4, 3.0)
		g[0].global_transform = x
		if k >= 1.0:
			_ghosts.erase(g)
			g[0].queue_free()
			_land(g[2].origin)


## Jedes Teil klingt ein wenig höher als das vorige, bis das Haus steht.
func _land(at: Vector3) -> void:
	var fx := Omg.mod("fx")
	if fx == null:
		return
	_pitch = minf(_pitch + 0.02, 0.8)
	fx.play("planks", at, 0.9 + _pitch, -8.0)
	fx.burst("magic", at, 0.7)


# ---------------------------------------------------------------- Zustand

func save_state() -> Dictionary:
	return {"jobs": jobs.duplicate(true), "flights": flights.duplicate(true)}


func load_state(s: Dictionary) -> void:
	jobs = s.get("jobs", {}).duplicate(true)
	flights = s.get("flights", []).duplicate(true)


## mend [nummer] baut das genannte oder nächste Haus wieder auf, mend hit zerlegt das nächste.
func _command(a: Array) -> String:
	var cam := Omg.mod("camera")
	var at: Vector3 = cam.focus if cam != null else Omg.mod("terrain").place("village")
	var best := 0
	var near := INF
	for id: int in _build.list:
		var b: Object = _build.list[id]
		if b.used > 0 and b.town >= 0 and b.radius > 3.0 and (a.size() > 0 or not b.done) and b.at.origin.distance_to(at) < near:
			near = b.at.origin.distance_to(at)
			best = id
	if a.size() > 0 and str(a[0]).is_valid_int():
		best = int(a[0])
	if not _build.list.has(best):
		return "-"
	if a.size() > 0 and a[0] == "hit":
		var o: Vector3 = _build.list[best].at.origin
		_build.accuse(o, 1.0)
		_build.strike(o + Vector3(1.5, 2.0, 1.0), float(a[1]) if a.size() > 1 else 60.0, 4.0, Vector3(4, 2, 2))
		Omg.events.send("ruin", {"pos": o, "count": 8})
	else:
		mend(best)
	return "#%d  %.0f %%" % [best, _build.whole(best) * 100.0]
