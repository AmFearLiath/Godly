extends OmgTest
## Funde auf der Insel: Lage, Entscheidungen, Wegelagerer.

var _town: OmgModule
var _f: OmgFinds
var _said: Array = []


func before() -> void:
	Omg.begin_world({"seed": 5, "people": 60, "hour": 9.0, "rival": false, "story": false, "rules": {"self_build": false, "births": 0.0, "migration": false}})
	_town = Omg.mod("settlement")
	_f = Omg.mod("finds")
	_said = []
	Omg.events.on("notice", func(e: Dictionary) -> void: _said.append(e.key))


func after() -> void:
	Omg.end_world()


func _one(kind: String) -> Dictionary:
	for f in _f.list.values():
		if f.kind == kind:
			f.found = true
			return f
	return {}


func test_finds_lie_apart_and_hidden() -> void:
	ok(_f.list.size() >= 6, "%d Funde" % _f.list.size())
	var all: Array = _f.list.values()
	var near_ := 1e9
	for a in all:
		ok(Omg.mod("terrain").height(a.at.x, a.at.z) > 0.4, "%s liegt an Land" % a.kind)
		for t in _town.towns:
			near_ = minf(near_, a.at.distance_to(t.center))
	ok(near_ > 55.0, "abseits der Dörfer, mindestens %.0f m" % near_)
	simulate(3.0)
	ok(all.any(func(f: Dictionary) -> bool: return not f.found), "zuerst unbekannt")
	ok(not Omg.actions.request("find_use", {"id": all.filter(func(f: Dictionary) -> bool: return not f.found)[0].id, "use": "keep"}), "Unbekanntes lässt sich nicht nutzen")
	Omg.mod("discovery").reveal(all[1].at, 30.0)
	simulate(2.0)
	ok(all[1].found and _said.has("finds.found." + all[1].kind), "wird gemeldet, sobald jemand es sieht")
	ok(not _town._free(all[1].at, 3.0), "niemand baut darauf")


func test_choices_have_consequences() -> void:
	var m := Omg.mod("miracles")
	simulate(1.0)
	m.power = 100.0
	var f := _one("shrine")
	ok(Omg.actions.request("find_use", {"id": f.id, "use": "restore"}), "Heiligtum aufgerichtet")
	near(m.power, 60.0, 1.5, "kostet Kraft")
	ok(not Omg.actions.request("find_use", {"id": f.id, "use": "drain"}), "nur einmal")
	var had: float = _town.people.summary(0)[0]
	f = _one("wreck")
	ok(Omg.actions.request("find_use", {"id": f.id, "use": "rescue"}), "Schiffbrüchige aufgenommen")
	near(_town.people.summary(0)[0], had + 3.0, 0.1, "drei neue Bürger")
	var stone: float = _town.people.stock(0)[2]
	f = _one("idol")
	ok(Omg.actions.request("find_use", {"id": f.id, "use": "topple"}), "Standbild gestürzt")
	near(_town.people.stock(0)[2], stone + 70.0, 3.0, "gibt Stein")
	ok(not _f.list.has(f.id), "und ist weg")
	f = _one("bones")
	ok(Omg.actions.request("find_use", {"id": f.id, "use": "bury"}), "bestattet")
	eq(Omg.mod("life").blessing, "strong", "Segen für das nächste Ei")
	m.power = 5.0
	f = _one("bandits")
	ok(not Omg.actions.request("find_use", {"id": f.id, "use": "hire"}), "ohne Kraft kein Anwerben")
	ok(_said.has("miracles.too_weak") and f.used == "", "und nichts geschieht")


