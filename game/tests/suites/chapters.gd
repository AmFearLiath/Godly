extends OmgCampaignTest
## Jede Aufgabe jedes Kapitels in seiner echten Welt: beginnen, Wegweiser, jeder Weg zum Ende, Abschluss.


func _play_through(id: String, towns: Array) -> void:
	_enter(id)
	var want: Array = _town.towns.map(func(t: Dictionary) -> int: return int(t.id))
	want.sort()
	eq(want, towns, id + ": die richtigen Dörfer")
	simulate(3.0)
	_q.go = true
	var got := []
	var on := func(n: int) -> void: got.append(n)
	_q.chapter.connect(on)
	var last: String = _q.data.keys().back()
	for t: String in _q.data:
		var ends: Array = _q.data[t].get("ends", {"": {}}).keys()
		for e: String in ends:
			var where := "%s/%s" % [id, t]
			_q.open.clear()
			_q.done.erase(t)
			if e != ends[0] and Omg.mod("faith") != null and not Omg.mod("faith").foe.is_empty() and not Omg.mod("faith").foe.raid.is_empty():
				Omg.mod("faith")._end_raid(true)
				_q.done.erase(t)
			_q._begin(t)
			if not ok(_q.open.has(t), where + " beginnt"):
				continue
			for i in _q.data[t].steps.size():
				if _q.data[t].steps[i].has("mark") and _q.data[t].steps[i].mark not in ["festival", "find"]:
					ok(_q.mark(t).is_finite(), "%s, Schritt %d: Wegweiser" % [where, i + 1])
				if e != "" and i == _q.data[t].steps.size() - 1:
					break
				_pass(t)
			if e != "" and _q.open.has(t):
				var way: Dictionary = _q.data[t].ends[e]
				if way.has("event"):
					for i in int(way.n):
						Omg.events.send(way.event, _sample(way, 1.0))
				else:
					_q._finish(t, e)
			eq(_q.done.get(t), e, "%s endet%s" % [where, " " + e if e != "" else ""])
	_q.chapter.disconnect(on)
	var n: int = _camp.order.find(id) + 1
	eq(got, range(_q.data[last].get("ends", {"": 0}).size()).map(func(_i: int) -> int: return n), id + ": nur die letzte Aufgabe schließt das Kapitel")
	ok(_camp.progress.done.has(id), id + ": im Fortschritt vermerkt")


func test_call() -> void:
	_play_through("call", [0])


func test_clouds() -> void:
	_play_through("clouds", [0, 1, 3])
	eq([_town.town(0).folk, _town.town(1).folk, _town.town(3).folk], ["vale", "vale", "vale"], "Talvolk ringsum")


func test_wolves() -> void:
	_play_through("wolves", [0])


func test_grollmar() -> void:
	_play_through("grollmar", [0, 1, 2])
	eq(_town.town(2).god, 1, "Rabenfels gehört Grollmar")


func test_mist() -> void:
	_play_through("mist", [0, 1, 3])
	eq([_town.town(1).folk, _town.town(3).folk], ["mist", "mist"], "beide Nachbarn sind Nebelvolk")


func test_throne() -> void:
	_play_through("throne", [0, 1, 2, 3])


## Dieselben Ziele mit echten Handlungen statt gesendeter Ereignisse.
func test_mist_for_real() -> void:
	_enter("mist")
	_q.go = true
	simulate(2.0)
	_q.open.clear()
	_q._begin("veil")
	Omg.mod("miracles").add_power(300.0)
	Omg.actions.request("weather", {"kind": "fog"})
	simulate(1.0)
	ok(_q.done.has("veil"), "gerufener Nebel zählt, auch wenn es schon neblig war")
	_q.open.clear()
	_q._begin("table")
	var spot: Vector3 = _free("festival")
	Omg.actions.request("plan", {"kind": "festival", "at": spot, "yaw": 0.0})
	simulate(1.0)
	eq(int(_q.open.table.step), 1, "der Festplatz ist festgelegt")
	for b in Omg.mod("structures").list.values():
		if b.kind == "festival" and not b.done:
			Omg.mod("structures").build_to(b.id, 1.0)
	simulate(2.0)
	eq(int(_q.open.table.step), 2, "er steht")
	for b in Omg.mod("structures").list.values():
		if b.kind == "festival":
			_town.people.add_stock(0, 0, 300.0)
			Omg.actions.request("work_use", {"id": b.id, "use": "feast"})
	simulate(1.0)
	ok(_q.done.has("table"), "das Fest zählt")


func test_throne_for_real() -> void:
	_enter("throne")
	_q.go = true
	simulate(2.0)
	_q.open.clear()
	_q._begin("seat")
	var f := Omg.mod("faith")
	f.parley.deal().pact = Omg.tick + 5000
	simulate(2.0)
	ok(_q.open.has("seat"), "Waffenruhe allein genügt nicht")
	Omg.mod("sky").hour = 21.0
	for i in 12:
		f.push(1, 0, 0.2)
	eq(_town.town(1).god, 0, "das zweite Dorf folgt")
	simulate(2.0)
	eq(_q.done.get("seat"), "good", "zwei Dörfer und Frieden: geteilter Thron")
	eq(_camp.progress.done.throne.how, "good", "das Ende merkt sich, wie")


func _free(kind: String) -> Vector3:
	var mid: Vector3 = _town.town(0).center
	for r in range(20, 140, 6):
		for a in 16:
			var at: Vector3 = Omg.mod("terrain").on(mid.x + cos(a * TAU / 16) * r, mid.z + sin(a * TAU / 16) * r)
			if Omg.mod("plans").fault(kind, at) == "":
				return at
	return mid
