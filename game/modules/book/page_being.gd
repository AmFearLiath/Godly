extends VBoxContainer
## Wesen: die Waage zwischen Güte und Schrecken, darunter je Seite Taten und Folgen.

const GOOD := [["bright", "sun"], ["pilgrims", "people"], ["charm", "leaf"]]
const BAD := [["dark", "fireball"], ["dread", "lightning"], ["terror", "horns"]]
const DEEDS := {
	"good": [["miracle_heal", "heal"], ["miracle_rain", "rain"], ["miracle_food", "food"], ["gift", "leaf"], ["rescue", "people"], ["treaty", "faith"]],
	"bad": [["wrath", "fireball"], ["weather_storm", "storm"], ["throw", "throw"], ["ruin", "blast"], ["sacrifice", "horns"], ["oathbreak", "cross"]],
}
const SIGN := {"weather_clear": "sun", "weather_rain": "rain", "weather_fog": "fog", "mercy": "heal", "growth": "forest", "feast": "mood", "creature_good": "paw", "creature_bad": "paw", "plunder": "sword", "threat": "horns", "poach": "people", "offering": "faith", "wonder": "star"}

var book: OmgBook
var _scale: Scale
var _title: Label
var _rows: Array = []                   ## [Schlüssel, Seite, Balken, Zahl]
var _recent: HFlowContainer
var _seen := ""
var _due := 0.0


