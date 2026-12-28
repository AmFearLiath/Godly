extends VBoxContainer
## Macht: der Rang als Wappen, der Weg der sechs Ränge und was das Volk zum Wachsen braucht.

const Rank := preload("res://modules/hud/rank.gd")

var book: OmgBook
var _up: OmgAscent
var _crest: Crest
var _name: Label
var _folk: Label
var _bar: OmgKit.Gauge
var _left: Label
var _flow: Label
var _max: Label
var _towns: Label
var _road: Road
var _gift: Label
var _gift_name: Label
var _needs: Array = []                  ## [Wert, Hinweis, Zeichen]
var _seen := -1
var _due := 0.0


func _ready() -> void:
	_up = Omg.mod("ascent")
	add_theme_constant_override("separation", 16)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := OmgKit.box(false, 16)
	add_child(top)
	var hero := OmgKit.plate(top, true)
	(hero.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(hero.get_parent() as Control).size_flags_stretch_ratio = 1.55
	var h := OmgKit.box(false, 26)
	hero.add_child(h)
	_crest = Crest.new()
	_crest.custom_minimum_size = Vector2(158, 168)
	h.add_child(_crest)
	var v := OmgKit.box(true, 5)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_name = OmgKit.text(v, "", "Huge")
	_folk = OmgKit.text(v, "", "Heading")
	OmgKit.gap(v, 4.0)
	if _up.on():
		_bar = OmgKit.bar(v, OmgKit.GOLD, 20.0)
		_left = OmgKit.text(v, "", "Strong")
	var facts := OmgKit.box(true, 10)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(facts)
	_flow = OmgKit.figure(facts, "faith", "book.power.flow", OmgKit.SKY)
	_max = OmgKit.figure(facts, "star", "book.power.max", OmgKit.GOLD)
	_towns = OmgKit.figure(facts, "hut", "book.power.towns", OmgKit.LEAF)
	if _up.on():
		var mid := OmgKit.plate(self, false, 12)
		(mid.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
		OmgKit.gap(mid)
		_road = Road.new()
		_road.up = _up
		_road.custom_minimum_size.y = 150
		_road.look = _up.rank
		_road.looked.connect(_gives)
		mid.add_child(_road)
		_gift_name = OmgKit.text(mid, "", "Heading")
		_gift_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_gift = OmgKit.text(mid, "")
		_gift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		OmgKit.gap(mid)
	var grow := OmgKit.plate(self, false, 14)
	OmgKit.heading(grow, "leaf", "book.power.grow", OmgKit.LEAF)
	var row := OmgKit.box(false, 14)
	grow.add_child(row)
	for e: Array in [["food", "book.grow.food"], ["house", "book.grow.room"], ["mood", "book.grow.mood"], ["people", "book.grow.family"]]:
		if e[0] == "people" and not _up.on():
			continue
		_needs.append(_need(row, e[0], e[1]))
	_refresh()
	_gives(mini(_up.rank + 1, _up.ranks.size() - 1))


func _need(into: Control, sign_: String, key: String) -> Array:
	var h := OmgKit.box(false, 12)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(h)
	var m := OmgKit.medal(sign_, 54)
	h.add_child(m)
	var v := OmgKit.box(true, 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	OmgKit.text(v, key, "Small", {}, false).modulate.a = 0.85
	var n := OmgKit.text(v, "", "Heading", {}, false)
	var tip := OmgKit.text(v, "", "Small")
	return [n, tip, m]


func _process(delta: float) -> void:
	_due -= delta
	if _due <= 0.0:
		_due = 0.4
		_refresh()


func _gives(r: int) -> void:
	if _road == null:
		return
	_road.look = r
	_road.queue_redraw()
	_gift_name.text = OmgLoc.t("ascent.rank.%d" % r) if r <= _up.rank else OmgLoc.t("ascent.path.at", {"what": OmgLoc.t("ascent.rank.%d" % r), "n": int(_up.ranks[r].folk)})
	_gift.text = _up.gives(r)


func _refresh() -> void:
	var town := Omg.mod("settlement")
	var folk := _up.followers()
	var own: Array = town.towns.filter(func(t: Dictionary) -> bool: return t.god == 0)
	if _crest.rank != _up.rank or _seen < 0:
		_seen = _up.rank
		_crest.rank = _up.rank
		_crest.queue_redraw()
	_name.text = OmgLoc.t("ascent.rank.%d" % _up.rank)
	_folk.text = OmgLoc.t("book.power.folk", {"n": folk})
	_towns.text = str(own.size())
	var m := Omg.mod("miracles")
	if m != null:
		_flow.text = "+%.1f" % (m.flow() * 60.0)
		_max.text = str(roundi(m.limit()))
	if _bar != null:
		var last := _up.rank + 1 >= _up.ranks.size()
		var from: float = _up.ranks[_up.rank].folk
		var to: float = from if last else float(_up.ranks[_up.rank + 1].folk)
		_bar.value = 1.0 if last else clampf((folk - from) / maxf(to - from, 1.0), 0.0, 1.0)
		_left.text = OmgLoc.t("ascent.goal.last") if last else OmgLoc.t("book.power.next", {"n": maxi(int(to) - folk, 0), "what": OmgLoc.t("ascent.rank.%d" % (_up.rank + 1))})
		_road.queue_redraw()
	_growth(town, own)


## Was gerade zum Wachsen fehlt, jeweils als Zahl mit einem kurzen Rat.
func _growth(town: Object, own: Array) -> void:
	if own.is_empty():
		return
	var t: Dictionary = own[0]
	var sum: PackedFloat32Array = town.people.summary(t.id)
	var n := maxf(sum[0], 1.0)
	var food: float = town.people.stock(t.id)[0]
	var beds: int = Omg.mod("journeys").room(t) if Omg.mod("journeys") != null else 0
	_say(0, str(int(food)), food >= n * 1.5, "book.grow.food.ok" if food >= n * 1.5 else "book.grow.food.low")
	_say(1, str(maxi(beds, 0)), beds >= 2, "book.grow.room.ok" if beds >= 2 else "book.grow.room.low")
	_say(2, "%d %%" % roundi(sum[1] * 100.0), sum[1] >= 0.45, "book.grow.mood.ok" if sum[1] >= 0.45 else "book.grow.mood.low")
	if _needs.size() > 3:
		var ready_ := beds >= 2 and food >= n * 1.5
		var wait := maxi(Omg.mod("journeys").walkers - Omg.tick, 0) / int(Omg.SIM_HZ) if Omg.mod("journeys") != null else 0
		_say(3, "%d:%02d" % [wait / 60, wait % 60] if ready_ else "–", ready_, "book.grow.family.ok" if ready_ else "book.grow.family.low")


func _say(i: int, value: String, good: bool, key: String) -> void:
	_needs[i][0].text = value
	_needs[i][1].text = OmgLoc.t(key)
	var tint := OmgKit.LEAF if good else OmgKit.EMBER
	if _needs[i][2].tint != tint:
		_needs[i][2].tint = tint


## Das eigene Wappen, groß und mit Strahlen für jeden erreichten Rang.
class Crest extends Control:
	var rank := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var tone := Color(Rank.COLORS[rank])
		var c := size * 0.5
		for i in 24:
			var d := Vector2.from_angle(i * TAU / 24.0)
			draw_line(c + d * 62.0, c + d * (70.0 + (12.0 if i % 2 == 0 else 5.0)), Color(tone, 0.55), 2.4, true)
		shield(self, c, 2.25, rank, true)

	static func shield(on: Control, c: Vector2, k: float, r: int, lit: bool) -> void:
		var tone := Color(Rank.COLORS[r])
		if not lit:
			tone = tone.lerp(Color("808fa2"), 0.6)
		var crest := PackedVector2Array()
		for d in [Vector2(-24, -21), Vector2(-12, -19), Vector2(0, -29), Vector2(12, -19), Vector2(24, -21), Vector2(22, 5), Vector2(17, 17), Vector2(0, 29), Vector2(-17, 17), Vector2(-22, 5), Vector2(-24, -21)]:
			crest.append(d * k + c)
		on.draw_colored_polygon(crest, Color("16213f"))
		on.draw_polyline(crest, Color("795644"), 5.0 * k * 0.6, true)
		on.draw_polyline(crest, Color("ffe5a7") if lit else Color("9a8f88"), 2.0 * k * 0.7, true)
		on.draw_circle(c, 19.0 * k, Color(tone, 0.2), true, -1.0, true)
		on.draw_arc(c, 19.0 * k, 0.0, TAU, 60, tone, 1.2 * k, true)
		Rank.engrave(on, c, 15.0 * k, r, Color("fff0bc") if lit else tone, tone)


## Der Weg der Ränge: eine Linie, sechs Wappen. Überfahren zeigt, was ein Rang bringt.
class Road extends Control:
	signal looked(r: int)
	var up: OmgAscent
	var look := 0
	var _font := preload("res://assets/fonts/Inter-fett.ttf")

	func _spot(i: int) -> Vector2:
		var pad := 90.0
		return Vector2(pad + (size.x - pad * 2.0) * i / (up.ranks.size() - 1.0), 62.0)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouse:
			for i in up.ranks.size():
				if absf(e.position.x - _spot(i).x) < 60.0 and look != i:
					looked.emit(i)

	func _draw() -> void:
		var a := _spot(0)
		var b := _spot(up.ranks.size() - 1)
		draw_line(a, b, Omg.look.color("metal_edge"), 9.0, true)
		draw_line(a, b, Color("131a30"), 6.0, true)
		var share := 0.0
		if up.rank + 1 < up.ranks.size():
			var from := float(up.ranks[up.rank].folk)
			share = clampf((up.followers() - from) / maxf(float(up.ranks[up.rank + 1].folk) - from, 1.0), 0.0, 1.0)
		draw_line(a, _spot(up.rank).lerp(_spot(mini(up.rank + 1, up.ranks.size() - 1)), share), OmgKit.GOLD, 6.0, true)
		var ink := get_theme_color("font_color", "Label")
		for i in up.ranks.size():
			var p := _spot(i)
			if i == look:
				draw_circle(p, 58.0, Color(OmgKit.GOLD, 0.2), true, -1.0, true)
				draw_arc(p, 58.0, 0.0, TAU, 60, OmgKit.GOLD, 2.0, true)
			Crest.shield(self, p, 1.42 if i == look else 1.22, i, i <= up.rank)
			var words := OmgLoc.t("book.power.at", {"n": int(up.ranks[i].folk)}) if i > up.rank else OmgLoc.t("ascent.rank.%d" % i)
			var w := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			draw_string(_font, Vector2(p.x - w * 0.5, 143.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(ink, 1.0 if i <= up.rank or i == look else 0.75))
