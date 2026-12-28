extends OmgTest
## Künstliches Leben: Vererbung, Bedürfnisse, Lernen, Nachahmung, Verhalten in der Welt.


func test_wild_genome_is_valid() -> void:
	var r := OmgRng.new(1)
	for i in 40:
		if not OmgGenome.wild(r).valid():
			ok(false, "wildes Erbgut ungültig")
			return
	ok(true, "")
	var g := OmgGenome.wild(r)
	g.value[0][0] = 99.0
	ok(OmgGenome.unpack(g.pack()) == null, "fremdes Erbgut außerhalb der Grenzen wird abgelehnt")


func test_recessive_trait_returns_in_grandchildren() -> void:
	var r := OmgRng.new(5)
	var i := OmgGenome.order.find("coat_l")
	var dark := OmgGenome.wild(r)
	var pale := OmgGenome.wild(r)
	for s in 2:
		dark.value[s][i] = 0.08
		dark.force[s][i] = 0.95
		pale.value[s][i] = 0.7
		pale.force[s][i] = 0.05
	var kids: Array = []
	for k in 40:
		kids.append(OmgGenome.child(dark, pale, r, 0.0))
	ok(kids.all(func(k: OmgGenome) -> bool: return k.get_("coat_l") < 0.12), "alle Kinder sind dunkel")
	near(kids[0].hidden("coat_l"), 0.7, 0.01, "helle Anlage bleibt verdeckt")
	var light := 0
	for k in 400:
		if OmgGenome.child(kids[k % 40], kids[(k * 7 + 1) % 40], r, 0.0).get_("coat_l") > 0.5:
			light += 1
	near(light / 400.0, 0.25, 0.07, "ein Viertel der Enkel ist hell")


func test_children_resemble_parents_and_inbreeding_narrows() -> void:
	var r := OmgRng.new(9)
	var a := OmgGenome.wild(r)
	var b := OmgGenome.wild(r)
	var start := (a.diversity() + b.diversity()) / 2
	for gen in 12:
		var x := OmgGenome.child(a, b, r, 0.0)
		var y := OmgGenome.child(a, b, r, 0.0)
		a = x
		b = y
	ok(a.diversity() < start * 0.75, "Inzucht senkt die Vielfalt: %.2f -> %.2f" % [start, a.diversity()])


func _mind(seed_value := 3) -> OmgMind:
	return OmgMind.new(OmgGenome.wild(OmgRng.new(seed_value)), seed_value)


func _choices(kinds: Array) -> Array:
	return kinds.map(func(k: Array) -> Dictionary: return {"act": k[0], "kind": k[1], "pos": Vector3.ZERO, "dist": 5.0, "ref": 0})


func _rate(m: OmgMind, act: String, options: Array) -> float:
	var n := 0
	for i in 200:
		m.recent.clear()
		if m.decide(options.map(func(o: Dictionary) -> Dictionary: return o.duplicate())).act == act:
			n += 1
	return n / 200.0


func test_hunger_drives_eating() -> void:
	var m := _mind()
	var o := _choices([["eat_bush", "bush"], ["rest", "self"], ["explore", "place"]])
	m.need.hunger = 0.05
	var full := _rate(m, "eat_bush", o)
	m.need.hunger = 0.95
	var empty := _rate(m, "eat_bush", o)
	ok(empty > 0.9 and full < 0.5, "satt %.2f, hungrig %.2f" % [full, empty])


func test_punishment_and_praise_change_behaviour() -> void:
	var o := _choices([["eat_person", "person"], ["eat_bush", "bush"], ["greet", "person"]])
	var bad := _mind(4)
	var good := _mind(4)
	bad.need.hunger = 0.8
	good.need.hunger = 0.8
	for i in 6:
		for m in [bad, good]:
			m.began("eat_person", "person")
			m.clock += 1.0
		good.reward(-0.9, Vector3.ZERO)
		bad.reward(0.9, Vector3.ZERO)
		good.clock += 60.0
		bad.clock += 60.0
	good.mood.fear = 0.0
	good.mood.anger = 0.0
	var a := _rate(bad, "eat_person", o)
	var b := _rate(good, "eat_person", o)
	ok(b < 0.02 and a > 0.5, "gelobt %.2f, bestraft %.2f" % [a, b])


