extends Control
## Himmelstreppe: sechs Stufen, sechs Ränge. Feuer brennt auf jeder erreichten Stufe, und jeder Gläubige ist ein
## Lichtpunkt, der zum Gott aufsteigt. Darunter steht, was dem Volk zum Wachsen fehlt.

const Rank := preload("res://modules/hud/rank.gd")

var book: OmgBook
var hall: OmgHall
var _up: OmgAscent
var _name: Label
var _folk: Label
var _bar: OmgKit.Ray
var _left: Label
var _facts: Label
var _steps: Steps
var _over: VBoxContainer                ## schwebt über dem betrachteten Wappen
var _gift: Label
var _gift_name: Label
var _look := 0                          ## betrachtete Stufe
var _needs: Array = []                  ## [Wert, Hinweis, Zeichen]
var _due := 0.0


func _ready() -> void:
	_up = Omg.mod("ascent")
	var steps := Steps.new()
	steps.of = self
	_steps = steps
	steps.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(steps)
	var top: VBoxContainer = OmgKit.box(true, 4)
	top.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top.position = Vector2(76, 54)
	top.custom_minimum_size.x = 620
	add_child(top)
	OmgKit.text(top, "book.hall.power", "Caption")
	_name = OmgKit.text(top, "", "Huge")
	OmgKit.thread(top)
	_folk = OmgKit.text(top, "", "Heading")
	if _up.on():
		_bar = OmgKit.ray(top)
		_left = OmgKit.text(top, "", "Strong")
	_facts = OmgKit.text(top, "", "Small")
	var foot: VBoxContainer = OmgKit.box(true, 6)
	foot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_left = 90
	foot.offset_right = -90
	foot.offset_top = -330
	foot.offset_bottom = -150
	foot.alignment = BoxContainer.ALIGNMENT_END
	add_child(foot)
	if _up.on():
		_over = OmgKit.box(true, 0)
		_over.alignment = BoxContainer.ALIGNMENT_END
		_over.size = Vector2(390, 130)
		add_child(_over)
		_gift_name = OmgKit.text(_over, "", "Heading")
		_gift = OmgKit.text(_over, "")
		for l: Label in [_gift_name, _gift]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OmgKit.thread(foot, true)
	var row := OmgKit.box(false, 30)
	foot.add_child(row)
	for e: Array in [["food", "book.grow.food"], ["house", "book.grow.room"], ["mood", "book.grow.mood"], ["people", "book.grow.family"]]:
		if e[0] == "people" and not _up.on():
			continue
		_needs.append(_need(row, e[0], e[1]))
	_look = mini(_up.rank + 1, _up.ranks.size() - 1)
	_refresh()


