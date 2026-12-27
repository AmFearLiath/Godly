extends OmgTest
## Gemeinsame Regeln: Aktionen, Rechte, Greifen, Streicheln.


func before() -> void:
	Omg.begin_world({"id": "genesis", "seed": 5, "people": 80})


func after() -> void:
	Omg.end_world()
	Omg.rights.strict = false
	Omg.actions.transport = Callable()


func test_actions_and_rights() -> void:
	var seen: Array = []
	var a := Omg.actions
	a.define("probe", func(e: Dictionary, who: int) -> int:
		seen.append([e.x, who])
		return e.x * 2, {"right": "act"})
	eq(a.request("probe", {"x": 4}), 8, "Solospiel führt sofort aus")
	eq(seen, [[4, 1]], "als Spieler 1")
	a.transport = func(n: String, e: Dictionary) -> void: seen.append([n, e.x])
	eq(a.request("probe", {"x": 5}), null, "Client führt nichts selbst aus")
	eq(seen[1], ["probe", 5], "sondern verschickt den Wunsch")
	a.table.erase("probe")
	Omg.rights.strict = true
	Omg.rights.roles = {1: "owner", 7: "member"}
	ok(Omg.rights.allowed(7, "act"), "Mitglied darf handeln")
	ok(not Omg.rights.allowed(9, "act"), "Unbekannter darf nichts")
	ok(not Omg.rights.allowed(7, "owner"), "Mitglied hat keine Besitzerrechte")
	Omg.rights.roles = {1: "owner"}


## Der Server darf nur annehmen, was plausibel ist.
func test_checks() -> void:
	var t: Dictionary = Omg.actions.table
	var at := Vector3(10, 5, 10)
	ok(t.grab.check.call({"type": "person", "id": 3, "at": at}, 2), "gültiger Griff")
	ok(not t.grab.check.call({"type": "person", "id": 3, "at": Vector3(NAN, 0, 0)}, 2), "ungültiger Ort")
	ok(not t.grab.check.call({"type": 4, "id": 3, "at": at}, 2), "falscher Typ")
	ok(not t.drop.check.call({"v": Vector3.ONE}, 2), "Loslassen ohne Last")
	ok(not t.cast.check.call({"kind": "x", "at": at}, 2), "unbekanntes Wunder")
	ok(not t.cast.check.call({"kind": "heal", "at": Vector3(9e5, 0, 0)}, 2), "Wunder außerhalb der Welt")
	for n in ["impact", "vanish", "leave", "resync"]:
		ok(t[n].get("world", false), "%s bleibt der Welt vorbehalten" % n)
	for n in t:
		ok(t[n].get("world", false) or t[n].has("right") and t[n].has("rate") and t[n].has("check"), "%s hat Recht, Grenze und Prüfung" % n)


## Zwei Hände zugleich: jeder hält seine Last, niemand nimmt sie dem anderen weg.
func test_two_hands() -> void:
	var touch := Omg.mod("touch")
	var town := Omg.mod("settlement")
	var c: Vector3 = town.towns[0].center
	var free := func() -> int: return town.people.pick(c.x, c.z, 90.0)
	ok(Omg.actions.run("grab", {"type": "person", "id": free.call(), "at": c}, 2), "Spieler 2 greift")
	ok(Omg.actions.run("grab", {"type": "person", "id": free.call(), "at": c}, 3), "Spieler 3 greift")
	ok(touch.held(2) != touch.held(3), "verschiedene Lasten")
	ok(not Omg.actions.run("grab", {"type": "thing", "id": touch.held(2).id, "at": c}, 3), "volle Hand greift nicht zu")
	ok(not Omg.actions.run("grab", {"type": "thing", "id": touch.held(2).id, "at": c}, 4), "gehaltene Last bleibt beim Halter")
	# Senkrecht hoch, denn quer durchs Dorf bliebe die Last an Häusern hängen.
	var goal: Vector3 = touch.held(2).global_position + Vector3.UP * 12.0
	touch.hands[2].hold = goal
	for i in 60:
		await get_tree().physics_frame
	ok(touch.held(2).global_position.distance_to(goal) < 2.5, "Last folgt der Hand (%.1f m)" % touch.held(2).global_position.distance_to(goal))
	touch.leave(2)
	ok(not touch.hands.has(2) and touch.held(3) != null, "wer geht, lässt los")
	var e := {"v": Vector3(1e6, 0, 0), "lift": 0.0, "view": 50.0}
	ok(Omg.actions.table.drop.check.call(e, 3) and e.v.length() < 131.0, "Wurfkraft wird begrenzt")


## Streicheln und Schlagen verändern Stimmung und Verhalten der Kreatur.
func test_stroke_and_slap() -> void:
	var life := Omg.mod("life")
	var c: OmgCreature = life.list.values()[0]
	for i in 30:
		Omg.sim_step()
	var act := c.act
	var joy: float = c.mind.happiness()
	Omg.actions.request("stroke", {"id": c.id, "amount": 0.0})
	ok(c.attend > 0.0, "Kreatur hält still, sobald sie berührt wird")
	var spot := c.pos
	for i in 20:
		Omg.actions.request("stroke", {"id": c.id, "amount": 60.0})
		Omg.sim_step()
	ok(c.pos.distance_to(spot) < 0.5, "sie bleibt dabei stehen (%.2f m)" % c.pos.distance_to(spot))
	ok(c.mind.happiness() > joy, "Streicheln macht froh (%.2f auf %.2f)" % [joy, c.mind.happiness()])
	var calm: float = c.mind.mood.fear
	Omg.actions.request("slap", {"id": c.id, "power": 1.0})
	Omg.sim_step()
	ok(c.mind.mood.fear > calm or c.mind.mood.anger > 0.05, "ein Schlag macht Angst oder Wut")
	note("Handlung dabei: %s" % act)
