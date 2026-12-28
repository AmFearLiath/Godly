extends OmgTest
## Lebenslauf und Familie der Kreatur: Alter, Erschöpfung, Abschied, Nachfolge, Fürsorge, Partnerwahl, Generationen.

var life: OmgModule
var heard: Dictionary = {}


func after() -> void:
	if not Omg.world.is_empty():
		Omg.end_world()


func _open(more := {}) -> OmgCreature:
	Omg.begin_world({"seed": 9, "people": 24, "hour": 9.0, "others": false, "rival": false, "tales": false, "finds": false}.merged(more, true))
	life = Omg.mod("life")
	for e: String in ["creature_stage", "creature_paired", "creature_spent", "creature_recovered", "creature_farewell", "creature_died", "generation", "order_refused"]:
		if not heard.has(e):
			Omg.events.on(e, func(d: Dictionary) -> void: heard[e].append(d.duplicate()))
		heard[e] = []
	var c: OmgCreature = life.own()
	c.soul.dread = {}
	return c


func _new(near_: OmgCreature, girl: bool, o := {}) -> OmgCreature:
	var c: OmgCreature = life.create(OmgGenome.wild(OmgRng.new(life.list.size() * 31 + 7), near_.genome.kind), near_.pos + Vector3(7 + life.list.size() * 3, 0, 0), {"female": girl, "age": 3.0}.merged(o, true))
	c.soul.dread = {}
	return c


func _fed() -> void:
	for c: OmgCreature in life.list.values():
		for n in c.mind.need:
			c.mind.need[n] = minf(c.mind.need[n], 0.3)


func test_ages_through_all_stages_and_grows_slow_but_wise() -> void:
	var c := _open()
	c.genome.value[0][OmgGenome.order.find("longevity")] = 1.0
	c.genome.value[1][OmgGenome.order.find("longevity")] = 1.0
	eq(OmgKin.span(c), 40.0, "fünf Jahre zu acht Tagen")
	c.stage = ""
	for e: Array in [[0.2, 0.2, "cub"], [0.7, 0.7, "young"], [1.2, 1.2, "prime"], [28.0, 28.0, "elder"]]:
		c.age = e[0]
		c.lived = e[1]
		simulate(1.0)
		eq(c.stage, e[2], "mit %.1f Tagen" % e[1])
	eq(heard.creature_stage.map(func(d: Dictionary) -> String: return d.stage), ["young", "prime", "elder"], "der erste Abschnitt gilt still, jeder weitere wird gemeldet")
	ok(c.soul.past.any(func(p: Dictionary) -> bool: return p.what == "elder"), "und erinnert")
	c.lived = 8.0
	var quick := OmgPhysique.pace(c)
	var trust: float = life.orders.pull(c, "patrol", "place")
	c.lived = 39.9
	ok(OmgPhysique.pace(c) < quick * 0.9 and OmgPhysique.pace(c) > quick * 0.75, "ein altes Tier geht langsamer, aber es geht")
	ok(life.orders.pull(c, "patrol", "place") > trust + 0.05, "und versteht seinen Gott besser")


func test_immortal_by_default() -> void:
	var c := _open()
	eq(OmgKin.rule(), OmgKin.ETERNAL, "ohne Angabe ist es unsterblich")
	c.lived = OmgKin.span(c) * 4.0
	life.hurt(c.pos, 5.0, 3.0)
	simulate(20.0)
	ok(life.list.has(c.id) and c.spent == 0.0 and c.ends < 0.0, "weder Alter noch Wunden nehmen es dem Gott")
	ok(c.health >= 0.1, "die Wunde bleibt")
	eq(heard.creature_spent.size() + heard.creature_died.size(), 0, "nichts davon wird gemeldet")


