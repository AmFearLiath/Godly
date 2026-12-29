extends OmgModule
## Greifen, Tragen und Werfen für beliebig viele Hände. Läuft auf Server und Client;
## die sichtbare Hand mit Mausbedienung steckt im Modul `hand`.

signal taken(who: int, thing: OmgThing)
signal dropped(who: int, thing: OmgThing, speed: float)

class Hand:
	var hold := Vector3.ZERO            ## Punkt, an dem die Last hängt
	var live := Vector3.ZERO            ## Bodenpunkt unter der Hand, laufend
	var spot := Vector3.ZERO            ## derselbe Punkt im Takt der Simulation
	var active := false
	var thing: OmgThing
	var stuck := 0.0                    ## wie lange die Last schon festklemmt
	var look: Array = []                ## Lage und Geste für die Anzeige bei Mitspielern

var hands: Dictionary = {}              ## Spielerkennung -> Hand

var _ground: OmgModule


func setup() -> void:
	Omg.events.define("hand_grab", {"who": TYPE_INT, "type": TYPE_STRING, "id": TYPE_INT, "pos": TYPE_VECTOR3})
	Omg.events.define("hand_throw", {"who": TYPE_INT, "type": TYPE_STRING, "speed": TYPE_FLOAT, "pos": TYPE_VECTOR3})
	Omg.events.define("stroke", {"id": TYPE_INT, "amount": TYPE_FLOAT})
	var a := Omg.actions
	a.define("grab", _grab, {"right": "act", "rate": 8.0, "check": func(e: Dictionary, _who: int) -> bool: return e.get("type") is String and e.get("id") is int and _sane(e.get("at"))})
	a.define("drop", _drop, {"right": "act", "rate": 8.0, "check": _check_drop})
	a.define("stroke", func(e: Dictionary, _who: int) -> void: Omg.events.send("stroke", e), {"right": "act", "rate": 60.0, "check": func(e: Dictionary, _who: int) -> bool:
		e.amount = clampf(float(e.get("amount", 0.0)), 0.0, 400.0)
		return e.get("id") is int})
	a.define("slap", func(e: Dictionary, _who: int) -> void: Omg.events.send("slap", e), {"right": "act", "rate": 3.0, "check": func(e: Dictionary, _who: int) -> bool:
		e.power = clampf(float(e.get("power", 0.0)), 0.0, 1.0)
		return e.get("id") is int})


func start() -> void:
	Omg.stepping.connect(func(_t: int) -> void:
		if Omg.authority:
			for h: Hand in hands.values():
				h.spot = h.live)


func world_begin(_p: Dictionary) -> void:
	_ground = Omg.mod("terrain")
	hands.clear()


func world_end() -> void:
	hands.clear()


func hand(who: int) -> Hand:
	if not hands.has(who):
		hands[who] = Hand.new()
	return hands[who]


## Was ein Spieler gerade hält, oder null.
func held(who: int) -> OmgThing:
	var h: Hand = hands.get(who)
	return h.thing if h != null and is_instance_valid(h.thing) else null


## Nächste aktive Hand in Reichweite; für Wesen, die ihren Gott ansehen oder ihm folgen.
func nearest(at: Vector3, r: float) -> Hand:
	var best: Hand
	for h: Hand in hands.values():
		if h.active and h.spot.distance_to(at) < r:
			best = h
			r = h.spot.distance_to(at)
	return best


func _sane(p: Variant) -> bool:
	return p is Vector3 and p.is_finite() and _ground != null and absf(p.y) < 2000.0 and p.length() < 6000.0


func _check_drop(e: Dictionary, who: int) -> bool:
	var t := held(who)
	if t == null or not e.get("v") is Vector3 or not e.v.is_finite():
		return false
	e.v = e.v.limit_length(130.0)
	e.lift = clampf(float(e.get("lift", 0.0)), 0.0, 200.0)
	e.view = clampf(float(e.get("view", 50.0)), 3.0, 2000.0)
	# Die Lage bestimmt der Server; so kann niemand Lasten versetzen.
	e.x = t.global_transform
	return true


func _grab(e: Dictionary, who: int) -> bool:
	if held(who) != null:
		return false
	var got: OmgThing
	match e.type:
		"plant":
			var f := Omg.mod("flora")
			if f != null and e.id >= 0 and e.id < f.alive.size() and f.alive[e.id]:
				got = f.uproot(e.id)
		"person": got = Omg.mod("settlement").lift(e.id) if Omg.mod("settlement") != null else null
		"stock": got = Omg.mod("settlement").stock.grab(e.id) if Omg.mod("settlement") != null and e.id >= 0 else null
		"beast": got = Omg.mod("wild").lift(e.id) if Omg.mod("wild") != null else null
		"building": got = Omg.mod("structures").tear(e.id, e.at) if Omg.mod("structures") != null and Omg.mod("structures").list.has(e.id) else null
		"thing":
			got = Omg.mod("things").by_id(e.id)
			if got != null and got.held:
				got = null
	if got == null:
		return false
	take(who, got)
	Omg.events.send("hand_grab", {"who": who, "type": e.type, "id": e.id, "pos": e.at})
	return true


