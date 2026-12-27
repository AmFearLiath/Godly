extends OmgTest
## Leine: führen, anbinden, loslassen; Jagd auf Wegelagerer als Auftrag und als Wachhund.

const FAR := Vector3(60, 0, 20)

var _life: OmgModule
var _touch: OmgModule
var _finds: OmgFinds
var _town: OmgModule
var _c: OmgCreature
var _said: Array = []


func before() -> void:
	Omg.begin_world({"seed": 5, "people": 60, "hour": 22.5, "rival": false, "story": false, "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false}})
	_life = Omg.mod("life")
	_touch = Omg.mod("touch")
	_finds = Omg.mod("finds")
	_town = Omg.mod("settlement")
	_c = _life.list.values()[0]
	_c.mind.mood.bond = 0.8
	_said = []
	Omg.events.on("notice", _hear)


func after() -> void:
	Omg.events.off("notice", _hear)
	Omg.end_world()


func _hear(e: Dictionary) -> void:
	_said.append(e.key)


func _point(at: Vector3) -> void:
	var h: Object = _touch.hand(Omg.actions.me)
	h.active = true
	h.live = at
	h.spot = at


func _off(at: Vector3) -> float:
	return Vector2(_c.pos.x - at.x, _c.pos.z - at.z).length()


func _dry(from: Vector3, by: Vector3) -> Vector3:
	return Omg.mod("terrain").on(from.x + by.x, from.z + by.z)


func test_follows_the_hand() -> void:
	ok(not Omg.actions.request("leash", {"id": _c.id}), "ohne Hand keine Leine")
	_point(_c.pos)
	ok(not Omg.actions.request("leash", {"id": 999}), "kein fremdes Tier")
	ok(Omg.actions.request("leash", {"id": _c.id}), "angeleint")
	var goal := _dry(_c.pos, Vector3(45, 0, 15))
	_point(goal)
	var start := _off(goal)
	simulate(13.0)
	ok(_off(goal) < start - 10.0 and _c.act == "come", "läuft der Hand nach: noch %.0f von %.0f m" % [_off(goal), start])
	simulate(20.0)
	var room: float = _life.leash.room(_c)
	ok(_off(goal) <= room + 1.0, "kommt an: %.1f m" % _off(goal))
	var worst := 0.0
	for i in 60:
		simulate(1.0)
		worst = maxf(worst, _off(goal))
	ok(worst < room + 4.0, "und bleibt eine Minute lang in der Nähe (höchstens %.1f m)" % worst)
	ok(Omg.actions.request("leash_off", {"id": _c.id}), "abgeleint")
	ok(_c.lead.is_empty() and not Omg.actions.request("leash_off", {"id": _c.id}), "wieder frei")


func test_tied_up() -> void:
	_point(_c.pos)
	Omg.actions.request("leash", {"id": _c.id})
	ok(not Omg.actions.request("leash_tie", {"id": _c.id, "at": _dry(_c.pos, Vector3(120, 0, 0))}), "nicht über die halbe Insel")
	var post := _dry(_c.pos, Vector3(6, 0, 0))
	ok(Omg.actions.request("leash_tie", {"id": _c.id, "at": post}), "angebunden")
	_point(_dry(_c.pos, FAR))
	var room: float = _life.leash.room(_c)
	var worst := 0.0
	var did: Dictionary = {}
	for i in 120:
		simulate(1.0)
		worst = maxf(worst, _off(post))
		did[_c.act] = true
	ok(worst < room + 5.0, "zwei Minuten am Pflock: höchstens %.1f von %.1f m" % [worst, room])
	ok(did.size() > 1, "tut dabei, was in Reichweite liegt: " + ", ".join(PackedStringArray(did.keys())))
	# Ein Auftrag außer Reichweite geht nicht, und das Tier sagt, warum.
	var far := _dry(_c.pos, FAR)
	var why: Array = []
	var hear := func(e: Dictionary) -> void: why.append(e.why)
	Omg.events.on("order_refused", hear)
	Omg.actions.request("order", {"creature": _c.id, "kind": "plant", "ref": 0, "at": far, "again": false})
	simulate(45.0)
	Omg.events.off("order_refused", hear)
	eq(why, ["leash"], "die Leine ist der Grund")
	ok(_c.lead.tied, "und es bleibt angebunden")
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.actions.request("leash_off", {"id": _c.id})
	Omg.saves.restore(snap)
	_c = _life.list.values()[0]
	ok(_c.lead.tied and _c.lead.at.distance_to(post) < 0.5, "der Pflock steht im Spielstand")


func test_lets_go_when_it_should() -> void:
	_point(_c.pos)
	Omg.actions.request("leash", {"id": _c.id})
	Omg.actions.request("order", {"creature": _c.id, "kind": "patrol", "ref": 0, "at": _c.pos, "again": false})
	ok(_c.lead.is_empty(), "ein Auftrag löst die Leine")
	Omg.actions.request("leash", {"id": _c.id})
	Omg.actions.request("creature_lift", {"id": _c.id})
	ok(_c.lead.is_empty() and _c.phase == "held", "hochheben auch")
	ok(not Omg.actions.request("leash", {"id": _c.id}), "in der Luft gibt es keine Leine")
	Omg.actions.request("creature_drop", {"v": Vector3.ZERO, "view": 50.0})
	simulate(4.0)
	Omg.actions.request("leash", {"id": _c.id})
	_touch.hands.clear()
	simulate(0.3)
	ok(_c.lead.is_empty(), "geht der Spieler, ist das Tier frei")


func _raid(left: float) -> Dictionary:
	var f: Dictionary = {}
	for x in _finds.list.values():
		if x.kind == "bandits":
			f = x
	f.at = _town.towns[0].center + Vector3(170, 0, 0)
	_finds.gang.set_out(f, _town.towns[0])
	f.gang.at = maxf(_finds.gang.length(f) - left, 1.0)
	return f


func test_chases_on_command() -> void:
	var f := _raid(110.0)
	var p := _finds.gang.here(f)
	var at: Vector3 = Omg.mod("terrain").on(p.x, p.y)
	_c.pos = _dry(at, Vector3(0, 0, 45))
	_c.was = _c.pos
	ok(_life.orders.choices({"type": "ground", "id": 0, "at": at}, _c).front() == "chase", "der Auftrag steht zuoberst")
	ok(Omg.actions.request("order", {"creature": _c.id, "kind": "chase", "ref": 0, "at": at, "again": false}), "angenommen")
	eq(_c.orders[0].ref, f.id, "gilt diesem Zug")
	var done: Array = []
	var hear := func(e: Dictionary) -> void: done.append(e.kind)
	Omg.events.on("order_done", hear)
	for i in 60:
		simulate(1.0)
		if not done.is_empty():
			break
	Omg.events.off("order_done", hear)
	ok(_said.has("finds.fled.creature"), "die Wegelagerer rennen davon")
	eq(done, ["chase"], "Auftrag erledigt")
	eq(_finds.hunted(_c.pos, 500.0), 0, "niemand mehr zu jagen")


func test_guards_on_a_post() -> void:
	var f := _raid(110.0)
	var way: PackedVector2Array = f.gang.way
	var p := OmgWay.spot(way, _finds.gang.length(f) - 40.0)
	var post: Vector3 = Omg.mod("terrain").on(p.x + 12.0, p.y)
	_c.pos = post
	_c.was = post
	_point(post)
	ok(Omg.actions.request("leash_tie", {"id": _c.id, "at": post}), "am Weg angebunden")
	Omg.actions.request("order", {"creature": _c.id, "kind": "guard", "ref": 0, "at": post, "again": false})
	for i in 60:
		simulate(1.0)
		if f.gang.is_empty() or f.gang.back:
			break
	ok(_said.has("finds.fled.creature"), "der Wachhund verjagt sie vor dem Dorf")
	ok(_off(post) < _life.leash.room(_c) + 5.0, "ohne seinen Platz zu verlassen")