func test_deadly_wounds_cost_days_at_home() -> void:
	var c := _open({"rules": {"mortality": 1, "self_build": false}})
	var works := Omg.mod("works")
	var den: int = works.place("den", Omg.mod("settlement").towns[0])
	if not ok(den > 0, "das Heim findet Platz"):
		return
	var at: Vector3 = Omg.mod("structures").list[den].at.origin
	c.pos = Omg.mod("terrain").on(at.x + 30.0, at.z + 22.0)
	life.orders.give(c, "patrol", 0, c.pos, true)
	life.hurt(c.pos, 5.0, 0.3)
	eq(c.spent, 0.0, "eine Schramme wirft es nicht um")
	life.hurt(c.pos, 5.0, 2.0)
	eq(c.spent, OmgKin.SPENT, "eine tödliche Wunde schon")
	eq(heard.creature_spent.size(), 1, "das wird gemeldet")
	ok(c.orders.is_empty() and not life.orders.give(c, "patrol", 0, c.pos, true), "Aufträge lehnt es ab")
	eq(heard.order_refused[-1].why, "spent", "und nennt den Grund")
	simulate(4.0)
	eq(c.act, "recover", "erst liegt es da")
	ok(life.alerts().any(func(a: Dictionary) -> bool: return a.text == "alerts.spent"), "ein Hinweis zeigt, wo")
	for i in 60:
		simulate(2.0)
		if life.kin.shelter(c) > 0 and c.act == "recover":
			break
	ok(life.kin.shelter(c) > 0, "dann humpelt es nach Hause: noch %.0f m" % c.pos.distance_to(at))
	var was := c.spent
	simulate(24.0)
	near((was - c.spent) * life.DAY / 24.0, 1.5, 0.1, "im Heim erholt es sich anderthalbmal so schnell")
	was = c.spent
	life.praise(c.id, 0.5)
	ok(c.spent < was, "Kraulen hilft")
	c.mind.need.hunger = 0.9
	simulate(1.0)
	ok(c.mind.need.hunger <= 0.56, "hungern lässt man es nicht")
	c.spent = 0.003
	simulate(4.0)
	eq(c.spent, 0.0, "irgendwann steht es wieder")
	ok(c.health >= 0.6 and heard.creature_recovered.size() == 1, "gesund genug für neuen Unsinn")
	ok(life.list.has(c.id) and life.orders.give(c, "patrol", 0, c.pos, true), "und nimmt Aufträge an")


func test_old_age_brings_farewell_grief_and_an_heir() -> void:
	var c := _open({"rules": {"mortality": 2}})
	c.female = true
	life.book[c.id].female = true
	var he := _new(c, false)
	c.mate = he.id
	he.mate = c.id
	life.soul.like(he, "c", c.id, 0.8)
	var kid := _new(c, true, {"mother": c.id, "father": he.id, "age": 1.5})
	var last := _new(c, false, {"mother": c.id, "father": he.id, "age": 0.3})
	eq(life.own(), c, "am Anfang gehört dem Gott das erste Tier")
	c.lived = OmgKin.span(c) * 3.0
	simulate(2.0)
	ok(c.ends > 0.9 and life.list.has(c.id), "auch ein uraltes Tier bekommt einen Tag zum Abschied")
	eq(heard.creature_farewell.size(), 1, "der wird angekündigt")
	var set_ := {}
	for i in 8:
		_fed()
		for o: Dictionary in life._options(he):
			set_[o.act] = true
		simulate(4.0)
		set_["now_" + c.act] = true
	ok(set_.has("vigil"), "wer es mag, will bei ihm wachen")
	ok(set_.has("now_farewell"), "es selbst sucht seinen Lieblingsplatz auf")
	var at := c.pos
	c.ends = 0.002
	simulate(3.0)
	ok(not life.list.has(c.id), "dann schläft es ein")
	eq(heard.creature_died.size(), 1, "einmal")
	var b: Dictionary = life.book[c.id]
	ok(b.has("died") and b.how == "age" and b.years > 5.0 and b.grave.distance_to(at) < 12.0, "das Stammbuch hält Tag, Alter und Ort fest")
	eq(life.label(c.id), c.name, "sein Name bleibt bekannt")
	var flora := Omg.mod("flora")
	ok(Array(flora.around(b.grave, 3.0)).any(func(i: int) -> bool: return flora.kinds[flora.kind[i]] in ["blossom", "dead"]), "dort wächst ein Baum")
	eq(he.mate, 0, "der Partner ist allein")
	ok(not he.soul.grief.is_empty() and he.soul.grief.pos.distance_to(b.grave) < 0.1, "und trauert am Baum")
	eq(life.own(), kid, "das älteste Kind führt die Linie weiter")
	ok(life.list.has(last.id) and life.list.has(he.id), "alle anderen leben weiter")
	simulate(5.0)


