extends OmgTest
## Ausbaustufen der acht Kreaturengebäude: bestellen, bauen, nutzen, beschädigen, flicken, speichern, wandeln.

const EIGHT := ["den", "feeder", "training", "playground", "beastbath", "beastschool", "geneshrine", "arena"]

var works: OmgWorks
var town: OmgModule
var build: OmgModule
var life: OmgModule


func after() -> void:
	if not Omg.world.is_empty():
		Omg.end_world()


func _open(o := {}) -> void:
	Omg.begin_world({"seed": 5, "people": 200, "hour": 9.0, "others": false, "rival": false, "rules": {"self_build": false}}.merged(o, true))
	works = Omg.mod("works")
	town = Omg.mod("settlement")
	build = Omg.mod("structures")
	life = Omg.mod("life")


func _put(kind: String, level := 1) -> int:
	var id: int = works.place(kind, town.towns[0])
	if level > 1:
		works.stages.finish(id, level)
	return id


func _rich() -> void:
	for i in 3:
		town.people.add_stock(0, i, 900.0)


func test_every_stage_stands_and_has_words() -> void:
	_open()
	for k in EIGHT:
		eq(build.stages(k), 3, "%s hat drei Stufen" % k)
		var id := _put(k)
		if not ok(id > 0, "%s findet Platz" % k):
			continue
		for s in [2, 3]:
			var before: int = build.list[id].pieces.size()
			works.stages.finish(id, s)
			ok(build.list[id].pieces.size() >= before + 3, "%s Stufe %d bringt neue Teile" % [k, s])
			eq(build.grade(id), s, "%s Stufe %d gilt" % [k, s])
		build._shaky[id] = true
		for l in ["1", "2", "3"]:
			ok(Omg.loc.has("works.stage.%s.%s" % [k, l]), "Text zu %s %s" % [k, l])
	simulate(3.0)
	for id in build.list:
		if build.list[id].kind in EIGHT:
			near(build.whole(id), 1.0, 0.001, "%s steht von allein" % build.list[id].kind)


func test_people_build_a_stage_while_the_house_stays_open() -> void:
	_open()
	_rich()
	var id := _put("training")
	simulate(1.2)
	ok(works.stages.missing(id).is_empty(), "alles da: %s" % str(works.stages.missing(id)))
	var wood: float = town.people.stock(0)[1]
	ok(works.stages.grow(id), "Ausbau bestellt")
	ok(not build.list[id].done and build.grade(id) == 1, "während des Baus gilt Stufe 1 weiter")
	simulate(1.2)
	ok(works.spot("train", build.list[id].at.origin, 10.0) != null, "und das Tier darf weiter üben")
	ok(not works.stages.grow(id), "zweimal bestellen geht nicht")
	var took := 0
	while took < 240 and not build.list[id].done:
		simulate(5.0)
		took += 5
	ok(build.list[id].done and build.grade(id) == 2, "Bewohner stellen es in %d s fertig" % took)
	note("Ausbau in %d s, Holz %.0f -> %.0f" % [took, wood, town.people.stock(0)[1]])
	eq(works.about(id)[0], OmgLoc.t("works.stage", {"n": 2, "of": 3}), "die Karte nennt die Stufe")


func test_needs_and_room_are_explained() -> void:
	_open({"people": 24})
	var id := 0
	for i in build.list:
		if build.list[i].kind == "den":
			id = i
	eq(works.stages.missing(id)[0], "works.need.people", "ein Weiler baut noch nicht aus")
	Omg.end_world()
	_open()
	id = _put("training")
	town.people.add_stock(0, 1, -town.people.stock(0)[1])
	eq(works.stages.missing(id)[0], "works.grow.poor", "ohne Holz kein Ausbau")
	_rich()
	eq(works.stages.missing(id), [], "mit Holz schon")
	var b: Object = build.list[id]
	var target: Vector3 = build.stage(b.kind, b.style, 2)[0].p
	build.raise("house", b.at * target, 0.0, {"style": "wood", "town": 0})
	var blocked: Array = works.stages.missing(id)
	ok(not blocked.is_empty() and blocked[0] == "works.grow.room", "ein Haus am Bauplatz steht im Weg")


