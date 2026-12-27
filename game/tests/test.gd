class_name OmgTest
extends Node
## Basis aller Testgruppen. Jede Methode `test_*` ist ein Test und darf `await` nutzen.

var failures: Array[String] = []
var checks := 0
var current := ""
## Messwerte, die der Läufer mit ausgibt.
var notes: Array[String] = []


## Läuft vor und nach jedem Test der Gruppe.
func before() -> void:
	pass


func after() -> void:
	pass


func ok(cond: bool, what: String) -> bool:
	checks += 1
	if not cond:
		failures.append("%s: %s" % [current, what])
	return cond


func eq(got: Variant, want: Variant, what: String) -> bool:
	return ok(got == want, "%s, erhalten %s, erwartet %s" % [what, got, want])


func near(got: float, want: float, tol: float, what: String) -> bool:
	return ok(absf(got - want) <= tol, "%s, erhalten %.4f, erwartet %.4f +- %.4f" % [what, got, want, tol])


func note(text: String) -> void:
	notes.append("%s: %s" % [current, text])


## Startet eine Testwelt und lässt `seconds` Simulationszeit ohne Bild vergehen.
func simulate(seconds: float) -> void:
	for i in int(seconds * Omg.SIM_HZ):
		Omg.sim_step()