func test_reward_credits_the_latest_act() -> void:
	var m := _mind(6)
	m.began("dance", "square")
	m.clock += 60.0
	m.began("greet", "person")
	m.clock += 1.0
	m.reward(0.8, Vector3.ZERO)
	ok(m.value("greet", "person") > 0.1, "jüngste Tat gelobt")
	ok(m.value("dance", "square") < 0.02, "alte Tat unberührt")


func test_imitation_needs_bond() -> void:
	var a := _mind(8)
	var b := _mind(8)
	a.mood.bond = 0.0
	b.mood.bond = 1.0
	a.watch("bring_wood")
	b.watch("bring_wood")
	ok(b.seen.bring_wood > a.seen.bring_wood * 2.0, "vertraute Kreaturen ahmen stärker nach")


func test_reasons_explain_the_choice() -> void:
	var m := _mind(2)
	m.need.hunger = 0.9
	var o := m.decide(_choices([["eat_bush", "bush"]]))
	var sum: float = OmgMind.acts[o.act].base
	for w in o.why:
		sum += w[1]
	near(sum, o.total, 0.05, "genannte Gründe ergeben die Entscheidung")


func test_creature_lives_in_the_world() -> void:
	Omg.begin_world({"seed": 7, "people": 120, "hour": 8.0})
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.values()[0]
	var acts := {}
	life.did.connect(func(_c: OmgCreature, a: String) -> void: acts[a] = int(acts.get(a, 0)) + 1)
	var t := Time.get_ticks_usec()
	for i in 7200:
		Omg.sim_step()
		if i % 600 == 0:
			await get_tree().physics_frame
	var ms := (Time.get_ticks_usec() - t) / 7200000.0
	note("12 Minuten, %.2f ms je Schritt: %s" % [ms, acts])
	note("Zustand: %s, Gesinnung %.2f, Größe %.2f" % [c.mind.need.keys().map(func(k: String) -> String: return "%s %.2f" % [k, c.mind.need[k]]), c.mind.moral, c.size()])
	ok(acts.size() >= 6, "abwechslungsreiches Verhalten: %d Arten" % acts.size())
	ok(c.mind.need.hunger < 0.9 and c.mind.need.thirst < 0.9, "versorgt sich selbst")
	ok(c.health > 0.6, "bleibt gesund: %.2f" % c.health)
	var snap: Dictionary = Omg.saves.snapshot()
	var before := [c.name, c.mind.learned.size(), c.genome.get_("size"), c.pos]
	Omg.sim_step()
	Omg.saves.restore(snap)
	var d: OmgCreature = life.list.values()[0]
	eq([d.name, d.mind.learned.size(), d.genome.get_("size"), d.pos], before, "Kreatur nach dem Laden gleich")
	Omg.end_world()


func test_egg_needs_warmth_and_hatches() -> void:
	Omg.begin_world({"seed": 9, "people": 60, "hour": 10.0, "rival": false})
	var life := Omg.mod("life")
	var n: int = life.list.size()
	var t: OmgThing = life.lay(OmgGenome.wild(OmgRng.new(3)), Omg.mod("terrain").place("crater"), {"female": true})
	simulate(30.0)
	ok(is_instance_valid(t) and t.data.warm < 0.01, "in der Kälte tut sich nichts")
	t.global_position = Omg.mod("terrain").place("nest") + Vector3.UP
	Omg.mod("things")._send("settled", t, t.global_position, 0.0)      # hier rechnet keine Physik, die das meldet
	simulate(40.0)
	ok(is_instance_valid(t) and t.data.warm > 0.3, "im Nest wird es warm: %.2f" % (t.data.warm if is_instance_valid(t) else 1.0))
	simulate(65.0)
	eq(life.list.size(), n + 1, "geschlüpft")
	Omg.end_world()


