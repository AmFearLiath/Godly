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
				Omg.config.set_value(p[1], p[2] == "true" if old is bool else int(p[2]) if old is int else p[2])
				continue
			"press":
				# press:<textschlüssel> drückt den Knopf mit diesem Text
				for b in get_tree().root.find_children("*", "Button", true, false):
					if b.is_visible_in_tree() and b.text == OmgLoc.t(p[1]):
						b.pressed.emit()
						break
				await get_tree().create_timer(0.3).timeout
				continue
			"new", "settings", "credits", "load", "multi", "host":
				shell._open_page(p[0])
				await get_tree().create_timer(0.3).timeout
			"play":
				# play[:brumm|ringel|guide]
				var pet_kind: String = p[1] if p.size() > 1 and OmgGenome.species.has(p[1]) else OmgGenome.FIRST
				shell.play({"guide": p.size() > 1 and p[1] == "guide", "creature_kind": pet_kind})
				await get_tree().create_timer(5.5).timeout
			"arrive":
				# arrive[:<wert>=<angabe>…] beginnt eine neue Welt mit der Startsequenz
				var begin := {}
				for e in p.slice(1):
					begin[e.get_slice("=", 0)] = float(e.get_slice("=", 1)) if e.get_slice("=", 1).is_valid_float() else e.get_slice("=", 1)
				shell.play(Omg.mod("worlds").params(begin, begin.merged({"arrival": true, "guide": begin.has("guide")}, true)))
				while shell.state != "arrival":
					await get_tree().process_frame
				continue
			"stars":
				# stars[:kapitel] öffnet den Sternenpfad; ein zweites Mal geht er zu diesem Kapitel
				if shell._path == null:
					shell.star_path(p[1] if p.size() > 1 else "")
				elif p.size() > 1:
					shell._path.go(Omg.mod("campaign").order.find(p[1]))
				await get_tree().create_timer(0.3).timeout
				continue
			"chapter":
				# chapter:<id> beginnt ein Kapitel ohne Tierwahl mit seinem Vorspann
				shell.play(Omg.mod("campaign").params(p[1]))
				while shell.state != "arrival":
					await get_tree().process_frame
				continue
			"ending":
				# ending:<good|even|bad>[:<good|bad>] zeigt das Ende des laufenden Kapitels
				var closing := {"end": p[1], "how": p[2] if p.size() > 2 else "", "days": 14, "folk": 63, "good": 5, "bad": 2, "heir": {}}
				shell._on_passed(Omg.world.campaign, closing)
				while shell.state != "ending":
					await get_tree().process_frame
				await get_tree().create_timer(4.0).timeout
				continue
			"scene":
				# scene:<nummer>[:<sekunden>] springt in der Startsequenz zu einem Bild und lässt es so lange laufen
				while shell._arrival._at < int(p[1]):
					shell._arrival._next()
					await get_tree().create_timer(0.05).timeout
				await get_tree().create_timer(float(p[2]) if p.size() > 2 else 3.0).timeout
				continue
			"book":
				# book[:seite] schlägt das Götterbuch auf oder schließt es
				if p.size() > 1:
					Omg.mod("book").open(p[1])
				else:
					Omg.mod("book").close()
				await get_tree().create_timer(0.8).timeout
				continue
			"path":
				# path[:zu] öffnet oder schließt „Dein Weg“
				if p.size() > 1:
					Omg.mod("book").close()
				else:
					Omg.mod("ascent").open()
				await get_tree().create_timer(0.8).timeout
				continue
			"welt":
				# welt:<startwert>[:<einstellung>=<wert>…] spielt eine erzeugte Welt
				var pick := {"map": "random", "seed": p[1]}
				for e in p.slice(2):
					pick[e.get_slice("=", 0)] = float(e.get_slice("=", 1))
				shell.play(Omg.mod("worlds").params(pick))
				await get_tree().create_timer(5.5).timeout
			"pause":
				shell.pause()
				await get_tree().create_timer(0.3).timeout
			"days":
				# days:<n> lässt so viele Tage im Zeitraffer vergehen
				for i in int(float(p[1]) * 4800.0):
					Omg.sim_step()
					if i % 60 == 0:
						await get_tree().process_frame
				continue
			"panel":
				# panel:<seite> öffnet oder schließt das Entwicklerfenster auf dieser Seite, z. B. panel:mishaps
				var tool := Omg.mod("devtools")
				tool.toggle()
				if p.size() > 1:
					tool.tabs.current_tab = Omg.tools.panels.keys().find(p[1])
				await get_tree().create_timer(0.8).timeout
				continue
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
			"quest":
				# quest:<id> beginnt eine Aufgabe sofort
				Omg.mod("quests").go = true
				Omg.mod("quests").open.clear()
				Omg.mod("quests")._begin(p[1])
				await get_tree().create_timer(0.4).timeout
				continue
			"rival":
				# rival:<ort> weckt Grollmar und schickt seine Hand dorthin
				var f := Omg.mod("faith")
				f.wake()
				f.foe.pos = _find(p[1]) + Vector3.UP * 17.0
				f.foe.plan = {"why": "woo", "kind": "food", "at": _find(p[1]), "wait": 60}
				await get_tree().create_timer(0.6).timeout
				continue
			"raid":
				# raid:<abstand> lässt die Angreifer kurz vor dem Haus erscheinen
				var f := Omg.mod("faith")
				var town := Omg.mod("settlement")
				f.wake()
				f._raid()
				var h: Vector3 = Omg.mod("structures").list[f.foe.raid.house].at.origin
				var n := 0
				for id in town.people.ids():
					var m: Dictionary = town.person(id)
					if m.town == f.foe.raid.from and m.job == 8:
						n += 1
						town.people.release(id, h.x + float(p[1]) + n % 4 * 1.4, h.z + n / 4 * 1.4, 0.0, 0.0)
				town.people.set_target(f.foe.raid.from, f.foe.raid.site)
				await get_tree().create_timer(0.3).timeout
				continue
			"plans":
				# plans:<bau> öffnet die Baureihe und nimmt einen Bau in die Hand
				Omg.mod("hud").open_plans(true)
				Omg.mod("plans").arm(p[1])
				await get_tree().create_timer(0.3).timeout
				continue
			"land":
				# land:<werkzeug> öffnet die Landformung mit diesem Werkzeug
				Omg.mod("land").bar.open(true)
				Omg.mod("land").arm(p[1])
				await get_tree().create_timer(0.3).timeout
				continue
			"shape":
				# shape:<werkzeug>:<ziel>:<dx>:<dz>:<größe>:<tupfer>[:<nach dx>:<nach dz>] formt Land wie mit gehaltener Taste
				var ground := Omg.mod("terrain")
				var c := _find(p[2])
				var a: Vector3 = ground.on(c.x + float(p[3]), c.z + float(p[4]))
				var b: Vector3 = ground.on(c.x + float(p[7]), c.z + float(p[8])) if p.size() > 8 else a
				Omg.mod("miracles").power = 300.0
				var slow := 0.0
				var worst := 0.0
				for i in int(p[6]):
					var began := Time.get_ticks_usec()
					Omg.actions.request("shape", {"tool": p[1], "at": a, "to": b, "radius": float(p[5]), "power": 1.0, "new": i == 0})
					slow = maxf(slow, (Time.get_ticks_usec() - began) / 1000.0)
					for k in 7:
						var drew := Time.get_ticks_usec()
						await get_tree().process_frame
						worst = maxf(worst, (Time.get_ticks_usec() - drew) / 1000.0)
				print("shape %s: Tupfer höchstens %.1f ms, längstes Bild %.1f ms, Kraft %.0f" % [p[1], slow, worst, Omg.mod("miracles").power])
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
			"lift":
				# lift hebt die erste Kreatur hoch; sie folgt danach der Maus
				for c in Omg.mod("life").list.values():
					c.mind.mood.bond = 0.9
					Omg.actions.request("creature_lift", {"id": c.id})
					break
				await get_tree().create_timer(1.2).timeout
				continue
			"cross":
				# cross schickt Leute vom Dorfufer über die Brücke; Ziel: bau-bridge
				var folk: Object = Omg.mod("settlement").people
				var e: Array = Omg.mod("terrain").info.get("bridge", [54.4, 202.6, 78.0, 207.2])
				var a := Vector2(e[0], e[1])
				var u := (Vector2(e[2], e[3]) - a).normalized()
				var goal := Vector2(e[2], e[3]) + u * 22.0
				folk.set_site(990001, 0, goal.x, goal.y, 3.0, 40, 0.0, 0)
				var n := 0
				for k in folk.ids():
					if folk.info_f(k)[3] > 17.0 and folk.info_f(k)[3] < 55.0 and n < 16:
						var on: Vector2 = a - u * (4.0 + n % 4 * 3.0) + u.orthogonal() * (n - 7.5) * 1.4
						folk.release(k, on.x, on.y, 0.0, 0.0)
						n += 1
				await get_tree().create_timer(2.2).timeout
				print("Unterwegs ", folk.rally(990001, 90.0, 40))
				Omg.mod("discovery").reveal(Vector3(goal.x, 0, goal.y), 70.0)
				continue
			"crop":
				# crop:<reife>:<geerntet>:<abstand>[:<frucht>] setzt den Stand aller Felder und schaut auf eines davon
				var farm := Omg.mod("settlement")
				var pick: Dictionary = farm.fields[0]
				for f in farm.fields:
					f.ripe = float(p[1])
					f.cut = float(p[2])
					pick = f if p.size() > 4 and f.kind == p[4] else pick
				Omg.mod("discovery").reveal(pick.at, 90.0)
				Omg.mod("camera").jump(pick.at, float(p[3]), 0.4)
				await get_tree().create_timer(1.4).timeout
				continue
			"harbour":
				# harbour:<abstand>[:<winkel>] baut am nächsten Ufer einen Hafen und besetzt ihn sofort mit Fischern
				var port := Omg.mod("settlement")
				var t: Dictionary = port.towns[0]
				var id := 0
				for r in range(40, 420, 6):
					for k in 24 * int(id == 0):
						var at: Vector3 = Omg.mod("terrain").on(t.center.x + cos(k * TAU / 24.0) * r, t.center.z + sin(k * TAU / 24.0) * r)
						if at.y < 1.0 or at.y > 4.0 or id > 0:
							continue
						for i in 8:
							if id == 0 and Omg.mod("works").at_shore(at, i * TAU / 8.0):
								id = port._raise(at, i * TAU / 8.0, "harbour", "wood", t.id)
				var b: Object = Omg.mod("structures").list[id]
				Omg.mod("discovery").reveal(b.at.origin, 90.0)
				await get_tree().create_timer(2.5).timeout
				var spots: Array = Omg.mod("works").fishers.spots(id)
				var n := 0
				for k in port.people.ids():
					var f: PackedFloat32Array = port.people.info_f(k)
					if f[3] > 17.0 and f[3] < 55.0 and n < spots.size():
						port.people.employ(k, OmgFishers.JOB, OmgFishers.SITES + id * 8 + n)
						port.people.release(k, spots[n][0].x, spots[n][0].z, 0.0, 0.0)
						port.people.employ(k, OmgFishers.JOB, OmgFishers.SITES + id * 8 + n)
						n += 1
				print("Angelplätze ", spots.size())
				var tip: Vector3 = b.at * Vector3(0, 0.5, 9.0)
				Omg.mod("camera").jump(tip, float(p[1]) if p.size() > 1 else 16.0, b.yaw + (float(p[2]) if p.size() > 2 else 0.9))
				await get_tree().create_timer(2.0).timeout
				continue
			"climb":
				# climb stellt Leute auf die längste Treppe und lässt sie hinaufgehen; die Kamera schaut von der Seite
				var town := Omg.mod("settlement")
				var run: Array[Transform3D] = []
				for w: Array in town.all_ways():
					var made: Array[Transform3D] = OmgStairs.plan(w[0], w[1], Omg.mod("terrain").height, town.steppable).steps
					run = made if made.size() > run.size() else run
				var top: Vector3 = run[mini(run.size() - 1, 60)].origin
				town.people.set_site(990002, 0, top.x, top.z, 2.0, 40, 0.0, 0)
				var i := 4
				for k in town.people.ids():
					var f: PackedFloat32Array = town.people.info_f(k)
					if f[3] > 17.0 and f[3] < 55.0 and i < mini(run.size(), 40):
						town.people.release(k, run[i].origin.x + (i % 3 - 1) * 0.7, run[i].origin.z, 0.0, 0.0)
						i += 3
				await get_tree().create_timer(2.0).timeout
				print("Auf der Treppe ", town.people.rally(990002, 40.0, 40))
				Omg.mod("discovery").reveal(top, 60.0)
				var mid: Transform3D = run[mini(run.size() - 1, 22)]
				Omg.mod("camera").jump(mid.origin, float(p[1]) if p.size() > 1 else 7.0, mid.basis.get_euler().y + (float(p[2]) if p.size() > 2 else 1.2))
				await get_tree().create_timer(1.3).timeout
				continue
			"wild":
				# wild:<deer|wolf>:<ort> setzt ein Rudel dorthin, wild:raid:<meter> schickt Wölfe so weit vors Dorf,
				# wild:feast legt ihnen Beute hin, wild:hunt schickt die Kreatur auf das Rudel; Ziele: rudel, wolf
				var w: OmgWild = Omg.mod("wild")
				if p[1] in ["deer", "wolf"]:
					var at := _find(p[2])
					w.settle(p[1], Vector2(at.x, at.z), int(p[3]) if p.size() > 3 else 7, 2)
				elif p[1] == "lodge":
					# wild:lodge[:meter] stellt ein Rudel vor die Jagdhütte und die Jäger an ihren Platz; Ziele: jagd, jaeger
					w.hunters.tick()
					var id: int = w.hunters.lodge_of(0)
					var b: Object = Omg.mod("structures").list[id]
					var home := Vector2(b.at.origin.x, b.at.origin.z)
					var mid := Vector2(Omg.mod("settlement").towns[0].center.x, Omg.mod("settlement").towns[0].center.z)
					var spot: Vector2 = w.acts.ashore(home + (home - mid).normalized() * (float(p[2]) if p.size() > 2 else 70.0))
					var h: Dictionary = w.herds[w.settle("deer", spot, 7)]
					h.until = Omg.tick + 3000
					Omg.mod("discovery").reveal(Vector3(spot.x, 0, spot.y), 70.0)
					w.hunters.bands[id].rest = 0
					w.hunters.bands[id].until = 0
					w.hunters._choose(w.hunters.bands[id])
					print("Jagd ", w.hunters.bands[id])
					var folk: Object = Omg.mod("settlement").people
					for k in folk.ids():
						if folk.info_i(k)[3] == 9 and folk.info_i(k)[10] == 0:
							var on: Vector2 = w.hunters.bands[id].at + (home - w.hunters.bands[id].at).normalized() * 34.0
							folk.release(k, on.x + k % 3, on.y + k % 2, 0.0, 0.0)
				elif p[1] == "spear":
					# wild:spear[:abstand] wartet auf den Wurf der Jäger und hält ihn im Flug fest
					var seen := [Vector3.INF]
					var catch := func(e: Dictionary) -> void: seen[0] = e.to
					Omg.events.on("spear", catch)
					var since := Time.get_ticks_msec()
					while seen[0] == Vector3.INF and Time.get_ticks_msec() - since < 45000:
						var now: Dictionary = w.hunters.bands[w.hunters.lodge_of(0)]
						if now.mood == "stalk" and w.herds.has(now.aim):
							var half: Vector2 = now.at.lerp(w.herds[now.aim].mid, 0.45)
							Omg.mod("camera").fly(Omg.mod("terrain").on(half.x, half.y), float(p[2]) if p.size() > 2 else 15.0, 0.3, 0.3, (w.herds[now.aim].mid - now.at).angle())
						await get_tree().create_timer(0.1).timeout
					Omg.events.off("spear", catch)
					print("Wurf ", seen[0])
					continue
				elif p[1] == "hunt":
					var c: OmgCreature = Omg.mod("life").list.values()[0]
					c.age = 9.0
					c.mind.mood.bond = 0.9
					c.mind.need.hunger = 0.9
					var id: int = w.game(c.pos, 200.0)
					print("Jagd ", Omg.actions.request("order", {"creature": c.id, "kind": "hunt", "ref": id, "at": w.place(id), "again": false}))
				else:
					var h: Dictionary = w.herds.values().filter(func(o: Dictionary) -> bool: return o.kind == "wolf")[-1]
					if p[1] == "raid":
						w.acts.raid(h, 0)
						h.at = maxf(OmgWay.length(h.way) - float(p[2]), 1.0)
						for b in w.members(h):
							b.a = OmgWay.spot(h.way, h.at) + b.off * 0.5
							b.b = b.a
							b.t1 = 0
					else:
						h.mood = "feed"
						h.meal = [h.mid, {"id": 1, "wolf": false, "male": false, "age": 20.0, "span": 50.0, "health": 0.0}, 0.6]
						h.until = Omg.tick + 450
				await get_tree().create_timer(0.6).timeout
				continue
			"scout":
				# scout:<ort>[:<anteil>] schickt einen Kundschafter und stellt ihn auf die Strecke; Ziel: kundschafter
				var map := Omg.mod("discovery")
				map.send(_find(p[1]))
				for i in int(float(p[2]) * map._length(map.scouts[0]) / 20.0) if p.size() > 2 else 0:
					map.scouts[0].at = i * 20.0
					var w: Vector2 = map.spot(map.scouts[0], i * 20.0)
					map.reveal(Vector3(w.x, 0, w.y), map.SIGHT.scout)
				await get_tree().create_timer(0.5).timeout
				continue
			"cart":
				# cart:<meter> schickt einen Karren vom ersten zum zweiten Dorf und stellt ihn auf die Strecke; Ziel: karren
				var j := Omg.mod("journeys")
				j.send(Omg.mod("settlement").towns[0], Omg.mod("settlement").towns[1], 0, 1)
				j.trips[0].at = float(p[1])
				await get_tree().create_timer(0.2).timeout
				continue
			"werkstatt":
				# werkstatt[:text] öffnet die Wunderwerkstatt; mit Text entsteht vorher ein eigenes Wunder dieses Namens
				var m := Omg.mod("miracles")
				if p.size() > 1:
					m.make(1, {"name": p[1].replace("_", " "), "sign": "sun", "tint": "#ff9ad0", "radius": 18.0, "effects": [{"do": "mend", "power": 0.6}, {"do": "plant", "what": "blossom", "n": 8}, {"do": "cheer", "power": 0.2}]})
				m.open_forge()
				await get_tree().create_timer(0.4).timeout
			"leash":
				# leash[:tie] nimmt die Kreatur an die Leine oder bindet sie dort an, wo sie steht
				var pet: OmgCreature = Omg.mod("life").list.values()[0]
				Omg.actions.request("leash_tie" if p.size() > 1 else "leash", {"id": pet.id, "at": pet.pos + Vector3(3.0, 0, 1.0) * pet.size()})
			"custom":
				# custom:<kommando> <rest>[:abstand] löst eine Sitte aus und schaut hin, z. B. custom:feast maydance
				var c := Omg.mod("customs")
				print(Omg.tools.run("custom " + p[1]))
				var t: Dictionary = Omg.mod("settlement").town(0)
				var spot: Vector3 = c.ground(t)
				Omg.mod("camera").fly(spot, float(p[2]) if p.size() > 2 else 26.0, 0.4)
				await get_tree().create_timer(1.5).timeout
				continue
			"mishap":
				# mishap:<irrtum> [tat] [dorf][:abstand[:sekunden]] löst ein Missverständnis aus und schaut hin; mishap:true, clear oder taken beendet es
				print(Omg.tools.run("mishap " + p[1]))
				var m := Omg.mod("mishaps")
				if not m.now.is_empty():
					m.show_now(float(p[2]) if p.size() > 2 else 24.0, 0.4)
				await get_tree().create_timer(float(p[3]) if p.size() > 3 else 1.5).timeout
				continue
			"tale":
				# tale:<name>[:schritt] beginnt eine Begebenheit und öffnet ihr Fenster
				var tales := Omg.mod("tales")
				tales.begin(p[1], {"who": tales._grown()})
				if p.size() > 2:
					tales._entry(p[1]).step = p[2]
				tales.open(p[1])
				await get_tree().create_timer(2.5).timeout
			"zug":
				# zug[:anteil] schickt die Wegelagerer ins Dorf, über 1 = Heimweg mit Beute; Ziele: zug, fund-bandits
				var finds := Omg.mod("finds")
				var town := Omg.mod("settlement")
				for f in finds.list.values():
					if f.kind == "bandits":
						var part := float(p[1]) if p.size() > 1 else 0.5
						finds.gang.set_out(f, town.towns[0])
						if part > 1.0:
							f.gang.loot = 30.0
							finds.gang.turn(f, f.gang, finds.gang.length(f))
						f.gang.at = finds.gang.length(f) * fmod(part, 1.0)
						var w: Vector2 = finds.gang.here(f)
						Omg.mod("discovery").reveal(Vector3(w.x, 0, w.y), 60.0)
			"sail":
				# sail[:anteil] baut am Ufer einen Hafen und lässt ein Siedlerboot kommen; Ziel: boot
				var j := Omg.mod("journeys")
				var town := Omg.mod("settlement")
				var ground := Omg.mod("terrain")
				var spot := Vector3.INF
				for r in range(40, 420, 6):
					for k in 192:
						var at: Vector3 = ground.on(town.towns[0].center.x + cos(k * TAU / 24.0) * r, town.towns[0].center.z + sin(k * TAU / 24.0) * r)
						if spot == Vector3.INF and at.y > 1.0 and at.y < 4.0 and Omg.mod("works").at_shore(at, (k / 24) * TAU / 8.0):
							spot = at
							town._raise(at, (k / 24) * TAU / 8.0, "harbour", "wood", 0)
				Omg.mod("discovery").reveal(spot, 90.0)
				var lane: Array = j._lane(spot)
				j.voyage = {"town": 0, "out": lane[1], "in_": lane[0], "shore": spot, "at": 0.0, "back": false, "wait": 0}
				j.voyage.at = float(p[1]) * lane[1].distance_to(lane[0]) if p.size() > 1 else 0.0
				await get_tree().create_timer(0.3).timeout
				continue
			"genes":
				# öffnet die Erbgutkarte der ersten Kreatur
				Omg.mod("life").card.open(_find("creature"))
				await get_tree().create_timer(0.3).timeout
			"scroll":
				# scroll:<punkte> rollt alle sichtbaren Listen auf diese Höhe
				for b in get_tree().root.find_children("*", "ScrollContainer", true, false):
					if b.is_visible_in_tree():
						b.scroll_vertical = int(p[1])
				await get_tree().create_timer(0.3).timeout
				continue
			"kin":
				# kin[:<lebensjahre>[:spent]] stellt eine Familie über vier Generationen auf, die Ältesten sind gegangen
				# kin:end nimmt dem Gott sein Tier, als wäre es an Altersschwäche gestorben
				if p.size() > 1 and p[1] == "end":
					Omg.mod("life").kin.depart(Omg.mod("life").own(), "age")
				else:
					_family(float(p[1]) if p.size() > 1 else 2.0, p.size() > 2)
				continue
			"note":
				# note:<art>[:<sage 0..3>[:<tag>]] trägt etwas in die Chronik ein
				var saga := Omg.mod("chronicle")
				saga._command([p[1]])
				saga.list[-1].told = int(p[2]) if p.size() > 2 else 0
				saga.list[-1].fest = maxi(saga.list[-1].told - 1, 0)
				if p.size() > 3:
					saga.list[-1].day = int(p[3])
					Omg.mod("sky").day = maxi(Omg.mod("sky").day, int(p[3]))
				continue
			"site":
				# site:<bau>:<ort>[:<drehung>] stellt ein fertiges Gebäude auf, danach als Ziel bau-<bau> erreichbar
				# site:<bau>:free sucht den Bauplatz wie im Spiel
				if p[2] == "free":
					Omg.mod("works").place(p[1], Omg.mod("settlement").towns[0])
					continue
				Omg.mod("settlement")._raise(_find(p[2]), float(p[3]) if p.size() > 3 else 0.0, p[1], Omg.mod("works").info[p[1]].get("style", "timber"), 0)
				continue
			"parley":
				# parley[:<frage>] öffnet das Gespräch mit Grollmar, auf Wunsch mit einer Forderung von ihm
				var f := Omg.mod("faith")
				f.wake()
				if p.size() > 1:
					f.parley._ask(p[1], 60)
				await get_tree().create_timer(0.3).timeout
				f.parley.open()
				continue
			"reveal":
				# reveal:<ort>[:<radius>] nimmt die Wolken über einem Ort fort
				Omg.mod("discovery").reveal(_find(p[1]), float(p[2]) if p.size() > 2 else 90.0)
				continue
			"fare":
				# fare:<kost> füllt die erste Futterstätte
				Omg.actions.request("fare", {"id": _built("feeder"), "fare": p[1]})
				continue
			"heave":
				# heave[:<alter>] lässt die erste Kreatur etwas Schweres aufheben und davontragen
				var life := Omg.mod("life")
				var c: OmgCreature = life.list.values()[0]
				if p.size() > 1:
					c.age = float(p[1])
				c.plan = "strong"
				var w: Dictionary = life.heavy(c, c.pos, 160.0)
				c.pos = Omg.mod("terrain").on(w.pos.x + 7.0, w.pos.z + 3.0)
				c.was = c.pos
				w.act = "heave"
				w.dist = 7.0
				life._begin(c, w)
				for i in 400:
					await get_tree().process_frame
					if c.phase == "carry":
						break
				continue
			"order":
				# order:<auftrag>:<bau> gibt der ersten Kreatur einen Auftrag an einer Stätte
				var life := Omg.mod("life")
				var b: Object = Omg.mod("structures").list[_built(p[2])]
				life.orders.give(life.list.values()[0], p[1], b.id, b.at.origin, true)
				continue
			"face":
				# face:<alter> prüft aus acht Richtungen, ob ein Strahl auf den sichtbaren Kopf auch das Tier trifft
				var pet: OmgCreature = Omg.mod("life").list.values()[0]
				pet.age = float(p[1]) if p.size() > 1 else pet.age
				await get_tree().create_timer(2.5).timeout
				var space := get_viewport().world_3d.direct_space_state
				for part in ["head", "chest", "hip"]:
					var body: OmgBody = pet.node.body
					var at: Vector3 = body.global_transform * body.skeleton.get_bone_global_pose(body.bone[part]).origin
					var hit := 0
					var off := 0.0
					for i in 8:
						var from := at + Vector3(cos(i * TAU / 8.0), 0.55, sin(i * TAU / 8.0)) * 4.0 * pet.size()
						var got := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, at, 8))
						if not got.is_empty() and got.collider == pet.shell:
							hit += 1
							off += got.position.distance_to(at) / pet.size() / 8.0
					print("FACE %s %s %s: %d von 8, Hülle %.2f vor dem Knochen, Haltung %s" % [pet.genome.kind, part, (pet.shell.global_transform.affine_inverse() * at / pet.size()).snapped(Vector3.ONE * 0.01), hit, off, pet.node.pose])
				continue
			"being":
				# being:<-1..1> stellt die Gesinnung des Spielers ein, samt Aussehen
				for k in Omg.mod("alignment").axes:
					Omg.mod("alignment").axes[k] = float(p[1])
				Omg.look.aim(maxf(float(p[1]), 0.0), maxf(-float(p[1]), 0.0), true)
				continue
			"fps":
				# fps[:sekunden] misst das Bildtempo an dieser Stelle
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
				await get_tree().create_timer(1.0).timeout
				var n0 := Engine.get_frames_drawn()
				var t1 := Time.get_ticks_usec()
				await get_tree().create_timer(float(p[1]) if p.size() > 1 else 2.0).timeout
				var n := Engine.get_frames_drawn() - n0
				print("SAY %d Bilder/s, %.1f ms je Bild, Fenster %s" % [n * 1000000 / (Time.get_ticks_usec() - t1), (Time.get_ticks_usec() - t1) / 1000.0 / maxi(n, 1), get_window().size])
				continue
			"cursor":
				# cursor meldet, ob an dieser Stelle der Mauszeiger oder die Hand zeigt
				await get_tree().create_timer(0.2).timeout
				print("ZEIGER bei %s: %s, darunter %s" % [_last, "Mauszeiger" if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE else "Hand", get_viewport().gui_get_hovered_control()])
				continue
			"egg":
				# egg legt ein Ei, hebt es auf, setzt es am Nest ab und meldet Ruhelage und Wärme
				var touch := Omg.mod("touch")
				var nest: Vector3 = Omg.mod("terrain").place("nest")
				var egg: OmgThing = Omg.mod("life").lay(OmgGenome.wild(OmgRng.new(3)), Omg.mod("terrain").place("crater"))
				await get_tree().create_timer(2.0).timeout
				touch.take(1, egg)
				print("EGG in der Hand: ", egg.spot)
				egg.global_position = nest + Vector3(2.0, 1.2, 0)
				touch._drop({"v": Vector3.ZERO, "lift": 0.0, "view": 40.0}, 1)
				for i in 4:
					await get_tree().create_timer(1.5).timeout
					print("EGG Ruhelage %s, Körper %s, Wärme %.3f" % [egg.spot, egg.global_position, egg.data.warm])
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
			"talk":
				await _talk()
				continue
			"wreck":
				# wreck:<wucht>:<radius> zerschlägt das größte Haus und misst die Bildzeiten danach
				await _wreck(float(p[1]), float(p[2]))
				continue
			"walker":
				# walker:<abstand>:<bilder> verfolgt einen gehenden Bewohner und fotografiert ihn mehrmals
				await _walker(float(p[1]), int(p[2]))
				continue
			"cast":
				# cast:<wunder>:<ort>[:<sekunden>] wirkt ein Wunder und wartet kurz
				Omg.mod("miracles").power = 300.0
				if p[1] == "fireball":
					Omg.mod("miracles").strike(_find(p[2]), 40.0, 6.0)
				else:
					Omg.mod("miracles").cast(p[1], _find(p[2]))
				await get_tree().create_timer(float(p[3]) if p.size() > 3 else 0.5).timeout
				continue
			"boxes":
				# boxes:<bilder> fährt über Bewohner und meldet jede Änderung sichtbarer Kästen
				await _boxes(int(p[1]))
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


