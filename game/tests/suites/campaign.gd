extends OmgCampaignTest
## Kampagne: Reihenfolge, Texte, Erreichbarkeit, Erbe, Fortschritt und das angehaltene Jahr.

func test_order_and_doors() -> void:
	eq(_camp.order.size(), 6, "sechs Kapitel")
	eq(_camp.upcoming(), "call", "das erste steht an")
	ok(_camp.is_open("call") and not _camp.is_open("clouds"), "nur das erste ist offen")
	_camp.progress.done.call = {"end": "good", "heir": {}}
	ok(_camp.is_open("clouds") and not _camp.is_open("wolves"), "das nächste öffnet sich")
	eq(_camp.after("throne"), "", "nach dem letzten kommt keines mehr")
	for id: String in _camp.order:
		_camp.progress.done[id] = {"end": "even", "heir": {}}
	eq(_camp.upcoming(), "throne", "am Ende bleibt das letzte gewählt")


func test_every_word_is_there() -> void:
	var need: Array[String] = []
	for id: String in _camp.order:
		var c: Dictionary = _camp.chapters[id]
		for k in ["title", "motto", "about"]:
			need.append("campaign.%s.%s" % [id, k])
		for end in ["good", "even", "bad"]:
			for how in ["shared.", "alone."] if c.get("two_ends", false) else [""]:
				need.append("campaign.%s.end.%s%s" % [id, how, end])
		for i in c.get("prologue", []).size():
			var s: Dictionary = c.prologue[i]
			if s.get("tell", false):
				need.append("campaign.%s.pro.%d" % [id, i + 1])
			for k in s.get("say", []).size():
				need.append("campaign.%s.pro.%d.%d" % [id, i + 1, k + 1])
		var tasks: Dictionary = _camp.tasks(id)
		for t in tasks:
			var q: Dictionary = tasks[t]
			var of := func(part: String, n: int) -> void:
				for i in n:
					need.append("%s.%s.%d" % [q.text, part, i + 1])
			need.append(q.text + ".title")
			of.call("intro", q.get("intro", []).size())
			of.call("step", q.steps.size())
			of.call("outro", q.get("outro", []).size())
			for e in q.get("ends", {}):
				of.call("outro." + e, q.ends[e].get("outro", []).size())
	var miss: Array[String] = []
	var was := Omg.loc.language
	for language in Omg.loc.languages():
		Omg.loc.set_language(language)
		for k in need:
			if Omg.loc.text(k) == k:
				miss.append(language + " " + k)
	Omg.loc.set_language(was)
	ok(miss.is_empty(), "%d Texte in jeder Sprache: %s" % [need.size(), ", ".join(miss.slice(0, 6))])


## Baupläne, Ereignisse und Prüfungen, die ein Kapitel nennt, müssen in seiner Welt auch erreichbar sein.
func test_nothing_unreachable() -> void:
	var works: Dictionary = Omg.mod("works").info
	for id: String in _camp.order:
		var c: Dictionary = _camp.chapters[id]
		var folk := int(c.get("with", {}).get("people", c.world.get("people", 0)))
		var tasks: Dictionary = _camp.tasks(id)
		eq(tasks.values().filter(func(t: Dictionary) -> bool: return t.has("chapter") or t.get("ends", {}).values().any(func(e: Dictionary) -> bool: return e.has("chapter"))).size(), 1, id + ": genau eine Aufgabe schließt das Kapitel")
		for t in tasks:
			for s: Dictionary in tasks[t].steps + tasks[t].get("ends", {}).values():
				var where := "%s/%s" % [id, t]
				if s.has("event"):
					ok(Omg.events.schemas.has(s.event), where + ": Ereignis " + s.event)
					for k in s.get("where", {}):
						ok(Omg.events.schemas[s.event].fields.has(k), "%s: %s kennt %s" % [where, s.event, k])
				for k in ["check", "show", "reach"]:
					if s.has(k):
						ok(_q._checks.has(s[k][0]), "%s: Prüfung %s" % [where, s[k][0]])
				var kind: String = s.get("where", {}).get("kind", "") if s.get("event", "") == "planned" else s.check[1] if s.has("check") and s.check[0] == "built" else ""
				if kind != "":
					ok(works.has(kind) and int(works[kind].get("needs", {}).get("people", 0)) <= folk, "%s: %s mit %d Leuten baubar" % [where, kind, folk])


