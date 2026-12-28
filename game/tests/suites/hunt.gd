extends OmgTest
## Jagdhütte: Pirsch, Fallen, Felle, Schonung, Nachtwache gegen Wölfe, Speichern, ältere Stände. Dazu die Jagdhütte: Pirsch, Fallen, Felle,
## Schonung, Nachtwache gegen Wölfe.

var _w: OmgWild
var _town: OmgModule
var _said: Array = []
var _kills: Array = []


func before() -> void:
	_said = []
	_kills = []
	Omg.events.on("notice", _hear)
	Omg.events.on("kill", _kill)


func after() -> void:
	Omg.events.off("notice", _hear)
	Omg.events.off("kill", _kill)
	if not Omg.world.is_empty():
		Omg.end_world()


func _hear(e: Dictionary) -> void:
	_said.append(e.key)


func _kill(e: Dictionary) -> void:
	_kills.append(e.by)


func _begin(hour := 10.0, season := 1.0, more := {}, rules := {}) -> void:
	var p := {"seed": 5, "people": 60, "hour": hour, "rival": false, "story": false, "creature": false, "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false, "finds": false}}
	p.rules.merge(rules, true)
	p.merge(more, true)
	Omg.begin_world(p)
	Omg.tools.run("season %.1f" % season)
	_w = Omg.mod("wild")
	_town = Omg.mod("settlement")
	# Ein Dorf dieser Größe hat schon eine Jagdhütte; jeder Test baut seine eigene.
	for id in Omg.mod("structures").list.keys():
		if Omg.mod("structures").list[id].kind == "lodge":
			Omg.mod("structures").remove(id)
	Omg.mod("works")._count()
	_w.hunters.tick()
	simulate(2.5)


func _pack(kind: String) -> Dictionary:
	for h in _w.herds.values():
		if h.kind == kind:
			return h
	return {}


## Setzt ein Rudel an einen anderen Ort.
func _place(h: Dictionary, at: Vector2) -> void:
	for b in _w.members(h):
		var p: Vector2 = _w.acts.ashore(at + b.off * 0.4)
		b.a = p
		b.b = p
		b.t1 = 0
	h.mid = at


## Stellt eine fertige Jagdhütte ins Dorf und wartet, bis sie besetzt ist.
func _lodge(crew := 3) -> int:
	var works := Omg.mod("works")
	var id: int = works.place("lodge", _town.towns[0])
	works._count()
	for i in 40:
		if _town.people.jobs(0)[9] >= crew:
			break
		simulate(2.0)
	return id


func test_lodge_finds_hunters_and_a_law() -> void:
	_begin(8.0)
	eq(_town.people.jobs(0)[9], 0, "ohne Hütte jagt niemand")
	var id := _lodge()
	ok(id > 0, "die Hütte findet einen Platz")
	ok(_town.people.jobs(0)[9] in [3, 4], "%d Jäger" % _town.people.jobs(0)[9])
	var b: Object = Omg.mod("structures").list[id]
	ok(b.at.origin.distance_to(_town.towns[0].center) > 30.0, "am Dorfrand, %.0f m vom Platz" % b.at.origin.distance_to(_town.towns[0].center))
	simulate(2.0)
	eq(_w.hunters.about(id).size(), 3, "die Infokarte erzählt davon")
	eq(Omg.mod("works").uses(id), ["hunt_all"], "der Gott kann die Jagd freigeben")
	ok(Omg.actions.request("work_use", {"id": id, "use": "hunt_all"}), "per Auftrag")
	eq(_w.hunters.bands[id].spare, false, "jetzt gilt keine Schonung")
	eq(Omg.mod("works").uses(id), ["hunt_spare"], "und umgekehrt")
	Omg.mod("structures").remove(id)
	Omg.mod("works")._count()
	_w.hunters.tick()
	ok(not _w.hunters.bands.has(id), "ohne Hütte löst sich die Gesellschaft auf")
	eq(_town.people.has_site(OmgHunters.SITES + id), 0, "und ihr Jagdplatz verschwindet")


func test_hunters_bring_home_a_deer() -> void:
	_begin(8.0)
	var id := _lodge()
	var lodge: Vector3 = Omg.mod("structures").list[id].at.origin
	var h := _pack("deer")
	while h.ids.size() < 7:
		_w.add(h, h.mid, false, 9.0)
	var mid := Vector2(lodge.x, lodge.z)
	var out := (mid - Vector2(_town.towns[0].center.x, _town.towns[0].center.z)).normalized()
	# Eine Wiese auf derselben Seite des Flusses
	var at := Vector2.INF
	for i in 24:
		at = _w.acts.ashore(mid + out.rotated(i * 0.26 * (1 if i % 2 else -1)) * 60.0)
		if _w.hunters._walk(mid, at) < 80.0:
			break
	_place(h, at)
	h.home = at
	var n: int = _w.count("deer")
	var stalked := false
	for i in 700:
		simulate(0.5)
		# Das Rudel bleibt auf seiner Wiese; ob die Jäger es andernorts fänden, ist hier nicht die Frage.
		if h.mood in ["flee", "move"] or h.mid.distance_to(at) > 25.0:
			_place(h, at)
			h.way = []
			h.mood = "graze"
			h.until = Omg.tick + 600
		stalked = stalked or _w.hunters.bands[id].mood == "stalk"
		if _said.has("wild.lodge.first"):
			break
	ok(stalked, "sie pirschen sich an")
	ok(_kills.has("hunter"), "und erlegen ein Tier")
	ok(_w.count("deer") < n, "das Rudel ist kleiner")
	ok(_said.has("wild.lodge.first"), "die erste Beute wird gemeldet")
	ok(_w.hunters.furs.get(0, 0.0) > 0.3, "ein Fell für das Dorf")
	Omg.mod("works")._count()
	ok(Omg.mod("works").gifts[0][11] > 0.0, "es wärmt %d %%" % roundi(_w.hunters.warm(0) * 100.0))


func test_law_protects_fawns_and_small_herds() -> void:
	_begin(8.0)
	var band := {"spare": true}
	var h := _pack("deer")
	for id in _w.beasts.keys():
		if _w.beasts[id].herd != h.id and not _w.beasts[id].wolf:
			_w.drop(id)
	while h.ids.size() < 12:
		_w.add(h, h.mid, false, 9.0)
	eq(_w.hunters._quarry(band, h.mid), h.id, "ein großes Rudel darf gejagt werden")
	while h.ids.size() > 5:
		_w.drop(h.ids[-1])
	eq(_w.hunters._quarry(band, h.mid), 0, "ein kleines nicht")
	band.spare = false
	eq(_w.hunters._quarry(band, h.mid), h.id, "ohne Schonung schon")
	var axes: Dictionary = Omg.mod("alignment").axes.duplicate()
	_w.hunters._judge({"spare": false, "town": 0}, _w.beasts[h.ids[0]], h)
	ok(Omg.mod("alignment").axes.mercy < axes.mercy, "das macht den Gott etwas finsterer")
	Omg.end_world()
	_begin(8.0, 0.0)
	h = _pack("deer")
	eq(_w.hunters._quarry({"spare": true}, h.mid), 0, "im Frühling ist Schonzeit")


func test_winter_with_and_without_a_lodge() -> void:
	# Dasselbe kleine Dorf zwei Wintertage lang, einmal mit und einmal ohne Jäger. Ein einzelner Lauf hängt am
	# Jagdglück, darum zählt das Mittel aus drei Welten. Gemessen über acht: ohne Hütte -36, mit Hütte -1 am Tag.
	var food := [0.0, 0.0]
	for seed_: int in [5, 14, 33]:
		for with in 2:
			_begin(5.0, 3.0, {"people": 36, "seed": seed_}, {"wolves": false})
			if with:
				_lodge(3)
			var had: float = _town.people.stock(0)[0]
			var from := Omg.tick
			simulate(940.0)
			food[with] += (_town.people.stock(0)[0] - had) / float(Omg.tick - from) * 4800.0 / 3.0
			Omg.end_world()
	ok(food[1] > food[0] + 15.0, "Nahrung an einem Wintertag: ohne Hütte %+.0f, mit Hütte %+.0f" % [food[0], food[1]])


func test_furs_save_wood() -> void:
	_begin(10.0, 3.0)
	var p: Object = _town.people
	var burnt: Array[float] = []
	for warm in [0.0, 1.0]:
		var gifts := PackedFloat32Array()
		gifts.resize(12)
		gifts[11] = warm
		p.set_gifts(0, gifts)
		p.set_season(0.0, 1.0, 1.0)
		var had: float = p.stock(0)[1]
		for i in 50:
			p.run(0.1)
		burnt.append(had - p.stock(0)[1])
	ok(burnt[1] < burnt[0] * 0.8 and burnt[1] > 0.0, "Holz in fünf Sekunden: %.2f, mit Fellen %.2f" % [burnt[0], burnt[1]])


func test_hunters_wake_up_for_wolves() -> void:
	_begin(1.0)
	_lodge(3)
	var h := _pack("wolf")
	Omg.mod("works").guard.clear()
	_w.acts.raid(h, 0)
	h.at = maxf(OmgWay.length(h.way) - 60.0, 1.0)
	_place(h, OmgWay.spot(h.way, h.at))
	var fought := false
	for i in 300:
		simulate(0.5)
		fought = fought or h.mood == "stand"
		if h.town < 0:
			break
	ok(fought or _said.has("wild.wolves.hunters"), "nachts stehen die Jäger auf")
	ok(not _said.has("wild.wolves.stole"), "und kein Schaf geht verloren: %s" % [_said.filter(func(k: String) -> bool: return k.begins_with("wild.wolves"))])


func test_hunters_collect_what_lies_around() -> void:
	_begin(8.0)
	var id := _lodge()
	var b: Object = Omg.mod("structures").list[id]
	var at: Vector2 = _w.acts.ashore(Vector2(b.at.origin.x + 30.0, b.at.origin.z))
	_w.lay({"id": 1, "wolf": true, "male": true, "age": 9.0, "span": 50.0, "health": 0.0}, _w._ground.on(at.x, at.y), 0.0)
	var t: OmgThing = Omg.mod("things").list[-1]
	t.data.until -= 250
	for i in 300:
		simulate(0.5)
		if not is_instance_valid(t) or not Omg.mod("things").list.has(t):
			break
	ok(not is_instance_valid(t) or not Omg.mod("things").list.has(t), "ein toter Wolf wird geholt")
	ok(_w.hunters.furs.get(0, 0.0) > 0.0, "sein Fell auch")


func test_old_towns_still_load() -> void:
	# Vor den Jägern hatte eine Siedlung eine Zahl weniger. Der Kern liest beides.
	_begin()
	var p: Object = _town.people
	p.set_priority(0, 2, 2.5)
	var new: PackedByteArray = p.save()
	var towns := new.decode_s32(28)
	var size := new.decode_s32(16)
	var start: int = 64 + new.decode_s32(20) * new.decode_s32(8) + new.decode_s32(24) * new.decode_s32(12)
	var old := new.slice(0, start)
	for i in towns:
		var at := start + i * size
		old.append_array(new.slice(at, at + 16 + 36))
		old.append_array(new.slice(at + 16 + 40, at + size))
	old.append_array(new.slice(start + towns * size))
	old.encode_s32(16, size - 4)
	var folk: int = p.count()
	var stock: PackedFloat32Array = p.stock(0)
	eq(p.load(old), 1, "ein Stand ohne Jäger lässt sich laden")
	eq(p.count(), folk, "alle Bewohner sind da")
	eq(p.stock(0), stock, "die Vorräte stimmen")
	eq(p.save(), new, "und danach steht alles wie im neuen Stand")


func test_save_and_load() -> void:
	_begin(9.0)
	_lodge()
	_w.hunters.furs[0] = 2.5
	simulate(12.0)
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	var want: Dictionary = bytes_to_var(var_to_bytes(_w.save_state()))
	Omg.saves.restore(snap)
	eq(OmgModule.differ(want, _w.save_state()), "", "Gesellschaft, Beute und Felle stehen im Spielstand")
	ok(_town.people.jobs(0)[9] >= 3, "die Jäger bleiben Jäger")
	# Ein Stand von gestern kennt Rudel, aber keine Jäger.
	snap = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	snap.modules.wild.data.erase("hunters")
	Omg.saves.restore(snap)
	eq(_w.hunters.furs, {}, "ein Stand ohne Jagd lädt ohne Fehler")


func test_carcass_vanishes_under_the_mouse() -> void:
	# Die Jäger tragen einen Kadaver fort, auf den die Maus gerade zeigt.
	_begin()
	var things := Omg.mod("things")
	var t: OmgThing = things.make("goods", {"res": 0, "amount": 5.0, "town": 0}, Transform3D(Basis.IDENTITY, _town.towns[0].center + Vector3.UP * 2.0))
	var aim := {"type": "thing", "id": 0, "at": t.position, "ref": t}
	var hand: Object = load("res://modules/hand/hand.gd").new()   # ohne Bild läuft das Modul nicht mit
	ok(hand.label(aim) != "", "solange es da ist, hat es einen Namen")
	t.free()
	eq(hand.label(aim), "", "danach bleibt die Beschriftung leer")
	hand.free()
