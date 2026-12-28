extends Node
## Setzt alle Kataloge und Sprachdateien ins gemeinsame Format (Vertrag V-02), ohne Inhalte zu ändern:
## sh tools/godot.sh --headless res://tools/inhalte.tscn -- atelier [pruefen]
## Mit `pruefen` wird nur gemeldet, welche Dateien abweichen.


func _ready() -> void:
	var dry := Omg.args.has("pruefen")
	var files: Array[String] = []
	for e: Dictionary in Omg.content.list():
		files.append(e.file)
	for m in Omg.content.modules():
		files.append(Omg.content.module_dir(m).path_join("content.json"))
		for l in Omg.content.languages():
			files.append(Omg.content.module_dir(m).path_join("locale/%s.json" % l))
	var off := 0
	for path in files:
		if not FileAccess.file_exists(path):
			continue
		var raw := FileAccess.get_file_as_string(path)
		var got := OmgContent.parse_json(raw, path)
		if not got.ok:
			print("[FEHLER] %s, Zeile %d" % [path, got.fault.args.line])
			continue
		var out := OmgContent.format(got.data)
		if out == raw:
			continue
		if OmgModule.differ(got.data, OmgContent.parse_json(out, path).data) != "":
			print("[FEHLER] %s ginge nicht unverändert zurück" % path)
			continue
		off += 1
		print(("weicht ab: " if dry else "gesetzt: ") + path)
		if not dry:
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string(out)
			f.close()
	print("[ok] %d von %d Dateien %s" % [off, files.size(), "weichen ab" if dry else "gesetzt"])
	get_tree().quit()
