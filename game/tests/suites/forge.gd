extends OmgTest
## Wunderwerkstatt: Bausteine, eigene Wunder, Preise, Weitergabe und das Fenster dazu.

var _m: OmgModule
var _town: OmgModule
var _build: OmgModule


func before() -> void:
	Omg.begin_world({"seed": 7, "people": 80, "hour": 9.0})
	_m = Omg.mod("miracles")
	_town = Omg.mod("settlement")
	_build = Omg.mod("structures")


func after() -> void:
	Omg.end_world()


const MINE := {"name": "Segen {der} Hand", "sign": "sun", "tint": "#ffd873", "radius": 20.0, "effects": [{"do": "heal", "power": 0.7}, {"do": "stock", "what": "wood", "n": 60}]}


func test_built_in_prices_match_the_blocks() -> void:
	for k in _m._base:
		if _m.info[k].effects.is_empty():
			continue
		var p: int = _m.blocks.price({"radius": float(_m.info[k].radius), "effects": _m.info[k].effects})
		ok(absf(p / float(_m.info[k].cost) - 1.0) < 0.35, "%s: %d nach Bausteinen, %d festgelegt" % [k, p, _m.info[k].cost])


func test_own_miracle_works_like_any_other() -> void:
	eq(Omg.actions.request("miracle_make", {"slot": 1, "def": MINE}), true, "angelegt")
	ok(_m.info.has("own1") and _m.info.own1.cost > 20, "mit Preis aus den Bausteinen: %d" % _m.info.own1.cost)
	eq(Omg.loc.text("miracles.kind.own1"), "Segen der Hand", "Name ohne Sonderzeichen")
	eq(_m.element("own1"), "heal", "der teuerste Baustein prägt es")
	var at: Vector3 = _town.towns[0].center
	var c: OmgCreature = Omg.mod("life").list.values()[0]
	c.pos = at
	c.health = 0.2
	var wood: float = _town.people.stock(0)[1]
	_m.power = 200.0
	ok(Omg.actions.request("cast", {"kind": "own1", "at": at}), "gewirkt")
	ok(c.health > 0.9, "heilt")
	near(_town.people.stock(0)[1], wood + 60.0, 0.1, "und bringt Holz")
	near(_m.power, 200.0 - _m.cost("own1", at), 0.1, "zum vollen Preis")
	var got: Array = []
	Omg.events.on("combo", func(e: Dictionary) -> void: got.append(e.kind))
	_m.cast("forest", at + Vector3(5, 0, 0), true)
	eq(got, ["grove"], "verbindet sich wie eine Heilung")
	# Spielstand
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	Omg.actions.request("miracle_make", {"slot": 1, "def": {}})
	ok(not _m.info.has("own1"), "wieder entfernt")
	Omg.saves.restore(snap)
	ok(_m.info.has("own1") and Omg.loc.text("miracles.kind.own1") == "Segen der Hand", "kommt mit dem Spielstand zurück")
	Omg.end_world()
	Omg.begin_world({"seed": 8, "people": 60})
	ok(not _m.info.has("own1"), "gehört nur zu seiner Welt")


func test_foreign_miracles_are_tamed() -> void:
	var b: OmgBlocks = _m.blocks
	eq(b.clean({"effects": [{"do": "gibtsnicht"}]}), {}, "unbekannte Bausteine fliegen raus")
	eq(b.clean("Unsinn"), {}, "und Unsinn auch")
	var wild := b.clean({"name": "x".repeat(500), "sign": 7, "tint": "rot", "radius": 1e9, "effects": [{"do": "strike", "power": 9e9}, {"do": "stock", "n": NAN, "what": "gold"}, {"do": "rain"}, {"do": "heal"}, {"do": "heal"}]})
	eq(wild.effects.size(), OmgBlocks.MOST, "höchstens vier Bausteine")
	ok(wild.name.length() <= 22 and wild.radius == 40.0 and wild.effects[0].power == 80.0, "alles in Grenzen")
	ok(wild.effects[1].what == "food" and wild.effects[1].n == 60.0, "falsche Werte werden zur Vorgabe")
	ok(b.price(wild) > 200, "Übermacht hat ihren Preis: %d" % b.price(wild))
	var mine := b.clean(MINE)
	eq(b.from_code(b.to_code(mine)), mine, "Code hin und zurück")
	eq(b.from_code("OMGW1-abc$"), {}, "kaputter Code")
	eq(b.from_code("OMGW1-AAAAAAAAAAAA"), {}, "sinnloser Code")
	eq(Omg.actions.request("miracle_make", {"slot": 9, "def": MINE}), false, "nur drei Plätze")


func test_every_block_runs() -> void:
	var at: Vector3 = _town.towns[0].center
	for k in _m.blocks.specs:
		_m.blocks.run([_m.blocks.fresh(k)], at + Vector3(30, 0, 0), 12.0)
		ok(Omg.loc.has("miracles.block." + k), "Name für " + k)
	simulate(3.0)
	# Aufbau stellt ein beschädigtes Haus schneller wieder her.
	_m.storms.clear()
	_build.douse(at, 400.0)
	var id: int = _town.towns[0].homes[2]
	_build.strike(_build.list[id].at.origin + Vector3.UP * 2.0, 60.0, 4.0)
	simulate(2.0)
	var was: float = _build.whole(id)
	ok(was < 1.0, "Haus beschädigt: %.2f" % was)
	_m.blocks.run([{"do": "mend", "power": 1.0}], _build.list[id].at.origin, 8.0)
	simulate(1.0)
	ok(_build.whole(id) > was + 0.5 * (1.0 - was), "Aufbau hilft: %.2f" % _build.whole(id))


func test_window_builds_and_remembers() -> void:
	ok(not _m.can_forge(), "ohne Akademie verschlossen")
	Omg.mod("works").place("academy", _town.towns[0])
	ok(_m.can_forge(), "mit Akademie offen")
	var f := OmgForge.new()
	add_child(f)
	f.slot = 2
	f.choose(2)
	f.def.name = "Probe"
	f.def.effects.append(_m.blocks.fresh("storm"))
	f._fill()
	ok(f._price.text.contains(str(_m.blocks.price(f.def))), "Preis steht da: " + f._price.text)
	f.create()
	ok(_m.info.has("own2") and _m.info.own2.name == "Probe", "liegt auf Platz zwei")
	eq(_m.element("own2"), "lightning", "das Unwetter prägt es")
	f.def.effects.clear()
	f._fill()
	f.create()
	ok(_m.info.own2.effects.size() == 2, "ein leeres Wunder ersetzt nichts")
	f.clear()
	ok(not _m.info.has("own2"), "Platz geräumt")
	f.free()
	var g := OmgForge.new()
	ok(g._kept.any(func(o: Dictionary) -> bool: return o.name == "Probe"), "die Sammlung überdauert das Fenster")
	g.free()
	var panel: Control = Omg.tools.panels.miracles.build.call()
	add_child(panel)
	ok(panel.get_child(0) is OmgForge, "auch im Werkzeugfenster")
	panel.free()
