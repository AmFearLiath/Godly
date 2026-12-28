extends OmgTest
## Was die Kreatur frisst, hängt an ihrem Wesen; wie sie aussieht, bestimmt der Gott mit Kost und Pflegeplan.

var _life: OmgModule
var _town: OmgModule
var _c: OmgCreature
var _acts: Dictionary = {}


func _begin(moral := 0.0, more := {}) -> void:
	Omg.begin_world({"id": "genesis", "seed": 5, "people": 120, "hour": 9.0, "rival": false, "story": false}.merged(more))
	_life = Omg.mod("life")
	_town = Omg.mod("settlement")
	_c = _life.list.values()[0]
	_c.age = 9.0
	_c.mind.moral = moral
	_c.side = OmgDiet.side(moral)
	_acts = {}
	if not _life.did.is_connected(_did):
		_life.did.connect(_did)


func after() -> void:
	if _life != null and _life.did.is_connected(_did):
		_life.did.disconnect(_did)
	if not Omg.world.is_empty():
		Omg.end_world()


func _did(c: OmgCreature, act: String) -> void:
	if c == _c:
		_acts[act] = int(_acts.get(act, 0)) + 1


func _could() -> Array:
	return _life._options(_c).map(func(o: Dictionary) -> String: return o.act)


## Ohne Bild rollt nichts aus; die Meldung kommt sonst von der Physik.
func _settle() -> void:
	for t in Omg.mod("things").list:
		if t.spot == Vector3.INF and not t.held and t.data.get("by", 0) == _c.id:
			t.spot = Omg.mod("terrain").on(_c.pos.x + 3.0, _c.pos.z)


## Mitten im Dorf, nah an Leuten und Weide.
func _to_village() -> void:
	var cow: Dictionary = _town.herd.nearest(_town.towns, _town.towns[0].center, 90.0)
	_c.pos = Omg.mod("terrain").on(cow.pos.x + 9.0, cow.pos.z)
	_c.was = _c.pos


func test_nature_decides_what_is_food() -> void:
	_begin()
	_to_village()
	_c.mind.need.hunger = 0.6
	var seen := {}
	for moral in [-0.6, 0.0, 0.6]:
		_c.mind.moral = moral
		var all := {}
		for i in 12:
			for a in _could():
				all[a] = true
		seen[moral] = all
	for a in ["eat_person", "eat_cattle", "eat_tree", "eat_store"]:
		ok(seen[-0.6].has(a), "die Grausame frisst auch: %s" % a)
		ok(not seen[0.6].has(a), "die Gütige nie: %s" % a)
	ok(not seen[0.0].has("eat_person"), "wer unentschieden ist, frisst satt keine Menschen")
	ok(seen[0.6].has("ask_meal") and not seen[-0.6].has("ask_meal"), "bitten statt plündern")
	_c.mind.need.hunger = 0.95
	_c.mind.moral = 0.0
	ok(range(8).any(func(_i: int) -> bool: return "eat_person" in _could()), "nur in größter Not doch")
	_c.mind.moral = 0.6
	ok(range(8).all(func(_i: int) -> bool: return not "eat_person" in _could()), "die Gütige selbst dann nicht")
	# Auch ein Auftrag ändert daran nichts.
	var who: int = _town.people.ids()[3]
	var t := {"type": "person", "id": who, "at": _town.person(who).pos}
	ok(not "devour" in _life.orders.choices(t, _c), "der Auftrag steht gar nicht zur Wahl")
	_c.mind.moral = -0.6
	ok("devour" in _life.orders.choices(t, _c), "bei der Grausamen schon")


func test_the_kind_one_never_starves_without_people() -> void:
	_begin(0.7)
	_c.mind.need.hunger = 0.7
	var worst := 0.0
	var n: int = _town.people.count()
	for i in 960:
		simulate(1.0)
		_c.mind.moral = maxf(_c.mind.moral, 0.4)
		worst = maxf(worst, _c.mind.need.hunger)
	note("16 Minuten gütig: %s, größter Hunger %.2f" % [_acts, worst])
	ok(not _acts.has("eat_person") and not _acts.has("eat_cattle"), "kein Mensch, kein Vieh")
	ok(worst < 0.92 and _c.mind.need.hunger < 0.85, "wird trotzdem satt: %.2f" % _c.mind.need.hunger)
	ok(_c.fat > -0.4, "und nicht dürr: %.2f" % _c.fat)
	ok(n > 0, "Dorf lebt")


func test_the_cruel_one_takes_livestock() -> void:
	_begin(-0.7)
	_to_village()
	var before: int = OmgLivestock.spots(_town.towns[0].center).size()
	ok(before >= 4, "Vieh auf der Weide: %d" % before)
	var cow: Dictionary = _town.herd.nearest(_town.towns, _c.pos, 60.0)
	_c.mind.need.hunger = 0.8
	_life._begin(_c, {"act": "eat_cattle", "kind": "cattle", "pos": cow.pos, "ref": cow.town * 10 + cow.slot, "dist": 9.0})
	for i in 40:
		simulate(1.0)
		if _acts.has("eat_cattle"):
			break
	ok(_acts.has("eat_cattle"), "reißt ein Tier")
	ok(_c.mind.need.hunger < 0.2, "und ist satt: %.2f" % _c.mind.need.hunger)
	ok(not _town.herd.here(cow.town, cow.slot), "das Tier fehlt auf der Weide")
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.saves.restore(snap)
	ok(not Omg.mod("settlement").herd.here(cow.town, cow.slot), "auch nach dem Laden")
	Omg.tick += OmgLivestock.BACK
	Omg.mod("settlement").herd.tick()
	ok(Omg.mod("settlement").herd.here(cow.town, cow.slot), "nach einer Weile wächst eins nach")


