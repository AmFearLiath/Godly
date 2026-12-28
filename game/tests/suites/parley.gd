extends OmgTest
## Verhandeln mit Grollmar: Geschenk, Waffenruhe, Tribut, Wette, seine Forderungen, Wortbruch, Speichern.

var _f: OmgModule
var _town: OmgModule
var _p: OmgParley


func before() -> void:
	Omg.begin_world({"seed": 7, "people": 160, "hour": 9.0})
	_f = Omg.mod("faith")
	_town = Omg.mod("settlement")
	_p = _f.parley
	_f.wake()
	_p.deal().next = Omg.tick + 99999


func after() -> void:
	Omg.end_world()


func _stock(id: int) -> float:
	return _town.people.stock(id)[0]


func test_he_only_talks_once_awake() -> void:
	_f.foe.awake = false
	eq(_p.fault("gift"), "faith.talk.gone", "vorher hört er nicht")
	ok(not Omg.actions.request("parley", {"what": "gift"}), "und nichts geschieht")
	eq(_p.view(), [], "keine Zeile in der Tafel")
	_f.foe.awake = true
	eq(_p.fault("gift"), "", "danach schon")
	var check: Callable = Omg.actions.table.parley.check
	for w: Variant in ["marry", 7, null]:
		ok(not check.call({"what": w}, 0), "abgelehnt: %s" % str(w))


func test_gifts_calm_him() -> void:
	_f.foe.anger = 0.6
	var mine := _stock(0)
	var his := _stock(2)
	ok(Omg.actions.request("parley", {"what": "gift"}), "Geschenk kommt an")
	near(_stock(0), mine - _p.GIFT, 0.1, "aus dem eigenen Lager")
	near(_stock(2), his + _p.GIFT, 0.1, "in seins")
	ok(_f.foe.anger < 0.4 and _p.deal().respect > 0.1, "er wird ruhiger und achtet dich mehr")
	eq(_p.fault("gift"), "faith.talk.later", "nicht gleich noch eins")


func test_truce_holds_until_broken() -> void:
	_f.foe.anger = 0.0
	ok(_p.lead() > 0.2, "der Spieler ist stärker: %.2f" % _p.lead())
	_p.say("truce")
	ok(_p.peace() > 9000, "er willigt ein")
	_f.foe.anger = 1.0
	_f.foe.power = 200.0
	ok(not _f._raid(), "kein Überfall in der Waffenruhe")
	for i in 20:
		_f.foe.plan = {}
		_f._choose()
		ok(_f.foe.plan.get("why", "") != "punish", "und kein Strafblitz")
	eq(_p.view().map(func(r: Dictionary) -> String: return r.id), ["rival:pact"], "die Tafel zeigt sie")
	var a := Omg.mod("alignment")
	var order: float = a.axes.order
	_town.deed("wrath", _town.town(2).center, 60.0, -0.7, 0.8, 0.5)
	eq(_p.peace(), 0, "wer seine Leute quält, bricht sie")
	ok(_f.foe.anger > 0.9 and _p.deal().respect < -0.2, "er tobt")
	ok(a.axes.order < order, "und die Welt merkt sich den Wortbruch")


func test_an_angry_rival_names_his_price() -> void:
	_f.foe.anger = 0.75
	_p.say("truce")
	eq(_p.deal().ask.kind, "price", "Waffenruhe kostet: %s" % str(_p.deal().ask))
	eq(_p.peace(), 0, "noch herrscht keine")
	var mine := _stock(0)
	var n: int = _p.deal().ask.n
	_p.say("yes")
	ok(_p.peace() > 0, "bezahlt, also Ruhe")
	near(_stock(0), mine - n, 0.1, "der Preis ist weg")
	eq(_p.deal().ask, {}, "die Frage ist vom Tisch")


func test_tribute_needs_strength() -> void:
	var his := _stock(2)
	_p.deal().respect = 0.4
	_p.say("tribute")
	ok(_stock(2) < his, "der Schwächere zahlt")
	_p.deal().rest = {}
	_p.deal().respect = -1.0
	his = _stock(2)
	var anger: float = _f.foe.anger
	_p.say("tribute")
	near(_stock(2), his, 0.1, "wen er verachtet, dem gibt er nichts")
	ok(_f.foe.anger > anger, "er wird wütend")


func test_a_bet_pays_the_favourite() -> void:
	var m := Omg.mod("miracles")
	if Omg.mod("discovery") != null:
		Omg.mod("discovery").reveal(_town.town(1).center, 90.0)
	m.power = 100.0
	_f.foe.power = 100.0
	_p.say("bet")
	near(m.power, 100.0 - _p.STAKE, 0.1, "der Einsatz ist gesetzt")
	eq(_p.deal().bet.town, 1, "um das freie Dorf")
	eq(_p.fault("bet"), "faith.talk.has_bet", "eine Wette reicht")
	_f.grip[1] = [0.5, 0.1]
	_p.deal().bet.until = Omg.tick
	var before_: float = m.power
	_p.tick()
	near(m.power, before_ + _p.STAKE * 2.0, 0.1, "gewonnen")
	_p.deal().rest = {}
	_f.foe.power = 100.0
	_p.say("bet")
	_f.grip[1] = [0.1, 0.5]
	_p.deal().bet.until = Omg.tick
	before_ = m.power
	var his: float = _f.foe.power
	_p.tick()
	near(m.power, before_, 0.1, "verloren bringt nichts")
	near(_f.foe.power, his + _p.STAKE * 2.0, 0.1, "er bekommt beide Einsätze")


func test_he_comes_with_wishes() -> void:
	var d := _p.deal()
	_f.foe.anger = 0.5
	_town.people.add_stock(2, 0, 400.0)
	Omg.mod("life").list.values()[0].age = 0.2
	d.next = Omg.tick
	var kinds := {}
	for i in 30:
		d.ask = {}
		d.bet = {}
		d.next = Omg.tick
		_f.foe.anger = 0.5 if i % 2 else 0.0
		_p.tick()
		if not d.ask.is_empty():
			kinds[d.ask.kind] = true
	note("Wünsche %s, Vorsprung %.2f" % [str(kinds.keys()), _p.lead()])
	ok(kinds.size() >= 1, "er meldet sich von selbst")
	_town.people.add_stock(2, 0, -_stock(2))
	d.ask = {}
	eq(_p._wish(), "help", "hungern seine Leute, bittet er")
	_p._ask("help", 50)
	var good: float = Omg.mod("alignment").axes.selfless
	_p.say("yes")
	ok(d.respect > 0.2 and Omg.mod("alignment").axes.selfless > good, "Hilfe zahlt sich aus")
	_p._ask("tribute", 40)
	d.ask.until = Omg.tick
	var mine := _stock(0)
	_p.tick()
	eq(d.ask, {}, "wer nicht antwortet, hat abgelehnt")
	near(_stock(0), mine, 0.1, "und zahlt nichts")


func test_deals_are_saved_and_old_worlds_load() -> void:
	_p.say("truce")
	var left := _p.peace()
	ok(left > 0, "Waffenruhe")
	var state := Omg.saves.snapshot()
	_p.broke()
	Omg.saves.restore(state)
	eq(_p.peace(), left, "sie steht im Spielstand")
	_f.foe.erase("deal")
	eq(_p.peace(), 0, "ältere Stände kennen keine")
	simulate(3.0)
	ok(_f.foe.has("deal"), "und bekommen einen neuen Anfang")
