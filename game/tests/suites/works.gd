extends OmgTest
## Göttliche Stätten und Werkstätten: jede lässt sich bauen, steht stabil und tut, was sie verspricht.

var works: OmgWorks
var town: OmgModule
var build: OmgModule


func _open(o := {}) -> void:
	Omg.begin_world({"seed": 5, "people": 200, "hour": 9.0, "rules": {"self_build": false}}.merged(o, true))
	works = Omg.mod("works")
	town = Omg.mod("settlement")
	build = Omg.mod("structures")


## Freier, trockener Platz abseits des Dorfs.
func _spot(i: int) -> Vector3:
	var mid: Vector3 = town.towns[0].center
	for k in 400:
		var a := (i * 7 + k) * 2.4
		var p: Vector3 = Omg.mod("terrain").on(mid.x + cos(a) * (60.0 + k * 0.25), mid.z + sin(a) * (60.0 + k * 0.25))
		if town._free(p, 7.0) and build.near(p, 12.0).is_empty():
			return p
	return Vector3.INF


func _put(kind: String, i: int, done := true) -> int:
	return town._raise(_spot(i), 0.4, kind, works.info[kind].get("style", "timber"), 0, done)


func test_every_kind_stands() -> void:
	_open()
	for k in works.info:
		var parts: Array = build.plan(k, works.info[k].get("style", "timber"), 3, build.stages(k))
		ok(parts.size() > 0 and parts.all(func(p: Dictionary) -> bool: return build.mesh(p.k) != null), "%s: alle Bauteile vorhanden" % k)
		for l in ["de", "en"]:
			ok(Omg.loc.tables.get(l, {}).has("structures.kind." + k) and Omg.loc.tables.get(l, {}).has("works.about." + k), "%s: Texte %s" % [k, l]) if "tables" in Omg.loc else ok(OmgLoc.t("works.about." + k) != "works.about." + k, "%s: Text" % k)
	var ids: Array = []
	var at: Vector3 = town.towns[0].center
	var i := 0
	for k in works.info:
		var id: int = build.raise(k, at + Vector3(-60 + (i % 8) * 24, 60, (i / 8) * 30), 0.3, {"style": works.info[k].get("style", "timber"), "town": -1})
		ids.append(id)
		build._shaky[id] = true
		i += 1
	simulate(3.0)
	for id in ids:
		near(build.whole(id), 1.0, 0.001, "%s steht von allein" % build.list[id].kind)
	Omg.end_world()


func test_needs_unlock_step_by_step() -> void:
	_open({"people": 24})
	eq(works.missing("shrine", 0), [], "ein Schrein geht immer")
	ok(works.missing("smithy", 0)[0] == "works.need.people", "die Schmiede braucht mehr Leute")
	ok(town.towns[0].homes.size() >= 5 and works.has(0, "hall") and works.has(0, "den"), "Dorfhalle und Hort stehen zu Beginn")
	Omg.end_world()
	_open()
	ok(works.missing("library", 0).is_empty() and works.missing("cathedral", 0)[0] == "works.need.has", "Kathedrale braucht Gebetshaus und Monument")
	_put("prayerhouse", 1)
	_put("monument", 2)
	eq(works.missing("cathedral", 0), [], "danach ist sie frei")
	ok(not works.missing("pantheon", 0).is_empty(), "das Pantheon kommt zuletzt")
	Omg.end_world()


func test_people_build_and_run_them() -> void:
	_open({"people": 80})
	town.people.add_stock(0, 1, 300.0)
	town.people.add_stock(0, 2, 200.0)
	var at := _spot(1)
	ok(Omg.mod("plans").place("bakery", at, 0.0), "Bäckerei geplant")
	var id: int = build.list.keys().max()
	ok(not build.list[id].done and town.busy(0) >= 1, "erst Baustelle")
	town.people.set_site(town.FIXING + id, town.REPAIR, at.x, at.z, 5.0, 6, 1.0, 0)
	simulate(90.0)
	ok(build.list[id].done, "Bewohner stellen sie fertig")
	var before: float = works.gifts[0][0]
	ok(before > 0.0, "Zuschlag auf Nahrung %.2f" % before)
	build.strike(build.list[id].at.origin + Vector3.UP, 4000.0, 9.0)
	simulate(4.0)
	ok(works.gifts[0][0] < before, "zerstört wirkt sie nicht mehr")
	Omg.end_world()


func test_gifts_reach_the_people() -> void:
	# Zwei gleiche Dörfer, eines mit Zuschlägen: Das zweite muss messbar mehr einbringen und froher sein.
	var got: Array = []
	for with_gifts in [false, true]:
		_open({"people": 120, "others": false})
		for id in build.list.keys():
			if works.info.has(build.list[id].kind):
				build.remove(id)
		simulate(1.5)
		if with_gifts:
			works.set_process(false)
			var g := PackedFloat32Array()
			g.resize(works.GIFTS.size())
			g.fill(0.0)
			g[1] = 1.5
			g[6] = 0.25
			town.people.set_gifts(0, g)
			works.gifts[0] = g
			works.cheer[0] = [Omg.tick + 100000, 0.0]
			works.info.hall.gifts = {"wood": 1.5, "cheer": 0.25}
			_put("hall", 3)
		var wood: float = town.people.stock(0)[1]
		simulate(150.0)
		got.append([town.people.stock(0)[1] - wood, town.people.summary(0)[1]])
		works.info.hall.gifts = {"social": 0.2}
		Omg.end_world()
	ok(got[1][0] > got[0][0] + 8.0, "Holz ohne %.0f, mit Zuschlag %.0f" % [got[0][0], got[1][0]])
	ok(got[1][1] > got[0][1] + 0.08, "Laune ohne %.2f, mit Zuschlag %.2f" % [got[0][1], got[1][1]])