func test_fare_in_the_trough_shapes_the_body() -> void:
	var out := {}
	for f in ["fruit", "honey", "meat"]:
		_begin(0.3)
		var id: int = Omg.mod("works").place("feeder", _town.towns[0])
		ok(id > 0 and _life.is_trough(id), "Futterstätte steht")
		ok(Omg.actions.request("fare", {"id": id, "fare": f}), "Kost gewählt: %s" % f)
		_town.people.add_stock(0, 0, 900.0)
		var b: Object = Omg.mod("structures").list[id]
		for i in 6:
			_c.mind.need.hunger = 0.45
			_life._end(_c)
			_c.pos = b.at * Vector3(0, 0, 4.0)
			_life._begin(_c, {"act": "feed", "kind": "trough", "pos": b.at * Vector3(0, 0, 3.4), "ref": id, "dist": 1.0})
			for k in 20:
				simulate(0.5)
				if int(_acts.get("feed", 0)) > i:
					break
		out[f] = [_c.fat, _c.fuel, _acts.get("feed", 0)]
		Omg.end_world()
	note("nach sechs Mahlzeiten [Fülle, Baustoff, Mahlzeiten]: %s" % out)
	ok(out.fruit[0] < 0.1 and out.honey[0] > 0.35, "Früchte halten schlank, Honig macht rund")
	ok(out.meat[1] > 0.8 and out.fruit[1] == 0.0, "Fleisch liefert Baustoff für Muskeln")
	ok(out.meat[0] < out.honey[0], "und setzt weniger an")


func test_care_plan_lets_the_player_choose_the_body() -> void:
	var got := {}
	for plan in ["slim", "round", "strong"]:
		_begin(0.0)
		_c.mind.mood.bond = 0.7
		ok(Omg.actions.request("creature_plan", {"id": _c.id, "plan": plan}), "Plan: %s" % plan)
		for i in 960:
			simulate(1.0)
			_c.mind.mood.bond = 0.7
			_settle()
		got[plan] = [snappedf(_c.fat, 0.01), snappedf(_c.might, 0.01), _acts.get("heave", 0), OmgPhysique.word(_c)]
		Omg.end_world()
	note("nach zwei Tagen [Fülle, Muskeln, geschleppt, Wort]: %s" % got)
	eq(got.slim[3], "lean", "schlank, aber nicht dürr: %.2f" % got.slim[0])
	ok(got.round[0] > got.slim[0] + 0.25, "rund: %.2f" % got.round[0])
	ok(got.strong[1] > got.slim[1] + 0.15 and got.strong[1] > got.round[1] + 0.15, "muskulös: %.2f" % got.strong[1])
	ok(got.strong[2] >= 5, "durch Schleppen: %d mal" % got.strong[2])


func test_training_with_trees_and_stones() -> void:
	_begin(0.0)
	_c.mind.mood.bond = 0.9
	var flora := Omg.mod("flora")
	var rock := -1
	for id in flora.around(_c.pos, 120.0, "stone"):
		if not _life.heavy(_c, flora.pos[id], 0.0, id).is_empty():
			rock = id
			break
	ok(rock >= 0, "ein passender Fels in der Nähe")
	ok("heave" in _life.orders.choices({"type": "plant", "id": rock, "at": flora.pos[rock]}, _c), "der Auftrag steht zur Wahl")
	var loose: int = Omg.mod("things").list.size()
	ok(Omg.actions.request("order", {"creature": _c.id, "kind": "heave", "ref": rock, "at": flora.pos[rock], "again": true}), "Auftrag erteilt")
	var carried := 0
	for i in 420:
		simulate(0.5)
		carried += int(_c.act == "heave" and _c.phase == "carry" and _c.load_ != null)
		if i % 20 == 0:
			_c.mind.need.fatigue = minf(_c.mind.need.fatigue, 0.3)
			_c.mind.need.hunger = minf(_c.mind.need.hunger, 0.3)
			_c.mind.need.thirst = minf(_c.mind.need.thirst, 0.3)
		_settle()
	note("dreieinhalb Minuten: %s, Muskeln %.2f" % [_acts, _c.might])
	ok(not flora.alive[rock], "der Fels wurde aufgehoben")
	ok(carried > 4, "und getragen: %d halbe Sekunden" % carried)
	ok(int(_acts.get("heave", 0)) >= 3, "immer wieder: %d mal" % _acts.get("heave", 0))
	ok(_c.might > 0.1, "Muskeln wachsen: %.2f" % _c.might)
	ok(Omg.mod("things").list.size() - loose <= 4, "ohne die Landschaft leerzuräumen: %d lose Stücke" % (Omg.mod("things").list.size() - loose))


func test_choices_survive_saving() -> void:
	_begin(0.5)
	var id: int = Omg.mod("works").place("feeder", _town.towns[0])
	Omg.actions.request("fare", {"id": id, "fare": "meat"})
	Omg.actions.request("creature_plan", {"id": _c.id, "plan": "strong"})
	_c.fuel = 0.5
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.saves.restore(snap)
	_c = _life.list.values()[0]
	eq([_life.fares.get(id, ""), _c.plan, _c.side], ["meat", "strong", "good"], "Kost, Plan und Wesen")
	near(_c.fuel, 0.5, 0.001, "Baustoff")
	ok(not Omg.actions.table.fare.check.call({"id": id, "fare": "gift"}, 0), "Unsinn wird abgelehnt")
	ok(not Omg.actions.table.creature_plan.check.call({"id": _c.id, "plan": "huge"}, 0), "auch beim Plan")