func test_heir_travels() -> void:
	_enter("call")
	var life := Omg.mod("life")
	var pet: OmgCreature = life.list.values()[0]
	pet.name = "Krümel"
	pet.mind.mood.bond = 0.83
	pet.mind.moral = 0.6
	var genes: Variant = pet.genome.pack()
	for a in Omg.mod("alignment").axes:
		Omg.mod("alignment").axes[a] = 0.7
	var side: float = Omg.mod("alignment").side()
	_q.go = true
	var heard := []
	var on := func(id: String, r: Dictionary) -> void: heard.append([id, r.end])
	_camp.passed.connect(on)
	_q._begin("crowd")
	_q._advance("crowd")
	_camp.passed.disconnect(on)
	eq(heard, [["call", "good"]], "das Kapitel endet gütig")
	_camp.recall()
	ok(_camp.is_open("clouds"), "der Fortschritt steht in der Datei")
	_enter("clouds")
	eq(life.list.size(), 1, "genau ein Tier")
	var now: OmgCreature = life.list.values()[0]
	eq(now.name, "Krümel", "derselbe Name")
	near(now.mind.mood.bond, 0.83, 0.02, "dieselbe Bindung")
	eq(now.genome.pack(), genes, "dasselbe Erbgut")
	ok(now.pos.distance_to(_town.town(0).center) < 120.0, "es steht beim neuen Dorf")
	near(Omg.mod("alignment").side(), side, 0.05, "das Wesen des Gottes bleibt")
	ok(not Omg.world.has("heir"), "das Erbe bleibt nicht im Spielstand liegen")
	simulate(3.0)
	var snap := Omg.saves.snapshot()
	var bytes := var_to_bytes(snap)
	Omg.end_world()
	Omg.saves.restore(bytes_to_var(bytes))
	eq(life.list.values()[0].name, "Krümel", "auch nach dem Laden")
	eq(Omg.world.campaign, "clouds", "die Welt weiß, welches Kapitel sie ist")
	ok(_q.data.has("smoke"), "und spielt dessen Aufgaben")


func test_broken_progress_is_harmless() -> void:
	_camp.enter("call")
	_camp.progress.done.call = {"end": "bad", "heir": {}}
	_camp._keep()
	var f := FileAccess.open(_camp._file(), FileAccess.WRITE)
	f.store_string("kaputt")
	f.close()
	_camp.recall()
	eq(_camp.progress.at, "call", "die Sicherung springt ein")
	DirAccess.remove_absolute(_camp._file() + ".bak")
	_camp.recall()
	eq(_camp.upcoming(), "call", "ohne Sicherung beginnt der Weg von vorn")


func test_winter_waits() -> void:
	_enter("wolves")
	var sky := Omg.mod("sky")
	eq(sky.quarter(), 2, "es ist Herbst")
	sky.day += 1
	sky.season = sky._year()
	for i in 3:
		sky.hour = minf(sky.hour + 1.0, 23.0)
		simulate(60.0)
	ok(sky.quarter() == 2 and sky.season <= 2.43, "das Jahr hält vor dem Winter an: %.2f" % sky.season)
	var state: Dictionary = bytes_to_var(var_to_bytes(sky.save_state()))
	sky.lag = 0.0
	sky.brake = -1.0
	sky.load_state(state)
	ok(sky.brake > 2.0 and sky.lag > 0.0, "auch nach dem Laden")
	_q.go = true
	_q._begin("pack")
	_q._finish("pack", "good")
	ok(sky.brake < 0.0, "nach dem Rudel läuft es weiter")
	simulate(75.0)
	eq(sky.quarter(), 3, "der Winter kommt")


func test_beaten_rival_blocks_nothing() -> void:
	_enter("grollmar")
	_q.go = true
	_q._begin("rival")
	Omg.mod("faith").foe.beaten = true
	simulate(2.0)
	eq(_q.done.get("rival"), "skipped", "ohne Gegner ist die Aufgabe hinfällig")
	_q.done.tower = ""
	simulate(2.0)
	ok(_q.done.get("raid") == "skipped" and _q.done.get("words") == "skipped", "ebenso Überfall und Gespräch")
	eq(_q.upcoming(), "grove", "es geht mit dem Nebeldorf weiter")
