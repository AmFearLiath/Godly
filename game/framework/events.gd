class_name OmgEvents
extends RefCounted
## Ereignisbus mit angemeldeten Schemata. Module reden nur hierüber oder über
## öffentliche Methoden miteinander, nie über fremde Interna.

const KEEP := 256

## Name -> {fields: {feld: TYPE_*}, module: String}
var schemas: Dictionary = {}
## Die letzten Ereignisse für Inspektor, Chronik und Tests.
var history: Array[Dictionary] = []

var _listeners: Dictionary = {}
var _serial := 0


## Meldet ein Ereignis an. `fields` ordnet jedem Feld einen TYPE_*-Wert zu.
func define(event: String, fields: Dictionary, module: String = "core") -> void:
	schemas[event] = {"fields": fields, "module": module}


func on(event: String, fn: Callable) -> void:
	if not _listeners.has(event):
		_listeners[event] = []
	_listeners[event].append(fn)


func off(event: String, fn: Callable) -> void:
	if _listeners.has(event):
		_listeners[event].erase(fn)


## Verschickt ein Ereignis sofort. Gibt false zurück, wenn es dem Schema widerspricht.
func send(event: String, data: Dictionary = {}) -> bool:
	var fault := check(event, data)
	if fault != "":
		push_error("Ereignis %s: %s" % [event, fault])
		return false
	_serial += 1
	history.append({"n": _serial, "event": event, "data": data, "ms": Time.get_ticks_msec()})
	if history.size() > KEEP:
		history.pop_front()
	for fn: Callable in _listeners.get(event, []).duplicate():
		if fn.is_valid():
			fn.call(data)
		else:
			_listeners[event].erase(fn)
	return true


## Leerer Text, wenn `data` zum Schema passt, sonst die Beschreibung des Fehlers.
func check(event: String, data: Dictionary) -> String:
	if not schemas.has(event):
		return "nicht angemeldet"
	var fields: Dictionary = schemas[event].fields
	for f in fields:
		if not data.has(f):
			return "Feld %s fehlt" % f
		var want: int = fields[f]
		var got := typeof(data[f])
		if got != want and not (want == TYPE_FLOAT and got == TYPE_INT) and want != TYPE_NIL:
			return "Feld %s hat Typ %s statt %s" % [f, type_string(got), type_string(want)]
	return ""
