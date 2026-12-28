extends HBoxContainer
## Karte: links die Insel, rechts, was man über sie weiß. Ein Klick in die Wolken schickt einen
## Kundschafter, ein Klick auf bekanntes Land fliegt dorthin. Mehr muss man nicht wissen.

var book: OmgBook
var _chart: OmgChart
var _known: Label
var _bar: OmgKit.Gauge
var _scouts: HBoxContainer
var _hint: Label
var _where: Label
var _list: VBoxContainer
var _more: Label
var _spots: GridContainer
var _shown := ""
var _look: OmgOutlook
var _said: Array = []
var _due := 0.0
var _seen := ""


func _ready() -> void:
	add_theme_constant_override("separation", 26)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := OmgKit.box(true, 10)
	add_child(left)
	_chart = OmgChart.new()
	_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chart.picked.connect(_pick)
	left.add_child(_chart)
	resized.connect(func() -> void: _chart.custom_minimum_size.x = maxf(size.y - 46.0, 300.0))
	_where = OmgKit.text(left, "", "Strong", {}, false)
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_where.custom_minimum_size.y = 34
	var side := OmgKit.box(true, 16)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(side)
	if Omg.mod("discovery") != null and not Omg.mod("discovery")._open:
		var top := OmgKit.plate(side, true)
		var row := OmgKit.box(false, 16)
		top.add_child(row)
		row.add_child(OmgKit.medal("cloud", 58, OmgKit.SKY))
		var v := OmgKit.box(true, 4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		_known = OmgKit.text(v, "", "Heading")
		_bar = OmgKit.bar(v, OmgKit.SKY, 14.0)
		OmgKit.gap(top, 2.0)
		_scouts = OmgKit.box(false, 10)
		top.add_child(_scouts)
		_hint = OmgKit.text(top, "")
	var towns := OmgKit.plate(side, false)
	(towns.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	OmgKit.heading(towns, "hut", "book.map.towns")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	towns.add_child(scroll)
	var all := OmgKit.box(true, 8)
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(all)
	_list = OmgKit.box(true, 8)
	all.add_child(_list)
	_spots = GridContainer.new()
	_spots.columns = 2
	_spots.add_theme_constant_override("h_separation", 8)
	_spots.add_theme_constant_override("v_separation", 8)
	all.add_child(_spots)
	_look = OmgOutlook.new()
	_look.custom_minimum_size.y = 250
	_look.dist = 70.0
	_look.at = Omg.mod("camera").focus
	_look.follow = func() -> Vector3: return _chart.hover() if _chart.hover().is_finite() else _look.at
	towns.add_child(_look)
	_more = OmgKit.text(towns, "", "Small")
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_refresh()


## Antwort unter der Karte, dort, wo man gerade hinsieht.
func _answer(key: String) -> void:
	_said = [OmgLoc.t(key), Time.get_ticks_msec() + 4000]


func _process(delta: float) -> void:
	_where.text = _said[0] if not _said.is_empty() and Time.get_ticks_msec() < _said[1] else _chart.about()
	_due -= delta
	if _due <= 0.0:
		_due = 0.3
		_refresh()


func _refresh() -> void:
	var map := Omg.mod("discovery")
	if _known != null:
		var part: float = map.known()
		_known.text = OmgLoc.t("book.map.known", {"n": roundi(part * 100.0)})
		_bar.value = part
		var all: int = map.spare() + map.scouts.size()
		var now := "%d/%d" % [map.spare(), all]
		if now != _seen:
			_seen = now
			OmgKit.clear(_scouts)
			for i in all:
				_scouts.add_child(OmgKit.medal("people", 40, OmgKit.LEAF if i < map.spare() else Color("7f8797")))
			var l := OmgKit.text(_scouts, "book.map.scouts", "Strong", {"n": map.spare(), "all": all})
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_hint.text = OmgLoc.t("book.map.hint" if map.spare() > 0 else "book.map.away")
	_towns()
	_others()


## Alles Übrige, was man kennt: Auftrag, Höhle, Funde, Tiere. Die Zeichen sind dieselben wie auf der Karte.
func _others() -> void:
	var got: Array = _chart.places().filter(func(e: Array) -> bool: return not e.size() > 3)
	var q := Omg.mod("quests")
	if q != null and not q.open.is_empty() and q.way(q.open.keys()[0]).is_finite():
		got.append(["goal", q.way(q.open.keys()[0]), OmgLoc.t(q.words(q.open.keys()[0], "title"))])
	got.reverse()
	var now := str(got.map(func(e: Array) -> String: return e[0] + e[2]))
	if now == _shown:
		for i in got.size():
			_spots.get_child(i).set_meta("at", got[i][1])
		return
	_shown = now
	OmgKit.clear(_spots)
	for e: Array in got:
		var h := OmgKit.row(_spots, 48, Callable())
		var b: Button = h.get_parent()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("at", e[1])
		b.pressed.connect(func() -> void: book.visit(b.get_meta("at"), 55.0))
		var m := OmgChart.Sample.new()
		m.kind = e[0]
		m.custom_minimum_size = Vector2(32, 32)
		h.add_child(m)
		var l := OmgKit.text(h, "", "Strong", {}, false)
		l.text = e[2]
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## Bekannte Dörfer: Wappenfarbe, Name, Einwohner, Glaube. Ein Klick fliegt hin.
func _towns() -> void:
	var town := Omg.mod("settlement")
	var map := Omg.mod("discovery")
	var faith := Omg.mod("faith")
	var got: Array = town.towns.filter(func(t: Dictionary) -> bool: return map == null or map.knows(t.center))
	got.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id < b.id if (a.god == 0) == (b.god == 0) else a.god == 0)
	var left: int = town.towns.size() - got.size()
	_more.visible = left > 0
	_more.text = OmgLoc.t("book.map.more", {"n": left}) if left > 0 else ""
	while _list.get_child_count() > got.size():
		var c := _list.get_child(-1)
		_list.remove_child(c)
		c.queue_free()
	for i in got.size():
		var t: Dictionary = got[i]
		var tint: Color = OmgChart.HUE.own if t.god == 0 else OmgChart.HUE.foe if t.god == 1 else OmgChart.HUE.free
		if i == _list.get_child_count():
			_list.add_child(_town_row())
		var b: Button = _list.get_child(i)
		b.set_meta("at", t.center)
		var h := b.get_child(0)
		(h.get_child(0) as OmgKit.Medal).tint = tint
		(h.get_child(1).get_child(0).get_child(0) as Label).text = t.name
		(h.get_child(1).get_child(0).get_child(1) as Label).text = OmgLoc.t("book.map.people", {"n": int(town.people.summary(t.id)[0])})
		var g: OmgKit.Gauge = h.get_child(1).get_child(1)
		g.tint = OmgKit.GOLD
		g.value = faith.grip[t.id][0] if faith != null and faith.grip.has(t.id) else 1.0


func _town_row() -> Button:
	var h := OmgKit.row(null, 66, Callable())
	var b: Button = h.get_parent()
	b.pressed.connect(func() -> void: book.visit(b.get_meta("at"), 90.0))
	OmgLoc.bind(b, "tooltip_text", "book.map.town.tip")
	h.add_child(OmgKit.medal("hut", 44))
	var v := OmgKit.box(true, 5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var top := OmgKit.box(false, 8)
	v.add_child(top)
	OmgKit.text(top, "", "Strong", {}, false).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	OmgKit.text(top, "", "Small", {}, false)
	OmgKit.bar(v, OmgKit.GOLD, 9.0)
	return b


func _pick(at: Vector3, known: bool) -> void:
	if known:
		book.visit(at, clampf(Omg.mod("camera").dist, 55.0, 160.0))
		return
	if Omg.mod("discovery").spare() <= 0:
		_chart.flash(at, false)
		_answer("book.map.away")
		return
	# Als Gast im Netz kommt die Antwort später; dann zeigt der Weg auf der Karte, dass es geklappt hat.
	var ok: bool = Omg.actions.request("scout", {"at": at}) != false
	_chart.flash(at, ok)
	_answer("book.map.sent" if ok else "discovery.no_way")
	if Omg.mod("fx") != null:
		Omg.mod("fx").ui("tick" if ok else "thud", -10.0)
	_due = 0.0