func test_pair_courts_and_lays() -> void:
	Omg.begin_world({"seed": 9, "people": 60, "hour": 10.0, "rival": false})
	var life := Omg.mod("life")
	var mid: Vector3 = Omg.mod("terrain").place("village")
	var rng := OmgRng.new(8)
	var a: OmgCreature = life.create(OmgGenome.wild(rng), mid + Vector3(-30, 0, 20), {"female": true, "age": 2.0})
	var b: OmgCreature = life.create(OmgGenome.wild(rng), mid + Vector3(-34, 0, 24), {"female": false, "age": 2.0})
	ok(life.kin.match_(a) != null, "sie finden sich")
	a.goal = {"ref": b.id}
	var eggs := []
	Omg.events.on("egg_laid", func(e: Dictionary) -> void: eggs.append(e))
	for i in 3:
		life.kin.court(a)
	eq(eggs.size(), 1, "nach drei Malen liegt ein Ei")
	ok(eggs.size() > 0 and eggs[0].mother == a.id and eggs[0].father > 0, "mit Mutter und Vater")
	life.kin.court(a)
	eq(eggs.size(), 1, "danach ist erst einmal Ruhe")
	Omg.end_world()


func test_creature_comes_when_called() -> void:
	Omg.begin_world({"seed": 9, "people": 60, "hour": 10.0, "rival": false})
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.values()[0]
	var at: Vector3 = c.pos + Vector3(26, 0, 0)
	ok(life.summon(at), "Ruf gehört")
	eq(c.act, "come", "es macht sich auf den Weg")
	simulate(14.0)
	ok(c.pos.distance_to(at) < 12.0 or c.act != "come", "es kommt an, Abstand %.1f" % c.pos.distance_to(at))
	Omg.end_world()


## Ein ausgewachsenes Tier ist so groß wie ein Haus und muss sich trotzdem versorgen, ohne in Häusern zu stehen.
func test_grown_creature_fits_the_world() -> void:
	Omg.begin_world({"seed": int(Omg.args.get("seed", "11")), "people": 120, "hour": 8.0})
	var life := Omg.mod("life")
	var build := Omg.mod("structures")
	var c: OmgCreature = life.list.values()[0]
	c.age = 40.0
	var tall := 3.1 * c.size()
	ok(tall > 9.0, "haushoch: %.1f m" % tall)
	var acts := {}
	life.did.connect(func(_c: OmgCreature, a: String) -> void: acts[a] = int(acts.get(a, 0)) + 1)
	var deep := 0
	var kinds := {}
	var moved := 0
	var far := 0.0
	for i in 6000:
		var from := c.pos
		Omg.sim_step()
		if c.phase in ["go", "carry"]:
			moved += 1
			far += from.distance_to(c.pos)
			for id in build.near(c.pos, 0.0):
				var b: Object = build.list[id]
				if b.top > 1.0 and not b.kind in life.OPEN and not (c.goal.kind == "house" and c.goal.ref == id) and Vector2(b.at.origin.x - c.pos.x, b.at.origin.z - c.pos.z).length() < b.radius * 0.6:
					deep += 1
					kinds[b.kind + "/" + c.act] = int(kinds.get(b.kind + "/" + c.act, 0)) + 1
					break
		if i % 600 == 0:
			await get_tree().physics_frame
	note("Größe %.1f, 10 Minuten, %.1f m/s unterwegs, %.1f %% der Wege in Häusern: %s" % [c.size(), far / maxf(moved, 1) * Omg.SIM_HZ, 100.0 * deep / maxf(moved, 1), acts])
	ok(deep < moved * 0.02, "läuft nicht durch Häuser: %d von %d Takten, %s" % [deep, moved, kinds])
	ok(acts.size() >= 5, "findet Ziele: %d Arten" % acts.size())
	ok(c.mind.need.hunger < 0.9 and c.mind.need.thirst < 0.9, "versorgt sich: Hunger %.2f, Durst %.2f" % [c.mind.need.hunger, c.mind.need.thirst])
	eq(c.shell.get_child_count(), 2, "Rumpf und Kopf sind greifbar")
	near(c.shape.radius, 0.76 * c.size(), 0.1 * c.size(), "Hülle wächst mit")
	Omg.end_world()


