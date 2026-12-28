extends Control
## Weltenbecken: die Insel als lebendes Relief. Ein Klick in die Wolken schickt einen Kundschafter,
## ein Klick auf bekanntes Land fliegt dorthin. Rechts steht, was man schon kennt.

var book: OmgBook
var hall: OmgHall
var _chart: OmgChart
var _known: Label
var _scouts: HBoxContainer
var _ready_: Label
var _hint: Label
var _where: Label
var _list: VBoxContainer
var _more: Label
var _shown := ""
var _said: Array = []
var _due := 0.0
var _seen := ""


func _ready() -> void:
	_chart = OmgChart.new()
	_chart.hall = hall
	_chart.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chart.picked.connect(_pick)
	add_child(_chart)
	_where = OmgKit.text(self, "", "Heading", {}, false)
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var side := OmgKit.column(self, false, 500.0, 10)
	OmgKit.text(side, "book.hall.map", "Caption")
	if Omg.mod("discovery") != null and not Omg.mod("discovery")._open:
		_known = OmgKit.text(side, "", "Big")
		OmgKit.thread(side)
		var row := OmgKit.box(false, 12)
		side.add_child(row)
		_scouts = OmgKit.box(false, 5)
		row.add_child(_scouts)
		_ready_ = OmgKit.text(row, "", "Strong")
		_ready_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_hint = OmgKit.text(side, "")
		OmgKit.gap(side, 16.0)
	OmgKit.text(side, "book.map.towns", "Heading")
	OmgKit.thread(side)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	_list = OmgKit.box(true, 2)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_more = OmgKit.text(side, "", "Small")
	_refresh()


## Antwort unter dem Becken, dort, wo man gerade hinsieht.
func _answer(key: String) -> void:
	_said = [OmgLoc.t(key), Time.get_ticks_msec() + 4000]


func _process(delta: float) -> void:
	_where.text = _said[0] if not _said.is_empty() and Time.get_ticks_msec() < _said[1] else _chart.about()
	_where.size = Vector2(900, 40)
	_where.position = Vector2(size.x * (0.5 - OmgHall.STAND.map[2] * 0.95) - 450.0, size.y - 176.0)
	_due -= delta
	if _due <= 0.0:
		_due = 0.3
		_refresh()


func _refresh() -> void:
	var map := Omg.mod("discovery")
	if _known != null:
		_known.text = OmgLoc.t("book.map.known", {"n": roundi(map.known() * 100.0)})
		var all: int = map.spare() + map.scouts.size()
		var now := "%d/%d" % [map.spare(), all]
		if now != _seen:
			_seen = now
			OmgKit.clear(_scouts)
			for i in all:
				_scouts.add_child(OmgKit.medal("people", 42, OmgKit.LEAF if i < map.spare() else Color("7f8797")))
		_ready_.text = OmgLoc.t("book.map.scouts", {"n": map.spare(), "all": all})
		_hint.text = OmgLoc.t("book.map.hint" if map.spare() > 0 else "book.map.away")
	_places()


## Alles Bekannte als eine Liste: Auftrag und Tier zuerst, dann Dörfer, dann Höhle und Funde.
func _places() -> void:
	var got: Array = _chart.places()
	var rank := {"goal": 0, "creature": 1, "own": 2, "free": 3, "foe": 4, "cave": 5, "find": 6}
	var q := Omg.mod("quests")
	if q != null and not q.open.is_empty() and q.way(q.open.keys()[0]).is_finite():
		got.append(["goal", q.way(q.open.keys()[0]), OmgLoc.t(q.words(q.open.keys()[0], "title"))])
	var order := range(got.size())
	order.sort_custom(func(a: int, b: int) -> bool: return a < b if rank.get(got[a][0], 7) == rank.get(got[b][0], 7) else rank.get(got[a][0], 7) < rank.get(got[b][0], 7))
	got = order.map(func(i: int) -> Array: return got[i])
	var town := Omg.mod("settlement")
	var left: int = town.towns.size() - got.filter(func(e: Array) -> bool: return e.size() > 3).size()
	_more.visible = left > 0
	_more.text = OmgLoc.t("book.map.more", {"n": left}) if left > 0 else ""
	var now := str(got.map(func(e: Array) -> String: return e[0] + e[2]))
	if now != _shown:
		_shown = now
		OmgKit.clear(_list)
		for e: Array in got:
			_row(e)
	for i in got.size():
		var b := _list.get_child(i) as Button
		b.set_meta("at", got[i][1])
		if got[i].size() > 3:
			(b.get_meta("folk") as Label).text = OmgLoc.t("book.map.people", {"n": int(town.people.summary(got[i][3])[0])})


func _row(e: Array) -> void:
	var h := OmgKit.row(_list, 50, Callable())
	var b := h.get_parent() as Button
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func() -> void: book.visit(b.get_meta("at"), 90.0 if e.size() > 3 else 55.0))
	if e.size() > 3 and Omg.mod("customs") != null:
		b.tooltip_text = Omg.mod("customs").describe(e[3])
	var m := OmgChart.Sample.new()
	m.kind = e[0]
	m.custom_minimum_size = Vector2(34, 34)
	h.add_child(m)
	var l := OmgKit.text(h, "", "Heading", {}, false)
	l.add_theme_font_size_override("font_size", 25)
	l.text = e[2]
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var n := OmgKit.text(h, "", "Small", {}, false)
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.set_meta("folk", n)


func _pick(at: Vector3, known: bool) -> void:
	if known:
		book.visit(at, clampf(Omg.mod("camera").dist, 55.0, 160.0))
		return
	if Omg.mod("discovery").spare() <= 0:
		_chart.flash(at, false)
		_answer("book.map.away")
		return
	# Als Gast im Netz kommt die Antwort später; dann zeigt der Weg im Becken, dass es geklappt hat.
	var ok: bool = Omg.actions.request("scout", {"at": at}) != false
	_chart.flash(at, ok)
	_answer("book.map.sent" if ok else "discovery.no_way")
	if Omg.mod("fx") != null:
		Omg.mod("fx").ui("tick" if ok else "thud", -10.0)
	_due = 0.0