func test_bandits_steal_until_driven_off() -> void:
	var f := _one("bandits")
	f.found = false
	f.at = _town.towns[0].center + Vector3(170, 0, 0)
	_town.people.add_stock(0, 0, 200.0)
	_f._theft = 10
	simulate(3.0)
	ok(not f.gang.is_empty() and not _said.has("finds.stolen"), "der Zug ist unterwegs, noch fehlt nichts")
	var way: float = _f.gang.length(f)
	ok(way > 100.0, "über einen echten Weg")
	simulate(way / OmgGang.PACE + 2.0)
	ok(_said.has("finds.coming"), "das Dorf sieht sie kommen")
	ok(_said.has("finds.stolen"), "Diebstahl gemeldet")
	ok(f.gang.back and f.gang.loot > 3.0, "mit Beute auf dem Rückweg")
	simulate(way / OmgGang.RUN + 10.0)
	ok(f.gang.is_empty() and f.loot > 3.0, "die Beute liegt im Lager")
	ok(f.found, "die Spur führt zum Lager")
	ok(_f.danger(Vector2(f.at.x + 10.0, f.at.z)), "dort lauert Gefahr")
	_said.clear()
	Omg.mod("works").place("watchtower", _town.towns[0])
	_f._theft = 0
	simulate(2.0)
	ok(f.gang.is_empty() and not _said.has("finds.stolen"), "ein Wachturm schreckt sie ab")
	var c: OmgCreature = Omg.mod("life").list.values()[0]
	for i in 12:
		c.pos = Omg.mod("terrain").on(f.at.x + 4.0, f.at.z)
		simulate(1.0)
	ok(_said.has("finds.routed.creature") and not _f.list.has(f.id), "die Kreatur vertreibt sie")


func test_gang_drops_the_loot() -> void:
	var f := _one("bandits")
	f.at = _town.towns[0].center + Vector3(170, 0, 0)
	_town.people.add_stock(0, 0, 200.0)
	_f._theft = 0
	simulate(20.0)
	var p: Vector2 = _f.gang.here(f)
	Omg.events.send("miracle", {"kind": "lightning", "pos": Vector3(p.x + 3.0, 0, p.y), "god": 0})
	ok(_f.list.has(f.id) and f.gang.back and _said.has("finds.fled.wrath"), "ein Blitz jagt sie heim, das Lager bleibt")
	near(_f.gang.here(f).distance_to(p), 0.0, 0.5, "sie kehren dort um, wo sie standen")
	ok(_f._theft > Omg.tick + OmgFinds.EVERY, "und trauen sich lange nicht mehr heraus")
	simulate(_f.gang.length(f) / OmgGang.RUN + 2.0)
	ok(f.gang.is_empty() and f.get("loot", 0.0) == 0.0, "ohne Beute zurück")
	# Auf dem Heimweg erwischt: Das Essen kommt zurück ins Dorf.
	_f._theft = 0
	simulate(2.0)
	f.gang.at = _f.gang.length(f) - 1.0
	simulate(3.0)
	var loot: float = f.gang.loot
	ok(loot > 3.0, "sie haben zugegriffen")
	var had: float = _town.people.stock(0)[0]
	_f.gang.scatter(f, "finds.fled.wrath", {})
	near(_town.people.stock(0)[0], had + loot, 0.5, "die Beute ist zurück")


func test_wrath_and_scouts() -> void:
	var f := _one("bandits")
	var d: OmgDiscovery = Omg.mod("discovery")
	var goal: Vector3 = _town.towns[1].center
	ok(d.send(goal), "Kundschafter unterwegs")
	var s: Dictionary = d.scouts[0]
	var half := d.spot(s, d._length(s) * 0.5)
	f.at = Vector3(half.x, 0, half.y)
	for i in 40:
		if s.back:
			break
		simulate(5.0)
	ok(s.back and _said.has("finds.ambush.scout"), "wird überrascht und kehrt um")
	ok(f.ambush[1] <= Omg.tick, "und die Wegelagerer springen auf")
	ok(d._length(s) < 0.5 * goal.distance_to(_town.towns[0].center) + 80.0, "auf dem Weg, den er kam")
	Omg.events.send("miracle", {"kind": "lightning", "pos": f.at, "god": 0})
	ok(not _f.list.has(f.id), "ein Blitz räumt das Lager")


func test_state_survives() -> void:
	simulate(1.0)
	Omg.mod("miracles").power = 200.0
	_f.use(_one("shrine").id, "restore")
	var was := hash(_f.save_state())
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	snap.modules.erase("nichts")
	simulate(3.0)
	Omg.saves.restore(snap)
	eq(hash(_f.save_state()), was, "Funde im Spielstand")
	# Älterer Stand ohne Funde: Sie erscheinen neu, stören aber keine Häuser.
	snap.modules.erase("finds")
	Omg.saves.restore(snap)
	simulate(1.0)
	ok(_f.list.values().all(func(f: Dictionary) -> bool: return Omg.mod("structures").near(f.at, 3.0).is_empty()), "auch in alten Ständen")