## Aufträge sind Wünsche: Ein satter Freund hilft, ein hungriger Fremder nicht.
func test_orders_are_weighed_not_obeyed() -> void:
	Omg.begin_world({"seed": 9, "people": 60, "hour": 10.0, "rival": false})
	var life := Omg.mod("life")
	var flora := Omg.mod("flora")
	var c: OmgCreature = life.list.values()[0]
	var got := []
	Omg.events.on("order_done", func(e: Dictionary) -> void: got.append(e.kind))
	var say := []
	Omg.events.on("order_refused", func(e: Dictionary) -> void: say.append(e.why))
	var rocks: PackedInt32Array = flora.around(c.pos, 130.0, "stone")
	ok(rocks.size() > 0, "Steine in der Nähe: %d" % rocks.size())
	c.mind.mood.bond = 1.0
	for n in c.mind.need:
		c.mind.need[n] = 0.05
	var stone: float = Omg.mod("settlement").people.stock(0)[2]
	ok(Omg.actions.request("order", {"creature": c.id, "kind": "stone", "ref": -1, "at": flora.pos[rocks[0]], "again": false}), "Auftrag angenommen")
	for i in 20:
		if got.size() > 0:
			break
		simulate(6.0)
	eq(got, ["stone"], "der Freund bringt Stein")
	ok(c.mind.value("bring_stone", "tree") > 0.0, "und lernt, dass es sich lohnt")
	ok(Omg.mod("settlement").people.stock(0)[2] > stone - 3.0, "er liegt im Lager")
	ok(c.orders.is_empty(), "erledigt ist erledigt")
	c.mind.mood.bond = 0.0
	c.mind.mood.anger = 1.0
	c.mind.need.hunger = 0.98
	var strong: float = life.orders.pull(c, "patrol", "place")
	ok(strong < 0.1, "zornig und fremd: kaum Zug, %.2f" % strong)
	Omg.actions.request("order", {"creature": c.id, "kind": "field", "ref": 0, "at": Omg.mod("settlement").fields[0].at, "again": false})
	for i in 14:
		c.mind.need.hunger = 0.98
		c.mind.mood.anger = 1.0
		simulate(5.0)
		if say.size() > 0 or got.size() > 1:
			break
	ok(say.size() > 0 and got.size() == 1, "es erklärt, warum nicht: %s" % str(say))
	Omg.end_world()


## Trockene, ebene Wiese ohne Bauten im weiten Umkreis.
func _meadow() -> Vector3:
	var g := Omg.mod("terrain")
	var build := Omg.mod("structures")
	for i in 400:
		var at: Vector3 = g.on(cos(i * 2.4) * (60.0 + i), sin(i * 2.4) * (60.0 + i))
		if at.y > 3.0 and build.near(at, 40.0).is_empty() and range(16).all(func(k: int) -> bool:
				var q: Vector3 = at + Vector3((12.0 + k % 2 * 14.0), 0, 0).rotated(Vector3.UP, k * TAU / 16.0)
				return not g.is_wet(q.x, q.z) and absf(g.height(q.x, q.z) - at.y) < 5.0):
			return at
	return g.place("clearing")