func test_damage_rests_only_the_broken_stage() -> void:
	_open()
	var id := _put("beastschool", 2)
	simulate(1.2)
	ok(works.spot("spell", build.list[id].at.origin, 20.0) != null, "die Akademie lehrt Wunder")
	var b: Object = build.list[id]
	for i in b.pieces.size():
		if b.pieces[i].stage == 2:
			build._unset(b, i)
	build._after(b, b.at.origin, "wood", 3)
	eq(build.grade(id), 1, "Stufe 2 ruht, Stufe 1 bleibt")
	simulate(1.2)
	ok(works.spot("teach", b.at.origin, 20.0) != null and works.spot("spell", b.at.origin, 20.0) == null, "Unterricht geht weiter, Wunder nicht")
	_rich()
	var took := 0
	while took < 500 and not b.done:
		simulate(5.0)
		took += 5
	ok(b.done and build.grade(id) == 2, "Bewohner flicken sie in %d s" % took)


func test_stages_survive_saving_and_old_saves() -> void:
	_open()
	var den := _put("den", 3)
	var gene := _put("geneshrine", 2)
	var play := _put("playground")
	_rich()
	works.stages.grow(play)
	simulate(12.0)
	build.dress(den, 1)
	simulate(12.0)
	var want: Array = [den, gene, play].map(func(i: int) -> Array: return [build.grade(i), build.whole(i), build.list[i].level, build.list[i].pieces.map(func(p: Object) -> String: return p.type)])
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.begin_world({"seed": 9, "people": 30})
	Omg.saves.restore(snap)
	eq([den, gene, play].map(func(i: int) -> Array: return [build.grade(i), build.whole(i), build.list[i].level, build.list[i].pieces.map(func(p: Object) -> String: return p.type)]), want, "Stufen, Baufortschritt und Gestalt bleiben")
	simulate(3.0)
	# Ein Stand von früher kennt weder Stufen noch das Nest am Genomheiligtum.
	for e: Dictionary in snap.modules.structures.data.list:
		if e.id in [den, gene, play]:
			for k in ["level", "used", "lean"]:
				e.erase(k)
			e.done = true
			e.gone = PackedInt32Array()
			var n := 17 if e.id == den else (1 if e.id == gene else 6)
			e.types = PackedStringArray(["decor_helix"]) if e.id == gene else e.types.slice(0, n)
			for k in ["burn", "hp"]:
				e[k] = e[k].slice(0, n)
	Omg.saves.restore(snap)
	eq(build.grade(den), 1, "ein altes Heim zählt als Stufe 1")
	eq(build.grade(gene), 2, "ein altes Genomheiligtum kann weiter alles, was es konnte")
	near(build.whole(gene), 1.0, 0.001, "und steht vollständig da")
	simulate(2.0)
	ok(works.uses(gene).has("read"), "Erbgut lesen geht noch")


func test_shape_follows_the_gods_nature() -> void:
	_open()
	var id := _put("den", 3)
	var axes: Dictionary = Omg.mod("alignment").axes
	for how in [[1.0, 1, "_light"], [-1.0, 2, "_dark"], [0.0, 0, ""]]:
		for a in axes:
			axes[a] = how[0]
		simulate(25.0)
		eq(build.list[id].lean, how[1], "Gesinnung %.0f" % how[0])
		for part in ["bed", "awning", "shelf"]:
			var expected := "decor_beast_den_" + str(part) + str(how[2])
			ok(build.list[id].pieces.any(func(p: Object) -> bool: return p.type == expected), "%s steht jetzt am Heim" % expected)
	ok(is_equal_approx(build.whole(id), 1.0), "nichts ging dabei verloren")