func _wreck(energy: float, r: float) -> void:
	var build := Omg.mod("structures")
	var things := Omg.mod("things")
	var town := Omg.mod("settlement")
	var best := 0
	for id in town.towns[0].homes:
		if best == 0 or build.list[id].pieces.size() > build.list[best].pieces.size():
			best = id
	var b: Object = build.list[best]
	Omg.mod("camera").fly(b.at.origin, 45.0, 0.3)
	await get_tree().create_timer(1.0).timeout
	var hits := [0]
	things.hit.connect(func(_a: Object, _b: RID, _c: Vector3, _d: float) -> void: hits[0] += 1)
	print("Haus mit %d Teilen" % b.pieces.size())
	if Omg.args.has("einzeln"):
		var other: Object = build.list[town.towns[0].homes[2]]
		var sum := [0.0, 0.0, 0.0, 0.0]
		for i in 12:
			var u := [Time.get_ticks_usec()]
			var x: Object = other.pieces[other.pieces.size() - 1 - i]
			build._unset(other, other.pieces.size() - 1 - i)
			u.append(Time.get_ticks_usec())
			things.make("piece", {"type": x.type, "style": x.style, "burn": 0.0}, x.xf, Vector3.UP)
			u.append(Time.get_ticks_usec())
			build._settle(other)
			u.append(Time.get_ticks_usec())
			build.changed.emit(other.id)
			u.append(Time.get_ticks_usec())
			for k in 4:
				sum[k] += (u[k + 1] - u[k]) / 1000.0
		print("12 Teile: austragen %.1f, Körper %.1f, Tragwerk %.1f, melden %.1f ms" % sum)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	print("Körper: Bäume und Steine %d, Gebäude %d" % [Omg.mod("flora").list.size() if "list" in Omg.mod("flora") else -1, build.list.size()])
	for part in (3 if Omg.args.get("suche", "") == "2" else 9):
		if part == 1:
			build.strike(b.at.origin + Vector3.UP * 2.0, energy, r, Vector3(4, 3, 0))
		var worst := 0.0
		var n := 0
		var phys := 0.0
		var proc := 0.0
		var cpu := 0.0
		var gpu := 0.0
		var cost: Dictionary = {}
		var t0 := Time.get_ticks_usec()
		var last := t0
		while Time.get_ticks_usec() - t0 < 600000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
			n += 1
			phys = maxf(phys, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			proc = maxf(proc, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			cpu = maxf(cpu, RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
			gpu = maxf(gpu, RenderingServer.viewport_get_measured_render_time_gpu(vp))
			for m in Omg.sim_cost:
				cost[m] = maxf(cost.get(m, 0.0), Omg.sim_cost[m] / 1000.0)
		print("%.1f s: %3d Bilder/s, schlechtestes %.0f ms, Physik %.1f ms, Ablauf %.1f ms (Zeichnen %.1f, Grafikkarte %.1f), lose Teile %d, Treffer %d, Zeichenaufrufe %d" % [(part) * 0.6, int(n / 0.6), worst, phys, proc, cpu, gpu, things.list.size(), hits[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		var top: Array = cost.keys().filter(func(m: String) -> bool: return cost[m] > 3.0)
		if not top.is_empty():
			print("   Simulation: ", top.map(func(m: String) -> String: return "%s %.0f ms" % [m, cost[m]]))
	if Omg.args.get("suche", "") == "2":
		await _narrow(things)
	elif Omg.args.has("suche"):
		await _hunt(things)
	print("Physikkörper aktiv %d, Knoten %d" % [Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	pics.append(get_viewport().get_texture().get_image())


## Zerlegt jedes langsame Bild in Abschnitte: Physik, Skripte, Zeichnen, Rest (Fenster, Ton, Warten).
func _hunt(things: Object) -> void:
	var t := {"proc": 0, "pre": 0, "post": 0, "phys": 0, "steps": 0, "hits": 0}
	var slow: Array = []
	var all := [0]
	things.hit.connect(func(_a: Object, _b: RID, _c: Vector3, _d: float) -> void: t.hits += 1)
	get_tree().physics_frame.connect(func() -> void:
		if t.steps == 0:
			t.phys = Time.get_ticks_usec()
		t.steps += 1)
	RenderingServer.frame_pre_draw.connect(func() -> void: t.pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: t.post = Time.get_ticks_usec())
	var began := [0]
	var acts: Dictionary = {}
	Omg.actions.running.connect(func(_n: String, _a: Dictionary, _w: int) -> void: began[0] = Time.get_ticks_usec())
	Omg.actions.ran.connect(func(n: String, _w: int, _r: Variant) -> void:
		var ms: float = (Time.get_ticks_usec() - began[0]) / 1000.0
		var e: Array = acts.get_or_add(n, [0, 0.0, 0.0])
		e[0] += 1
		e[1] += ms
		e[2] = maxf(e[2], ms))
	var fx := Omg.mod("fx")
	for name in fx._names:
		var a := Time.get_ticks_usec()
		fx._last.clear()
		fx.play(name, Vector3.ZERO)
		var ms := (Time.get_ticks_usec() - a) / 1000.0
		if ms > 4.0:
			print("Klang %s: %.0f ms" % [name, ms])
	for name in fx.BURSTS:
		var a := Time.get_ticks_usec()
		fx.burst(name, Vector3.ZERO)
		var ms := (Time.get_ticks_usec() - a) / 1000.0
		if ms > 4.0:
			print("Effekt %s: %.0f ms" % [name, ms])
	# Alle Abläufe von Hand aufrufen und einzeln stoppen.
	var own: Array = []
	for n in [get_node("/root/Omg")] + get_node("/root/Omg").find_children("*", "", true, false):
		if n.is_processing() and n.has_method("_process") and n.get_script() != null:
			n.set_process(false)
			own.append(n)
	var spent: Dictionary = {}
	get_tree().process_frame.connect(func() -> void:
		for n in own:
			if is_instance_valid(n) and n.is_inside_tree():
				var a := Time.get_ticks_usec()
				n._process(get_process_delta_time())
				var ms := (Time.get_ticks_usec() - a) / 1000.0
				if ms > 8.0:
					var w: String = n.get_script().resource_path.get_file()
					spent[w] = [spent.get(w, [0, 0.0])[0] + 1, maxf(ms, spent.get(w, [0, 0.0])[1])])
	var build := Omg.mod("structures")
	var homes: Array = Omg.mod("settlement").towns[0].homes
	for k in 8:
		var id: int = homes[k * 3 + 1]
		if not build.list.has(id):
			continue
		Omg.mod("camera").fly(build.list[id].at.origin, 45.0, 0.01)
		build.strike(build.list[id].at.origin + Vector3.UP * 2.0, 900.0, 7.0, Vector3(4, 3, 0))
		var end := Time.get_ticks_usec() + 3000000
		var worst := 0.0
		var n := 0
		var parts := [0.0, 0.0, 0.0, 0.0]
		while Time.get_ticks_usec() < end:
			var was: int = t.proc
			var pre: int = t.pre
			var post: int = t.post
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			t.proc = now
			n += 1
			if was > 0 and t.post > was:
				var ph: int = t.phys if t.steps > 0 else now
				var seg := [(now - ph) / 1000.0, (t.pre - was) / 1000.0, (t.post - t.pre) / 1000.0, (ph - t.post) / 1000.0]
				if now - was > 40000:
					all[0] += 1
					for i in 4:
						parts[i] += seg[i]
				worst = maxf(worst, (now - was) / 1000.0)
			t.steps = 0
		print("Haus %d: %3.0f Bilder/s, schlechtestes %.0f ms, Treffer %d, Teile %d; in langsamen Bildern (%d) Physik %.0f, Skripte %.0f, Zeichnen %.0f, Rest %.0f ms" % [k, n / 3.0, worst, t.hits, things.list.size(), all[0], parts[0], parts[1], parts[2], parts[3]])
		if not spent.is_empty():
			print("    über 8 ms (Anzahl, höchstens ms): ", spent)
		if not acts.is_empty():
			print("    Eingriffe (Anzahl, Summe, höchstens ms): ", acts)
		acts.clear()
		spent.clear()
		all[0] = 0
		t.hits = 0


class Marker extends Node:
	var fn: Callable
	func _process(_d: float) -> void:
		fn.call()


## Schaltet bei anhaltendem Ruckeln Zweige einzeln ab: Ablauf, Sichtbarkeit, Kinderarten.
func _narrow(things: Object) -> void:
	var probe := func() -> float:
		var t0 := Time.get_ticks_usec()
		var n := 0
		while Time.get_ticks_usec() - t0 < 450000:
			await get_tree().process_frame
			n += 1
		return 450.0 / n
	var build := Omg.mod("structures")
	var hand := Omg.mod("hand")
	for id in Omg.mod("settlement").towns[0].homes.duplicate():
		var ms: float = await probe.call()
		print("Teile %d, Hand über %s: %.0f ms" % [things.list.size(), hand.target.get("type", "nichts"), ms])
		if ms > 60.0:
			break
		if build.list.has(id):
			Omg.mod("camera").fly(build.list[id].at.origin, 40.0, 0.01)
			await get_tree().process_frame
			await get_tree().process_frame
			var e := InputEventMouseMotion.new()
			e.position = Omg.mod("camera").node.unproject_position(build.list[id].at.origin + Vector3.UP * 2.0)
			e.global_position = e.position
			Input.parse_input_event(e)
			build.strike(build.list[id].at.origin + Vector3.UP * 2.0, 900.0, 7.0, Vector3(4, 3, 0))
			await get_tree().create_timer(0.6).timeout
	# Marken setzen: vor und nach allen Abläufen, nach Zeitgebern, vor dem Zeichnen
	var mark := {"frame": 0, "first": 0, "last": 0, "timer": 0, "pre": 0}
	var sum := {"aufgeschoben": 0.0, "Abläufe": 0.0, "Zeitgeber": 0.0, "Lagen": 0.0}
	var first := Marker.new()
	first.process_priority = -100000
	first.fn = func() -> void: mark.first = Time.get_ticks_usec()
	add_child(first)
	var last := Marker.new()
	last.process_priority = 100000
	last.fn = func() -> void:
		mark.last = Time.get_ticks_usec()
		get_tree().create_timer(0.0).timeout.connect(func() -> void: mark.timer = Time.get_ticks_usec())
	add_child(last)
	var on_frame := func() -> void: mark.frame = Time.get_ticks_usec()
	get_tree().process_frame.connect(on_frame)
	var on_draw := func() -> void:
		mark.pre = Time.get_ticks_usec()
		sum["aufgeschoben"] += (mark.first - mark.frame) / 1000.0
		sum["Abläufe"] += (mark.last - mark.first) / 1000.0
		sum["Zeitgeber"] += maxf(mark.timer - mark.last, 0) / 1000.0
		sum["Lagen"] += (mark.pre - maxi(mark.timer, mark.last)) / 1000.0
	RenderingServer.frame_pre_draw.connect(on_draw)
	print("alles an: %.0f ms" % await probe.call())
	print("Summe in 450 ms: ", sum)
	print("Größte Zweige: ", get_tree().root.get_children().map(func(n: Node) -> String: return "%s %d" % [n.name, n.find_children("*", "", true, false).size()]))
	print("Zeitgeber/Tweens: ", get_tree().get_processed_tweens().size())
	var kinds: Dictionary = {}
	for n in get_tree().root.find_children("*", "", true, false):
		if n.is_processing_internal() or n.is_processing():
			var c: String = n.get_class() + ("*" if n.get_script() != null else "")
			kinds[c] = kinds.get(c, 0) + 1
	print("Laufende Knoten: ", kinds)
	for k in ["fx", "things", "hud", "advisors", "hand", "camera", "structures", "settlement", "life", "sky", "flora", "terrain", "miracles", "net", "touch", "shell"]:
		var m: Node = Omg.mod(k)
		if m == null:
			continue
		m.process_mode = Node.PROCESS_MODE_DISABLED
		print("Ablauf aus %s: %.0f ms" % [k, await probe.call()])
		m.process_mode = Node.PROCESS_MODE_INHERIT
	var fx := Omg.mod("fx")
	for c in ["GPUParticles3D", "AudioStreamPlayer3D"]:
		var all: Array = fx.find_children("*", c, true, false)
		for n in all:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is Node3D:
				n.visible = false
			if n is AudioStreamPlayer3D:
				n.stop()
		print("%d × %s aus: %.0f ms" % [all.size(), c, await probe.call()])
	things.root.visible = false
	print("Teile unsichtbar: %.0f ms" % await probe.call())
	for t in things.list:
		t.freeze = true
	print("Teile eingefroren: %.0f ms" % await probe.call())
	for t in things.list.duplicate():
		things.remove(t)
	print("Teile entfernt: %.0f ms" % await probe.call())


## Misst, was sprechende Berater kosten, ohne dass sonst etwas geschieht.
func _talk() -> void:
	var a := Omg.mod("advisors")
	var hud := Omg.mod("hud")
	var probe := func(what: String) -> void:
		var t0 := Time.get_ticks_usec()
		var n := 0
		var worst := 0.0
		var last := t0
		while Time.get_ticks_usec() - t0 < 700000:
			await get_tree().process_frame
			n += 1
			worst = maxf(worst, (Time.get_ticks_usec() - last) / 1000.0)
			last = Time.get_ticks_usec()
		print("%s: %.0f ms, höchstens %.0f ms" % [what, 700.0 / n, worst])
	await probe.call("still")
	for key in ["ruin.1", "ruin.2", "ruin.3", "birth.1", "gift.1"]:
		if not a.lines.has(key):
			continue
		a.enabled = true
		a.say(key, true)
		await probe.call("%s Anfang" % key)
		await probe.call("%s danach" % key)
	hud._bubble.modulate.a = 0.0
	hud.set_process(false)
	a.say("ruin.1", true)
	await probe.call("ohne HUD-Ablauf")
	hud.set_process(true)
	for f in a.figures.values():
		f.process_mode = Node.PROCESS_MODE_DISABLED
	a.say("ruin.1", true)
	await probe.call("Figuren ohne Ablauf")
	for f in a.figures.values():
		f.body.visible = false
	await probe.call("Figuren unsichtbar")


func _walker(dist: float, count: int) -> void:
	var town := Omg.mod("settlement")
	var cam := Omg.mod("camera")
	var who := 0
	var was: Dictionary = {}
	for id in town.people.ids():
		if town.people.info_i(id)[11] == 0:
			was[id] = town.person(id).pos
	await get_tree().create_timer(1.0).timeout
	for id in was:
		var p: Dictionary = town.person(id)
		if not p.is_empty() and p.pos.distance_to(was[id]) > 0.7 and p.age > 14 and p.pos.distance_to(town.towns[0].center) < 90.0:
			who = id
			break
	if who == 0:
		print("kein Gehender gefunden")
		return
	Omg.mod("hand").enabled = false
	for k in count:
		var p: Dictionary = town.person(who)
		cam.fly(p.pos, dist, 0.01, float(Omg.args.get("turn", "0.25")))
		await get_tree().create_timer(0.17).timeout
		var i: PackedInt32Array = town.people.info_i(who)
		print("%s Tun %d Ort %s" % [p.name, i[4], p.pos])
		var img := get_viewport().get_texture().get_image()
		if dist < 20.0:
			var wide := float(img.get_width()) / get_viewport().get_visible_rect().size.x
			var q: Vector2 = cam.node.unproject_position(town.person(who).pos + Vector3.UP * 0.9) * wide
			var r := Rect2i(Vector2i(q) - Vector2i(260, 330), Vector2i(520, 600)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			img = img.get_region(r)
		pics.append(img)


## Bewegt die Maus von Bewohner zu Bewohner und schreibt auf, welche Kästen dabei auftauchen.
func _boxes(frames: int) -> void:
	var seen: Dictionary = {}
	var town := Omg.mod("settlement")
	var cam: Camera3D = Omg.mod("camera").node
	var size := get_viewport().get_visible_rect().size
	for i in frames:
		if i % 7 == 0:
			var ids: PackedInt32Array = town.people.ids()
			for n in 40:
				var at: Vector3 = town.person(ids[(i * 13 + n * 5) % ids.size()]).pos
				var q := cam.unproject_position(at)
				if not cam.is_position_behind(at) and Rect2(Vector2.ZERO, size).has_point(q):
					await _mouse(PackedStringArray(["mouse", str(q.x / size.x), str(q.y / size.y), ""]))
					break
		await RenderingServer.frame_post_draw
		for c in get_tree().root.find_children("*", "PanelContainer", true, false):
			if c.is_visible_in_tree() and c.size.x > 20:
				var r: Rect2 = c.get_global_rect()
				var key := "%s %s" % [c.get_path().get_concatenated_names().right(46), Rect2i(r)]
				if not seen.has(key):
					seen[key] = i
					print("Bild %d: %s" % [i, key])


func _built(kind: String) -> int:
	var list: Dictionary = Omg.mod("structures").list
	for id in list:
		if list[id].kind == kind:
			return id
	return 0


func _find(what: String) -> Vector3:
	# <ziel>+<dx>+<dz> versetzt ein Ziel, z. B. village+95+-40
	if "+" in what:
		var part := what.split("+")
		var base := _find(part[0])
		return Omg.mod("terrain").on(base.x + float(part[1]), base.z + float(part[2]))
	var town := Omg.mod("settlement")
	# stollen0 = Steinbruch, lager0-1 = Holzstapel am Lager des Dorfs 0
	if what.begins_with("dorf"):
		return town.town(int(what.substr(4))).center
	if what == "ueberfall":
		return Omg.mod("structures").list[Omg.mod("faith").foe.raid.house].at.origin
	if what in ["heim", "ruine"]:
		# ein Wohnhaus des eigenen Dorfs, oder was am stärksten zerstört ist
		var houses: Dictionary = Omg.mod("structures").list
		var worst: int = town.towns[0].homes[1]
		if what == "ruine":
			for k: int in houses:
				if Omg.mod("structures").whole(k) < Omg.mod("structures").whole(worst) and Omg.mod("structures").fallen(k).size() > 0:
					worst = k
		return houses[worst].at.origin + Vector3.UP
	if what == "beiname":
		# wer durch einen Vorfall zuletzt einen Beinamen bekommen hat
		return town.person(Omg.mod("mishaps").fame.keys()[-1]).pos + Vector3.UP
	if what == "kundschafter":
		var m := Omg.mod("discovery")
		var w: Vector2 = m.spot(m.scouts[0], m.scouts[0].at)
		return Omg.mod("terrain").on(w.x, w.y)
	if what.begins_with("fund-"):
		for f in Omg.mod("finds").list.values():
			if f.kind == what.substr(5):
				return f.at
	if what in ["jagd", "jaeger"]:
		var hunt: OmgHunters = Omg.mod("wild").hunters
		var band: Dictionary = hunt.bands[hunt.lodge_of(0)]
		for k in town.people.ids():
			if what == "jaeger" and town.people.info_i(k)[3] == 9 and town.people.info_i(k)[10] == 0 and town.people.info_i(k)[11] == 0:
				return town.person(k).pos + Vector3.UP
		return Omg.mod("terrain").on(band.at.x, band.at.y)
	if what in ["rudel", "wolf"]:
		# das zuletzt gesetzte Rudel seiner Art
		var pack: Dictionary = Omg.mod("wild").herds.values().filter(func(h: Dictionary) -> bool: return h.kind == ("deer" if what == "rudel" else "wolf"))[-1]
		return Omg.mod("terrain").on(pack.mid.x, pack.mid.y) + Vector3.UP * 0.8
	if what == "zug":
		for f in Omg.mod("finds").list.values():
			if f.kind == "bandits":
				var p: Vector2 = Omg.mod("finds").gang.here(f)
				return Omg.mod("terrain").on(p.x, p.y)
	if what.begins_with("fels"):
		# der wievielte große Fels, gezählt vom ersten Dorf aus
		var rocks: Array = Omg.mod("flora").boulders()
		var mid: Vector3 = town.towns[0].center
		rocks.sort_custom(func(a: Array, b: Array) -> bool: return a[1].distance_to(mid) < b[1].distance_to(mid))
		return rocks[int(what.substr(4))][1] + Vector3.UP
	if what.begins_with("pfad"):
		# ein selbst getretener Weg der Stufe 1 bis 3, mitten in der dichtesten Spur
		var top := Vector3.ZERO
		var most := -1
		var spots: Array = town.trails.under.keys().filter(func(k: int) -> bool: return town.trails.under[k][0] == int(what.substr(4)) and town.trails.under[k][1] < 60).map(func(k: int) -> Vector3: return town.trails.spot(k))
		for a: Vector3 in spots:
			var near := spots.filter(func(b: Vector3) -> bool: return a.distance_to(b) < 9.0).size()
			if near > most:
				most = near
				top = a
		return top
	if what == "boot":
		return Omg.mod("journeys")._ship.position
	if what == "karren":
		var t: Dictionary = Omg.mod("journeys").trips[0]
		return Omg.mod("journeys")._stand(t, t.at)
	if what.begins_with("bau-"):
		return Omg.mod("structures").list[_built(what.substr(4))].at.origin
	if what.begins_with("ziel-"):
		return Omg.mod("quests").mark(what.substr(5))
	if what.begins_with("stollen"):
		return town.town(int(what.substr(7))).quarry
	if what.begins_with("lager"):
		var e := what.substr(5).split("-")
		return town.stock.spot(town.town(int(e[0])), int(e[1])).origin + Vector3.UP * 0.6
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


## Eine Beispielfamilie: Großeltern (verstorben), Eltern, drei Junge und ein Enkel, mit gemischtem Erbgut.
func _family(years: float, spent: bool) -> void:
	var life := Omg.mod("life")
	var c: OmgCreature = life.own()
	var rng := OmgRng.new(77)
	var mix := func(a: OmgCreature, b: OmgCreature, girl: bool, age: float) -> OmgCreature:
		return life.create(OmgGenome.child(a.genome, b.genome, rng), c.pos + Vector3(rng.between(-9, 9), 0, rng.between(-9, 9)), {"female": girl, "age": age, "mother": a.id if a.female else b.id, "father": b.id if a.female else a.id})
	var gran: OmgCreature = life.create(OmgGenome.wild(rng, c.genome.kind), c.pos + Vector3(8, 0, 4), {"female": true, "age": 3.0})
	var pa: OmgCreature = life.create(OmgGenome.wild(rng, c.genome.kind), c.pos + Vector3(-8, 0, 4), {"female": false, "age": 3.0})
	var son: OmgCreature = mix.call(gran, pa, false, 3.0)
	mix.call(gran, pa, true, 3.0)
	c.female = true
	life.book[c.id].female = true
	c.mate = son.id
	son.mate = c.id
	var kids: Array = []
	for i in 3:
		kids.append(mix.call(c, son, i == 0, [3.0, 1.4, 0.35][i]))
	var guest: OmgCreature = life.create(OmgGenome.wild(rng, c.genome.kind), c.pos + Vector3(4, 0, -9), {"female": false, "age": 3.0})
	mix.call(kids[0], guest, false, 0.2)
	for o: OmgCreature in [gran, pa]:
		o.lived = OmgKin.span(o) * 1.1
		life.kin.depart(o, "age")
	c.lived = years * OmgKin.year()
	if spent:
		life.kin.collapse(c, "wound")
