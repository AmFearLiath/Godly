extends OmgTest
## Das Wesen der Kreatur: Lieblinge, Ängste, Kränkung, Schätze, Freunde, Trauer, Erinnerung.


func after() -> void:
	if not Omg.world.is_empty():
		Omg.end_world()


func _world(more := {}) -> OmgCreature:
	Omg.begin_world({"seed": 9, "people": 40, "hour": 10.0, "rival": false}.merged(more, true))
	var c: OmgCreature = Omg.mod("life").list.values()[0]
	c.soul.dread = {}
	return c


func _second(c: OmgCreature, seed_ := 5) -> OmgCreature:
	var life := Omg.mod("life")
	var id: Variant = life.create(OmgGenome.wild(OmgRng.new(seed_), c.genome.kind), c.pos + Vector3(6, 0, 0), {"name": "Zwei"})
	var o: OmgCreature = id if id is OmgCreature else life.list.values()[-1]
	o.soul.dread = {}
	return o


## Wie oft es sich in derselben Lage wofür entscheidet.
func _habits(c: OmgCreature, options: Array, n := 400) -> Dictionary:
	var out := {}
	for i in n:
		c.mind.recent.clear()
		var o := options.duplicate(true)
		Omg.mod("life").soul.color(c, o)
		var act: String = c.mind.decide(o).act
		out[act] = out.get(act, 0.0) + 1.0 / n
	return out


func _apart(a: Dictionary, b: Dictionary) -> float:
	var sum := 0.0
	for k in a.merged(b):
		sum += absf(a.get(k, 0.0) - b.get(k, 0.0))
	return sum * 0.5


func test_two_of_a_kind_behave_differently_and_say_why() -> void:
	var c := _world()
	var options: Array = Omg.mod("life")._options(c)
	for o: Dictionary in options:
		o.erase("soul")
	# Gleiches Erbgut, gleiche Lage, nur ein anderes Wesen.
	var far := 0.0
	var noise := 0.0
	for i in 6:
		c.soul = OmgSoul.born(c, OmgRng.new(100 + i))
		c.soul.dread = {}
		var a := _habits(c, options)
		noise = maxf(noise, _apart(a, _habits(c, options)))
		c.soul = OmgSoul.born(c, OmgRng.new(200 + i))
		c.soul.dread = {}
		far += _apart(a, _habits(c, options)) / 6.0
	note("Abstand zweier Wesen %.2f, Zufall allein höchstens %.2f" % [far, noise])
	ok(far > noise * 1.5, "Artgenossen verhalten sich messbar verschieden: %.2f gegen %.2f" % [far, noise])
	c.soul.snack = "eat_bush"
	c.soul.yuck = "eat_fish"
	var two := [{"act": "eat_bush", "kind": "bush", "pos": c.pos, "dist": 5.0, "ref": 0}, {"act": "eat_fish", "kind": "water", "pos": c.pos, "dist": 5.0, "ref": 0}]
	c.mind.need.hunger = 0.7
	ok(_habits(c, two).get("eat_bush", 0.0) > 0.8, "die Lieblingsspeise gewinnt")
	ok(c.mind.last.any(func(e: Dictionary) -> bool: return e.why.any(func(w: Array) -> bool: return w[0] in ["fav", "yuck"])), "und der Grund ist nachzulesen")


func test_unfair_slap_makes_it_sulk_until_reconciled() -> void:
	var c := _world()
	var life := Omg.mod("life")
	c.mind.mood.bond = 0.8
	c.soul.ways.pride = 0.5
	c.mind.recent.append([Omg.tick, "bring_wood", "tree"])
	life.praise(c.id, -0.6)
	ok(c.soul.sulk > 30.0, "ein Klaps für eine gute Tat kränkt")
	eq(c.soul.past[-1].what, "sulk_unfair", "und bleibt in Erinnerung")
	eq(OmgSoul.thought(c)[0], "life.think.sulk_unfair", "der Gedanke nennt den Anlass")
	var why := []
	var hear := func(e: Dictionary) -> void: why.append(e.why)
	Omg.events.on("order_refused", hear)
	c.orders.append({"kind": "patrol", "ref": -1, "at": c.pos, "again": true, "wait": 0, "n": 0})
	c.soul.sulk = 90.0
	for k in c.mind.need:
		c.mind.need[k] = 0.2
	for i in 70:
		simulate(1.0)
		if not why.is_empty():
			break
	ok("sulk" in why, "die Weigerung nennt den Grund: %s" % str(why))
	c.soul.sulk = 60.0
	for i in 6:
		life.praise(c.id, 0.12)
	eq(c.soul.sulk, 0.0, "Kraulen versöhnt")
	eq(c.soul.past[-1].what, "peace", "auch das merkt es sich")