func test_each_stage_changes_the_creature() -> void:
	_open()
	var c: OmgCreature = life.list.values()[0]
	var run := func(act: String, kind: String, id: int) -> void:
		c.act = act
		c.goal = {"act": act, "kind": kind, "pos": build.list[id].at.origin, "ref": id}
		c.phase = "do"
		life._effect(c, c.size())
	var gym := _put("training", 2)
	c.poise = 0.0
	run.call("train", "yard", gym)
	ok(c.poise > 0.02, "Hürden machen geschickt")
	works.stages.finish(gym, 3)
	c.wind = 0.0
	run.call("train", "yard", gym)
	ok(c.wind > 0.02, "der Zugkarren gibt Ausdauer")
	var bath := _put("beastbath", 1)
	c.health = 0.1
	run.call("cure", "bath", bath)
	var plain := c.health
	works.stages.finish(bath, 3)
	c.health = 0.1
	c.soul.sulk = 90.0
	c.soul.dread = {"wolf": 0.5}
	run.call("cure", "bath", bath)
	ok(c.health > plain + 0.2, "der Kräutergarten heilt besser: %.2f statt %.2f" % [c.health, plain])
	ok(c.soul.sulk == 0.0 and c.soul.dread.wolf < 0.5, "der Ruhegarten versöhnt und nimmt Angst")
	var food := _put("feeder", 3)
	works.larder[food] = 40.0
	town.people.add_stock(0, 0, -town.people.stock(0)[0])
	c.mind.need.hunger = 0.9
	run.call("feed", "trough", food)
	ok(c.mind.need.hunger < 0.6 and works.larder[food] < 40.0, "die Kammer füttert auch bei leerem Lager")
	var home := _put("den", 2)
	c.pos = build.list[home].at.origin
	c.soul.dread = {"storm": 0.9}
	simulate(1.2)
	Omg.mod("sky").storm = 1.0
	c.pos = build.list[home].at.origin
	ok(not life.soul._near(c, "storm"), "unter dem Dach ist Donner nicht so schlimm")
	c.pos += Vector3(60, 0, 0)
	ok(life.soul._near(c, "storm"), "draußen schon")
	c.pos = build.list[home].at.origin
	c.soul.hoard = []
	ok(life.soul._den(c).distance_to(build.list[home].at.origin) < 9.0, "Schätze kommen ins eigene Heim")


func test_contests_have_winners_and_memories() -> void:
	_open()
	var c: OmgCreature = life.list.values()[0]
	var ring := _put("arena", 3)
	simulate(1.2)
	ok(works.uses(ring).has("tourney") and works.uses(ring).has("grand"), "Wettkampf und Herausforderung stehen bereit")
	var weak := OmgContest.score(c, "pull")
	c.might = 1.0
	c.wind = 1.0
	c.poise = 1.0
	c.mind.mood.bond = 1.0
	ok(OmgContest.score(c, "pull") > weak + 0.3 and OmgContest.score(c, "race") > 0.6, "Übung zahlt sich aus")
	c.pos = build.list[ring].at.origin + Vector3(3, 0, 12)
	for n in c.mind.need:
		c.mind.need[n] = 0.0
	ok(works.use(ring, "tourney"), "ausgerufen")
	ok(works.bouts.has(ring), "die Ränge warten")
	var seen := []
	var hear := func(e: Dictionary) -> void: seen.append(e)
	Omg.events.on("contest", hear)
	for i in 100:
		simulate(1.0)
		if not seen.is_empty():
			break
	ok(not seen.is_empty(), "das Tier tritt an")
	ok(works.fame.size() == int(not seen.is_empty() and seen[0].won), "Siege kommen in die Ruhmeshalle")
	ok(c.soul.past.any(func(e: Dictionary) -> bool: return e.what in ["won", "lost"]), "und es erinnert sich")
	var won := 0
	for i in 40:
		works.contest.call_(ring, c)
		works.contest.perform(c, ring)
		won += int(c.soul.past[-1].what == "won")
	note("ein Meister gewinnt %d von 40" % won)
	ok(won > 14 and won < 40, "auch Meister verlieren manchmal")
	ok(works.fame.size() <= OmgContest.FAME, "die Halle bleibt übersichtlich")


func test_people_extend_on_their_own() -> void:
	_open({"rules": {"self_build": true}})
	_rich()
	_rich()
	_rich()
	ok(works.stages.wish(town.towns[0]), "bei vollem Lager bauen sie von selbst aus")
	ok(build.list.values().any(func(b: Object) -> bool: return b.kind in EIGHT and b.level == 2), "ein Haus der Kreatur wächst")
