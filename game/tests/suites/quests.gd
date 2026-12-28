extends OmgTest
## Geschichte: jede Aufgabe lässt sich beginnen, auf jedem Weg beenden und speichern.

var _q: OmgModule
var _town: OmgModule


func before() -> void:
	Omg.begin_world({"seed": 5, "people": 100, "hour": 9.0, "story": true, "creature_name": "Test"})
	_q = Omg.mod("quests")
	_town = Omg.mod("settlement")


func after() -> void:
	Omg.end_world()


func test_story_starts_and_counts() -> void:
	simulate(6.0)
	ok(_q.open.has("offer"), "die erste Aufgabe beginnt von allein")
	for i in 3:
		Omg.events.send("gift", {"what": "stone" if i == 2 else "wood", "amount": 25.0, "pos": Vector3.ZERO})
	ok(_q.done.has("offer"), "drei Gaben genügen")
	simulate(12.0)
	ok(_q.open.has("stone"), "die nächste folgt")
	Omg.events.send("gift", {"what": "wood", "amount": 50.0, "pos": Vector3.ZERO})
	eq(int(_q.open.stone.have), 0, "Holz zählt nicht als Stein")
	Omg.events.send("gift", {"what": "stone", "amount": 21.0, "pos": Vector3.ZERO})
	ok(_q.done.has("stone"), "Steinmenge zählt")


func test_lost_child_both_ways() -> void:
	_q._begin("child")
	var who: int = _q.open.child.who
	var at: Vector3 = _town.person(who).pos
	simulate(20.0)
	ok(_town.person(who).pos.distance_to(at) < 0.5, "das Kind wartet, statt heimzulaufen")
	ok(_q.mark("child").distance_to(at) < 1.0, "Wegweiser steht beim Kind")
	var mid: Vector3 = _town.town(0).center
	var t: OmgThing = _town.lift(who)
	t.global_position = mid + Vector3(6, 1, 6)
	_town.put(t)
	simulate(2.0)
	eq(_q.done.get("child"), "good", "heimgetragen")
	_q.done.erase("child")
	_q._begin("child")
	who = _q.open.child.who
	_town.people.release(who, at.x, at.z, 5.0, 1.0)
	simulate(2.0)
	eq(_q.done.get("child"), "bad", "das andere Ende")


func test_fire_both_ways() -> void:
	_q._begin("fire")
	var h: int = _q.open.fire.house
	var at: Vector3 = Omg.mod("structures").list[h].at.origin
	Omg.mod("miracles").cast("rain", at, true)
	simulate(3.0)
	eq(_q.done.get("fire"), "good", "Regen löscht")
	_q.done.erase("fire")
	_q._begin("fire")
	at = Omg.mod("structures").list[_q.open.fire.house].at.origin
	Omg.mod("structures").strike(at + Vector3.UP * 2.0, 900.0, 9.0)
	simulate(3.0)
	eq(_q.done.get("fire"), "bad", "Haus verloren")


func test_villages_love_or_fear() -> void:
	_q.done.child = "good"
	_q._begin("grove")
	Omg.mod("sky").hour = 21.0              # abends ist die Eule des Nebelvolks wach und antwortet sofort
	for i in 34:
		Omg.mod("miracles").cast(["heal", "food", "forest", "rain"][i % 4], _town.town(1).center, true)
	simulate(2.0)
	eq(_q.done.get("grove"), "good", "Zuneigung gewinnt das gute Ende")
	_q._begin("rival")
	ok(Omg.mod("faith").foe.awake, "Grollmar erwacht")
	Omg.events.send("rival_hit", {"pos": Vector3.ZERO})
	ok(_q.done.has("rival"), "ein Treffer genügt")
	_q._begin("raid")
	ok(not Omg.mod("faith").foe.raid.is_empty(), "der Überfall läuft")
	Omg.mod("faith")._end_raid(true)
	eq(_q.done.get("raid"), "good", "abgewehrt")
	var got := []
	_q.chapter.connect(func(n: int) -> void: got.append(n))
	_q._begin("raven")
	_town.people.sway(2, 0.0, -2.0)
	for i in 12:
		Omg.mod("faith").push(2, 0, 0.2)
	_town.people.sway(2, 0.0, -2.0)
	simulate(2.0)
	eq(_q.done.get("raven"), "bad", "aus Furcht")
	eq(got, [1], "Kapitel abgeschlossen")


func test_everything_is_told() -> void:
	var miss: Array[String] = []
	for id in _q.data:
		var q: Dictionary = _q.data[id]
		var keys: Array = ["title"]
		for i in q.get("intro", []).size():
			keys.append("intro.%d" % (i + 1))
		for i in q.steps.size():
			keys.append("step.%d" % (i + 1))
		for i in q.get("outro", []).size():
			keys.append("outro.%d" % (i + 1))
		for e in q.get("ends", {}):
			for i in q.ends[e].get("outro", []).size():
				keys.append("outro.%s.%d" % [e, i + 1])
		for k in keys:
			var full := "quests.%s.%s" % [id, k]
			if Omg.loc.text(full) == full:
				miss.append(full)
		for n in q.get("needs", []):
			ok(_q.data.has(n), "%s braucht %s" % [id, n])
	ok(miss.is_empty(), "alle Texte da: %s" % ", ".join(miss))


func test_state_survives() -> void:
	_q._begin("child")
	_q._begin("egg")
	var s: Dictionary = bytes_to_var(var_to_bytes(_q.save_state()))
	_q.open.clear()
	_q.load_state(s)
	ok(_q.open.has("child") and _q.open.egg.egg > 0, "Aufgaben überstehen das Speichern")
	ok(_q.mark("egg").is_finite(), "das Ei wird wiedergefunden")


func test_building_plots() -> void:
	var p := Omg.mod("plans")
	var mid: Vector3 = _town.town(0).center
	eq(p.fault("house", mid + Vector3(600, 0, 0)), "plans.fault.far", "fern vom Dorf geht nichts")
	var at := Vector3.INF
	for i in 400:
		var q: Vector3 = Omg.mod("terrain").on(mid.x + cos(i * 2.4) * (24.0 + i * 0.25), mid.z + sin(i * 2.4) * (24.0 + i * 0.25))
		if p.fault("house", q) == "":
			at = q
			break
	ok(at.is_finite(), "es gibt Platz für ein Haus")
	var n: int = Omg.mod("structures").list.size()
	ok(Omg.actions.request("plan", {"kind": "house", "at": at, "yaw": 0.4}), "Bauplatz angenommen")
	eq(Omg.mod("structures").list.size(), n + 1, "Baustelle steht")
	ok(p.fault("house", at) != "", "derselbe Platz ist belegt")
	var stone: float = _town.people.stock(0)[2]
	_town.people.add_stock(0, 2, -stone)
	ok(p.fault("statue", at + Vector3(14, 0, 0)) != "", "ohne Stein keine Statue")
