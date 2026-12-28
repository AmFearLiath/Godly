extends Control
## Schicksalsfenster: Durch das Glas sieht man live den Ort der Aufgabe. Jeder Edelstein im Rahmen ist eine
## Aufgabe der Geschichte; erledigte leuchten. Rechts steht nur, was jetzt zu tun ist.

const Miniature=preload("res://modules/book/miniature.gd")
const DARK := Color("5468b8")

var book: OmgBook
var hall: OmgHall
var _main: VBoxContainer
var _aside: VBoxContainer
var _look: OmgOutlook
var _ids: Array = []
var _signs: Array = []                  ## Zeichen über den Edelsteinen
var _tip: Label
var _over := -1
var _pick := ""                         ## angesehene Aufgabe, leer = die offene
var _state := ""
var _bars: Array = []
var _live := 0.0
var _due := 0.0
var _t := 0.0


func _ready() -> void:
	_look = OmgOutlook.new()
	_look.size = Vector2(620, 819)
	_look.position = Vector2(-4000, 0)
	add_child(_look)
	hall.pane.set_shader_parameter("view", _look._view.get_texture())
	var rim := Rim.new()
	rim.set_anchors_preset(Control.PRESET_FULL_RECT)
	rim.of = self
	add_child(rim)
	_main = OmgKit.column(self, false, 640.0, 13)
	_tip = OmgKit.text(self, "", "Heading", {}, false)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_refresh()


func _process(delta: float) -> void:
	_t += delta
	_due -= delta
	if _due <= 0.0:
		_due = 0.3
		_refresh()
	var q := Omg.mod("quests")
	var id := _shown_id(q)
	var there: bool = q.open.has(id) and q.way(id).is_finite()
	_live = move_toward(_live, 1.0 if there else 0.0, delta * 1.8)
	hall.pane.set_shader_parameter("live", smoothstep(0.0, 1.0, _live))
	_place()


func _open_id(q: Object) -> String:
	return q.open.keys()[0] if not q.open.is_empty() else ""


func _shown_id(q: Object) -> String:
	return _pick if _pick != "" else _open_id(q)


## Neu gebaut wird nur, wenn sich wirklich etwas geändert hat; sonst laufen nur die Balken weiter.
func _refresh() -> void:
	var q := Omg.mod("quests")
	var open_ := _open_id(q)
	var now := "%s|%s|%s|%s|%d" % [open_, q.open[open_].step if open_ != "" else -1, q.done.size(), _pick, _extra().size()]
	if now != _state:
		_state = now
		_look.follow = func() -> Vector3: return q.way(_shown_id(q)) if q.open.has(_shown_id(q)) else Vector3.INF
		_fill_rim(q, open_)
		_fill_main(q, open_)
	for b: Array in _bars:
		b[0].call()


# ---------------------------------------------------------------- Rahmen

func _fill_rim(q: Object, open_: String) -> void:
	_ids = q.data.keys().filter(func(id: String) -> bool: return q.done.get(id, "") != "skipped")
	hall.gems(_ids.size())
	for s: OmgGlyph in _signs:
		s.queue_free()
	_signs.clear()
	var next: String = q.upcoming() if open_ == "" else ""
	for i in _ids.size():
		var id: String = _ids[i]
		var ended: String = q.done.get(id, "?")
		var known: bool = ended != "?" or id == open_ or id == next or q._held.has(id)
		var tint := OmgKit.SKY if id == open_ else DARK if not known else Color("7c86b0") if ended == "?" else OmgKit.EMBER if ended == "bad" else OmgKit.GOLD
		var gem: MeshInstance3D = hall.sockets[i]
		gem.set_instance_shader_parameter("tint", tint)
		hall.gallery.shaft(gem,ended!="?",id==open_)
		gem.set_instance_shader_parameter("power", 0.5 if not known else 0.6 if ended == "?" and id != open_ else 1.15)
		var g := OmgGlyph.make(q.data[id].get("sign", "star") if known else "", 22, Color("1a1430") if known else Color.TRANSPARENT)
		g.size = Vector2.ONE * 22.0
		if known and id in Miniature.QUESTS:
			g.tint=Color.TRANSPARENT
			var art:=Miniature.new(id,39.,ended)
			art.position=Vector2(-8.5,-8.5)
			art.size=Vector2.ONE*39.
			g.add_child(art)
		add_child(g)
		_signs.append(g)


