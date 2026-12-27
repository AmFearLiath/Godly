extends OmgTest
## Begebenheiten: vollständige Daten, jede Antwort spielbar, Folgen, Fristen, Spielstand.

var _t: OmgTales
var _town: OmgModule
var _said: Array = []


func before() -> void:
	Omg.begin_world({"seed": 5, "people": 60, "hour": 9.0, "rival": false, "story": false, "rules": {"self_build": false, "births": 0.0, "migration": false}})
	_t = Omg.mod("tales")
	_town = Omg.mod("settlement")
	_said = []
	Omg.events.on("notice", _hear)


func after() -> void:
	Omg.events.off("notice", _hear)
	Omg.end_world()


func _hear(e: Dictionary) -> void:
	_said.append(e.key)


func _rich() -> void:
	for i in 3:
		_town.people.add_stock(0, i, 900.0)
	Omg.mod("miracles").power = 500.0


func test_data_is_complete() -> void:
	const KNOWN := ["food", "wood", "stone", "power", "love", "belief", "push", "deed", "next", "in", "harm", "heal", "brave", "join", "leave", "away", "weather", "fire", "trees", "calm_raids", "bond", "might", "beast", "tone"]
	var texts: Dictionary = Omg.loc.tables
	var signs := OmgBlocks.SIGNS
	var bad: Array = []
	for id in _t.info:
		var keys := ["tales.%s.title" % id, "tales.%s.good" % id, "tales.%s.bad" % id]
		if not _t.info[id].sign in signs:
			bad.append(id + " Zeichen")
		for s in _t.info[id].steps:
			keys.append("tales.%s.%s" % [id, s])
			for c in _t.info[id].steps[s]:
				keys.append_array(["tales.%s.%s.%s" % [id, s, c], "tales.%s.%s.%s.end" % [id, s, c]])
				var u: Dictionary = _t.info[id].steps[s][c]
				for k in u:
					if not k in KNOWN:
						bad.append("%s.%s.%s: %s" % [id, s, c, k])
				if u.has("next") and not _t.info[id].steps.has(u.next):
					bad.append("%s führt nach %s" % [id, u.next])
				if u.has("deed") and not _town.DEEDS.has(u.deed) and u.deed != "plunder":
					bad.append("%s kennt die Tat %s nicht" % [id, u.deed])
		for l in ["de", "en"]:
			for k in keys:
				if not texts[l].has(k):
					bad.append(l + " " + k)
	eq(bad, [], "%d Begebenheiten ohne Lücke" % _t.info.size())


## Jede Antwort jedes Schritts läuft durch und hinterlässt eine heile Welt.
func test_every_answer_works() -> void:
	var played := 0
	for id in _t.info:
		for s in _t.info[id].steps:
			for c in _t.info[id].steps[s]:
				_rich()
				_t.running.clear()
				if not ok(_t.begin(id, {"who": _t._grown()} if _t.info[id].cast.get("who", "") == "given" else {}), id + " beginnt"):
					continue
				var e := _t._entry(id)
				e.step = s
				var text := Omg.loc.text("tales.%s.%s" % [id, s], _t.words(id)) + Omg.loc.text("tales.%s.%s.%s.end" % [id, s, c], _t.words(id)) + _t.price(id, c)
				if "{" in text or "?" == text.left(1) or "tales." in text:
					ok(false, "%s.%s.%s: %s" % [id, s, c, text])
				_said.clear()
				if not ok(Omg.actions.request("tale_pick", {"tale": id, "step": s, "choice": c}), "%s.%s.%s" % [id, s, c]):
					continue
				played += 1
				if not _said.has("tales.%s.%s.%s.end" % [id, s, c]):
					ok(false, "%s.%s.%s bleibt stumm" % [id, s, c])
				ok(_t._entry(id).is_empty() != _t.info[id].steps[s][c].has("next"), "Fortsetzung stimmt")
				simulate(0.3)
	ok(played > 60, "%d Antworten gespielt" % played)
	ok(_town.people.summary(0)[0] > 40.0, "das Dorf lebt noch")


