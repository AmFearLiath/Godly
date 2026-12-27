extends Node
## Spielt den echten Ablauf nach und fotografiert ihn. Aufruf:
## sh tools/bild.sh ablauf <name> plan="intro:4,intro:20,menu,settings,play,pause"

var pics: Array[Image] = []
var _last := Vector2.ONE * 0.5


func _ready() -> void:
	var plan: String = Omg.args.get("plan", "menu")
	var shell := Omg.mod("shell")
	if not plan.begins_with("intro"):
		Omg.args["menu"] = "1"
	get_window().move_to_center()
	await get_tree().process_frame
	shell.open()
	var t0 := Time.get_ticks_msec()
	while shell.state == "":
		await get_tree().process_frame
	t0 = Time.get_ticks_msec()
	for step in plan.split(","):
		var p := step.split(":")
		match p[0]:
			"intro":
				while Time.get_ticks_msec() - t0 < float(p[1]) * 1000.0:
					await get_tree().process_frame
			"skip":
				shell._intro.skip()
			"wait":
				await get_tree().create_timer(float(p[1])).timeout
				continue
			"menu":
				await get_tree().create_timer(1.6).timeout
			"set":
				# set:<einstellung>:<wert>
				var old: Variant = Omg.config.get_value(p[1])
				Omg.config.set_value(p[1], int(p[2]) if old is int else p[2])
				continue
			"press":
				# press:<textschlüssel> drückt den Knopf mit diesem Text
				for b in shell.root.find_children("*", "Button", true, false):
					if b.is_visible_in_tree() and b.text == OmgLoc.t(p[1]):
						b.pressed.emit()
						break
				await get_tree().create_timer(0.3).timeout
				continue
			"new", "settings", "credits", "load", "multi", "host":
				shell._open_page(p[0])
				await get_tree().create_timer(0.3).timeout
			"play":
				shell.play({"guide": p.size() > 1})
				await get_tree().create_timer(5.5).timeout
			"pause":
				shell.pause()
				await get_tree().create_timer(0.3).timeout
			"cmd":
				print(Omg.tools.run(p[1].replace("_", " ")))
				await get_tree().create_timer(1.0).timeout
				continue
			"key":
				var k := InputEventKey.new()
				k.keycode = OS.find_keycode_from_string(p[1])
				k.pressed = true
				Input.parse_input_event(k)
				await get_tree().create_timer(0.2).timeout
				continue
			"look":
				# look:<ziel>:<abstand>
				Omg.mod("camera").fly(_find(p[1]), float(p[2]), 0.4, float(p[3]) if p.size() > 3 else 0.5, float(p[4]) if p.size() > 4 else -1.0)
				await get_tree().create_timer(1.0).timeout
				continue
			"on":
				# on:<ziel>[:press|release] bewegt die Maus auf ein Weltziel
				var q: Vector2 = Omg.mod("camera").node.unproject_position(_find(p[1])) / get_viewport().get_visible_rect().size
				await _mouse(PackedStringArray(["mouse", str(q.x), str(q.y), p[2] if p.size() > 2 else ""]))
				await get_tree().create_timer(0.25).timeout
				continue
			"bring":
				# bring:<ort> setzt die erste Kreatur dorthin
				for c in Omg.mod("life").list.values():
					c.pos = _find(p[1])
					c.was = c.pos
					c.phase = "think"
					break
				await get_tree().create_timer(0.3).timeout
				continue
			"rub":
				# langsam über die Stelle streichen
				var c := _last
				for i in int(p[1]):
					await _mouse(PackedStringArray(["mouse", str(c.x + sin(i * 0.35) * 0.022), str(c.y), ""]))
				continue
			"say":
				print(_state())
				continue
			"mouse":
				# Echte Mauseingabe: mouse:x:y bewegt, press und release klicken.
				await _mouse(p)
				await get_tree().create_timer(0.12).timeout
				continue
			"tool":
				var dev := Omg.mod("devtools")
				if dev.root == null or not dev.root.visible:
					dev.toggle()
				dev.tabs.current_tab = Omg.tools.panels.keys().find(p[1])
				await get_tree().create_timer(0.8).timeout
			"shot":
				await get_tree().create_timer(0.1).timeout
		for i in 3:
			await get_tree().process_frame
		pics.append(get_viewport().get_texture().get_image())
	var w := int(Omg.args.get("w", "1500"))
	var cols := mini(int(Omg.args.get("cols", "2")), pics.size())
	var cell := Vector2i(w / cols, w / cols * pics[0].get_height() / pics[0].get_width())
	var sheet := Image.create(cell.x * cols, cell.y * ceili(float(pics.size()) / cols), false, pics[0].get_format())
	for i in pics.size():
		pics[i].resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(pics[i], Rect2i(Vector2i.ZERO, cell), Vector2i((i % cols) * cell.x, i / cols * cell.y))
	sheet.save_png(str(Omg.args.out))
	Omg.mod("shell").quit()


## mouse:<x>:<y>[:press|release|hold[:bild]] mit Bildanteilen 0..1
func _mouse(p: PackedStringArray) -> void:
	var from := _last * Vector2(get_window().size)
	_last = Vector2(float(p[1]), float(p[2]))
	var at := Vector2(float(p[1]), float(p[2])) * Vector2(get_window().size)
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = at - from
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0
	Input.parse_input_event(m)
	await get_tree().process_frame
	if p.size() > 3 and p[3] in ["press", "release"]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = p[3] == "press"
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if b.pressed else 0
		b.position = at
		b.global_position = at
		Input.parse_input_event(b)
	for i in 4:
		await get_tree().process_frame


func _find(what: String) -> Vector3:
	var town := Omg.mod("settlement")
	var life := Omg.mod("life")
	match what:
		"creature":
			for c in life.list.values():
				return c.pos + Vector3(0, 2.0, 0)
		"person":
			var from: Vector3 = Omg.mod("camera").focus
			var id := 0
			for r in [6.0, 15.0, 30.0, 60.0]:
				id = town.people.pick(from.x, from.z, r) if id <= 0 else id
			return town.person(id).pos
		"store":
			return Omg.mod("structures").list[town.towns[0].store].at.origin
		"tree":
			var f := Omg.mod("flora")
			var at: Vector3 = Omg.mod("camera").focus
			var pick := -1
			var town_at: Vector3 = Omg.mod("terrain").place("village")
			for id in f.around(at, 200.0, "wood"):
				if f.size[id] > 0.5 and f.pos[id].distance_to(town_at) > 95.0 and (pick < 0 or f.pos[id].distance_to(at) < f.pos[pick].distance_to(at)):
					pick = id
			return f.pos[pick] + Vector3(0, 2.0, 0)
		"field":
			return town.fields[0] if town.fields.size() > 0 and town.fields[0] is Vector3 else Omg.mod("terrain").place("village")
	return Omg.mod("terrain").place(what)


func _state() -> String:
	var hand := Omg.mod("hand")
	var town := Omg.mod("settlement")
	var s: PackedFloat32Array = town.people.stock(0)
	return "SAY Ziel %s | gehalten %s | Bewohner %d | Lager %s | Kraft %.0f | Achsen %s | Kreatur froh %.2f hält still %.1f" % [hand.label(hand.target) + " " + str(hand.target.get("type")), hand.held, town.people.count(), s, Omg.mod("miracles").power, Omg.mod("alignment").axes, Omg.mod("life").list.values()[0].mind.happiness(), Omg.mod("life").list.values()[0].attend]
