extends OmgTest
## Einfluss auf Dörfer, der Rivale, seine Überfälle.

var _f: OmgModule
var _town: OmgModule


func before() -> void:
	Omg.begin_world({"seed": 11, "people": 90, "hour": 9.0})
	_f = Omg.mod("faith")
	_town = Omg.mod("settlement")


func after() -> void:
	Omg.end_world()


func test_deeds_win_a_neutral_village() -> void:
	var t: Dictionary = _town.town(1)
	eq(t.god, -1, "Erlenbruch glaubt an niemanden")
	var m := Omg.mod("miracles")
	m.cast("food", t.center, true)
	var first: float = _f.grip[1][0]
	ok(first > 0.03, "ein Wunder beeindruckt: %.2f" % first)
	m.cast("food", t.center, true)
	ok(_f.grip[1][0] - first < first * 0.8, "dasselbe Wunder zieht weniger: %.2f" % (_f.grip[1][0] - first))
	Omg.mod("sky").hour = 21.0              # abends ist die Eule wach und antwortet sofort
	var n := 2
	while t.god != 0 and n < 40:
		m.cast(["heal", "forest", "rain", "food", "lightning"][n % 5], t.center, true)
		n += 1
	ok(t.god == 0 and n > 6 and n < 30, "bekehrt nach %d Wundern" % n)


func test_rival_deeds_do_not_touch_own_nature() -> void:
	var a: Dictionary = Omg.mod("alignment").axes.duplicate()
	Omg.mod("miracles").cast("lightning", _town.town(0).center, true, 1)
	eq(Omg.mod("alignment").axes, a, "Blitz des Rivalen lässt die eigene Gesinnung in Ruhe")
	for i in 60:
		_f.push(0, 1, 0.1)
	eq(_town.town(0).god, 0, "das Stammdorf bleibt treu")


func test_rival_lives_and_can_be_hit() -> void:
	_f.wake()
	var acts := {}
	Omg.events.on("miracle", func(e: Dictionary) -> void:
		if e.god == 1:
			acts[e.kind] = int(acts.get(e.kind, 0)) + 1)
	simulate(240.0)
	ok(acts.size() >= 2, "vier Minuten, verschiedene Wunder: %s" % str(acts))
	_f.foe.plan = {"why": "woo", "kind": "food", "at": _town.town(1).center, "wait": 9}
	Omg.mod("miracles").cast("lightning", _f.foe.pos * Vector3(1, 0, 1), true)
	ok(_f.foe.plan.is_empty(), "ein Blitz vertreibt die fremde Hand")


func test_raid_comes_and_ends() -> void:
	_f.wake()
	_f.foe.anger = 0.8
	ok(_f._raid(), "Überfall beginnt")
	var men: int = _town.people.jobs(2)[8]
	ok(men >= 6, "%d Männer unterwegs" % men)
	var seen := [0]
	Omg.events.on("assault", func(_e: Dictionary) -> void: seen[0] += 1)
	var over := []
	Omg.events.on("raid_over", func(e: Dictionary) -> void: over.append(e))
	for i in 60:
		if over.size() > 0:
			break
		simulate(10.0)
	ok(over.size() == 1, "Überfall endet, %d Angriffe auf das Haus" % seen[0])
	ok(seen[0] > 0, "die Angreifer kommen an")
	eq(_town.people.jobs(2)[8], 0, "danach legen sie die Waffen nieder")


func test_last_village_beats_the_rival() -> void:
	_f.wake()
	var done := [false]
	Omg.events.on("rival_beaten", func(_e: Dictionary) -> void: done[0] = true)
	for i in 30:
		_f.push(2, 0, 0.1)
	ok(done[0] and _f.foe.beaten and not _f.foe.awake, "Rabenfels gewonnen, Grollmar gibt auf")
	eq(_town.town(2).god, 0, "Rabenfels gehört dem Spieler")