func test_consequences_return() -> void:
	_rich()
	ok(not Omg.actions.request("tale_pick", {"tale": "goat", "step": "start", "choice": "holy"}), "ohne Begebenheit keine Antwort")
	_t.begin("goat")
	var food: float = _town.people.stock(0)[0]
	ok(Omg.actions.request("tale_pick", {"tale": "goat", "step": "start", "choice": "holy"}), "die Ziege ist heilig")
	eq(_t.choices("goat"), [], "erst einmal Ruhe")
	simulate(100.0)
	eq(_t.choices("goat"), [], "noch immer")
	simulate(25.0)
	eq(_t.choices("goat"), ["cake", "field", "speak"], "dann will sie Kuchen")
	ok(not Omg.actions.request("tale_pick", {"tale": "goat", "step": "start", "choice": "holy"}), "der alte Schritt ist vorbei")
	food = _town.people.stock(0)[0]
	Omg.actions.request("tale_pick", {"tale": "goat", "step": "queen", "choice": "cake"})
	near(_town.people.stock(0)[0], food - 40.0, 1.0, "Kuchen kostet")
	ok(_t._entry("goat").is_empty() and _t.past.has("goat"), "Ende der Geschichte")


func test_too_poor_and_too_late() -> void:
	_t.begin("fever")
	Omg.mod("miracles").power = 1.0
	ok(not _t.affordable("fever", "heal"), "ohne Kraft keine Heilung")
	ok(not _t.pick("fever", "start", "heal") and _t._entry("fever").asked, "die Frage bleibt offen")
	var sick := 0
	for id in _town.people.ids():
		sick += int(_town.person(id).health < 0.8)
	ok(sick >= 5, "%d Kranke" % sick)
	simulate(_t.TIME / 10.0 + 2.0)
	ok(_said.has("tales.missed") and _said.has("tales.fever.start.pray.end"), "nach der Frist entscheidet das Dorf")


func test_castaway_goes_and_returns() -> void:
	_rich()
	var f: Dictionary = {}
	for x in Omg.mod("finds").list.values():
		if x.kind == "wreck":
			f = x
	f.found = true
	Omg.actions.request("find_use", {"id": f.id, "use": "rescue"})
	var who: int = f.folk
	ok(not _town.person(who).is_empty(), "%s ist gerettet" % _town.full_name(who))
	eq(_t.choices("castaway"), [], "die Geschichte lässt sich Zeit")
	simulate(155.0)
	eq(_t._entry("castaway").who, who, "sie handelt von der geretteten Person")
	var had: float = _town.people.summary(0)[0]
	Omg.actions.request("tale_pick", {"tale": "castaway", "step": "start", "choice": "boat"})
	eq(_town.people.info_i(who)[12], 1, "ist auf See")
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	simulate(5.0)
	Omg.saves.restore(snap)
	ok(_t._entry("castaway").away, "die Reise steht im Spielstand")
	simulate(303.0)
	eq(_town.people.info_i(who)[12], 0, "und kommt zurück")
	Omg.actions.request("tale_pick", {"tale": "castaway", "step": "return", "choice": "welcome"})
	near(_town.people.summary(0)[0], had + 5.0, 1.1, "mit der ganzen Familie")


func test_they_come_by_themselves() -> void:
	_t._next = Omg.tick + 5
	simulate(2.0)
	eq(_t.view().size(), 1, "eine Begebenheit steht auf der Tafel")
	note("zuerst: " + str(_t.running[0].id))
	_t.running.clear()
	Omg.world.rules.tales = false
	_t._next = Omg.tick + 5
	simulate(2.0)
	eq(_t.view().size(), 0, "abgeschaltet bleibt es ruhig")