func test_collects_treasures_and_misses_stolen_ones() -> void:
	var c := _world()
	var life := Omg.mod("life")
	var flora := Omg.mod("flora")
	c.soul.collects = "bush"
	var best := -1
	for id in flora.around(c.pos, 300.0):
		if flora.kinds[flora.kind[id]] == "bush" and (best < 0 or flora.pos[id].distance_to(c.pos) < flora.pos[best].distance_to(c.pos)):
			best = id
	if not ok(best >= 0, "es gibt einen Busch in der Nähe"):
		return
	c.pos = flora.pos[best] + Vector3(3, 0, 0)
	life._begin(c, {"act": "treasure", "kind": "tree", "pos": flora.pos[best], "ref": best, "dist": 3.0})
	for i in 90:
		simulate(1.0)
		if c.soul.hoard.size() > 0:
			break
	eq(c.soul.hoard.size(), 1, "der Schatz liegt am eigenen Platz")
	ok("collects" in c.soul.known, "und der Gott weiß nun, was es sammelt")
	if c.soul.hoard.is_empty():
		return
	var id: int = c.soul.hoard[0]
	ok(Omg.mod("things").by_id(id).global_position.distance_to(c.soul.den) < 9.0, "nahe am Schatzplatz: %.1f m, Tier %.1f m, Größe %.1f" % [Omg.mod("things").by_id(id).global_position.distance_to(c.soul.den), c.pos.distance_to(c.soul.den), c.size()])
	var snap: Dictionary = Omg.saves.snapshot()
	Omg.saves.restore(snap)
	c = life.list.values()[0]
	ok(id in c.soul.hoard and Omg.mod("things").by_id(id) != null, "der Spielstand kennt den Schatz")
	var o := _second(c)
	o.pos = Omg.mod("things").by_id(id).global_position + Vector3(2, 0, 0)
	o.goal = {"act": "treasure", "kind": "toy", "pos": o.pos, "ref": id}
	o.act = "treasure"
	ok(life.soul.act(o), "ein freches Tier nimmt ihn mit")
	eq(c.soul.hoard.size(), 0, "beim Besitzer fehlt er")
	eq(c.soul.why, "stolen", "und der schmollt")
	ok(OmgSoul.feeling(c, "c", o.id) < 0.0, "und trägt es dem Dieb nach")


func test_fear_shows_and_fades_with_company() -> void:
	var c := _world()
	var life := Omg.mod("life")
	c.soul.dread = {"storm": 0.8}
	Omg.mod("sky").storm = 1.0
	life.soul.tick(c)
	eq(c.soul.scared, "storm", "Gewitter macht ihm Angst")
	ok("dread_storm" in c.soul.known, "das sieht der Gott")
	var acts: Array = life._options(c).map(func(o: Dictionary) -> String: return o.act)
	ok("cower" in acts, "es will sich verstecken")
	for i in 20:
		c.soul.scared = "storm" if c.soul.dread.has("storm") else ""
		life.praise(c.id, 0.4)
	ok(not c.soul.dread.has("storm"), "mit einer Hand dabei verliert es die Angst")
	ok(c.soul.past.any(func(e: Dictionary) -> bool: return e.what == "brave_storm"), "und erinnert sich daran")
	life.soul.frighten(c, "fire", 0.5)
	ok(c.soul.dread.get("fire", 0.0) > 0.2, "ein Einschlag daneben schafft eine neue")


func test_jealousy_friends_and_grief() -> void:
	var c := _world()
	var life := Omg.mod("life")
	var o := _second(c)
	c.soul.ways.jealous = 0.9
	o.pos = c.pos + Vector3(8, 0, 0)
	for i in 12:
		life.praise(o.id, 0.3)
	eq(c.soul.why, "jealous", "wer zusieht, wie ein anderer gekrault wird, schmollt")
	var town := Omg.mod("settlement")
	var who: int = town.people.ids()[3]
	for i in 6:
		life.soul.like(c, "p", who, 0.2)
	eq(OmgSoul.best_friend(c, "p"), who, "ein Bewohner wird zum Freund")
	var name_: String = town.full_name(who)
	life.soul.lost(who)
	eq(c.soul.grief.get("name", ""), name_, "stirbt er, trauert das Tier")
	ok("mourn" in life._options(c).map(func(e: Dictionary) -> String: return e.act), "und geht dorthin")
	for i in 40:
		life.soul.like(c, "p", 1000 + i, 0.3)
	ok(c.soul.friends.size() <= OmgSoul.FRIENDS, "die Liste bleibt kurz")


