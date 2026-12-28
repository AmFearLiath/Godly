extends OmgTest
## Zwei Kreaturenarten: Wesen, Erbgut, Paarung, Spielstart, Speichern.

var _life: Object


func _begin(o: Dictionary = {}) -> void:
	Omg.begin_world({"id": "genesis", "seed": 5, "people": 40, "hour": 9.0, "story": false}.merged(o, true))
	_life = Omg.mod("life")


func test_genes_lean_by_species() -> void:
	var r := OmgRng.new(9)
	var sum := {"brumm": 0.0, "ringel": 0.0}
	for i in 200:
		for k in sum:
			var g := OmgGenome.wild(r, k)
			sum[k] += g.get_("curiosity") / 200.0
			if not g.valid():
				ok(false, "Wildform %s ungültig" % k)
	ok(sum.ringel > sum.brumm + 0.1, "Ringelschweif ist neugieriger: %.2f gegen %.2f" % [sum.ringel, sum.brumm])
	var g := OmgGenome.wild(r, "ringel")
	eq(OmgGenome.unpack(g.pack()).kind, "ringel", "die Art steht im Erbgut")
	var old := g.pack()
	old.erase("kind")
	eq(OmgGenome.unpack(old).kind, "brumm", "Erbgut ohne Art ist Brumm")
	old.kind = "drache"
	ok(OmgGenome.unpack(old) == null, "unbekannte Arten werden abgelehnt")
	eq(OmgGenome.wild(r, "drache").kind, "brumm", "unbekannter Wunsch wird Brumm")
	for k: String in OmgGenome.species:
		for n in OmgGenome.species[k].genes:
			ok(OmgGenome.order.has(n), "Gen %s bekannt" % n)
		for a in OmgGenome.species[k].likes:
			ok(OmgMind.acts.has(a), "Handlung %s bekannt" % a)
		ok(ResourceLoader.exists(OmgGenome.species[k].puppet), "Puppe von %s vorhanden" % k)


func test_chosen_kind_lives_in_the_world() -> void:
	_begin({"creature_kind": "ringel", "creature_name": "Flink"})
	var c: OmgCreature = _life.list.values()[0]
	eq(c.genome.kind, "ringel", "die gewählte Art")
	eq(c.name, "Flink", "mit ihrem Namen")
	simulate(40.0)
	ok(c.act != "" or c.phase != "", "es lebt: %s" % c.act)
	var why := 0
	for e in c.mind.last:
		why += int(e.why.any(func(w: Array) -> bool: return w[0] == "species"))
	ok(why > 0, "die Art redet bei Entscheidungen mit")
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	var was := var_to_bytes(_life.save_state())
	Omg.end_world()
	Omg.saves.restore(snap)
	eq(_life.list.values()[0].genome.kind, "ringel", "auch nach dem Laden")
	eq(var_to_bytes(_life.save_state()), was, "gleicher Zustand")
	near(_life.list.values()[0].bulk()[2][1], 0.8 * c.size(), 0.02, "Trefferfläche der Art")


func test_kinds_keep_to_themselves() -> void:
	_begin()
	var r := OmgRng.new(3)
	var at: Vector3 = Omg.mod("terrain").place("village") + Vector3(30, 0, 30)
	var she: OmgCreature = _life.create(OmgGenome.wild(r, "brumm"), at, {"female": true, "age": 3.0})
	var he: OmgCreature = _life.create(OmgGenome.wild(r, "ringel"), at + Vector3(6, 0, 0), {"female": false, "age": 3.0})
	var own: OmgCreature = _life.create(OmgGenome.wild(r, "ringel"), at + Vector3(0, 0, 6), {"female": true, "age": 3.0})
	ok(_life.breed(she.id, he.id) == null, "keine Mischlinge")
	eq(_life.kin.match_(he), own, "gewählt wird die eigene Art")
	eq(_life.breed(own.id, he.id).genome.kind, "ringel", "das Junge ist von derselben Art")


func test_ancestors_send_a_partner_first() -> void:
	_begin({"creature_kind": "ringel"})
	var c: OmgCreature = _life.list.values()[0]
	var at: Vector3 = Omg.mod("terrain").place("village") + Vector3(40, 0, 0)
	var kinds: Array = []
	for i in 2:
		ok(_life.call_egg(at), "Ei %d" % i)
		var egg: Object = Omg.mod("things").list.filter(func(t: Object) -> bool: return t.kind == "egg")[0]
		var d: Dictionary = egg.data
		kinds.append([d.genome.kind, d.female])
		Omg.mod("things").remove(egg)
		_life.create(OmgGenome.unpack(d.genome), at, {"female": d.female, "age": 3.0})
	eq(kinds[0], ["ringel", not c.female], "zuerst ein Partner")
	eq(kinds[1][0], "brumm", "danach die andere Art")


## Die Physik legt lose Dinge auf jedem Rechner ein wenig anders hin; Entscheidungen dürfen das nicht merken.
func test_choices_ignore_physics_noise() -> void:
	_begin({"creature_kind": "ringel"})
	var c: OmgCreature = _life.list.values()[0]
	var things: Object = Omg.mod("things")
	var flora: Object = Omg.mod("flora")
	var t: OmgThing = flora.uproot(flora.around(c.pos, 200.0, "wood")[0])
	t.global_position = c.pos + Vector3(8, 0, 0)
	things._send("settled", t, t.global_position, 0.0)
	eq(t.spot, t.global_position, "zur Ruhe gekommen: die Ruhelage ist vereinbart")
	c.made = maxf(c.made, t.mass / 800.0)    # groß genug für diesen Stamm
	c.act = ""
	c.pos = t.spot + Vector3(9, 0, 0)
	var state: int = c.mind.rng.state
	var a: Array = _life._options(c)
	c.mind.rng.state = state
	t.global_position += Vector3(0.05, 0.02, -0.04)
	var b: Array = _life._options(c)
	ok(a.any(func(o: Dictionary) -> bool: return int(o.ref) == t.id if o.ref is int else false), "der Baum steht zur Wahl")
	eq(var_to_bytes(a), var_to_bytes(b), "gleiche Auswahl trotz verschobenem Körper")
	Omg.mod("touch").take(1, t)
	ok(t.spot == Vector3.INF, "in der Hand hat es keine Ruhelage")
	things.remove(t)
