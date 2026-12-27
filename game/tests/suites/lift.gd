extends OmgTest
## Die Kreatur in der göttlichen Hand: heben, tragen, absetzen, werfen.

var _life: OmgModule
var _touch: OmgModule
var _town: OmgModule
var _c: OmgCreature
var _said: Array = []


func before() -> void:
	Omg.begin_world({"seed": 5, "people": 60, "hour": 9.0, "rival": false, "story": false, "rules": {"self_build": false, "births": 0.0, "migration": false}})
	_life = Omg.mod("life")
	_touch = Omg.mod("touch")
	_town = Omg.mod("settlement")
	_c = _life.list.values()[0]
	_said = []
	Omg.events.on("notice", func(e: Dictionary) -> void: _said.append(e.key))


func after() -> void:
	Omg.end_world()


func _point(at: Vector3) -> void:
	var h: Object = _touch.hand(Omg.actions.me)
	h.active = true
	h.live = at
	h.spot = at


func _land() -> void:
	for i in 60:
		if _c.phase != "fall":
			return
		simulate(0.1)


func test_carry_and_set_down() -> void:
	_c.mind.mood.bond = 0.8
	_point(_c.pos)
	ok(Omg.actions.request("creature_lift", {"id": _c.id}), "hochgehoben")
	ok(not Omg.actions.request("creature_lift", {"id": _c.id}), "nur einmal")
	var goal: Vector3 = Omg.mod("terrain").on(_c.pos.x + 25.0, _c.pos.z + 10.0)
	_point(goal)
	simulate(3.0)
	ok(_c.air > 1.0, "schwebt %.1f m hoch" % _c.air)
	ok(Vector2(_c.pos.x - goal.x, _c.pos.z - goal.z).length() < 1.0, "folgt der Hand")
	eq(_c.phase, "held", "läuft nicht davon")
	var health := _c.health
	ok(Omg.actions.request("creature_drop", {"v": Vector3.ZERO, "view": 50.0}), "abgesetzt")
	_land()
	ok(_c.air == 0.0 and _c.held == 0, "steht wieder")
	near(_c.health, health, 0.02, "ohne Schaden")
	ok(Vector2(_c.pos.x - goal.x, _c.pos.z - goal.z).length() < 12.0, "dort, wo die Hand war")
	simulate(5.0)
	ok(_c.phase != "fall" and _c.phase != "held", "und lebt weiter")


func test_wriggles_free_when_unhappy() -> void:
	_c.mind.mood.bond = 0.0
	_c.mind.mood.anger = 0.9
	_point(_c.pos)
	ok(_life.lift.take(_c.id, Omg.actions.me), "hochgehoben")
	var brief := _c.patience
	simulate(brief + 2.0)
	ok(_c.held == 0 and _said.has("life.lift.free"), "strampelt sich nach %.0f s los" % brief)
	_c.mind.mood.anger = 0.0
	_c.mind.mood.bond = 1.0
	_life.lift.take(_c.id, Omg.actions.me)
	ok(_c.patience > brief * 1.5, "mit Bindung hält es länger still: %.0f s" % _c.patience)


func test_throw_hurts_and_costs_trust() -> void:
	_c.mind.mood.bond = 0.6
	var health := _c.health
	_point(_c.pos)
	_life.lift.take(_c.id, Omg.actions.me)
	simulate(1.0)
	var from := _c.pos
	ok(Omg.actions.request("creature_drop", {"v": Vector3(-70, 0, 20), "view": 40.0}), "geworfen")
	_land()
	ok(from.distance_to(_c.pos) > 25.0, "fliegt %.0f m" % from.distance_to(_c.pos))
	ok(_c.health < health - 0.05 and _c.mind.mood.bond < 0.6, "tut weh und kostet Vertrauen")
	ok(not Omg.mod("terrain").is_wet(_c.pos.x, _c.pos.z), "landet im Trockenen")


func test_set_down_at_a_site_means_something() -> void:
	var id: int = Omg.mod("works").place("training", _town.towns[0])
	ok(id > 0, "Trainingsplatz steht")
	var b: Object = Omg.mod("structures").list[id]
	_c.mind.mood.bond = 1.0
	_point(_c.pos)
	_life.lift.take(_c.id, Omg.actions.me)
	_point(b.at.origin)
	simulate(3.0)
	Omg.actions.request("creature_drop", {"v": Vector3.ZERO, "view": 50.0})
	_land()
	ok(_c.orders.size() == 1 and _c.orders[0].kind == "train", "versteht den Wink")
	ok(_town.people.passable(_c.pos.x, _c.pos.z) > 0, "steht nicht im Gebäude")


func test_unknown_land_stays_unknown() -> void:
	_c.mind.mood.bond = 1.0
	var d: OmgDiscovery = Omg.mod("discovery")
	simulate(1.0)
	var known := d.known()
	_point(_c.pos)
	_life.lift.take(_c.id, Omg.actions.me)
	_point(_town.towns[1].center)
	simulate(4.0)
	near(d.known(), known, 0.002, "getragen deckt sie nichts auf")
	ok(d.knows(_c.pos), "und bleibt über bekanntem Land")