func _ready() -> void:
	add_theme_constant_override("separation", 16)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := OmgKit.plate(self, true, 4)
	_title = OmgKit.text(top, "", "Huge")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 40)
	_scale = Scale.new()
	_scale.custom_minimum_size.y = 178
	top.add_child(_scale)
	var both := OmgKit.box(false, 16)
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(both)
	for side: String in ["good", "bad"]:
		var tint := OmgKit.GOLD if side == "good" else OmgKit.EMBER
		var v := OmgKit.plate(both, false, 12)
		(v.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(v.get_parent() as Control).custom_minimum_size.x = 100
		OmgKit.heading(v, "sun" if side == "good" else "horns", "ascent.path." + side, tint)
		OmgKit.text(v, "book.being.%s.life" % side)
		var f := OmgKit.flow(v)
		for d: Array in DEEDS[side]:
			OmgKit.chip(f, d[1], OmgLoc.t("alignment.deed." + d[0]), tint)
		OmgKit.gap(v)
		if Omg.world.get("awaken", false):
			for e: Array in GOOD if side == "good" else BAD:
				var h := OmgKit.box(false, 14)
				v.add_child(h)
				h.add_child(OmgKit.medal(e[1], 44, tint))
				var c := OmgKit.box(true, 5)
				c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				h.add_child(c)
				var line := OmgKit.box(false, 8)
				c.add_child(line)
				OmgKit.text(line, "book.effect." + e[0], "Strong")
				var n := OmgKit.text(line, "", "Strong", {}, false)
				_rows.append([e[0], 1.0 if side == "good" else -1.0, OmgKit.bar(c, tint, 12.0), n])
	var foot := OmgKit.plate(self, false, 8)
	var row := OmgKit.box(false, 14)
	foot.add_child(row)
	var l := OmgKit.text(row, "book.being.recent", "Strong", {}, false)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_recent = OmgKit.flow(row)
	_recent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh()


func _process(delta: float) -> void:
	_due -= delta
	if _due <= 0.0:
		_due = 0.4
		_refresh()


func _refresh() -> void:
	var a := Omg.mod("alignment")
	var s: float = a.side()
	_title.text = OmgLoc.t("ascent.being." + ("good" if s > 0.6 else "kind" if s > 0.12 else "bad" if s < -0.6 else "grim" if s < -0.12 else "open"))
	_scale.lean = clampf(a.lean() / 0.75, -1.0, 1.0)
	for r: Array in _rows:
		var full: float = a.factor(r[0], r[1])
		var now: float = a.factor(r[0])
		# Der Balken zeigt, wie viel der möglichen Wirkung schon gilt; Rückschritte zeigt die Zahl.
		r[2].value = clampf((now - 1.0) / (full - 1.0), 0.0, 1.0) if not is_equal_approx(full, 1.0) else 0.0
		r[3].text = OmgLoc.t("book.being.of", {"now": percent(now), "full": percent(full)})
	var got := str(a.recent)
	if got != _seen:
		_seen = got
		OmgKit.clear(_recent)
		if a.recent.is_empty():
			OmgKit.text(_recent, "ascent.path.recent.none", "", {}, false)
		for d: Array in a.recent:
			var sign_: String = SIGN.get(d[0], "star")
			for side: String in DEEDS:
				for e: Array in DEEDS[side]:
					sign_ = e[1] if e[0] == d[0] else sign_
			OmgKit.chip(_recent, sign_, OmgLoc.t("alignment.deed." + d[0]), OmgKit.GOLD if d[1] > 0.0 else OmgKit.EMBER)


static func percent(f: float) -> String:
	var p := roundi((f - 1.0) * 100.0)
	return "±0 %" if p == 0 else ("+%d %%" % p if p > 0 else "−%d %%" % -p)


## Astras Waage zwischen Himmel und Hölle, auf die Breite der Seite gesetzt.
class Scale extends Control:
	const Rank := preload("res://modules/hud/rank.gd")
	const GOLD := Color("e9b44c")
	const EMBER := Color("e2552d")
	var lean := 0.0
	var _now := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if absf(_now - lean) > 0.001:
			_now = lean if Omg.config.get_value("access/reduced_motion") else lerpf(_now, lean, 1.0 - exp(-delta * 3.0))
			queue_redraw()

	func _draw() -> void:
		var k := 1.4
		draw_set_transform(Vector2(size.x * 0.5, 42.0), 0.0, Vector2.ONE * k)
		var beam := Vector2(231.0, -23.0 * _now)
		var rim := Color("fff3c9")
		for i in 2:
			var col := Color("75442e") if i == 0 else GOLD
			var pen := 9.0 if i == 0 else 5.0
			draw_line(-beam, beam, col, pen, true)
			draw_line(Vector2(0, -12), Vector2(0, 62), col, pen, true)
			draw_line(Vector2(-56, 65), Vector2(56, 65), col, pen, true)
		for s: float in [-1.0, 1.0]:
			var hook := beam * s
			var tint := GOLD if s < 0.0 else EMBER
			var center := hook + Vector2(0, 34)
			draw_circle(hook, 7.0, GOLD, true, -1.0, true)
			for side in [-1.0, 1.0]:
				draw_line(hook, center + Vector2(side * 53, 0), rim, 1.8, true)
				draw_line(Vector2(0, 28), Vector2(side * 39, 65), GOLD, 3.8, true)
			var dish := PackedVector2Array()
			for j in 17:
				dish.append(center + Vector2((j - 8) * 6.8, sin(j * PI / 16.0) * 18.0))
			draw_colored_polygon(dish, tint.darkened(0.24))
			draw_polyline(dish, GOLD, 3.0, true)
			draw_line(dish[0], dish[-1], rim, 3.0, true)
			var gem := center - Vector2(0, 14)
			draw_circle(gem, 14.0, Color("271938"), true, -1.0, true)
			draw_arc(gem, 14.0, 0.0, TAU, 32, tint, 2.0, true)
			Rank.engrave(self, gem, 10.0, 5 if s < 0.0 else 2, tint, rim)
		draw_circle(Vector2.ZERO, 18.0, GOLD, true, -1.0, true)
		draw_circle(Vector2.ZERO, 14.0, Color("1a3352"), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-9, 0), Vector2(0, -13), Vector2(9, 0), Vector2(0, 13)]), Color("72defb"))