func test_finds_a_way_around_houses() -> void:
	Omg.begin_world({"seed": 9, "people": 20, "hour": 10.0, "rival": false})
	var life := Omg.mod("life")
	var build := Omg.mod("structures")
	var c: OmgCreature = life.list.values()[0]
	var at := _meadow()
	# Eine Sackgasse aus Häusern ohne Lücke: geradeaus geht es nicht weiter.
	for o in [Vector3(-14, 0, 0), Vector3(-8.5, 0, 0), Vector3(-3, 0, 0), Vector3(2.5, 0, 0), Vector3(8, 0, 0), Vector3(13.5, 0, 0), Vector3(-16, 0, 6), Vector3(15, 0, 6)]:
		build.raise("house", Omg.mod("terrain").on(at.x + o.x, at.z + o.z), 0.0, {"style": "stone", "town": 0})
	c.pos = Omg.mod("terrain").on(at.x, at.z + 14.0)
	var goal: Vector3 = Omg.mod("terrain").on(at.x, at.z - 16.0)
	life._begin(c, {"act": "patrol", "kind": "place", "pos": goal, "ref": 0, "dist": 30.0})
	var turned := false
	for i in 60:
		simulate(1.0)
		turned = turned or not c.way.is_empty()
		if c.phase != "go":
			break
	ok(turned, "erkennt die Sackgasse")
	c.goal = {"act": "patrol", "kind": "place", "pos": goal + Vector3(60, 0, 0), "ref": 0}
	var t0 := Time.get_ticks_usec()
	life._detour(c, c.size())
	note("Umweg gesucht in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	ok(c.pos.distance_to(goal) < 8.0, "und kommt außen herum an: noch %.1f m" % c.pos.distance_to(goal))
	Omg.end_world()


## Ein Ziel, zu dem kein Weg führt, gibt es auf. Vorher lief es im Kreis, bis es verhungerte.
func test_gives_up_on_places_it_cannot_reach() -> void:
	Omg.begin_world({"seed": 9, "people": 20, "hour": 10.0, "rival": false})
	var life := Omg.mod("life")
	var build := Omg.mod("structures")
	var c: OmgCreature = life.list.values()[0]
	var at := Omg.mod("terrain").place("clearing") as Vector3
	for i in 10:
		var a := TAU * i / 10.0
		build.raise("house", Omg.mod("terrain").on(at.x + cos(a) * 15.0, at.z + sin(a) * 15.0), -a, {"style": "stone", "town": 0})
	c.pos = Omg.mod("terrain").on(at.x, at.z + 40.0)
	life._begin(c, {"act": "patrol", "kind": "place", "pos": at, "ref": 0, "dist": 40.0})
	var took := 0
	while took < 150 and c.act == "patrol" and c.phase == "go":
		simulate(1.0)
		took += 1
	ok(took < 150, "es sucht nicht endlos: nach %d s vorbei" % took)
	Omg.end_world()


func test_body_follows_how_it_is_kept() -> void:
	Omg.begin_world({"seed": 9, "people": 20, "hour": 10.0, "rival": false})
	var life := Omg.mod("life")
	var things := Omg.mod("things")
	var c: OmgCreature = life.list.values()[0]
	var told := []
	Omg.events.on("creature_body", func(e: Dictionary) -> void: told.append(e.what))
	eq(OmgPhysique.word(c), "fit", "am Anfang gesund")
	var pace := OmgPhysique.pace(c)
	var heft := c.heft()
	# Satt und trotzdem immer weiter gefüttert.
	for i in 12:
		c.mind.need.hunger = 0.05
		c.act = "eat_gift"
		c.goal = {"act": "eat_gift", "kind": "gift", "pos": c.pos, "ref": _treat(c, things)}
		life._effect(c, c.size())
	ok(c.fat > OmgPhysique.ROUND, "gemästet wird es rund: %.2f" % c.fat)
	ok(OmgPhysique.pace(c) < pace * 0.92, "und langsamer")
	ok(OmgPhysique.chill(c) < 0.8, "aber es friert kaum")
	var round_ := c.fat
	var snap: Dictionary = Omg.saves.snapshot()
	c.fat = 0.0
	Omg.saves.restore(snap)
	c = life.list.values()[0]
	near(c.fat, round_, 0.001, "der Spielstand kennt den Bauch")
	for d: Dictionary in snap.modules.life.data.list:
		d.erase("fat")
	Omg.saves.restore(snap)
	c = life.list.values()[0]
	eq(c.fat, 0.0, "ein älterer Spielstand lädt mit gesundem Körper")
	c.fat = 0.6
	# Leerer Bauch über zwei Tage, das Tier liegt fest, damit es sich nichts sucht.
	for i in 960:
		c.mind.need.hunger = 0.97
		OmgPhysique.tick(c, 1.0)
	ok(c.fat < OmgPhysique.LEAN, "ohne Futter wird es dürr: %.2f" % c.fat)
	ok(c.heft() < heft * 0.9, "und schwächer")
	for i in 960:
		c.mind.need.hunger = 0.1
		OmgPhysique.tick(c, 1.0)
	near(c.fat, 0.0, 0.05, "mit Futter erholt es sich")
	for i in 16:
		life._body(c, OmgPhysique.train(c, ["bring_wood", "bring_stone", "play", "train"][i % 4]))
	ok(c.might > OmgPhysique.STRONG, "vom Schleppen bekommt es Muskeln: %.2f" % c.might)
	ok(c.heft() > heft * 1.12, "und packt mehr")
	ok("fat" in told and "strong" in told, "und der Gott erfährt davon: %s" % str(told))
	Omg.end_world()


func _treat(c: OmgCreature, things: Object) -> int:
	var flora := Omg.mod("flora")
	var bush: PackedInt32Array = flora.around(c.pos, 400.0, "food")
	var t: OmgThing = flora.uproot(bush[0])
	t.held = false
	return t.id


func test_every_order_finds_a_target() -> void:
	Omg.begin_world({"seed": 9, "people": 60, "hour": 10.0, "rival": false})
	var life := Omg.mod("life")
	var town := Omg.mod("settlement")
	var build := Omg.mod("structures")
	var c: OmgCreature = life.list.values()[0]
	var home: int = town.towns[0].homes[0]
	build.ignite(home, 0.5)
	town._projects[home] = 10.0
	var at: Vector3 = town.towns[0].center
	var who: int = town.people.ids()[0]
	var bush: Vector3 = Omg.mod("flora").pos[Omg.mod("flora").around(at, 400.0, "food")[0]]
	var own: Dictionary = {}
	for k in ["training", "feeder", "arena", "beastbath", "beastschool", "spellyard"]:
		own[k] = build.raise(k, Omg.mod("terrain").on(at.x + 70.0 + own.size() * 30.0, at.z - 60.0), 0.0, {"style": "wood", "town": 0})
	var camp: int = Omg.mod("finds").list.values().filter(func(f: Dictionary) -> bool: return f.kind == "bandits")[0].id
	for k in OmgOrders.KINDS:
		var ref: int = own.beastschool if k.begins_with("lesson_") else own.spellyard if k.begins_with("learn_") else {"train": own.training, "feed": own.feeder, "show": own.arena, "cure": own.beastbath, "build": home, "douse": home, "smash": home, "tribute": town.towns[1].store, "greet": who, "heal": who, "scare": who, "attack": who, "devour": who, "chase": camp}.get(k, -1)
		c.mind.moral = -0.6 if k == "devour" else 0.0
		var a: Array = life.orders._aim(c, {"kind": k, "ref": ref, "at": town.towns[0].quarry if k == "stone" else (bush if k == "eat" else at)})
		ok(a.size() == 4 and OmgMind.acts.has(a[0]) and a[2].is_finite(), "%s: %s" % [k, str(a)])
		ok(Omg.loc.text("life.order." + k) != "life.order." + k and Omg.loc.text("life.act." + a[0]) != "life.act." + a[0], "%s hat Texte" % k)
	Omg.end_world()
