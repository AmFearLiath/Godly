extends OmgTest
## Anschluss des Studios: Es läuft im echten Spielkern, mit denselben Modulen und demselben Takt.


func test_connected() -> void:
	ok(Omg.args.has("atelier"), "Startparameter gesetzt")
	ok(OmgModules.ATELIER in OmgModules.folders(Omg.args), "Studio-Ordner wird durchsucht")
	ok(Omg.modules.problems.is_empty(), "alle Module geladen: %s" % [Omg.modules.problems])


## Zweimal dieselbe Welt, von Hand getaktet: jedes Modul endet im selben Zustand. Darauf baut das Simulationslabor.
func test_same_world_twice() -> void:
	var params: Dictionary = Omg.mod("worlds").params({"map": "random", "seed": "77", "people": 80}, {"hour": 9.0})
	var ends: Array[Dictionary] = []
	for i in 2:
		Omg.begin_world(params)
		for n in 900:
			Omg.sim_step()
		eq(Omg.tick, 900, "Takte gezählt")
		# Als Kopie über Bytes, sonst zeigten beide Stände auf dieselben Listen.
		ends.append(bytes_to_var(var_to_bytes(Omg.saves.snapshot().modules)))
		Omg.end_world()
	for id in ends[0]:
		var d := OmgModule.differ(ends[0][id], ends[1].get(id))
		ok(d == "", "gleicher Startwert, gleiches Ergebnis: %s%s" % [id, d])
	note("%d Module verglichen" % ends[0].size())