## Zeichen sitzen auf den Steinen, auch während die Kamera fährt.
func _place() -> void:
	var q := Omg.mod("quests")
	for i in _signs.size():
		var p := hall.on_screen(hall.sockets[i].global_position + Vector3(0, 0, 0.1))
		_signs[i].position = p - Vector2.ONE * 11.0
		var beat := 1.0
		if _ids[i] == _open_id(q) and not Omg.config.get_value("access/reduced_motion"):
			beat = 1.12 + 0.12 * sin(_t * 3.2)
		if i == _over or _ids[i] == _pick:
			beat *= 1.25
		hall.sockets[i].scale = Vector3(beat, beat, 0.6)
	_tip.visible = _over >= 0
	if _over >= 0:
		var id: String = _ids[_over]
		var known: bool = _signs[_over].kind != ""
		_tip.text = OmgLoc.t(q.words(id, "title")) if known else OmgLoc.t("book.tasks.hidden")
		_tip.size = Vector2(400, 36)
		_tip.position = _signs[_over].position + Vector2(11.0 - 200.0, -58.0)


## Nimmt Zeiger und Klicks auf den Edelsteinen entgegen.
class Rim extends Control:
	var of: Control

	func _has_point(p: Vector2) -> bool:
		return _hit(p) >= 0

	func _hit(p: Vector2) -> int:
		for i in of._signs.size():
			if p.distance_to(of._signs[i].position + Vector2.ONE * 11.0) < 26.0:
				return i
		return -1

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT and of != null:
			of._over = -1

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouse:
			of._over = _hit(e.position)
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and of._over >= 0 and of._signs[of._over].kind != "":
			accept_event()
			var id: String = of._ids[of._over]
			of._pick = "" if id == of._open_id(Omg.mod("quests")) or id == of._pick else id


# ---------------------------------------------------------------- Die eine Aufgabe

func _fill_main(q: Object, open_: String) -> void:
	OmgKit.clear(_main)
	_bars.clear()
	var id := _shown_id(q)
	var done: int = _ids.filter(func(i: String) -> bool: return q.done.has(i)).size()
	if id == "":
		OmgKit.text(_main, _title(), "Caption")
		OmgKit.text(_main, "book.tasks.none" if q.upcoming() == "" else "book.tasks.soon", "Big")
		OmgKit.thread(_main)
		OmgKit.text(_main, "book.tasks.count", "", {"n": done, "all": _ids.size()})
		_fill_aside()
		return
	var d: Dictionary = q.data[id]
	var o: Dictionary = q.open.get(id, {})
	var cap := OmgKit.text(_main, "", "Caption")
	cap.text = "%s  ·  %s" % [OmgLoc.t("book.tasks.side" if d.get("side", false) else _title()), OmgLoc.t("book.tasks.count", {"n": done, "all": _ids.size()})]
	cap.text = cap.text.to_upper()
	var title:=OmgKit.box(false,17)
	_main.add_child(title)
	title.add_child(Miniature.new(id,106.,q.done.get(id,"")))
	var words:=OmgKit.text(title,q.words(id,"title"),"Huge")
	words.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	OmgKit.thread(_main)
	# Was der gute Geist dazu sagte, einmal zum Nachlesen
	if not d.get("intro", []).is_empty():
		var said := OmgKit.text(_main, "", "")
		said.text = "„%s“" % OmgLoc.t(q.words(id, "intro.1")) if Omg.loc.language == "de" else "“%s”" % OmgLoc.t(q.words(id, "intro.1"))
		said.modulate.a = 0.85
	OmgKit.gap(_main, 8.0)
	for i in d.steps.size():
		var past: bool = q.done.has(id) or int(o.get("step", 0)) > i
		var now: bool = not o.is_empty() and int(o.step) == i
		if not past and not now and not o.is_empty():
			continue
		var row := OmgKit.box(false, 14)
		_main.add_child(row)
		var t := Tick.new()
		t.done = past
		t.tint = OmgKit.LEAF if past else OmgKit.GOLD
		row.add_child(t)
		var l := OmgKit.text(row, q.words(id, "step.%d" % (i + 1)), "Small" if past else "Heading")
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if now:
			_progress(q, id)
	if q.done.has(id):
		OmgKit.gap(_main, 6.0)
		var k := "outro.1" if q.done[id] == "" else "outro.%s.1" % q.done[id]
		if Omg.loc.has(q.words(id, k)):
			OmgKit.text(_main, q.words(id, k)).modulate.a = 0.86
	var prize: Array = q.prize(id)
	if not prize.is_empty() and not q.done.has(id):
		var row := OmgKit.box(false, 18)
		_main.add_child(row)
		for p: Array in prize:
			var tint: Color = {"faith": OmgKit.SKY, "food": OmgKit.GOLD}.get(p[0], Color("d7a06b"))
			row.add_child(OmgKit.medal(p[0], 38, tint))
			var l := OmgKit.text(row, "", "Strong", {}, false)
			l.text = "+%d %s" % [p[1], OmgLoc.t("book.good." + p[0])]
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if not o.is_empty():
		OmgKit.gap(_main, 10.0)
		var foot := OmgKit.box(false, 16)
		_main.add_child(foot)
		var act: String = d.steps[int(o.step)].get("open", "")
		if act == "map":
			OmgKit.rune(foot, "book.tasks.map", func() -> void: book.open("map"))
		elif act != "":
			OmgKit.rune(foot, "book.tasks.do." + act, func() -> void:
				book.close()
				if act == "build":
					Omg.mod("hud").open_plans(true)
				elif Omg.mod("land") != null:
					Omg.mod("land").bar.open(true))
		if q.way(id).is_finite():
			OmgKit.rune(foot, "book.tasks.show", func() -> void: book.visit(q.way(id), 55.0))
		if q.can_wait(id):
			var b := OmgKit.rune(foot, "book.tasks.later", func() -> void:
				_pick = ""
				Omg.actions.request("quest_later", {"id": id}), 150.0)
			OmgLoc.bind(b, "tooltip_text", "book.tasks.later.tip")
	_fill_aside()


