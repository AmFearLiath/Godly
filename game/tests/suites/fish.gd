extends OmgTest
## Fischer: Plätze auf Steg und Ufer, Beruf, Weg über die Planken, Fang auch im Winter, Ende mit dem Hafen.

var _town: OmgModule
var _works: OmgModule
var _build: OmgModule


func after() -> void:
	if not Omg.world.is_empty():
		Omg.end_world()


func _begin(more: Dictionary = {}) -> void:
	var p := {"seed": 5, "people": 60, "hour": 8.0, "rival": false, "story": false, "creature": false, "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false, "finds": false}}
	p.merge(more, true)
	Omg.begin_world(p)
	_town = Omg.mod("settlement")
	_works = Omg.mod("works")
	_build = Omg.mod("structures")


## Hafen am nächsten Ufer, das zu Fuß erreichbar ist.
func _harbour() -> int:
	var t: Dictionary = _town.towns[0]
	var ground := Omg.mod("terrain")
	for r in range(40, 420, 6):
		for k in 24:
			var at: Vector3 = ground.on(t.center.x + cos(k * TAU / 24.0) * r, t.center.z + sin(k * TAU / 24.0) * r)
			if at.y < 1.0 or at.y > 4.0 or _town.people.route(t.center.x, t.center.z, at.x, at.z).is_empty():
				continue
			for i in 8:
				if _works.at_shore(at, i * TAU / 8.0):
					return _town._raise(at, i * TAU / 8.0, "harbour", "wood", t.id)
	return 0


func test_fishers_take_their_places() -> void:
	_begin()
	eq(_town.people.jobs(0)[OmgFishers.JOB], 0, "ohne Hafen keine Fischer")
	var id := _harbour()
	ok(id > 0, "Hafen steht")
	var free: Array = _works.fishers.spots(id)
	ok(free.size() >= 5, "%d Plätze" % free.size())
	var dry := 0
	for s in free:
		dry += int(not Omg.mod("terrain").is_wet(s[0].x, s[0].z))
	ok(dry < free.size(), "davon %d an Land" % dry)
	simulate(150.0)
	var n: int = _town.people.jobs(0)[OmgFishers.JOB]
	ok(n >= 3, "%d Fischer" % n)
	eq(_works.fishers.about(id).size(), 2, "Infokarte")
	# Auf dem Steg steht man auf den Planken und nicht auf dem Meeresgrund.
	var pier: Object = _build.list[id].pieces.filter(func(p: Object) -> bool: return p.type == "decor_pier")[0]
	var tip: Vector3 = pier.xf * Vector3(0, 0.6, 9.0)
	near(_town.people.height(tip.x, tip.z), tip.y, 0.05, "Planken tragen")
	var out := 0
	var swim := 0
	for i in 40:
		simulate(2.0)
		for k in _town.people.ids():
			var f: PackedFloat32Array = _town.people.info_f(k)
			if _town.people.info_i(k)[3] != OmgFishers.JOB:
				continue
			var local: Vector3 = pier.xf.affine_inverse() * Vector3(f[0], f[1], f[2])
			if local.z > 1.0 and local.z < 12.0 and absf(local.x) < 1.6:
				out += 1
			elif Omg.mod("terrain").height(f[0], f[2]) < -0.6:
				swim += 1
	note("auf dem Steg %d, daneben im Tiefen %d" % [out, swim])
	ok(out > 20, "Fischer auf dem Steg: %d Beobachtungen" % out)
	ok(swim <= out / 12, "kaum jemand schwimmt: %d" % swim)


func test_fish_even_in_winter() -> void:
	_begin()
	var id := _harbour()
	var sky := Omg.mod("sky")
	sky.day = 7
	simulate(90.0)
	ok(_works.fishers.bite(id) > 0.3, "im Winter beißt es %.2f" % _works.fishers.bite(id))
	# Ohne Felder kann neues Essen im Lager nur Fisch sein.
	for f in _town.fields:
		_town.people.remove_site(f.site)
	simulate(30.0)
	var caught := 0.0
	var was: float = _town.people.stock(0)[0]
	# Der Fang kommt in Schüben ins Lager; erst über einen halben Tag zeigt sich, was der Hafen bringt.
	for i in 600:
		simulate(0.5)
		var now: float = _town.people.stock(0)[0]
		caught += maxf(now - was, 0.0)
		was = now
	note("Fang an einem halben Wintertag: %.1f" % caught)
	ok(caught > 15.0, "auch im Winter kommt Fisch ins Lager: %.1f" % caught)


func test_no_harbour_no_fishers() -> void:
	_begin()
	var id := _harbour()
	simulate(120.0)
	ok(_town.people.jobs(0)[OmgFishers.JOB] > 0, "es wird gefischt")
	_build.remove(id)
	simulate(40.0)
	eq(_town.people.jobs(0)[OmgFishers.JOB], 0, "ohne Hafen suchen sie sich etwas anderes")


func test_saved_and_loaded() -> void:
	_begin()
	var id := _harbour()
	simulate(100.0)
	var n: int = _town.people.jobs(0)[OmgFishers.JOB]
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.end_world()
	Omg.saves.restore(snap)
	eq(_town.people.jobs(0)[OmgFishers.JOB], n, "gleich viele Fischer")
	simulate(12.0)
	var pier: Object = _build.list[id].pieces.filter(func(p: Object) -> bool: return p.type == "decor_pier")[0]
	var tip: Vector3 = pier.xf * Vector3(0, 0.6, 9.0)
	near(_town.people.height(tip.x, tip.z), tip.y, 0.05, "der Steg trägt auch nach dem Laden")


## Seit Astras Runde 7 stehen Gestell, Netz und Korb am Hafen. Ältere Spielstände kennen sie nicht.
func test_older_harbour_gets_its_gear() -> void:
	_begin()
	var id := _harbour()
	var all: int = _build.list[id].pieces.size()
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	for e: Dictionary in snap.modules.structures.data.list:
		if e.id == id:
			for key in ["types", "burn", "hp"]:
				e[key].resize(all - 3)
	Omg.end_world()
	Omg.saves.restore(snap)
	eq(_build.list[id].pieces.size(), all, "der alte Hafen hat das neue Beiwerk")
	ok(_build.list[id].pieces.all(func(p: Object) -> bool: return p.whole), "und alles steht")
	var ground := Omg.mod("terrain")
	for p in _build.list[id].pieces:
		if p.type in ["decor_fishrack", "decor_fishnet"]:
			near(p.xf.origin.y, maxf(ground.height(p.xf.origin.x, p.xf.origin.z), -0.15), 0.02, p.type + " steht auf dem Boden")
