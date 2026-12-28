extends OmgModule
## Geschichte und Aufgaben. Alles Inhaltliche steht in `quests.json`; hier wird nur gezählt,
## geprüft und belohnt. Aufgaben mit `ends` enden je nach Tat verschieden.
##
## Schritt: `event` mit `where` und `n` zählt Ereignisse (`sum` addiert ein Feld), `check`
## fragt eine Prüfung ab, bis sie 1 liefert, `show` zeigt nur ihren Stand. `mark` ist der Wegweiser.

signal changed
signal finished(id: String, end: String)
signal chapter(number: int)

var data: Dictionary = {}
var open: Dictionary = {}               ## Aufgabe -> {step, have, ...}
var done: Dictionary = {}               ## Aufgabe -> Ausgang
var go := false                         ## die Geschichte läuft
var _due: Dictionary = {}               ## Aufgabe -> Sekunden bis zum Beginn
var _rng := OmgRng.new()
var _beams: Dictionary = {}
var _checks: Dictionary = {}


func setup() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://modules/quests/quests.json"))
	Omg.events.define("quest_done", {"id": TYPE_STRING, "end": TYPE_STRING})
	Omg.tools.add_command("quest", "quests.command", func(a: Array) -> String:
		if a.size() > 0 and data.has(a[0]):
			go = true
			_finish(a[0], a[1] if a.size() > 1 else "good") if open.has(a[0]) else _begin(a[0])
		return "offen: %s  fertig: %s" % [str(open.keys()), str(done)])


func start() -> void:
	Omg.actions.define("story_go", func(_e: Dictionary, _who: int) -> bool:
		go = true
		return true, {"right": "act", "rate": 1.0, "check": func(e: Dictionary, _who: int) -> bool: return e.is_empty()})
	_checks = {
		"grip": func(_o: Dictionary, t: int) -> float: return Omg.mod("faith").grip[t][0],
		"loved": func(_o: Dictionary, t: int) -> float: return float(_town(t).god == 0 and _heart(t) >= 0.0),
		"feared": func(_o: Dictionary, t: int) -> float: return float(_town(t).god == 0 and _heart(t) < 0.0),
		"child_home": func(o: Dictionary) -> float:
			var p: Dictionary = _people(o.who)
			return float(not p.is_empty() and Omg.mod("settlement").people.info_i(o.who)[12] == 0 and p.pos.distance_to(_town(0).center) < 75.0),
		"child_gone": func(o: Dictionary) -> float: return float(_people(o.who).is_empty()),
		"fire_out": func(o: Dictionary) -> float:
			var b: Object = Omg.mod("structures").list.get(o.house)
			return float(b != null and b.fire < 0.02 and Omg.mod("structures").whole(o.house) >= 0.45),
		"house_lost": func(o: Dictionary) -> float: return float(Omg.mod("structures").whole(o.house) < 0.45),
		"egg_home": func(o: Dictionary) -> float:
			var t: OmgThing = Omg.mod("things").by_id(o.egg)
			return 1.0 if t == null or not t.held and Omg.mod("life").snug(t) else 0.0,
		"egg_warm": func(o: Dictionary) -> float:
			var t: OmgThing = Omg.mod("things").by_id(o.egg)
			return 1.0 if t == null else minf(float(t.data.warm), 0.99),
		"found": func(_o: Dictionary) -> float: return float(Omg.mod("finds") != null and Omg.mod("finds").open_one() != Vector3.INF),
		"offspring": func(_o: Dictionary) -> float: return float(Omg.mod("life").book.values().any(func(b: Dictionary) -> bool: return b.mother > 0 and b.father > 0)),
	}
	var heard := {}
	for q in data.values():
		for s in q.steps + q.get("ends", {}).values():
			if s.has("event"):
				heard[s.event] = true
	for e in heard:
		if Omg.events.schemas.has(e):
			Omg.events.on(e, _on_event.bind(e))


func world_begin(p: Dictionary) -> void:
	open.clear()
	done.clear()
	_due.clear()
	go = p.get("story", false) and not p.get("guide", false) and not p.get("arrival", false)
	_rng = OmgRng.new(int(p.seed) + 5)


func world_end() -> void:
	for b in _beams.values():
		b.queue_free()
	_beams.clear()
	open.clear()


func _town(id: int) -> Dictionary:
	return Omg.mod("settlement").town(id)


func _people(id: int) -> Dictionary:
	return Omg.mod("settlement").person(id)


## Liebe minus Furcht: folgt ein Dorf aus Zuneigung oder aus Angst?
func _heart(town: int) -> float:
	var s: PackedFloat32Array = Omg.mod("settlement").people.summary(town)
	return s[3] - s[4]


