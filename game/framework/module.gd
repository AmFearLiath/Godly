class_name OmgModule
extends Node
## Basisklasse aller Module. Ein Modul besteht aus `module.json` und einem Skript,
## das diese Klasse erweitert. Alle Methoden sind freiwillig überschreibbar.

var manifest: Dictionary = {}


func id() -> String:
	return str(manifest.get("id", ""))


## Ereignisse, Einstellungen, Werkzeuge und Rechte anmelden. Andere Module
## sind hier erst teilweise bereit.
func setup() -> void:
	pass


## Alle Module sind angemeldet; hier Verbindungen zu anderen Modulen knüpfen.
func start() -> void:
	pass


func stop() -> void:
	pass


## Eine Welt wird aufgebaut. `params` enthält mindestens `seed`.
func world_begin(_params: Dictionary) -> void:
	pass


## Alle Module haben ihre Welt aufgebaut.
func world_ready() -> void:
	pass


func world_end() -> void:
	pass


## Fester Simulationstakt. Nur Module mit `"ticks": true` im Manifest.
func sim_tick(_dt: float) -> void:
	pass


## Zustand für den Spielstand; nur einfache Werte, keine Objekte.
func save_state() -> Dictionary:
	return {}


func load_state(_state: Dictionary) -> void:
	pass


## Fassung des eigenen Speicherformats. Bei Änderung erhöhen und `migrate` pflegen.
func state_version() -> int:
	return 1


func migrate(state: Dictionary, _from: int) -> Dictionary:
	return state