func _title() -> String:
	var c := Omg.mod("campaign")
	return "campaign.%s.title" % Omg.world.campaign if c != null and Omg.world.has("campaign") else "book.tasks.story"


## Fortschritt der offenen Aufgabe: Balken mit Zahl, bei zwei Wegen einer für jede Seite.
func _progress(q: Object, id: String) -> void:
	var e: Dictionary = q.view()[0]
	if e.has("duel"):
		for i in 2:
			var h := OmgKit.box(false, 12)
			_main.add_child(h)
			h.add_child(OmgKit.medal("sun" if i == 0 else "horns", 34, OmgKit.GOLD if i == 0 else OmgKit.EMBER))
			var g := OmgKit.ray(h, OmgKit.GOLD if i == 0 else OmgKit.EMBER)
			_bars.append([func() -> void:
				if q.open.has(id):
					g.value = q.view()[0].duel[i]])
		return
	if not (e.count or e.bar):
		return
	var h := OmgKit.box(false, 16)
	_main.add_child(h)
	var g := OmgKit.ray(h, OmgKit.GOLD)
	var n := OmgKit.text(h, "", "Heading", {}, false)
	_bars.append([func() -> void:
		if q.open.has(id):
			var x: Dictionary = q.view()[0]
			g.value = x.have / maxf(x.need, 0.001)
			n.text = "%d / %d" % [mini(int(x.have), int(x.need)), int(x.need)] if x.count else "%d %%" % roundi(clampf(x.have, 0.0, 1.0) * 100.0)])


# ---------------------------------------------------------------- Nebenbei

## Begebenheiten im Dorf und offene Fragen des Rivalen.
func _extra() -> Array:
	var out: Array = []
	if Omg.mod("tales") != null:
		out.append_array(Omg.mod("tales").view())
	if Omg.mod("faith") != null:
		out.append_array(Omg.mod("faith").parley.view())
	return out


func _fill_aside() -> void:
	var got := _extra().slice(0, 3)
	if got.is_empty():
		return
	OmgKit.gap(_main, 14.0)
	OmgKit.text(_main, "book.tasks.beside", "Caption")
	for g: Dictionary in got:
		var h := OmgKit.row(_main, 54, func() -> void:
			book.close()
			if g.has("tale"):
				Omg.mod("tales").open(g.tale)
			else:
				g.open.call())
		h.add_child(OmgKit.medal(g.sign, 38, OmgKit.SKY))
		var l := OmgKit.text(h, g.title, "Strong", g.get("args", {}))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## Goldener Stern für den nächsten Schritt, Haken für das Geschaffte.
class Tick extends Control:
	var done := true
	var tint := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(26, 26)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		if done:
			draw_polyline(PackedVector2Array([c + Vector2(-7, 0.5), c + Vector2(-2, 6), c + Vector2(8, -6)]), tint, 3.4, true)
			return
		draw_circle(c, 12.0, Color(tint, 0.16), true, -1.0, true)
		for k in 4:
			var d := Vector2.from_angle(k * PI * 0.5)
			draw_colored_polygon(PackedVector2Array([c + d * 12.0, c + d.orthogonal() * 3.4, c - d.orthogonal() * 3.4]), tint.lightened(0.25))