func test_without_children_a_last_egg_remains() -> void:
	var c := _open({"rules": {"mortality": 2}})
	c.lived = OmgKin.span(c) + 1.0
	simulate(1.0)
	c.ends = 0.002
	simulate(3.0)
	eq(life.list.size(), 0, "die Insel ist ohne Tier")
	ok(life.own() == null, "und der Gott auch")
	var eggs: Array = Omg.mod("things").list.filter(func(t: Object) -> bool: return is_instance_valid(t) and t.kind == "egg")
	if not eq(eggs.size(), 1, "aber am Nest liegt ein letztes Ei"):
		return
	ok(c.id in [eggs[0].data.mother, eggs[0].data.father], "es ist sein eigenes")
	simulate(10.0)
	ok(life.snug(eggs[0]), "und liegt warm")
	eggs[0].data.warm = 0.99
	simulate(4.0)
	eq(life.list.size(), 1, "daraus schlüpft das nächste")
	ok(life.own() != null and c.id in [life.own().mother, life.own().father], "und gehört wieder dem Gott")
	ok(life.own().name != "" and not life.own().name.begins_with("Nr."), "mit einem richtigen Namen: %s" % life.own().name)


func test_cub_follows_is_fed_and_takes_after_its_parent() -> void:
	var c := _open()
	c.female = true
	life.book[c.id].female = true
	var cubs: Array = []
	for good: bool in [true, false]:
		c.mind.learned = {"bring_wood:tree": 0.9} if good else {"smash:house": 0.9}
		c.mind.moral = 0.9 if good else -0.9
		var cub := _new(c, true, {"mother": c.id, "age": 0.2})
		cub.mind.learned = {}
		cub.mind.moral = 0.0
		c.goal = {"kind": "creature", "ref": cub.id}
		c.act = "coach"
		for i in 12:
			life.kin.act(c)
		cubs.append(cub)
	ok(cubs[0].mind.value("bring_wood", "tree") > 0.6 and cubs[0].mind.moral > 0.3, "gute Eltern: %.2f, Gesinnung %.2f" % [cubs[0].mind.value("bring_wood", "tree"), cubs[0].mind.moral])
	ok(cubs[1].mind.value("smash", "house") > 0.6 and cubs[1].mind.moral < -0.3, "schlechte Eltern färben genauso ab")
	ok(cubs[0].soul.past.any(func(p: Dictionary) -> bool: return p.what == "taught" and not "@" in OmgSoul.past_text(cubs[0], p)), "das Junge erinnert sich daran, in lesbaren Worten")
	life._end(c)
	c.mind.need.hunger = 0.2
	var cub: OmgCreature = cubs[0]
	cub.mind.need.hunger = 0.8
	var o: Array = life._options(c)
	life.soul.color(c, o)
	c.mind.decide(o)
	var first: Array = c.mind.last.filter(func(e: Dictionary) -> bool: return e.act == "nurse" and e.ref == cub.id)
	ok(first.size() == 1 and c.mind.last.find(first[0]) < 6, "ein hungriges Junges drängt sich vor: Platz %d" % c.mind.last.find(first[0] if first.size() > 0 else {}))
	c.act = "nurse"
	c.goal = {"kind": "creature", "ref": cub.id}
	life.kin.act(c)
	near(cub.mind.need.hunger, 0.45, 0.01, "danach ist es satter")
	cub.pos = Omg.mod("terrain").on(c.pos.x + 70.0, c.pos.z)
	var trail := 0
	cub.mind.learned = {}
	for i in 40:
		_fed()
		cub.mind.decide(life._options(cub))
		trail += int(cub.mind.last[0].act == "trail")
	ok(trail > 12, "und es läuft am liebsten den Großen hinterher: %d von 40" % trail)


