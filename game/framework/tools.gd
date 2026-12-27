class_name OmgTools
extends RefCounted
## Verzeichnis der Entwicklerwerkzeuge. Module melden ihre Tafeln hier an, das
## Werkzeugfenster baut sich daraus auf.

## id -> {title: Textschlüssel, group: Textschlüssel, build: Callable() -> Control}
var panels: Dictionary = {}
## Name -> {fn: Callable(args: Array) -> String, help: Textschlüssel}
var commands: Dictionary = {}


func add_panel(id: String, title: String, group: String, build: Callable) -> void:
	panels[id] = {"title": title, "group": group, "build": build}


func add_command(name: String, help: String, fn: Callable) -> void:
	commands[name] = {"help": help, "fn": fn}


func run(line: String) -> String:
	var p := Array(line.strip_edges().split(" ", false))
	if p.is_empty():
		return ""
	var name = p.pop_front()
	if not commands.has(name):
		return OmgLoc.t("core.command.unknown", {"name": name})
	return str(commands[name].fn.call(p))
