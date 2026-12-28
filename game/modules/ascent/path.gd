class_name OmgPath
extends CanvasLayer
## Fenster „Dein Weg“ (Taste P): oben die Macht und das Volk, aus dem sie kommt, darunter das Wesen des
## Gottes. Links steht, was Güte bringt, rechts, was Schrecken bringt, jeweils mit den Zahlen, die gerade
## gelten. Unten die letzten Taten, damit man sieht, was einen wohin gezogen hat.

const WIDE := 1158.0
## Folgen je Seite: [Schlüssel in `effects` (deeds.json), Text]. Kleiner als 1 heißt billiger oder seltener.
const GOOD := [["bright", "ascent.effect.bright"], ["pilgrims", "ascent.effect.pilgrims"], ["charm", "ascent.effect.charm"]]
const BAD := [["dark", "ascent.effect.dark"], ["dread", "ascent.effect.dread"], ["terror", "ascent.effect.terror"]]
const GOLD := Color("e9b44c")
const EMBER := Color("e2552d")

var _up: OmgAscent
var _box: PanelContainer
var _folk: Label
var _flow: Label
var _bar: ProgressBar
var _steps: Array[Label] = []
var _crests := []
var _scale: Control
var _being: Label
var _lines: Array = []                  ## [Label, Schlüssel, Text, Seite]
var _recent: Label
var _due := 0.0


func setup(up: OmgAscent) -> void:
	_up = up
	layer = 7


func _ready() -> void:
	var skin := preload("res://modules/hud/ornament.gd")
	_box = PanelContainer.new()
	_box.theme = skin.skin()
	_box.theme_type_variation = "Card"
	add_child(_box)
	_box.add_to_group("omg_skin")
	skin.inlay(_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	v.custom_minimum_size.x = WIDE
	_box.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := OmgStyle.label("ascent.path.title", "Title")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var shut := OmgStyle.button("ascent.path.close", _up.close)
	shut.focus_mode = Control.FOCUS_NONE
	head.add_child(shut)
	_power(v)
	v.add_child(HSeparator.new())
	_nature(v)
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	skin.arrival(_box)
	_refresh()
	Omg.events.send("path_opened", {})


# ---------------------------------------------------------------- Macht

func _power(v: VBoxContainer) -> void:
	v.add_child(OmgStyle.label("ascent.path.power", "Strong"))
	_folk = _text(v, "")
	if _up.on():
		_bar = ProgressBar.new()
		_bar.show_percentage = false
		_bar.max_value = 1.0
		_bar.custom_minimum_size.y = 12
		v.add_child(_bar)
		var row := GridContainer.new()
		row.columns = 3
		row.add_theme_constant_override("h_separation", 14)
		row.add_theme_constant_override("v_separation", 4)
		v.add_child(row)
		for i in range(0, _up.ranks.size()):
			var strip := HBoxContainer.new()
			row.add_child(strip)
			var crest := preload("res://modules/hud/rank.gd").new()
			crest.rank=i
			strip.add_child(crest)
			_crests.append(crest)
			var l := OmgStyle.label("","Small")
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = (WIDE - 28.0) / 3.0 - 70.
			l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			strip.add_child(l)
			_steps.append(l)
		_text(v, "ascent.path.grow")
	_flow = _text(v, "")


# ---------------------------------------------------------------- Wesen

func _nature(v: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	v.add_child(head)
	var l := OmgStyle.label("ascent.path.being", "Strong")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	_being = OmgStyle.label("", "Strong")
	head.add_child(_being)
	_scale = Control.new()
	_scale.custom_minimum_size = Vector2(WIDE, 115)
	_scale.draw.connect(_draw_scale)
	v.add_child(_scale)
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 26)
	v.add_child(both)
	for good in [true, false]:
		var side := "good" if good else "bad"
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 4)
		c.custom_minimum_size.x = (WIDE - 26.0) * 0.5
		both.add_child(c)
		var bevel:=ColorRect.new()
		bevel.custom_minimum_size.y=2.
		bevel.color=GOLD if good else EMBER
		c.add_child(bevel)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		c.add_child(top)
		var sign_ := OmgGlyph.make("sun" if good else "horns", 26, GOLD if good else EMBER)
		top.add_child(sign_)
		top.add_child(OmgStyle.label("ascent.path.%s" % side, "Strong"))
		_text(c, "ascent.path.%s.how" % side, "", c.custom_minimum_size.x)
		_text(c, "ascent.path.%s.life" % side, "", c.custom_minimum_size.x)
		if _up.on():
			for e in GOOD if good else BAD:
				var effect := HBoxContainer.new()
				c.add_child(effect)
				var symbol: String = {"bright":"sun","pilgrims":"people","charm":"leaf","dark":"fireball","dread":"lightning","terror":"horns"}[e[0]]
				effect.add_theme_constant_override("separation",9)
				effect.add_child(OmgGlyph.make(symbol,31,GOLD if good else EMBER))
				var row := _text(effect, "", "Small", c.custom_minimum_size.x-43.)
				row.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
				_lines.append([row, e[0], e[1], 1.0 if good else -1.0])
	v.add_child(HSeparator.new())
	_recent = _text(v, "")
	_text(v, "ascent.path.free", "Small")


func _text(into: Control, key: String, kind := "", wide := WIDE) -> Label:
	var l := OmgStyle.label(key, kind)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = wide
	into.add_child(l)
	return l


