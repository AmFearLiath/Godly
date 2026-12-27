extends Node
## Lädt jedes Skript des Projekts einmal, damit alle Schreibfehler zusammen gemeldet werden.

func _ready() -> void:
	var bad := 0
	var todo: Array[String] = ["res://"]
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for s in DirAccess.get_directories_at(d):
			if not s.begins_with("."):
				todo.append(d.path_join(s))
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var g: GDScript = load(d.path_join(f))
				if g == null or not g.can_instantiate():
					bad += 1
					print("FEHLER ", d.path_join(f))
	print("geprüft, fehlerhaft: ", bad)
	get_tree().quit(1 if bad else 0)
