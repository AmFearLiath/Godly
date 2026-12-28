class_name OmgModule
extends Node
## Basisklasse aller Module. Ein Modul besteht aus `module.json` und einem Skript,
## das diese Klasse erweitert. Alle Methoden sind freiwillig überschreibbar.

var manifest: Dictionary = {}
var _feeds: Dictionary = {}             ## Katalog -> Empfänger, siehe use_content


func id() -> String:
	return str(manifest.get("id", ""))


## Eigenen Katalog aus der Inhaltsschicht beziehen: `into` bekommt eine Kopie, die dem Modul gehört.
## Ändert sich der Katalog im Studio, kommt die neue Fassung von selbst. `now` = false meldet nur an.
func use_content(catalogue: String, into: Callable, now := true) -> void:
	var key := id() + "/" + catalogue
	_feeds[key] = into
	if now:
		into.call(Omg.content.copy(key))


## Ein Katalog hat sich geändert, etwa durch einen Entwurf im Studio.
func content_changed(key: String) -> void:
	if _feeds.has(key):
		_feeds[key].call(Omg.content.copy(key))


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


## Esc im Spiel: das oberste eigene Fenster oder Werkzeug schließen. `true` heißt, es war etwas offen;
## erst wenn kein Modul mehr etwas zu schließen hat, erscheint das Pausenmenü.
func dismiss() -> bool:
	return false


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


## Zustand für den Netzabgleich. Wer hier weniger liefert als im Spielstand,
## überschreibt auch `sync_apply`.
func sync_state() -> Dictionary:
	return save_state()


func sync_apply(state: Dictionary) -> void:
	load_state(state)


## Prüfsumme des abgeglichenen Zustands; bei großen Daten durch eine schnelle ersetzen.
func sync_hash() -> int:
	return hash(var_to_bytes(sync_state()))


## Wahr, wenn der Netzabgleich mehr umfasst als der Spielstand; neue Mitspieler
## bekommen dann beides.
func sync_extra() -> bool:
	return false


## Wahr, wenn das Modul nichts zu speichern hat und beim Abgleich fehlt.
func save_state_empty() -> bool:
	return save_state().is_empty()


## Erster Unterschied zweier Zustände als lesbarer Pfad.
static func differ(a: Variant, b: Variant, path := "") -> String:
	if typeof(a) != typeof(b):
		return "%s: Typ %s gegen %s" % [path, type_string(typeof(a)), type_string(typeof(b))]
	if a is Dictionary:
		if a.keys() != b.keys():
			return "%s: Schlüssel %s gegen %s" % [path, str(a.keys()).left(120), str(b.keys()).left(120)]
		for k in a:
			var d := differ(a[k], b[k], "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	if a is Array or typeof(a) >= TYPE_PACKED_BYTE_ARRAY:
		if a == b:
			return ""
		if a.size() != b.size():
			return "%s: %d gegen %d Einträge" % [path, a.size(), b.size()]
		for i in a.size():
			var d := differ(a[i], b[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	return "" if a == b else "%s: %s gegen %s" % [path, str(a).left(60), str(b).left(60)]
