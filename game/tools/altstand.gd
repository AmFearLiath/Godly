extends Node
## Lädt die Kopie eines Spielstands und lässt die Welt eine Weile laufen; prüft, ob alte Stände noch taugen.
## Aufruf: sh tools/altstand.sh <datei.omg>


func _ready() -> void:
	await get_tree().process_frame
	if not Omg.saves.load_slot("auto"):
		print("FEHLER Spielstand lässt sich nicht laden")
		get_tree().quit(1)
		return
	var town := Omg.mod("settlement")
	var before: int = town.people.count()
	print("geladen: Takt %d, %d Bewohner, %d Bauten" % [Omg.tick, before, Omg.mod("structures").list.size()])
	for i in 600:
		Omg.sim_step()
	var near := 0
	for f in Omg.mod("finds").list.values():
		near += Omg.mod("structures").near(f.at, 3.0).size()
	print("nach 60 s: %d Bewohner, %d Funde, davon %d auf Häusern" % [town.people.count(), Omg.mod("finds").list.size(), near])
	for b in Omg.mod("structures").list.values():
		if b.kind == "bridge":
			var at: Vector3 = b.at.origin
			print("Brücke: %s, Planken %.1f m über dem Grund" % ["begehbar" if town.people.passable(at.x, at.z) == 4 else "FEHLER kein Weg", town.people.height(at.x, at.z) - Omg.mod("terrain").height(at.x, at.z)])
	Omg.saves.save("neu")
	print("ok" if Omg.saves.load_slot("neu") else "FEHLER erneut gespeicherter Stand")
	get_tree().quit(0)
