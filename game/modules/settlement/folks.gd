class_name OmgFolks
extends RefCounted
## Völker: Bauweise, Namen, Vorlieben. Alles Inhaltliche steht in `folks.json`.
##
## Die Herkunft steckt in der Familiennummer eines Bewohners (Volk × 64 + Name). So bleibt sie erhalten,
## wenn jemand umzieht, vererbt sich und kommt ohne neuen Eintrag im Spielstand aus.

const SPAN := 64

static var info: Dictionary = {}
static var _order: Array = []


static func read() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://modules/settlement/folks.json"))
	_order = info.keys()
	_order.sort_custom(func(a: String, b: String) -> bool: return info[a].id < info[b].id)


static func names() -> Array:
	return _order


## Volk eines Dorfs. Dörfer aus älteren Spielständen gehören zum Talvolk.
static func of(town: Dictionary) -> Dictionary:
	return info[town.get("folk", "vale")]


static func of_family(family: int) -> String:
	return _order[clampi(family / SPAN, 0, _order.size() - 1)]


## Familiennummer für ein Volk.
static func family(folk: String, n: int) -> int:
	return int(info[folk].id) * SPAN + n % SPAN


## Trägt Volk und Bauweise in die Beschreibung eines Dorfs ein. `own` ist das Volk des Spielers;
## das erste freie Dorf gehört immer zum anderen, das Dorf des Rivalen bleibt aus Stein.
## `kin` legt für einzelne Dörfer (Nummer als Text) ein anderes Volk fest.
static func assign(specs: Array, own: String, kin := {}) -> Array:
	var other: String = "mist" if own == "vale" else "vale"
	var out: Array = []
	for s: Dictionary in specs:
		var t := s.duplicate()
		if int(t.god) == 1:
			t.folk = "vale"
		else:
			t.folk = str(kin.get(str(int(t.id)), own if int(t.id) == 0 or int(t.id) % 4 == 3 else other))
			if t.folk != "vale" or int(t.id) == 0:
				t.style = info[t.folk].style
				t.rough = info[t.folk].rough
		out.append(t)
	return out