func test_altar_and_feast() -> void:
	_open()
	var m := Omg.mod("miracles")
	var altar := _put("altar", 1)
	var ground := _put("festival", 2)
	simulate(1.2)
	eq(works.uses(altar), ["offer", "force"], "Altar bietet Gabe und Opfer")
	m.power = 50.0
	var food: float = town.people.stock(0)[0]
	ok(works.use(altar, "offer"), "Gabe angenommen")
	near(m.power, 80.0, 0.5, "30 Kraft")
	ok(town.people.stock(0)[0] < food - 80.0, "Essen verbraucht")
	ok(not works.use(altar, "offer"), "so schnell nicht noch einmal")
	works.rest.clear()
	var lean: float = Omg.mod("alignment").lean()
	var fear: float = town.people.summary(0)[4]
	ok(works.use(altar, "force"), "Opfer erzwungen")
	ok(Omg.mod("alignment").lean() < lean, "Das macht dunkler")
	ok(town.people.summary(0)[4] > fear, "und das Dorf furchtsamer")
	var mood: float = town.people.summary(0)[1]
	ok(works.use(ground, "feast"), "Fest gefeiert")
	simulate(40.0)
	ok(works.gifts[0][6] >= 0.22, "Festlaune wirkt nach")
	ok(town.people.summary(0)[1] > mood, "Laune %.2f -> %.2f" % [mood, town.people.summary(0)[1]])
	ok(not works.uses(altar).has("feast") and not Omg.actions.table.work_use.check.call({"id": altar, "use": "feast"}, 1), "Falsche Wünsche werden abgelehnt")
	Omg.end_world()


func test_holy_places_help_miracles() -> void:
	_open()
	var m := Omg.mod("miracles")
	var at := _spot(4)
	var c: float = m.cost("heal", at)
	town._raise(at, 0.0, "wonder", "stone", 0)
	_put("academy", 2)
	_put("cathedral", 3)
	simulate(1.2)
	ok(m.cost("heal", at) < c * 0.72, "an der Wunderstätte %.0f statt %.0f" % [m.cost("heal", at), c])
	ok(m.cost("heal", at + Vector3(300, 0, 0)) < c, "die Akademie hilft überall")
	near(m.limit(), 400.0, 1.0, "die Kathedrale fasst 100 mehr")
	var far := at + Vector3(0, 0, 0)
	eq(works.reaches(far), -1, "ohne Monument kein weiter Einfluss")
	_put("monument", 6)
	simulate(1.2)
	eq(works.reaches(far), 0, "mit Monument schon")
	Omg.end_world()


func test_creature_uses_its_places() -> void:
	_open({"others": false})
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.values()[0]
	for k in [["feeder", 1], ["training", 2], ["playground", 3], ["arena", 5]]:
		_put(k[0], k[1])
	simulate(1.2)
	c.pos = works.spot("train", town.towns[0].center, 400.0).at.origin + Vector3(4, 0, 4)
	var acts: Array = life._options(c).map(func(o: Dictionary) -> String: return "%s:%s" % [o.act, o.kind])
	ok(acts.has("train:yard") and acts.has("feed:trough"), "kennt Übungsplatz und Trog")
	c.mind.mood.bond = 1.0
	c.mind.need.hunger = 0.1
	c.mind.need.thirst = 0.1
	c.mind.need.fatigue = 0.0
	var heft := c.heft() / c.size()
	life.orders.give(c, "train", works.spot("train", c.pos, 400.0).id, c.pos, false)
	simulate(60.0)
	ok(c.might > 0.0, "Übung macht stark: %.2f" % c.might)
	ok(c.heft() / c.size() > heft, "und das wirkt")
	c.mind.need.fatigue = 0.9
	var den: Object = works.spot("den", c.pos, 1000.0)
	c.pos = den.at.origin + Vector3(6, 0, 6)
	life._end(c)
	life._begin(c, {"act": "sleep", "kind": "den", "pos": den.at.origin, "ref": den.id, "dist": 6.0})
	simulate(12.0)
	ok(c.phase == "do" and c.pos.distance_to(den.at.origin) < 6.0, "schläft im Hort")
	Omg.end_world()


