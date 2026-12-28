extends OmgTest
## Eine Stunde Spiel am Stück, ohne dass ein Gott eingreift: Es passiert genug, und nichts zweimal.


func test_an_hour_without_repetition() -> void:
	Omg.begin_world({"seed": 7, "people": 60, "hour": 8.0, "story": false, "rules": {"tales": false}})
	var m: OmgMishaps = Omg.mod("mishaps")
	var all: Array = []
	var on := func(e: Dictionary) -> void:
		if e.step == "start":
			all.append([Omg.tick, e, "%s %s" % [m.line(e.args, "deed"), m.line(e.args, "start")]])
	Omg.events.on("mishap", on)
	var cost := 0
	var most := 0
	for i in 36000:
		simulate(0.1)
		cost += int(Omg.sim_cost.get("mishaps", 0))
		most = maxi(most, int(Omg.sim_cost.get("mishaps", 0)))
	Omg.events.off("mishap", on)
	for part in ["deed", "twist", "thing"]:
		var used: Dictionary = {}
		for a: Array in all:
			var k: String = a[1][part]
			ok(not used.has(k), "%s kommt nur einmal vor: %s" % [part, k])
			used[k] = true
	var texts: Dictionary = {}
	for a: Array in all:
		texts[a[2]] = true
	eq(texts.size(), all.size(), "kein Vorfall wiederholt sich")
	ok(all.size() >= 7 and all.size() <= 14, "in einer Stunde passieren %d Vorfälle" % all.size())
	note("Rechenzeit im Mittel %.1f µs je Takt, höchstens %.1f ms" % [cost / 36000.0, most / 1000.0])
	for a: Array in all:
		note("%5d  %s" % [a[0], a[2]])
	Omg.end_world()