func test_partner_must_like_it_back() -> void:
	var c := _open()
	c.female = true
	life.book[c.id].female = true
	c.mind.moral = 0.0
	var a := _new(c, false)
	var b := _new(c, false)
	var bro := _new(c, false, {"mother": 77, "father": 78})
	life.book[c.id].merge({"mother": 77, "father": 78}, true)
	for o: OmgCreature in [a, b, bro]:
		o.mind.moral = 0.0
		o.soul.friends = {}
	c.soul.friends = {}
	life.soul.like(c, "c", bro.id, 0.9)
	life.soul.like(c, "c", b.id, 0.7)
	ok(life.kin.related(c.id, bro.id), "Geschwister sind verwandt")
	eq(life.kin.match_(c), b, "gewählt wird der Liebste, nie der Bruder")
	c.goal = {"kind": "creature", "ref": b.id}
	life.soul.like(b, "c", c.id, -0.9)
	life.kin.court(c)
	eq(c.wooed, 0, "wer nicht mag, lässt sich nicht umwerben")
	ok(c.soul.past.any(func(p: Dictionary) -> bool: return p.what == "spurned"), "ein Korb bleibt in Erinnerung")
	b.soul.friends = {}
	for i in 3:
		life.kin.court(c)
	eq(heard.creature_paired.size(), 1, "gegenseitig klappt es")
	ok(c.mate == b.id and b.mate == c.id, "sie sind ein Paar")
	life.soul.like(c, "c", a.id, 1.0)
	eq(life.kin.match_(c), b, "und bleiben sich treu")
	ok(life.kin.match_(a) == null, "für andere sind sie vergeben")


func test_three_generations_grow_up_on_their_own() -> void:
	var c := _open({"rules": {"creature_growth": 5.0, "mortality": 0}})
	c.female = true
	life.book[c.id].female = true
	var he := _new(c, false)
	life.soul.like(c, "c", he.id, 0.6)
	life.soul.like(he, "c", c.id, 0.6)
	var egg: Array = []
	Omg.events.on("egg_laid", func(e: Dictionary) -> void: egg.append(e))
	var most := 1
	# Nichts wird erzwungen außer satten Mägen, warmen Eiern und einem Partner für das Kind.
	for i in 900:
		simulate(1.0)
		if i % 5 == 0:
			_fed()
			for o: OmgCreature in life.list.values():
				o.mind.need.lonely = maxf(o.mind.need.lonely, 0.6)
		for t in Omg.mod("things").list:
			if is_instance_valid(t) and t.kind == "egg":
				t.data.warm = maxf(t.data.warm, 0.98)
		var top := 1
		for id: int in life.list:
			top = maxi(top, life.kin.generation(id))
		if top == 2 and most == 1:
			var kid: OmgCreature = life.list.values().filter(func(o: OmgCreature) -> bool: return life.kin.generation(o.id) == 2)[0]
			var bride := _new(kid, not kid.female)
			life.soul.like(kid, "c", bride.id, 0.6)
			life.soul.like(bride, "c", kid.id, 0.6)
		most = maxi(most, top)
		if most >= 3:
			note("dritte Generation nach %.1f Minuten" % (i / 60.0))
			break
	eq(most, 3, "aus Balz, Ei und Kindheit wird von selbst die dritte Generation, %d Eier" % egg.size())
	eq(heard.generation.size(), 1, "das wird einmal gemeldet")
	if heard.generation.size() == 1:
		eq(heard.generation[0].n, 3, "als dritte")
	var names: Array = life.book.values().map(func(b: Dictionary) -> String: return b.name)
	ok(names.all(func(n: String) -> bool: return names.count(n) == 1), "jeder hat seinen eigenen Namen: %s" % ", ".join(PackedStringArray(names)))