## Legt einen Körper in eine Hand.
func take(who: int, t: OmgThing) -> void:
	var h := hand(who)
	h.thing = t
	if h.hold == Vector3.ZERO:
		h.hold = t.global_position + Vector3.UP
	t.held = true
	t.spot = Vector3.INF
	t.rested = 0.0
	t.gravity_scale = 0.0
	t.sleeping = false
	t.can_sleep = false
	taken.emit(who, t)


## Lässt los: langsam über dem Boden wird abgesetzt oder eingepflanzt, sonst geworfen.
func _drop(e: Dictionary, who: int) -> void:
	var t := held(who)
	if t == null:
		return
	hands[who].thing = null
	hands[who].stuck = 0.0
	t.collision_mask = OmgThing.MASK
	t.held = false
	t.gravity_scale = 1.0
	t.can_sleep = true
	if e.has("x"):
		t.global_transform = e.x
	var v: Vector3 = e.v
	var speed := v.length()
	var p := t.global_position
	var low: float = p.y - _ground.height(p.x, p.z)
	if t.kind == "piece" and speed < 3.5 + e.view * 0.03 and Omg.mod("mending") != null and Omg.mod("mending").snap(t):
		Omg.mod("things").remove(t)
		dropped.emit(who, t, 0.0)
		return
	if speed < 3.5 + e.view * 0.03 and low < maxf(4.0, e.view * 0.10) and e.lift < 1.0:
		if t.kind == "person":
			t.data.harm = 0.0
			Omg.mod("settlement").put(t)
			dropped.emit(who, t, 0.0)
			return
		if t.kind == "beast" and not t.data.dead and not _at_store(p):
			Omg.mod("wild").put(t)
			dropped.emit(who, t, 0.0)
			return
		if t.kind == "plant" and not _ground.is_wet(p.x, p.z) and not Omg.mod("flora").info[t.data.kind].get("round", false) and not _at_store(p):
			Omg.mod("flora").plant(t.data.kind, p, t.data.size, 1.0, t.rotation.y)
			Omg.mod("things").remove(t)
			dropped.emit(who, t, 0.0)
			return
		v *= 0.2
	elif speed > 6.0:
		v += Vector3.UP * speed * 0.38
	t.linear_velocity = v.limit_length(95.0)
	t.before = t.linear_velocity
	t.angular_velocity = Vector3(v.z, 0, -v.x) * 0.06
	dropped.emit(who, t, speed)
	if speed > 6.0:
		Omg.events.send("hand_throw", {"who": who, "type": t.kind, "speed": speed, "pos": p})
		if t.kind == "person":
			Omg.mod("settlement").deed("throw", p, 60.0, -0.8, 0.8, 0.6)


func _at_store(p: Vector3) -> bool:
	var town := Omg.mod("settlement")
	if town == null or town.towns.is_empty():
		return false
	return town.store_near(p) >= 0


## Ein Mitspieler ist gegangen: Last fallen lassen, Hand entfernen.
func leave(who: int) -> void:
	if held(who) != null:
		_drop({"v": Vector3.ZERO, "lift": 9.0, "view": 10.0}, who)
	hands.erase(who)


func _physics_process(delta: float) -> void:
	for h: Hand in hands.values():
		if not is_instance_valid(h.thing):
			h.thing = null
			continue
		# Federnde Führung: Lasten schwingen nach und stoßen an, statt durch Wände zu gleiten.
		var t := h.thing
		var to := h.hold - Vector3.UP * t.center_of_mass.y * 0.55 - t.global_position
		# Verkeilt sich die Last, etwa unter einem Dachrand, gleitet sie hindurch, bis sie wieder frei hängt.
		h.stuck = h.stuck + delta if to.length() > 2.0 and t.linear_velocity.length() < to.length() * 9.0 else maxf(h.stuck - delta * 2.0, 0.0)
		if h.stuck > 0.5:
			h.stuck = 0.8
			t.collision_mask = 0
		elif h.stuck <= 0.0 and t.collision_mask == 0:
			t.collision_mask = OmgThing.MASK
		t.linear_velocity = t.linear_velocity.lerp((to * 14.0).limit_length(140.0), 1.0 - exp(-delta * clampf(30.0 - t.mass * 0.002, 12.0, 30.0)))
		t.angular_velocity += (t.global_basis.y.cross(Vector3.UP) * 7.0 - t.angular_velocity * 3.0) * delta * 6.0


## Gehaltenes gehört nicht in den Spielstand, aber in den Netzabgleich.
func save_state_empty() -> bool:
	return false


func sync_extra() -> bool:
	return true


func sync_state() -> Dictionary:
	var out: Dictionary = {}
	var ids := hands.keys()
	ids.sort()
	for who in ids:
		if held(who) != null:
			out[who] = held(who).id
	return out


func sync_apply(s: Dictionary) -> void:
	for who in hands:
		var t := held(who)
		if t != null and s.get(who, 0) != t.id:
			hands[who].thing = null
			t.held = false
			t.gravity_scale = 1.0
			t.can_sleep = true
	for who in s:
		var t: OmgThing = Omg.mod("things").by_id(s[who])
		if t != null and held(who) == null:
			take(who, t)