# ---------------------------------------------------------------- Ablauf

func sim_tick(_dt: float) -> void:
	if not go or Omg.tick % 10 != 8:
		return
	for id in data:
		if done.has(id) or open.has(id) or not data[id].get("needs", []).all(func(n: String) -> bool: return done.has(n)):
			continue
		_due[id] = int(_due.get(id, data[id].get("after", 5))) - 1
		if _due[id] <= 0:
			_due.erase(id)
			# Fehlt dieser Welt das Dorf oder der Gegenspieler, geht die Geschichte ohne diese Aufgabe weiter.
			if data[id].has("town") and _town(int(data[id].town)).is_empty() or data[id].has("rule") and not Omg.rule(data[id].rule, true):
				done[id] = "skipped"
				continue
			_begin(id)
	for id in open.keys():
		var o: Dictionary = open[id]
		var s: Dictionary = data[id].steps[o.step]
		for k in ["check", "show"]:
			if s.has(k):
				var v := _ask(s[k], o)
				if not is_equal_approx(v, o.have):
					o.have = v
					changed.emit()
				if k == "check" and v >= 1.0:
					_advance(id)
		for e in data[id].get("ends", {}):
			if open.has(id) and data[id].ends[e].has("check") and _ask(data[id].ends[e].check, o) >= 1.0:
				_finish(id, e)


func _ask(c: Array, o: Dictionary) -> float:
	return _checks[c[0]].callv([o] + c.slice(1).map(func(x: Variant) -> Variant: return int(x) if x is float else x))


func _begin(id: String) -> void:
	var o := {"step": 0, "have": 0.0}
	if data[id].has("start") and not _set_stage(data[id].start, o):
		_due[id] = 20
		return
	open[id] = o
	_tell(id, "intro", data[id].get("intro", []))
	changed.emit()


func _on_event(e: Dictionary, event: String) -> void:
	if not go or int(e.get("god", 0)) != 0:
		return
	for id in open.keys():
		var o: Dictionary = open[id]
		var s: Dictionary = data[id].steps[o.step]
		if _fits(s, event, e):
			o.have += float(e[s.sum]) if s.has("sum") else 1.0
			changed.emit()
			if o.have >= float(s.n):
				_advance(id)
				continue
		var ends: Dictionary = data[id].get("ends", {})
		for k in ends:
			if _fits(ends[k], event, e):
				o[k] = float(o.get(k, 0.0)) + 1.0
				changed.emit()
				if o[k] >= float(ends[k].n):
					_finish(id, k)
					break


func _fits(s: Dictionary, event: String, e: Dictionary) -> bool:
	return s.get("event", "") == event and s.get("where", {}).keys().all(func(k: String) -> bool: return e.get(k) == s.where[k])


func _advance(id: String) -> void:
	open[id].step += 1
	open[id].have = 0.0
	if open[id].step >= data[id].steps.size():
		_finish(id, "")
	changed.emit()


func _finish(id: String, end: String) -> void:
	open.erase(id)
	done[id] = end
	var from: Dictionary = data[id].ends[end] if data[id].has("ends") else data[id]
	_reward(from.get("reward", {}))
	_tell(id, "outro" + ("." + end if end != "" else ""), from.get("outro", []))
	changed.emit()
	finished.emit(id, end)
	Omg.events.send("quest_done", {"id": id, "end": end})
	if from.has("chapter"):
		chapter.emit(int(from.chapter))


func _reward(r: Dictionary) -> void:
	var m := Omg.mod("miracles")
	if m != null and r.has("power"):
		m.add_power(r.power)
	for i in 3:
		var k: String = ["food", "wood", "stone"][i]
		if r.has(k):
			Omg.mod("settlement").people.add_stock(0, i, r[k])
	if r.has("deed") and Omg.mod("alignment") != null:
		Omg.mod("alignment").judge(r.deed)


func _tell(id: String, part: String, who: Array) -> void:
	var a := Omg.mod("advisors")
	if a == null or who.is_empty():
		return
	var out: Array = []
	for i in who.size():
		out.append([who[i][0], who[i][1], "quests.%s.%s.%d" % [id, part, i + 1]])
	a.tell(out)


# ---------------------------------------------------------------- Schauplätze