func test_saves_and_older_worlds() -> void:
	var c := _open({"rules": {"mortality": 2}})
	var he := _new(c, not c.female)
	c.mate = he.id
	he.mate = c.id
	c.spent = 1.25
	he.ends = 0.5
	he.lived = OmgKin.span(he) + 1.0
	Omg.actions.request("creature_chosen", {"id": he.id})
	Omg.actions.request("creature_name", {"id": he.id, "name": "  [b]Kunibert{x}@ der Allergrößte "})
	simulate(0.3)
	eq(he.name, "bKunibertx der A", "Namen werden gekürzt und verlieren Sonderzeichen")
	var snap: Dictionary = Omg.saves.snapshot().duplicate(true)
	Omg.saves.restore(snap)
	var c2: OmgCreature = life.list[c.id]
	var he2: OmgCreature = life.list[he.id]
	near(c2.spent, 1.25, 0.01, "Erschöpfung wird gespeichert")
	near(he2.ends, 0.5, 0.01, "der Abschied auch")
	ok(c2.mate == he.id and life.own() == he2 and he2.name == he.name and life.book[he.id].name == he.name, "Partner, Wahl und Name ebenso")
	# Ein Stand von gestern kennt nichts davon.
	for d: Dictionary in snap.modules.life.data.list:
		for k in ["lived", "stage", "spent", "ends", "mate"]:
			d.erase(k)
	snap.modules.life.data.erase("chosen")
	for b: Dictionary in snap.modules.life.data.book.values():
		b.erase("coat")
	heard.creature_stage.clear()
	Omg.saves.restore(snap)
	c2 = life.list[c.id]
	near(c2.lived, c2.age, 0.01, "ohne Angabe zählt das Wachstum als Alter")
	simulate(2.0)
	ok(c2.stage != "" and c2.spent == 0.0 and c2.mate == 0, "alles andere beginnt gesund und ungebunden")
	ok(life.book.values().all(func(b: Dictionary) -> bool: return b.has("coat")), "die Fellfarbe trägt das Stammbuch nach")
	eq(heard.creature_stage.size(), 0, "und niemand wird mit alten Neuigkeiten überschüttet")


func test_world_rule_reads_and_shares() -> void:
	_open()
	var worlds := Omg.mod("worlds")
	for i in 3:
		var p: Dictionary = worlds.params(worlds.from_code(worlds.to_code(worlds.defaults().merged({"mortality": i, "seed": "9"}, true))))
		eq(int(p.rules.get("mortality", 0)), i, "Regel %d übersteht den Austauschcode" % i)
	worlds.set_rule("mortality", 2.0)
	eq(OmgKin.rule(), 2, "auch mitten im Spiel umstellbar")
	worlds.set_rule("mortality", 9)
	eq(OmgKin.rule(), 2, "Unsinn wird begrenzt")


func test_chronicle_remembers_the_line() -> void:
	var c := _open({"rules": {"mortality": 2}})
	var saga := Omg.mod("chronicle")
	c.female = true
	life.book[c.id].female = true
	var he := _new(c, false)
	life.soul.like(c, "c", he.id, 0.9)
	life.soul.like(he, "c", c.id, 0.9)
	c.goal = {"kind": "creature", "ref": he.id}
	for i in 3:
		life.kin.court(c)
	c.stage = "prime"
	c.lived = OmgKin.span(c) * 0.9
	simulate(1.5)
	life.kin.collapse(c, "wound")
	c.spent = 0.0
	life.kin.depart(c, "age")
	simulate(0.5)
	var kinds: Array = saga.book().map(func(e: Dictionary) -> String: return e.kind)
	for k: String in ["paired", "elder", "collapse", "farewell"]:
		ok(k in kinds, "%s steht in der Weltchronik" % k)
	for lang: String in ["de", "en"]:
		Omg.loc.set_language(lang)
		for e: Dictionary in saga.book():
			for i in 4:
				e.told = i
				var words: String = saga.title(e) + saga.truth(e) + saga.told(e) + saga.day_name(e)
				ok(not "{" in words and not "@" in words and not "chronicle." in words, "%s, Fassung %d: %s" % [lang, i, words.left(90)])
	Omg.loc.set_language("de")
	var own: Array = saga.book(c.id)
	ok(own.any(func(e: Dictionary) -> bool: return e.kind == "farewell" and c.name in saga.title(e)), "auch der Lebenslauf des Verstorbenen bleibt lesbar")


