class_name OmgPrologue
extends OmgArrival
## Vorspann eines Kapitels: dieselben Mittel wie die Startsequenz, die Bilder kommen aus `chapters.json`.
##
## Bild: `for` Mindestdauer, `at` Ort (village, temple, nest, pet, town:<nummer>), `far`, `turn` und `tilt`
## jeweils [Anfang, Ende], `head` zeigt den Titel, `tell` erzählt, `say` lässt die Berater reden
## ([wer, Haltung]), `mood` färbt das Licht, `sound` und `play` geben einen Klang dazu.

var chapter := ""


func _script() -> Array:
	var out: Array = []
	var shots: Array = Omg.mod("campaign").chapters[chapter].prologue
	for i in shots.size():
		out.append([float(shots[i].for), _shoot.bind(shots[i], i + 1)])
	return out


func _cast() -> void:
	super()
	_vigil = false
	for c in _stage.get_children():
		if c is MultiMeshInstance3D and c != _petals:
			c.hide()


func _shoot(s: Dictionary, n: int) -> void:
	if s.at == "pet":
		if _pet == null:
			return _next()
		_creature()
		Omg.mod("advisors").clear()
	else:
		var at := _spot(str(s.at))
		var slow := maxf(float(s.for) * 1.5, 6.0)
		var tilt: Array = s.get("tilt", [0.36, 0.36])
		_cam(at, float(s.far[0]), _facing(float(s.turn[0])), float(tilt[0]), 0.0)
		_cam(at, float(s.far[1]), _facing(float(s.turn[1])), float(tilt[1]), slow)
	_vision(float(s.get("mood", 0.0)))
	if s.has("sound"):
		_sound(s.sound, -9.0)
	if s.has("play") and Omg.mod("fx") != null:
		Omg.mod("fx").play(s.play, Omg.mod("camera").focus, 1.0, 4.0)
	var key := "campaign.%s." % chapter
	if s.get("head", false):
		_headline(key + "title", key + "motto", float(s.for))
	if s.get("tell", false):
		_narrate(key + "pro.%d" % n)
	var lines: Array = []
	for i in s.get("say", []).size():
		lines.append([s.say[i][0], s.say[i][1], key + "pro.%d.%d" % [n, i + 1]])
	if not lines.is_empty():
		_talk(lines)


func _spot(what: String) -> Vector3:
	match what.get_slice(":", 0):
		"town":
			var t: Dictionary = Omg.mod("settlement").town(int(what.get_slice(":", 1)))
			return t.center if not t.is_empty() else _village
		"temple": return _temple
		"nest": return Omg.mod("terrain").place("nest")
	return _village