## Waage zwischen Himmel (links) und Hölle (rechts) wie im Siegel des Spiels.
func _draw_scale() -> void:
	var a := Omg.mod("alignment")
	if a == null:
		return
	var pivot := Vector2(_scale.size.x*.5,32)
	var lean := clampf(a.lean()/.75,-1.,1.)
	var beam := Vector2(231.,-23.*lean)
	var edge := Color("75442e")
	var rim := Color("fff3c9")
	for i in 2:
		var col := edge if i==0 else GOLD
		var pen := 9. if i==0 else 5.
		_scale.draw_line(pivot-beam,pivot+beam,col,pen,true)
		_scale.draw_line(pivot-Vector2(0,12),pivot+Vector2(0,62),col,pen,true)
		_scale.draw_line(pivot+Vector2(-56,65),pivot+Vector2(56,65),col,pen,true)
	for s: float in [-1.,1.]:
		var hook := pivot+beam*s
		var tint := GOLD if s<0. else EMBER
		var center := hook+Vector2(0,34)
		_scale.draw_circle(hook,7.,GOLD,true,-1.,true)
		for side in [-1.,1.]:
			_scale.draw_line(hook,center+Vector2(side*53,0),rim,1.8,true)
			_scale.draw_line(pivot+Vector2(0,28),pivot+Vector2(side*39,65),GOLD,3.8,true)
		var dish:=PackedVector2Array()
		for j in 17:
			dish.append(center+Vector2((j-8)*6.8,sin(j*PI/16.)*18.))
		_scale.draw_colored_polygon(dish,tint.darkened(.24))
		_scale.draw_polyline(dish,GOLD,3.,true)
		_scale.draw_line(dish[0],dish[-1],rim,3.,true)
		var gem := center-Vector2(0,14)
		_scale.draw_circle(gem,14.,Color("271938"),true,-1.,true)
		_scale.draw_arc(gem,14.,0.,TAU,32,tint,2.,true)
		preload("res://modules/hud/rank.gd").engrave(_scale,gem,10.,5 if s<.0 else 2,tint,rim)
	_scale.draw_circle(pivot,18.,GOLD,true,-1.,true)
	_scale.draw_circle(pivot,14.,Color("1a3352"),true,-1.,true)
	_scale.draw_colored_polygon(PackedVector2Array([pivot-Vector2(9,0),pivot-Vector2(0,13),pivot+Vector2(9,0),pivot+Vector2(0,13)]),Color("72defb"))


# ---------------------------------------------------------------- Zahlen

func _process(delta: float) -> void:
	_due -= delta
	if _due <= 0.0:
		_due = 0.5
		_refresh()


func _refresh() -> void:
	var town := Omg.mod("settlement")
	var folk := _up.followers()
	var towns: int = town.towns.filter(func(t: Dictionary) -> bool: return t.god == 0).size()
	_folk.text = OmgLoc.t("ascent.path.folk", {"n": folk, "t": towns})
	var m := Omg.mod("miracles")
	if m != null:
		_flow.text = OmgLoc.t("ascent.path.flow", {"p": "%.1f" % (m.flow() * 60.0), "max": roundi(m.limit())})
	if _bar != null:
		var last := _up.rank + 1 >= _up.ranks.size()
		var from: float = _up.ranks[_up.rank].folk
		var to: float = from if last else float(_up.ranks[_up.rank + 1].folk)
		_bar.value = 1.0 if last else clampf((folk - from) / maxf(to - from, 1.0), 0.0, 1.0)
		for i in _steps.size():
			if _crests[i].active!=_up.rank:
				_crests[i].active=_up.rank
				_crests[i].queue_redraw()
			_steps[i].text = "%s\n%s" % [OmgLoc.t("ascent.rank.%d" % i) if i <= _up.rank else OmgLoc.t("ascent.path.at", {"what": OmgLoc.t("ascent.rank.%d" % i), "n": int(_up.ranks[i].folk)}), _up.gives(i)]
			_steps[i].modulate.a = 1.0 if i <= _up.rank + 1 else 0.6
	var a := Omg.mod("alignment")
	if a == null:
		return
	var s: float = a.side()
	_being.text = OmgLoc.t("ascent.being." + ("good" if s > 0.6 else "kind" if s > 0.12 else "bad" if s < -0.6 else "grim" if s < -0.12 else "open"))
	for l in _lines:
		var now := _percent(a.factor(l[1]))
		l[0].text = OmgLoc.t(l[2], {"full": _percent(a.factor(l[1], l[3])), "now": now})
	var deeds: Array = a.recent.map(func(d: Array) -> String:
		return "%s %s" % [OmgLoc.t("alignment.deed." + d[0]), "(+)" if d[1] > 0.0 else "(−)"])
	_recent.text = OmgLoc.t("ascent.path.recent", {"what": ", ".join(PackedStringArray(deeds))}) if deeds.size() > 0 else OmgLoc.t("ascent.path.recent.none")
	_scale.queue_redraw()
	_fit.call_deferred()


func _fit() -> void:
	var space := get_viewport().get_visible_rect().size-Vector2(36,40)
	_box.pivot_offset=_box.size*.5
	_box.scale=Vector2.ONE*minf(1.,minf(space.x/_box.size.x,space.y/_box.size.y))


static func _percent(f: float) -> String:
	var p := roundi((f - 1.0) * 100.0)
	return "±0 %" if p == 0 else ("+%d %%" % p if p > 0 else "−%d %%" % -p)
