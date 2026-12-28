extends HBoxContainer
## Aufträge: links der Weg der Geschichte, rechts die eine Aufgabe, um die es gerade geht.

var book: OmgBook
var _list: VBoxContainer
var _main: VBoxContainer
var _aside: HBoxContainer
var _count: Label
var _pick := ""                         ## angesehene Aufgabe, leer = die offene
var _state := ""
var _bars: Array = []
var _due := 0.0


func _ready() -> void:
	add_theme_constant_override("separation", 26)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := OmgKit.plate(self, false, 12)
	(left.get_parent() as Control).custom_minimum_size.x = 430
	var top := OmgKit.box(false, 8)
	left.add_child(top)
	OmgKit.heading(top, "star", _title())
	_count = OmgKit.text(top, "", "Strong", {}, false)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = OmgKit.box(true, 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var right := OmgKit.box(true, 16)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	_main = OmgKit.plate(right, true, 16)
	(_main.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	_aside = OmgKit.box(false, 14)
	right.add_child(_aside)
	_refresh()


func _title() -> String:
	var c := Omg.mod("campaign")
	return "campaign.%s.title" % Omg.world.campaign if c != null and Omg.world.has("campaign") else "book.tasks.story"


func _process(delta: float) -> void:
	_due -= delta
	if _due <= 0.0:
		_due = 0.3
		_refresh()


## Neu gebaut wird nur, wenn sich wirklich etwas geändert hat; sonst laufen nur die Balken weiter.
func _refresh() -> void:
	var q := Omg.mod("quests")
	var open_: String = q.open.keys()[0] if not q.open.is_empty() else ""
	var now := "%s|%s|%s|%s|%d" % [open_, q.open[open_].step if open_ != "" else -1, q.done.size(), _pick, _extra().size()]
	if now != _state:
		_state = now
		_fill_list(q, open_)
		_fill_main(q, open_)
		_fill_aside()
	for b: Array in _bars:
		b[0].call()


func _fill_list(q: Object, open_: String) -> void:
	OmgKit.clear(_list)
	var ids: Array = q.data.keys().filter(func(id: String) -> bool: return q.done.get(id, "") != "skipped")
	_count.text = "%d / %d" % [ids.filter(func(id: String) -> bool: return q.done.has(id)).size(), ids.size()]
	var next: String = q.upcoming() if open_ == "" else ""
	var hidden := 0
	for id: String in ids:
		var known: bool = q.done.has(id) or id == open_ or id == next or q._held.has(id)
		if not known:
			hidden += 1
			continue
		var h := OmgKit.row(_list, 54, func() -> void:
			_pick = "" if id == open_ else id
			_state = ""
			_refresh.call_deferred(), id == (_pick if _pick != "" else open_))
		var ended: String = q.done.get(id, "?")
		h.add_child(OmgKit.medal(q.data[id].get("sign", "star"), 36, OmgKit.SKY if id == open_ else Color("9aa3b5") if ended == "?" else OmgKit.EMBER if ended == "bad" else OmgKit.LEAF))
		var l := OmgKit.text(h, q.words(id, "title"), "Strong")
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if ended != "?":
			var tick := Tick.new()
			tick.tint = OmgKit.EMBER if ended == "bad" else OmgKit.LEAF
			h.add_child(tick)
			l.modulate.a = 0.82
	if hidden > 0:
		var l := OmgKit.text(_list, "book.tasks.more", "Small", {"n": hidden})
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.modulate.a = 0.8


func _fill_main(q: Object, open_: String) -> void:
	OmgKit.clear(_main)
	_bars.clear()
	var id := _pick if _pick != "" else open_
	if id == "":
		OmgKit.gap(_main)
		var m := OmgKit.medal("star", 110, OmgKit.GOLD)
		m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_main.add_child(m)
		var l := OmgKit.text(_main, "book.tasks.none" if q.upcoming() == "" else "book.tasks.soon", "Heading")
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		OmgKit.gap(_main)
		return
	var d: Dictionary = q.data[id]
	var o: Dictionary = q.open.get(id, {})
	var head := OmgKit.box(false, 24)
	_main.add_child(head)
	head.add_child(OmgKit.medal(d.get("sign", "star"), 104, OmgKit.SKY if d.get("side", false) else OmgKit.GOLD))
	var v := OmgKit.box(true, 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(v)
	OmgKit.text(v, "book.tasks.side" if d.get("side", false) else "book.tasks.main", "Small").modulate.a = 0.8
	OmgKit.text(v, q.words(id, "title"), "Huge").add_theme_font_size_override("font_size", 42)
	# Was der gute Geist dazu sagte, einmal zum Nachlesen
	if not d.get("intro", []).is_empty():
		var said := OmgKit.text(_main, "", "")
		said.text = "„%s“" % OmgLoc.t(q.words(id, "intro.1")) if Omg.loc.language == "de" else "“%s”" % OmgLoc.t(q.words(id, "intro.1"))
		said.modulate.a = 0.86
	OmgKit.gap(_main, 4.0)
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
	# Ausblick auf den Ort, an dem es weitergeht
	if q.open.has(id) and q.way(id).is_finite():
		var o_ := OmgOutlook.new()
		o_.size_flags_vertical = Control.SIZE_EXPAND_FILL
		o_.custom_minimum_size.y = 120
		o_.follow = func() -> Vector3: return q.way(id) if q.open.has(id) else Vector3.INF
		_main.add_child(o_)
	else:
		OmgKit.gap(_main)
	var prize: Array = q.prize(id)
	if not prize.is_empty() and not q.done.has(id):
		var row := OmgKit.box(false, 10)
		_main.add_child(row)
		OmgKit.text(row, "book.tasks.prize", "Strong", {}, false).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		for p: Array in prize:
			OmgKit.chip(row, p[0], "+%d %s" % [p[1], OmgLoc.t("book.good." + p[0])], {"faith": OmgKit.SKY, "food": OmgKit.GOLD}.get(p[0], Color("d7a06b")))
	if o.is_empty():
		return
	var foot := OmgKit.box(false, 12)
	_main.add_child(foot)
	var act: String = d.steps[int(o.step)].get("open", "")
	if act == "map":
		_action(foot, "book.tasks.map", func() -> void: book.open("map"))
	elif act != "":
		_action(foot, "book.tasks.do." + act, func() -> void:
			book.close()
			if act == "build":
				Omg.mod("hud").open_plans(true)
			elif Omg.mod("land") != null:
				Omg.mod("land").bar.open(true))
	if q.way(id).is_finite():
		_action(foot, "book.tasks.show", func() -> void: book.visit(q.way(id), 55.0))
	OmgKit.gap(foot)
	if q.can_wait(id):
		var b := OmgStyle.button("book.tasks.later", func() -> void:
			_pick = ""
			Omg.actions.request("quest_later", {"id": id}))
		b.theme_type_variation = "Tab"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(130, 52)
		OmgLoc.bind(b, "tooltip_text", "book.tasks.later.tip")
		foot.add_child(b)


func _action(into: Control, key: String, fn: Callable) -> void:
	var b := OmgStyle.button(key, fn)
	b.theme_type_variation = "Tab"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(230, 52)
	into.add_child(b)
	b.add_theme_stylebox_override("normal", b.get_theme_stylebox("pressed", "Tab"))


## Fortschritt der offenen Aufgabe: Balken mit Zahl, bei zwei Wegen einer für jede Seite.
func _progress(q: Object, id: String) -> void:
	var e: Dictionary = q.view()[0]
	if e.has("duel"):
		for i in 2:
			var h := OmgKit.box(false, 12)
			_main.add_child(h)
			h.add_child(OmgKit.medal("sun" if i == 0 else "horns", 32, OmgKit.GOLD if i == 0 else OmgKit.EMBER))
			var g := OmgKit.bar(h, OmgKit.GOLD if i == 0 else OmgKit.EMBER, 16.0)
			_bars.append([func() -> void:
				if q.open.has(id):
					g.value = q.view()[0].duel[i]])
		return
	if not (e.count or e.bar):
		return
	var h := OmgKit.box(false, 14)
	_main.add_child(h)
	var g := OmgKit.bar(h, OmgKit.GOLD, 18.0)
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
	OmgKit.clear(_aside)
	for g: Dictionary in _extra().slice(0, 3):
		var h := OmgKit.row(_aside, 72, func() -> void:
			book.close()
			if g.has("tale"):
				Omg.mod("tales").open(g.tale)
			else:
				g.open.call())
		(h.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(OmgKit.medal(g.sign, 44, OmgKit.SKY))
		var l := OmgKit.text(h, g.title, "Strong", g.get("args", {}))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## Kästchen mit Haken.
class Tick extends Control:
	var done := true
	var tint := Color.WHITE

	func _init() -> void:
		custom_minimum_size = Vector2(26, 26)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 12.0, Omg.look.color("metal_edge"), true, -1.0, true)
		draw_circle(c, 10.5, Color("131a30"), true, -1.0, true)
		if done:
			draw_polyline(PackedVector2Array([c + Vector2(-5.5, 0.5), c + Vector2(-1.5, 4.5), c + Vector2(6, -4.5)]), tint, 3.0, true)
		else:
			draw_circle(c, 4.5, tint, true, -1.0, true)
