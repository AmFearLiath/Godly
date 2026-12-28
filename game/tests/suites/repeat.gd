extends OmgTest
## Wiederholbarkeit: derselbe Zustand muss zweimal zum selben Ergebnis führen.
## Darauf beruhen Netzabgleich, Spielstände und Fehlersuche.


func _states() -> Dictionary:
	var out: Dictionary = {}
	for m: OmgModule in Omg.mod("net")._synced():
		if m.id() != "things":
			out[m.id()] = m.sync_state()
	return out


func _compare(what: String, a: Dictionary, b: Dictionary) -> void:
	for m in a:
		var d := OmgModule.differ(a[m], b.get(m))
		ok(d == "", "%s, %s%s" % [what, m, d])


func test_restore_and_continue() -> void:
	Omg.begin_world({"id": "genesis", "seed": 21, "people": 200})
	for i in 900:
		Omg.sim_step()
	# Etwas Unruhe, damit auch Feuer, Wunder und Baustellen im Zustand stecken.
	var town := Omg.mod("settlement")
	var home: Vector3 = town.towns[0].center
	Omg.mod("miracles").cast("food", home, true)
	var hut: int = Omg.mod("structures").near(home, 60.0)[0]
	Omg.mod("structures").strike(Omg.mod("structures").list[hut].at.origin + Vector3.UP * 2.0, 40.0, 3.0)
	Omg.mod("structures").ignite(hut, 0.6)
	# Wegelagerer kurz vor dem Dorf und eine offene Begebenheit.
	var finds := Omg.mod("finds")
	for f in finds.list.values():
		if f.kind == "bandits":
			finds.gang.set_out(f, town.towns[0])
			f.gang.at = finds.gang.length(f) - 52.0
	Omg.mod("tales").begin("fence")
	# Eine Schlange vor irgendetwas, zu der noch Leute kommen.
	ok(Omg.mod("mishaps").force("queue"), "ein Vorfall läuft")
	# Wölfe auf dem Weg ins Dorf.
	for h in Omg.mod("wild").herds.values():
		if h.kind == "wolf":
			Omg.mod("wild").acts.raid(h, 0)
	# Und ein Tier am Pflock.
	var pet: OmgCreature = Omg.mod("life").list.values()[0]
	Omg.mod("life").create(OmgGenome.wild(OmgRng.new(4), "ringel"), pet.pos + Vector3(9, 0, 4), {"name": "Ringel", "age": 2.0})
	Omg.mod("life").leash.tie(pet.id, 1, pet.pos)
	for i in 5:
		Omg.sim_step()
	_sweep()
	town.people.forget_ways()
	var snap: Dictionary = bytes_to_var(var_to_bytes(Omg.saves.snapshot()))
	var before: Dictionary = bytes_to_var(var_to_bytes(_states()))
	_run()
	var on: Dictionary = bytes_to_var(var_to_bytes(_states()))
	# Derselbe Zustand, einmal in die laufende Welt und einmal in eine neue Welt geladen.
	for m: OmgModule in Omg.mod("net")._synced():
		if before.has(m.id()):
			m.sync_apply(bytes_to_var(var_to_bytes(before[m.id()])))
	town.people.forget_ways()
	Omg.tick = snap.tick
	_compare("nach Berichtigung", before, _states())
	_run()
	_compare("Berichtigung und 200 Takte", on, _states())
	Omg.saves.restore(bytes_to_var(var_to_bytes(snap)))
	Omg.mod("life").sync_apply(bytes_to_var(var_to_bytes(before.life)))
	_compare("nach dem Laden", before, _states())
	_run()
	_compare("Laden und 200 Takte", on, _states())
	Omg.end_world()


func _run() -> void:
	for i in 200:
		if i == 60:
			Omg.mod("tales").pick("fence", "start", "wrestle")
		if i == 120:
			Omg.mod("miracles").cast("food", Omg.mod("mishaps").now.pos, true)
		Omg.sim_step()
		_sweep()
	eq(Omg.mod("mishaps").now.step, "true", "das Zeichen hat gewirkt")


## Lose Dinge folgen der Physik und sind nicht wiederholbar. Nur das eine, um das die Leute stehen, bleibt.
func _sweep() -> void:
	for t in Omg.mod("things").list.duplicate():
		if t.id != Omg.mod("mishaps").now.id:
			Omg.mod("things").remove(t)