func test_creature_heals_learns_and_practises() -> void:
	_open({"others": false})
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.values()[0]
	for k in [["beastbath", 1], ["beastschool", 3], ["spellyard", 5]]:
		_put(k[0], k[1])
	simulate(1.2)
	var calm := func() -> void:
		c.mind.mood.bond = 1.0
		for n in ["hunger", "thirst", "fatigue", "lonely"]:
			c.mind.need[n] = 0.0
	var go := func(what: String, kind: String) -> void:
		var b: Object = works.spot(what, town.towns[0].center, 500.0)
		c.pos = b.at.origin + Vector3(8, 0, 8)
		life._end(c)
		calm.call()
		life.orders.give(c, kind, b.id, b.at.origin, false)
		for i in 60:
			if c.orders.is_empty():
				break
			simulate(1.0)
		ok(c.orders.is_empty(), "%s erledigt" % kind)
	# Verletzt sucht es das Heilbad von selbst auf.
	c.pos = works.spot("nurture", c.pos, 500.0).at.origin + Vector3(20, 0, 10)
	c.health = 0.3
	calm.call()
	var acts: Array = life._options(c).map(func(o: Dictionary) -> String: return o.act)
	ok(acts.has("cure"), "kennt das Heilbad")
	eq(str(c.mind.decide(life._options(c)).act), "cure", "Wunden gehen vor")
	go.call("nurture", "cure")
	ok(c.health > 0.6, "geheilt: %.2f" % c.health)
	c.mind.learned.erase("comfort:person")
	c.mind.learned.erase("eat_store:store")
	go.call("teach", "lesson_kind")
	ok(c.mind.value("comfort", "person") > 0.05, "lernt trösten")
	go.call("teach", "lesson_manners")
	ok(c.mind.value("eat_store", "store") < -0.05, "lernt, das Lager in Ruhe zu lassen")
	var had: float = c.craft.fire
	go.call("spell", "learn_fire")
	ok(c.craft.fire > had + 0.02, "übt Feuer: %.2f" % c.craft.fire)
	Omg.end_world()


func test_genome_sanctum_blesses_and_calls() -> void:
	_open({"others": false})
	var life := Omg.mod("life")
	var id := _put("geneshrine", 1)
	ok(not works.uses(id).has("read"), "ein Nest allein liest noch kein Erbgut")
	works.stages.finish(id, 2)
	simulate(1.2)
	Omg.mod("miracles").power = 250.0
	ok(works.uses(id).has("read") and works.use(id, "read"), "Erbgut lässt sich lesen")
	ok(works.use(id, "bless_strong"), "Segen der Stärke")
	eq(life.blessing, "strong", "wartet")
	ok(not works.use(id, "bless_strong"), "kein zweites Mal derselbe")
	var plain := OmgGenome.wild(OmgRng.new(4))
	var better: OmgGenome = life.bless(OmgGenome.unpack(plain.pack()))
	ok(better.get_("size") > plain.get_("size") and better.valid(), "größer: %.2f statt %.2f" % [better.get_("size"), plain.get_("size")])
	eq(life.blessing, "", "Segen verbraucht")
	near(better.get_("curiosity"), plain.get_("curiosity"), 0.0001, "anderes bleibt")
	var eggs := func() -> Array: return Omg.mod("things").list.filter(func(t: Variant) -> bool: return is_instance_valid(t) and t.kind == "egg")
	ok(works.use(id, "egg"), "Ei der Ahnen")
	eq(eggs.call().size(), 1, "liegt am Heiligtum")
	ok(eggs.call()[0].data.female != life.list.values()[0].female, "passt zur Herde")
	ok(not works.use(id, "egg"), "nicht gleich noch eins")
	near(Omg.mod("miracles").power, 90.0, 2.0, "Kraft bezahlt")
	Omg.end_world()


func test_guards_soften_raids() -> void:
	_open()
	var had: float = works.guard.get(0, 0.0)     # die Jagdhütte schützt auch ein wenig
	_put("watchtower", 1)
	_put("barracks", 2)
	simulate(24.0)
	near(works.guard[0] - had, 0.35, 0.02, "Schutz durch Turm und Kaserne")
	ok(town.people.jobs(0)[8] >= 4, "%d Wachen" % town.people.jobs(0)[8])
	Omg.end_world()


func test_people_have_wishes() -> void:
	_open({"people": 60, "rules": {}, "others": false})
	for id in build.list.keys():
		if build.list[id].kind in ["bakery", "sawmill"]:
			build.remove(id)
	town.people.add_stock(0, 1, 400.0)
	town.people.add_stock(0, 2, 300.0)
	var had: int = build.list.size()
	simulate(50.0)
	ok(works.has(0, "bakery", true) or works.has(0, "sawmill", true), "Sie bauen selbst, %d Gebäude mehr" % (build.list.size() - had))
	Omg.end_world()


func test_works_survive_saving() -> void:
	_open()
	var altar := _put("altar", 1)
	simulate(1.2)
	works.use(altar, "offer")
	simulate(2.0)
	var state := hash(works.save_state())
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.begin_world({"seed": 9, "people": 30})
	Omg.saves.restore(snap)
	eq(hash(works.save_state()), state, "gleicher Zustand")
	ok(works.wait(altar) > 100, "Wartezeit bleibt")
	simulate(1.2)
	Omg.end_world()