func _need(into: Control, sign_: String, key: String) -> Array:
	var h := OmgKit.box(false, 14)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(h)
	var m := OmgKit.medal(sign_, 58)
	h.add_child(m)
	var v := OmgKit.box(true, -2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var line := OmgKit.box(false, 10)
	v.add_child(line)
	var n := OmgKit.text(line, "", "Heading", {}, false)
	var l := OmgKit.text(line, key, "Strong", {}, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var tip := OmgKit.text(v, "", "Small")
	return [n, tip, m]


func _process(delta: float) -> void:
	if _over != null:
		var p := _steps._spot(_look)
		_over.position = Vector2(clampf(p.x - 195.0, 60.0, maxf(size.x - 540.0, 60.0)), maxf(p.y - 60.0 - _over.size.y, 24.0))
	_due -= delta
	if _due <= 0.0:
		_due = 0.4
		_refresh()


func _refresh() -> void:
	var town := Omg.mod("settlement")
	var folk := _up.followers()
	var own: Array = town.towns.filter(func(t: Dictionary) -> bool: return t.god == 0)
	hall.stand(_up.rank if _up.on() else 5, folk)
	_name.text = OmgLoc.t("ascent.rank.%d" % _up.rank) if _up.on() else OmgLoc.t("book.page.power")
	_folk.text = OmgLoc.t("book.power.folk", {"n": folk})
	var m := Omg.mod("miracles")
	var facts := PackedStringArray()
	if m != null:
		facts.append("+%.1f %s" % [m.flow() * 60.0, OmgLoc.t("book.power.flow")])
		facts.append("%d %s" % [roundi(m.limit()), OmgLoc.t("book.power.max")])
	facts.append("%d %s" % [own.size(), OmgLoc.t("book.power.towns_one" if own.size() == 1 else "book.power.towns")])
	_facts.text = "   ·   ".join(facts)
	if _bar != null:
		var last := _up.rank + 1 >= _up.ranks.size()
		var from: float = _up.ranks[_up.rank].folk
		var to: float = from if last else float(_up.ranks[_up.rank + 1].folk)
		_bar.value = 1.0 if last else clampf((folk - from) / maxf(to - from, 1.0), 0.0, 1.0)
		_left.text = OmgLoc.t("ascent.goal.last") if last else OmgLoc.t("book.power.next", {"n": maxi(int(to) - folk, 0), "what": OmgLoc.t("ascent.rank.%d" % (_up.rank + 1))})
		_gift_name.text = OmgLoc.t("ascent.rank.%d" % _look) if _look <= _up.rank else OmgLoc.t("ascent.path.at", {"what": OmgLoc.t("ascent.rank.%d" % _look), "n": int(_up.ranks[_look].folk)})
		_gift.text = _up.gives(_look)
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


## Schwebende Wappen über den Stufen. Der Zeiger darüber zeigt, was der Rang bringt.
class Steps extends Control:
	var of: Control
	var _over := -1

	func _spot(i: int) -> Vector2:
		var lift := 0.0 if Omg.config.get_value("access/reduced_motion") else sin(Time.get_ticks_msec() * 0.0011 + i * 1.3) * 0.05
		return of.hall.on_screen(of.hall.spots.power.position + of.hall.step_at(i) + Vector3(0, 1.72 + lift, 0))

	func _hit(p: Vector2) -> int:
		if not of._up.on():
			return -1
		for i in of._up.ranks.size():
			if _spot(i).distance_to(p) < 58.0:
				return i
		return -1

	func _has_point(p: Vector2) -> bool:
		return _hit(p) >= 0

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion or e is InputEventMouseButton:
			var i := _hit(e.position)
			if i >= 0 and i != of._look:
				of._look = i
				of._refresh()

	# Beim Schweben verschiebt Godot nur die gespeicherten Zeichenbefehle der Wappen.
	var _badges: Array[Control] = []
	var _counts: Array[Control] = []
	var _last := Vector3i(-1, -1, -1)

	func _ready() -> void:
		for i in of._up.ranks.size():
			var badge := Control.new()
			badge.mouse_filter = MOUSE_FILTER_IGNORE
			badge.draw.connect(_badge.bind(badge, i))
			add_child(badge)
			_badges.append(badge)
			var count := Control.new()
			count.mouse_filter = MOUSE_FILTER_IGNORE
			count.draw.connect(_count.bind(count, i))
			add_child(count)
			_counts.append(count)

	func _process(_delta: float) -> void:
		var state := Vector3i(of._up.rank, of._look, int(of._up.on()))
		var moved := state != _last
		for i in _badges.size():
			var c := _spot(i)
			if _badges[i].position.distance_squared_to(c) > .01: moved = true
			_badges[i].position = c
			_counts[i].position = of.hall.on_screen(of.hall.spots.power.position + of.hall.step_at(i) + Vector3(0, -0.20, 0.92))
			if state != _last:
				for node in [_badges[i], _counts[i]]:
					node.visible = state.z == 1
					node.queue_redraw()
		if moved: queue_redraw()
		_last = state

	func _badge(badge: Control, i: int) -> void:
		var lit: bool = i <= of._up.rank
		var k := 1.55 if i == of._up.rank else 1.25
		if i == of._look: k *= 1.12
		if lit:
			for j in 6:
				badge.draw_circle(Vector2.ZERO, 30.0 * k + j * 6.0, Color(Color(Rank.COLORS[i]), 0.055), true, -1.0, true)
		shield(badge, Vector2.ZERO, k, i, lit)

	func _count(count: Control, i: int) -> void:
		var serif: Font = preload("res://assets/fonts/CrimsonText.ttf")
		var words := str(int(of._up.ranks[i].folk))
		var at := Vector2(-0.5 * serif.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, 0)
		count.draw_string_outline(serif, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 7, Color(0.02, 0.02, 0.07, 0.91))
		count.draw_string(serif, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffe3a6") if i <= of._up.rank else Color("c9c6d6"))

	func _draw() -> void:
		if not of._up.on(): return
		for i in range(1, _badges.size()):
			var start := _badges[i-1].position
			var c := _badges[i].position
			var glint := Color("ffe189") if i <= of._up.rank else Color("534973")
			for j in range(1,10):
				var t := float(j) / 10.0
				var p := start.lerp(c,t) + Vector2(0,20.*sin(t*PI))
				var r := 2.4 if j%2==0 else 1.4
				draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),glint)

	static func shield(on: Control, c: Vector2, k: float, r: int, lit: bool) -> void:
		var tone := Color(Rank.COLORS[r])
		if not lit:
			tone = tone.lerp(Color("808fa2"), 0.6)
		var crest := PackedVector2Array()
		for d in [Vector2(-24, -21), Vector2(-12, -19), Vector2(0, -29), Vector2(12, -19), Vector2(24, -21), Vector2(22, 5), Vector2(17, 17), Vector2(0, 29), Vector2(-17, 17), Vector2(-22, 5), Vector2(-24, -21)]:
			crest.append(d * k + c)
		on.draw_colored_polygon(crest, Color("16213f") if lit else Color(0.09, 0.11, 0.2, 0.82))
		on.draw_polyline(crest, Color("795644"), 5.0 * k * 0.6, true)
		on.draw_polyline(crest, Color("ffe5a7") if lit else Color("9a8f88"), 2.0 * k * 0.7, true)
		on.draw_arc(c, 19.0 * k, 0.0, TAU, 60, tone, 1.2 * k, true)
		Rank.engrave(on, c, 15.0 * k, r, Color("fff0bc") if lit else tone, tone)
