extends OmgTest
## Göttliche Seite: Gesinnung, Wunder und ihr Zusammenspiel mit Feuer, Dorf und Kreatur.

var _m: OmgModule
var _town: OmgModule
var _build: OmgModule


func before() -> void:
	Omg.begin_world({"seed": 7, "people": 120, "hour": 9.0})
	_m = Omg.mod("miracles")
	_town = Omg.mod("settlement")
	_build = Omg.mod("structures")


func after() -> void:
	Omg.end_world()


func test_deeds_shift_the_look_gradually() -> void:
	var a := Omg.mod("alignment")
	near(Omg.look.target.y, 1.0, 0.001, "Beginn ist irdisch")
	for i in 12:
		a.judge("miracle_heal")
	ok(Omg.look.target.x > 0.05 and Omg.look.target.x < 0.95, "zwölf Heilungen: Übergang, %.2f" % Omg.look.target.x)
	for i in 60:
		a.judge("wrath")
	ok(Omg.look.target.z > 0.3 and Omg.look.target.x < 0.01, "Zorn kehrt es um, %.2f" % Omg.look.target.z)


func test_miracle_costs_power() -> void:
	var at := Omg.mod("terrain").place("village") as Vector3
	_m.power = 50.0
	ok(_m.cast("heal", at), "Heilung gelingt")
	near(_m.power, 20.0, 0.01, "Kosten abgezogen")
	ok(not _m.cast("heal", at), "zu wenig Kraft")
	near(_m.power, 20.0, 0.01, "Fehlschlag kostet nichts")


func test_rain_puts_out_fire() -> void:
	var id: int = _town.towns[0].homes[0]
	var b: Object = _build.list[id]
	_build.ignite(id, 0.8)
	simulate(1.0)
	ok(b.fire > 0.5, "Haus brennt")
	_m.cast("rain", b.at.origin, true)
	simulate(3.0)
	near(b.fire, 0.0, 0.01, "Regen löscht")


func test_fire_spreads_and_burns_wood_only() -> void:
	var at := Omg.mod("terrain").place("clearing") as Vector3
	var wood: int = _build.raise("house", at, 0.0, {"style": "wood"})
	var stone: int = _build.raise("house", at + Vector3(40, 0, 0), 0.0, {"style": "stone"})
	_build.ignite(wood, 1.0)
	_build.ignite(stone, 1.0)
	simulate(60.0)
	ok(_build.whole(wood) < 0.9, "Holzhaus brennt ab: %.2f" % _build.whole(wood))
	eq(_build.whole(stone), 1.0, "Steinhaus brennt nicht")


func test_fireball_is_a_real_body() -> void:
	var id: int = _town.towns[0].homes[1]
	var at: Vector3 = _build.list[id].at.origin
	Omg.mod("things").make("fireball", {"radius": 7.0}, Transform3D(Basis.IDENTITY, at + Vector3.UP * 14.0), Vector3.DOWN * 20.0)
	for i in 80:
		await get_tree().physics_frame
	ok(_build.whole(id) < 0.95, "Einschlag zerstört Bauteile: %.2f" % _build.whole(id))
	ok(_build.list[id].fire > 0.0 or _build.list[id].style in ["stone", "marble"], "und entzündet das Haus")


func test_forest_and_food() -> void:
	var village := Omg.mod("terrain").place("clearing") as Vector3
	var at: Vector3 = _town._flat(village, 62.0, 100.0, 17.0)
	var flora := Omg.mod("flora")
	var n: int = flora.around(at, 18.0, "wood").size()
	_m.cast("forest", at, true)
	ok(flora.around(at, 18.0, "wood").size() >= n + 10, "Wäldchen gewachsen")
	var there: int = _town.town_at(village).id
	var food: float = _town.people.stock(there)[0]
	var home: float = _town.people.stock(0)[0]
	_m.cast("food", village, true)
	ok(_town.people.stock(there)[0] > food + 50.0, "Vorräte im beschenkten Dorf gestiegen")
	ok(there != 0 and _town.people.stock(0)[0] < home + 1.0, "das Heimatdorf geht leer aus")


func test_belief_becomes_power() -> void:
	_m.power = 0.0
	simulate(60.0)
	note("Glaubenskraft nach 60 s: %.1f" % _m.power)
	ok(_m.power > 3.0 and _m.power < 200.0, "Kraft wächst maßvoll: %.1f" % _m.power)
	# Dieselbe zweite Minute, einmal ohne und einmal mit einem Wunder vor aller Augen.
	var got := []
	for wonder in [false, true]:
		Omg.begin_world({"seed": 7, "people": 120, "hour": 9.0})
		simulate(60.0)
		if wonder:
			_m.cast("heal", Omg.mod("terrain").place("village"), true)
		_m.power = 0.0
		simulate(60.0)
		got.append(_m.power)
	note("zweite Minute ohne und mit gesehenem Wunder: %.1f, %.1f" % got)
	ok(got[1] > got[0], "Wunder stärken den Glauben: %.1f gegen %.1f" % [got[1], got[0]])


func test_village_changes_style_with_alignment() -> void:
	Omg.mod("alignment").set_look(1.0, true)
	simulate(90.0)
	var n := 0
	for id in _build.list:
		if _build.list[id].style == "marble" or _build.list[id].aim == "marble":
			n += 1
	ok(n >= 5, "Häuser werden zu Marmor: %d" % n)


