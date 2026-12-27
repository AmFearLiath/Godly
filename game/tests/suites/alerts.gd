extends OmgTest
## Hinweise in der Welt: Was gemeldet wird, wo, und wann es wieder verschwindet.

var _a: OmgAlerts
var _town: OmgModule
var _finds: OmgFinds


func before() -> void:
	Omg.begin_world({"seed": 5, "people": 60, "hour": 9.0, "rival": true, "story": false, "rules": {"self_build": false, "births": 0.0, "migration": false}})
	_a = Omg.mod("alerts")
	_town = Omg.mod("settlement")
	_finds = Omg.mod("finds")


func after() -> void:
	Omg.end_world()


func _kinds() -> Array:
	_a.refresh()
	return _a.view().map(func(a: Dictionary) -> String: return a.id.get_slice(":", 0))


## Jede Meldung muss vollständig sein und in beiden Sprachen einen Text haben.
func _sound(what: String) -> void:
	for a in _a.view():
		var whole: bool = a.pos.is_finite() and a.level in [0, 1, 2, 3] and a.tone in ["", "good", "bad", "neutral"] and a.sign != ""
		var text := Omg.loc.text(a.text, a.args)
		ok(whole and not "{" in text and Omg.loc.tables.de.has(a.text) and Omg.loc.tables.en.has(a.text), "%s: %s" % [what, text])


func test_bandits_from_warning_to_escape() -> void:
	eq(_kinds(), [], "anfangs ist es ruhig")
	var f: Dictionary = {}
	for x in _finds.list.values():
		if x.kind == "bandits":
			f = x
	f.at = _town.towns[0].center + Vector3(170, 0, 0)
	_town.people.add_stock(0, 0, 200.0)
	_finds.gang.set_out(f, _town.towns[0])
	eq(_kinds(), [], "wer sich unbemerkt anschleicht, wird nicht verraten")
	f.gang.at = maxf(_finds.gang.length(f) - 70.0, 1.0)
	simulate(2.0)
	eq(_kinds(), ["gang"], "am Dorf fallen sie auf")
	_sound("Zug")
	var p := _finds.gang.here(f)
	near(Vector2(_a.view()[0].pos.x, _a.view()[0].pos.z).distance_to(p), 0.0, 0.5, "die Marke geht mit")
	for i in 60:
		simulate(1.0)
		if f.gang.has("stand") and f.gang.stand.on:
			break
	eq(_kinds(), ["fight"], "dann wird gekämpft")
	eq(_a.view()[0].level, 3, "und das ist dringend")
	_sound("Kampf")
	_finds.gang.over(f, false)
	f.gang.loot = 30.0
	_finds.gang.turn(f, f.gang, f.gang.at)
	eq(_kinds(), ["loot"], "Diebe mit Beute bleiben sichtbar")
	_sound("Beute")
	_finds.gang.scatter(f, "", {})
	eq(_kinds(), [], "ohne Beute ist es vorbei")


func test_fire_tale_order_and_raid() -> void:
	var build := Omg.mod("structures")
	var homes: Array = _town.towns[0].homes
	build.ignite(homes[0], 0.4)
	build.ignite(homes[1], 0.9)
	eq(_kinds(), ["fire"], "zwei Brände, eine Meldung")
	ok(_a.view()[0].pos.distance_to(build.list[homes[1]].at.origin) < 0.1 and _a.view()[0].args.n == 2, "am größeren Feuer")
	_sound("Feuer")
	for h in homes:
		build.douse(build.list[h].at.origin, 3.0, 9.0)
	eq(_kinds(), [], "gelöscht")
	Omg.mod("tales").begin("goat")
	eq(_kinds(), ["tale"], "eine Begebenheit wartet")
	ok(_a.view()[0].has("open"), "und lässt sich öffnen")
	var c: OmgCreature = Omg.mod("life").list.values()[0]
	Omg.mod("life").orders.give(c, "guard", 0, _town.towns[0].center, true)
	eq(_kinds(), ["tale", "order"], "Aufträge stehen hinten an")
	_sound("Auftrag")
	Omg.mod("faith").foe.anger = 0.9
	if ok(Omg.mod("faith")._raid(), "der Rivale greift an"):
		eq(_kinds()[0], "raid", "der Überfall steht vorn")
		_sound("Überfall")


func test_nothing_is_saved() -> void:
	Omg.mod("tales").begin("goat")
	_a.refresh()
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	_a.list = {}
	Omg.saves.restore(snap)
	eq(_kinds(), ["tale"], "nach dem Laden ist die Meldung von selbst wieder da")
	ok(_a.save_state_empty(), "ohne eigenen Zustand")
