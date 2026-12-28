extends Node
## Rechnet die Zwischenstufen aller Bauteile und Gegenstände vor (siehe framework/lods.gd).
## Aufruf: sh tools/stufen.sh, immer nach neuen oder geänderten Modellen in assets/models/build und decor.


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OmgLods.STORE))
	var build := Omg.mod("structures")
	for dir in ["build", "decor"]:
		for f in ResourceLoader.list_directory("res://assets/models/" + dir):
			if f.ends_with(".glb"):
				build.mesh(("decor_" if dir == "decor" else "") + f.get_basename())
	var table: Dictionary = OmgLods.fresh.duplicate()
	var store := Resource.new()
	store.set_meta("table", table)
	ResourceSaver.save(store, OmgLods.STORE, ResourceSaver.FLAG_COMPRESS)
	print("%d Netze, %d kB" % [table.size(), FileAccess.get_file_as_bytes(OmgLods.STORE).size() / 1024])
	get_tree().quit()