func test_creature_copies_miracles_and_villagers_tell_legends() -> void:
	var c: OmgCreature = Omg.mod("life").list.values()[0]
	_m.cast("food", c.pos, true)
	ok(c.mind.seen.get("help_field", 0.0) > 0.0, "Kreatur schaut zu")


# ---------------------------------------------------------------- Verbindungen

func test_two_miracles_join_once() -> void:
	var at := Omg.mod("terrain").place("clearing") as Vector3
	var got: Array = []
	Omg.events.on("combo", func(e: Dictionary) -> void: got.append(e.kind))
	_m.power = 50.0
	_m.cast("rain", at, true)
	_m.cast("forest", at + Vector3(4, 0, 0), true)
	eq(got, ["jungle"], "Regen und Wald werden zum Urwald")
	near(_m.power, 75.0, 0.01, "Entdeckung schenkt Kraft")
	_m.cast("rain", at, true)
	_m.cast("forest", at, true)
	eq(got.size(), 2, "geht immer wieder")
	near(_m.power, 75.0, 0.01, "aber nur einmal neu")
	_m.cast("rain", at, true)
	simulate(20.0)
	_m.cast("food", at, true)
	eq(got.size(), 2, "nach zwanzig Sekunden ist es zu spät")
	_m.cast("heal", at + Vector3(90, 0, 0), true)
	eq(got.size(), 2, "und zu weit weg gilt nicht")


func test_every_pair_does_something() -> void:
	var home: Vector3 = _town.towns[0].center
	var far := Omg.mod("terrain").place("clearing") as Vector3
	# Unwetter: mehrere Blitze nacheinander
	_m.cast("rain", far, true)
	_m.cast("lightning", far, true)
	eq(_m.storms.size(), 1, "Unwetter zieht auf")
	simulate(3.0)
	ok(_m.storms.size() == 1 and _m.storms[0][2] < 6, "Blitze schlagen nacheinander ein")
	simulate(12.0)
	eq(_m.storms.size(), 0, "und es zieht ab")
	# Dampf löscht weiter hinaus als Regen
	var id: int = _town.towns[0].homes[0]
	var b: Object = _build.list[id]
	_build.ignite(id, 0.9)
	_m.recent.clear()
	_m.recent.append(["rain", b.at.origin + Vector3(50, 0, 0), 34.0, Omg.tick])
	_m._combine("fireball", b.at.origin + Vector3(48, 0, 0), 7.0)
	near(b.fire, 0.0, 0.01, "Dampf löscht auch das ferne Haus")
	# Feuersturm entzündet
	_m._combine("lightning", b.at.origin, 5.0)
	_m._combine("fireball", b.at.origin, 7.0)
	ok(b.fire > 0.0, "Feuersturm setzt in Brand")
	_build.douse(home, 400.0)
	# Erntesegen, Festmahl, Heilhain
	_m.recent.clear()
	var food: float = _town.people.stock(0)[0]
	_m._combine("rain", home, 34.0)
	_m._combine("food", home, 14.0)
	near(_town.people.stock(0)[0], food + 140.0, 0.5, "Erntesegen füllt das Lager")
	_m._combine("heal", home, 16.0)
	_m._combine("food", home, 14.0)
	ok(Omg.mod("works").cheer.has(0), "Festmahl macht froh")
	_m._combine("heal", home, 16.0)
	_m._combine("forest", home, 16.0)
	var c: OmgCreature = Omg.mod("life").list.values()[0]
	c.health = 0.4
	c.pos = home
	c.attend = 10.0
	simulate(5.0)
	ok(c.health > 0.45, "Heilhain heilt weiter: %.2f" % c.health)
	eq(_m.found.size(), 6, "sechs Verbindungen entdeckt")


# ---------------------------------------------------------------- Wunder der Kreatur

func test_creature_learns_miracles_by_watching() -> void:
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.values()[0]
	ok(not life.magic.cast(c, "water", c.pos), "ohne Können kein Wunder")
	for i in 40:
		if not life.magic.able(c, "water"):
			_m.cast("rain", c.pos + Vector3(20, 0, 0), true)
	ok(life.magic.able(c, "water"), "Zuschauen lehrt Regen: %.2f" % c.craft.water)
	ok(c.craft.storm < 0.01, "aber keine Blitze")
	_m.clouds.clear()
	var power: float = _m.power
	ok(life.orders.choices({"type": "ground", "at": c.pos}, c).has("cast_water"), "Auftrag steht zur Wahl")
	c.mind.mood.bond = 1.0
	c.mind.need.hunger = 0.0
	c.mind.need.thirst = 0.0
	c.mind.need.fatigue = 0.0
	life.orders.give(c, "cast_water", 0, c.pos + Vector3(30, 0, 0), false)
	var rained := false
	for i in 40:
		simulate(1.0)
		rained = rained or not _m.clouds.is_empty()
	ok(rained, "lässt es selbst regnen")
	ok(_m.power >= power, "und kostet den Gott nichts")


func test_strikes_hurt_the_creature() -> void:
	var c: OmgCreature = Omg.mod("life").list.values()[0]
	_m.cast("lightning", c.pos, true)
	ok(c.health < 0.9 and c.mind.mood.fear > 0.1, "getroffen: %.2f" % c.health)