func test_old_saves_get_a_stable_soul_and_children_inherit() -> void:
	var c := _world()
	var life := Omg.mod("life")
	var snap: Dictionary = Omg.saves.snapshot()
	for d: Dictionary in snap.modules.life.data.list:
		d.erase("soul")
	Omg.saves.restore(snap)
	c = life.list.values()[0]
	var first: Dictionary = c.soul.duplicate(true)
	ok(first.has("snack") and first.ways.size() == OmgSoul.WAYS.size(), "ein alter Spielstand bekommt ein Wesen")
	Omg.saves.restore(snap)
	eq(var_to_str(life.list.values()[0].soul), var_to_str(first), "und zwar immer dasselbe")
	c = life.list.values()[0]
	var parent := {"snack": "feed", "yuck": "hunt", "fun": "bathe", "collects": "pebble", "hour": 7.0, "dread": {"sheep": 0.9}}
	var same := 0
	for i in 200:
		var s := OmgSoul.born(c, OmgRng.new(i), [parent, parent])
		same += int(s.snack == "feed") + int(s.fun == "bathe") + int(s.collects == "pebble")
	var plain := 0
	for i in 200:
		var s := OmgSoul.born(c, OmgRng.new(i))
		plain += int(s.snack == "feed") + int(s.fun == "bathe") + int(s.collects == "pebble")
	ok(same > plain * 1.4, "Kinder schlagen nach den Eltern: %d gegen %d" % [same, plain])


func test_every_thought_and_trait_has_words() -> void:
	var c := _world()
	var miss := []
	var need := func(k: String) -> void:
		if not Omg.loc.has(k):
			miss.append(k)
	for a: String in OmgMind.acts:
		need.call("life.act." + a)
		if a != "treasure":
			need.call("life.think." + a)
	for w in OmgSoul.SNACKS:
		need.call("life.trait.snack." + w)
		need.call("life.trait.yuck." + w)
		ok(OmgMind.acts.has(w), "Speise %s gibt es" % w)
	for w in OmgSoul.FUNS:
		need.call("life.trait.fun." + w)
		ok(OmgMind.acts.has(w), "Beschäftigung %s gibt es" % w)
	for w: String in OmgSoul.TREASURES:
		need.call("life.trait.collects." + w)
		need.call("life.think.treasure_" + w)
		for k: String in OmgSoul.TREASURES[w]:
			ok(k in Omg.mod("flora").kinds, "Fundstück %s gibt es" % k)
	for w in OmgSoul.FEARS:
		for k in ["life.trait.dread_", "life.think.fear_", "life.past.brave_"]:
			need.call(k + w)
	for w in OmgSoul.WAYS:
		need.call("life.trait." + w)
	ok(miss.is_empty(), "alle Sätze vorhanden: %s" % str(miss))
	ok(c != null, "")


## Eine halbe Stunde Leben mit vier Tieren: Neues kommt vor, verdrängt aber nichts Lebenswichtiges.
func test_a_day_with_four_creatures() -> void:
	var c := _world({"people": 60})
	for i in 3:
		_second(c, 20 + i)
	var acts := {}
	var hear := func(e: Dictionary) -> void: acts[e.act] = acts.get(e.act, 0) + 1
	Omg.events.on("creature_act", hear)
	var t0 := Time.get_ticks_msec()
	simulate(600.0)
	note("600 s in %.1f s: %s" % [(Time.get_ticks_msec() - t0) / 1000.0, str(acts)])
	var fresh := 0
	var all := 0
	for a: String in acts:
		all += acts[a]
		if a in ["treasure", "admire", "stash", "eat_stash", "tease", "mimic", "view", "bathe", "romp", "growl", "mourn", "sulk", "cower"]:
			fresh += acts[a]
	ok(fresh >= 5, "das Wesen zeigt sich: %d von %d Taten" % [fresh, all])
	ok(fresh < all * 0.6, "bestimmt aber nicht alles")
	for o: OmgCreature in Omg.mod("life").list.values():
		ok(o.health > 0.5 and o.mind.need.hunger < 0.98, "%s kommt zurecht: Hunger %.2f" % [o.name, o.mind.need.hunger])
		note("%s kennt man jetzt: %s, Erinnerungen %s" % [o.name, str(o.soul.known), str(o.soul.past.map(func(e: Dictionary) -> String: return e.what))])
