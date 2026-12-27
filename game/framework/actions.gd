class_name OmgActions
extends RefCounted
## Alle Ursachen, die die Welt verändern: Handgriffe, Wunder, Aufprälle.
##
## Module melden Handlungen an und rufen sie über `request` auf. Im Solospiel laufen
## sie sofort; im Netz schickt der Client nur den Wunsch, der Server prüft ihn, führt
## ihn aus und verteilt ihn mit Taktnummer. So bleiben alle Welten gleich.

## Wird vor der Ausführung gemeldet; der Server schreibt hier mit.
signal running(name: String, args: Dictionary, who: int)
signal ran(name: String, who: int, result: Variant)

## Name -> {fn(args, who), check(args, who) -> bool, right, rate}
var table: Dictionary = {}
## Kennung des Spielers an diesem Rechner. 0 steht für die Welt selbst.
var me := 1
## Auf dem Client gesetzt: Callable(name, args), das den Wunsch verschickt.
var transport := Callable()

var _depth := 0


## `info`: check(args, who) prüft und berichtigt fremde Angaben, right ist das nötige
## Recht, rate begrenzt Aufrufe je Sekunde, world = true verbietet Spielern den Aufruf.
func define(name: String, fn: Callable, info: Dictionary = {}) -> void:
	var e := info.duplicate()
	e.fn = fn
	table[name] = e


func request(name: String, args: Dictionary = {}) -> Variant:
	if transport.is_valid():
		transport.call(name, args)
		return null
	return run(name, args, me)


## Führt eine Handlung aus, ohne nach Rechten zu fragen.
func run(name: String, args: Dictionary, who: int) -> Variant:
	if not table.has(name):
		return null
	if _depth == 0:
		running.emit(name, args, who)
	_depth += 1
	var r: Variant = table[name].fn.call(args, who)
	_depth -= 1
	ran.emit(name, who, r)
	return r