func test_family_tree_is_tidy() -> void:
	var c := _open()
	var rng := OmgRng.new(4)
	c.female = true
	life.book[c.id].female = true
	# Vier Generationen, jede mit Geschwistern und eingeheirateten Partnern.
	var line := [c]
	for g in 3:
		var next := []
		for m: OmgCreature in line.slice(0, 2):
			var o := _new(m, not m.female)
			m.mate = o.id
			o.mate = m.id
			for i in 2:
				next.append(_new(m, rng.chance(0.5), {"mother": m.id if m.female else o.id, "father": o.id if m.female else m.id}))
		line = next
	var sky := OmgLineage.new()
	Omg.add_child(sky)
	sky.set_anchors_preset(Control.PRESET_TOP_LEFT)
	sky.focus = c.id
	sky.size = Vector2(1600, 900)
	sky._order()
	ok(sky._spot.size() >= 14, "alle sind zu sehen: %d" % sky._spot.size())
	var near_ := 1e9
	var ids: Array = sky._spot.keys()
	for a: int in ids:
		ok(sky.field().grow(20.0).has_point(sky.at(a)), "%s steht im Himmelsfeld" % life.label(a))
		for b: int in ids:
			if a < b:
				near_ = minf(near_, sky.at(a).distance_to(sky.at(b)))
		for p: int in life.kin.parents(a):
			ok(sky.at(p).y < sky.at(a).y - 40.0, "Eltern stehen über den Jungen")
	ok(near_ > OmgLineage.R * 2.0 + 10.0, "kein Stern verdeckt einen anderen: %.0f" % near_)
	for a: int in ids:
		var m: int = life.list[a].mate
		if m > 0:
			ok(not ids.any(func(o: int) -> bool: return o != a and o != m and absf(sky.at(o).y - sky.at(a).y) < 60.0 and sky.at(o).x > minf(sky.at(a).x, sky.at(m).x) and sky.at(o).x < maxf(sky.at(a).x, sky.at(m).x)), "Paare stehen nebeneinander")
	var got: Array = []
	sky.picked.connect(func(id: int) -> void: got.append(id))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = sky.at(ids[-1])
	sky._gui_input(click)
	eq(got, [ids[-1]], "ein Klick wählt den Stern")
	sky.free()


func test_long_lines_stay_cheap() -> void:
	var c := _open()
	# Sechzig Generationen, je vier Geschwister: So sieht ein Stammbuch nach sehr langer Partie aus.
	var up := [c.id, 0]
	var id := 1000
	for g in 60:
		var born := []
		for i in 4:
			id += 1
			life.book[id] = {"name": "T%d" % id, "female": i % 2 == 0, "mother": up[0], "father": up[1], "kind": c.genome.kind, "coat": Color.WHITE}
			born.append(id)
		up = [born[0], born[1]]
	var from := Time.get_ticks_usec()
	eq(life.kin.generation(id), 61, "die Zählung stimmt")
	for k: int in life.book:
		life.kin.generation(k)
	var took := (Time.get_ticks_usec() - from) / 1000.0
	ok(took < 60.0, "und bleibt schnell: %.1f ms" % took)
	from = Time.get_ticks_usec()
	for i in 1000:
		life.kin.sibling(id, id - 1)
	took = (Time.get_ticks_usec() - from) / 1000.0
	ok(took < 40.0, "tausend Geschwisterfragen: %.1f ms" % took)
	life.kin.forget()
	life.book[id].mother = 0
	life.book[id].father = 0
	eq(life.kin.generation(id), 1, "nach dem Laden zählt nur der neue Stammbaum")
