extends Control
## Seelenwaage: links wiegt die Güte, rechts der Schrecken. Neben jeder Schale stehen ihre Taten und Folgen.

const GOOD := [["bright", "sun"], ["pilgrims", "people"], ["charm", "leaf"]]
const BAD := [["dark", "fireball"], ["dread", "lightning"], ["terror", "horns"]]
const DEEDS := {
	"good": [["miracle_heal", "heal"], ["miracle_rain", "rain"], ["miracle_food", "food"], ["gift", "leaf"], ["rescue", "people"], ["treaty", "faith"]],
	"bad": [["wrath", "fireball"], ["weather_storm", "storm"], ["throw", "throw"], ["ruin", "blast"], ["sacrifice", "horns"], ["oathbreak", "cross"]],
}
const SIGN := {"weather_clear": "sun", "weather_rain": "rain", "weather_fog": "fog", "mercy": "heal", "growth": "forest", "feast": "mood", "creature_good": "paw", "creature_bad": "paw", "plunder": "sword", "threat": "horns", "poach": "people", "offering": "faith", "wonder": "star", "repair": "build", "pardon": "build"}

var book: OmgBook
var hall: OmgHall
var _title: Label
var _rows: Array = []                   ## [Schlüssel, Seite, Balken, Zahl]
var _recent: HBoxContainer
var _seen := ""
var _due := 0.0


func _ready() -> void:
	var top: VBoxContainer = OmgKit.box(true, 0)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 40
	add_child(top)
	for e: Array in [["book.hall.being", "Caption"], ["", "Huge"]]:
		_title = OmgKit.text(top, e[0], e[1])
		_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for side: String in ["good", "bad"]:
		var tint := OmgKit.GOLD if side == "good" else OmgKit.EMBER
		var v := OmgKit.column(self, side == "good", 392.0, 9)
		var name_ := OmgKit.text(v, "ascent.path." + side, "Big")
		name_.add_theme_color_override("font_color", tint.lightened(0.35 if side == "good" else 0.55))
		OmgKit.thread(v)
		OmgKit.text(v, "book.being.%s.life" % side)
		OmgKit.gap(v, 6.0)
		var f := GridContainer.new()
		f.columns = 2
		f.add_theme_constant_override("h_separation", 10)
		f.add_theme_constant_override("v_separation", 6)
		v.add_child(f)
		for d: Array in DEEDS[side]:
			_deed(f, d[1], OmgLoc.t("alignment.deed." + d[0]), tint)
		OmgKit.gap(v, 12.0)
		if Omg.world.get("awaken", false):
			for e: Array in GOOD if side == "good" else BAD:
				var line := OmgKit.box(false, 8)
				v.add_child(line)
				OmgKit.text(line, "book.effect." + e[0], "Strong")
				var n := OmgKit.text(line, "", "Small", {}, false)
				_rows.append([e[0], 1.0 if side == "good" else -1.0, OmgKit.ray(v, tint), n])
	_recent = OmgKit.box(false, 20)
	_recent.alignment = BoxContainer.ALIGNMENT_CENTER
	_recent.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_recent.offset_top = -196
	_recent.offset_bottom = -156
	add_child(_recent)
	_refresh()


func _deed(into: Control, sign_: String, words: String, tint: Color) -> void:
	var h := OmgKit.box(false, 8)
	into.add_child(h)
	h.add_child(OmgKit.medal(sign_, 32, tint))
	var l := OmgKit.text(h, "", "Small", {}, false)
	l.text = words
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _process(delta: float) -> void:
	_due -= delta
	if _due <= 0.0:
		_due = 0.4
		_refresh()


func _refresh() -> void:
	var a := Omg.mod("alignment")
	var s: float = a.side()
	_title.text = OmgLoc.t("ascent.being." + ("good" if s > 0.6 else "kind" if s > 0.12 else "bad" if s < -0.6 else "grim" if s < -0.12 else "open"))
	hall.lean = clampf(a.lean() / 0.75, -1.0, 1.0)
	for r: Array in _rows:
		var full: float = a.factor(r[0], r[1])
		var now: float = a.factor(r[0])
		# Der Strahl zeigt, wie viel der möglichen Wirkung schon gilt; Rückschritte zeigt die Zahl.
		r[2].value = clampf((now - 1.0) / (full - 1.0), 0.0, 1.0) if not is_equal_approx(full, 1.0) else 0.0
		r[3].text = OmgLoc.t("book.being.of", {"now": percent(now), "full": percent(full)})
	var got := str(a.recent)
	if got != _seen:
		_seen = got
		OmgKit.clear(_recent)
		OmgKit.text(_recent, "book.being.recent" if not a.recent.is_empty() else "ascent.path.recent.none", "Strong", {}, false).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		for d: Array in a.recent.slice(0, 5):
			var sign_: String = SIGN.get(d[0], "star")
			for side: String in DEEDS:
				for e: Array in DEEDS[side]:
					sign_ = e[1] if e[0] == d[0] else sign_
			_deed(_recent, sign_, OmgLoc.t("alignment.deed." + d[0]), OmgKit.GOLD if d[1] > 0.0 else OmgKit.EMBER)


static func percent(f: float) -> String:
	var p := roundi((f - 1.0) * 100.0)
	return "±0 %" if p == 0 else ("+%d %%" % p if p > 0 else "−%d %%" % -p)