## Richtet her, was eine Aufgabe braucht. Falsch, wenn es gerade nicht geht.
func _set_stage(what: String, o: Dictionary) -> bool:
	var town := Omg.mod("settlement")
	var build := Omg.mod("structures")
	match what:
		"lose_child":
			var kids: Array = Array(town.people.ids()).filter(func(i: int) -> bool:
				var p: Dictionary = town.person(i)
				return p.town == 0 and p.age > 5.0 and p.age < 13.0)
			if kids.is_empty():
				return false
			o.who = _rng.pick(kids)
			var at: Vector3 = Omg.mod("terrain").place("nest")
			town.people.strand(o.who, at.x + 9.0, at.z - 6.0)
		"set_fire":
			var homes: Array = _town(0).homes.filter(func(h: int) -> bool: return build.list.has(h) and build.whole(h) > 0.9 and build.STYLES[build.list[h].style].burn > 0.0)
			if homes.is_empty():
				return false
			o.house = _rng.pick(homes)
			build.ignite(o.house, 0.35)
		"place_egg":
			var life := Omg.mod("life")
			if life == null or life.list.is_empty():
				return false
			var c: OmgCreature = life.list.values()[0]
			var at: Vector3 = Omg.mod("terrain").place("quarry")
			o.egg = life.lay(OmgGenome.wild(_rng, c.genome.kind), at, {"female": not c.female, "age": 0.75}).id
		"wake_rival":
			Omg.mod("faith").wake()
		"raid":
			var f := Omg.mod("faith")
			if f.foe.raid.is_empty() and not f._raid():
				return false
			o.house = f.foe.raid.house
	return true


## Ort des Wegweisers einer offenen Aufgabe, sonst INF.
func mark(id: String) -> Vector3:
	var o: Dictionary = open.get(id, {})
	if o.is_empty():
		return Vector3.INF
	var m: PackedStringArray = str(data[id].steps[o.step].get("mark", "")).split(":")
	var n := int(m[1]) if m.size() > 1 else 0
	match m[0]:
		"store":
			var b: Object = Omg.mod("structures").list.get(_town(n).get("store", 0))
			return b.at.origin if b != null else _town(n).center
		"quarry": return _town(n).quarry
		"center": return _town(n).center
		"who":
			var p: Dictionary = _people(o.who)
			for t in Omg.mod("things").list:
				if is_instance_valid(t) and t.kind == "person" and int(t.data.id) == int(o.who):
					return t.global_position
			return p.pos if not p.is_empty() else Vector3.INF
		"house":
			var b: Object = Omg.mod("structures").list.get(o.house)
			return b.at.origin if b != null else Vector3.INF
		"egg":
			var t: OmgThing = Omg.mod("things").by_id(o.egg)
			return t.global_position if t != null else Vector3.INF
		"creature":
			for c in Omg.mod("life").list.values():
				return c.pos
		"rival": return Omg.mod("faith").foe.pos
		"find": return Omg.mod("finds").open_one()
	return Vector3.INF


## Offene Aufgaben für die Anzeige: Hauptgeschichte zuerst.
func view() -> Array:
	var out: Array = []
	for id in open:
		var o: Dictionary = open[id]
		var s: Dictionary = data[id].steps[o.step]
		var e := {"id": id, "side": data[id].get("side", false), "title": "quests.%s.title" % id, "text": "quests.%s.step.%d" % [id, o.step + 1], "have": o.have, "need": float(s.get("n", 1.0)), "count": s.has("n"), "bar": s.has("check") and s.check[0] == "egg_warm" or s.has("show")}
		if data[id].has("ends") and data[id].ends.values()[0].has("n") and data[id].ends.values()[0].n > 1:
			var k: Dictionary = data[id].ends
			e.duel = [float(o.get("good", 0.0)) / k.good.n, float(o.get("bad", 0.0)) / k.bad.n]
		out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.side) < int(b.side))
	return out


# ---------------------------------------------------------------- Wegweiser

func _process(_delta: float) -> void:
	if Omg.is_headless() or Omg.world.is_empty():
		return
	for id in _beams.keys():
		if not open.has(id):
			_beams[id].queue_free()
			_beams.erase(id)
	for id in open:
		var at := mark(id)
		if not _beams.has(id):
			var m := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.9
			c.bottom_radius = 0.9
			c.height = 70.0
			c.cap_top = false
			c.cap_bottom = false
			c.radial_segments = 16
			m.mesh = c
			var mat := ShaderMaterial.new()
			mat.shader = load("res://modules/quests/beam.gdshader")
			mat.set_shader_parameter("tint", Color(0.55, 0.8, 1.0) if data[id].get("side", false) else Color(1.0, 0.82, 0.4))
			m.material_override = mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			_beams[id] = m
		_beams[id].visible = at.is_finite()
		if at.is_finite():
			_beams[id].global_position = at + Vector3.UP * 35.0


func save_state() -> Dictionary:
	return {"go": go, "open": open, "done": done, "due": _due, "rng": _rng.state}


func load_state(s: Dictionary) -> void:
	go = s.go
	open = s.open
	done = s.done
	_due = s.due
	_rng.state = s.rng
	changed.emit()
