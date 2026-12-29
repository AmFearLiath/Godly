extends OmgModule
## Spieloberfläche: wenige, klare Anzeigen am Rand; die Welt bleibt frei.

const Art = preload("res://modules/hud/ornament.gd")

var layer: CanvasLayer
var root: Control
var shown := false:
	set(v):
		shown = v
		if root != null:
			root.visible = v
var _stats: Dictionary = {}
var _dial: OmgDial
var _miracles: Dictionary = {}
var _spells: HBoxContainer
var _forge: Button                      ## öffnet die Wunderwerkstatt
var bar: Control                        ## Leiste oben links, für alles, was ihr ausweichen muss
var _folk: Button                       ## Volk bis zum nächsten Rang, unter der Kraftanzeige
var _card: PanelContainer
var _card_box: VBoxContainer
var _bubble: PanelContainer
var _bubble_text: Label
var _bubble_name: Label
var _speaker := ""
var _notes: VBoxContainer
var _goals: OmgGoals
var side: VBoxContainer                 ## rechte Spalte mit Aufgaben und Meldungen
const Grollmar = preload("res://modules/hud/grollmar.gd")
var _band: Grollmar
var _plan_row: OmgPlanBar
var _plan_button: Button
var _land_button: Button
var _air_row: OmgWeatherBar
var _air_button: Button
var _foe_button: Button                 ## Gespräch mit dem Rivalen, sobald er sich gezeigt hat
var _end: PanelContainer
var _clock: Label
var _calendar: Control
var _tip: PanelContainer
var _tip_text: Label
var _due := 0.0
var _target: Dictionary = {}
var _rows: Array[Control] = []          ## Zeilen der Infokarte
var _row_no := 0
var _rest := 0                          ## wie lange die Hand schon auf demselben Ziel ruht
var _stay := 0
var _pointer: Control
var _last_type := ""
var _last_tone := 0.
var triumph: OmgTriumph                 ## feierliche Meldung in der Bildmitte


func setup() -> void:
	Omg.config.define("game/triumph", true, {"group": "game", "label": "hud.option.triumph"})
	Omg.tools.add_command("triumph", "hud.command.triumph", func(a: Array) -> String:
		if triumph != null:
			triumph.proclaim(OmgLoc.t("hud.triumph.quest"), OmgLoc.t("hud.triumph.sample"), OmgLoc.t("hud.triumph.quest.bad" if "bad" in a else "hud.triumph.quest.good"), "bad" in a)
		return "ok")


## Was gefeiert wird: erfüllte Aufträge, zu Ende erzählte Geschichten, abgewehrte Überfälle,
## überstandene Not und Dörfer, die zum Spieler finden.
func _hail() -> void:
	var own := func(id: int) -> Dictionary:
		var t: Dictionary = Omg.mod("settlement").town(id) if Omg.mod("settlement") != null else {}
		return t if t.get("god", -1) == 0 else {}
	var cheer := func(what: String, title: String, args := {}, dark := false) -> void:
		if triumph != null:
			triumph.proclaim(OmgLoc.t("hud.triumph." + what), title, OmgLoc.t("hud.triumph.%s.%s" % [what, "bad" if dark else "good"], args), dark, args.get("emblem",-1))
	Omg.events.on("quest_done", func(e: Dictionary) -> void:
		# Ein Kapitelende hat sein eigenes Fenster.
		if _end == null:
			cheer.call("quest", OmgLoc.t(Omg.mod("quests").words(e.id, "title")), {}, e.end == "bad"))
	Omg.events.on("tale_told", func(e: Dictionary) -> void:
		var u: Dictionary = Omg.mod("tales").info[e.id].steps[e.step][e.choice]
		if not u.has("next"):
			cheer.call("tale", OmgLoc.t("tales.%s.title" % e.id), {}, u.get("tone", "good") == "bad"))
	for what: String in ["raid_over", "wolves_over", "gang_over"]:
		Omg.events.on(what, func(e: Dictionary) -> void:
			var t: Dictionary = own.call(e.town)
			if e.beaten and not t.is_empty():
				cheer.call("defence", OmgLoc.t("hud.triumph." + what), {"town": t.name}))
	Omg.events.on("hardship", func(e: Dictionary) -> void:
		var t: Dictionary = own.call(e.town)
		if e.over and not t.is_empty():
			cheer.call("relief", OmgLoc.t("hud.triumph.over." + e.what), {"town": t.name}))
	Omg.events.on("converted", func(e: Dictionary) -> void:
		var t: Dictionary = own.call(e.town)
		if not t.is_empty():
			cheer.call("faith", t.name))
	Omg.events.on("ascended", func(e: Dictionary) -> void:
		cheer.call("rise", OmgLoc.t("ascent.rank.%d" % e.rank), {"what": Omg.mod("ascent").gives(e.rank), "emblem":e.rank}))


func start() -> void:
	_hail()
	if Omg.mod("miracles") != null:
		Omg.events.on("miracles_changed", func(_e: Dictionary) -> void:
			if is_instance_valid(_spells):
				_fill_miracles())
	Omg.events.on("notice", func(e: Dictionary) -> void: note(OmgLoc.t(e.key, e.args), e.tone))
	if Omg.mod("alignment"):
		Omg.events.on("alignment",_deed)
		Omg.look.changed.connect(_change)
	var town := Omg.mod("settlement")
	if town != null:
		Omg.events.on("wedding", func(e: Dictionary) -> void:
			if town.person(e.a).get("town", 0) == 0:
				note(OmgLoc.t("hud.note.wedding", {"a": town.full_name(e.a), "b": town.full_name(e.b)}), "good"))
		Omg.events.on("person_born", func(e: Dictionary) -> void:
			if town.person(e.id).get("town", 0) == 0:
				note(OmgLoc.t("hud.note.birth", {"name": town.full_name(e.id)}), "good"))
		Omg.events.on("building_done", func(e: Dictionary) -> void: note(OmgLoc.t("hud.note.built", {"kind": OmgLoc.t("structures.kind." + e.kind)}), "good"))
		Omg.events.on("gift", func(e: Dictionary) -> void: note(OmgLoc.t("hud.note.gift." + e.what, {"n": int(e.amount)}), "good"))


func _deed(e: Dictionary) -> void:
	var tone := float(e.divine)-float(e.infernal)
	var change := tone-_last_tone
	_last_tone = tone
	var alignment := Omg.mod("alignment")
	if is_zero_approx(change):
		var directions: Dictionary = alignment.data.deeds.get(e.deed,{})
		for k in directions:
			change += directions[k]*alignment.data.weights.get(k,0.)
	if not is_zero_approx(change):
		Art.Patina.respond(root,change>0.,false)


func _change() -> void:
	var now := Omg.look.dominant()
	if now!=_last_type:
		_last_type = now
		if now!="mortal":
			Art.Patina.respond(root,now=="divine",true)
		elif is_instance_valid(root) and shown and Omg.mod("fx"):
			Omg.mod("fx").ui("page",-16.)


func world_begin(_p: Dictionary) -> void:
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	root = Control.new()
	_last_type = Omg.look.dominant()
	_last_tone = Omg.look.target.x-Omg.look.target.z
	root.theme = Art.skin()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = shown
	layer.add_child(root)
	root.add_to_group("omg_skin")
	var plates := OmgPlates.new()
	plates.set_anchors_preset(Control.PRESET_FULL_RECT)
	plates.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(plates)
	bar = _build_stats()
	plates.reserved = bar
	_build_miracles()
	_build_card()
	_build_bubble()
	# Rechte Spalte: oben die Aufgaben, darunter kurze Meldungen.
	side = VBoxContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side.offset_top = 184 if _folk != null else 132
	side.offset_right = -18
	side.add_theme_constant_override("separation", 10)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(side)
	_goals = OmgGoals.new()
	_goals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_goals)
	_notes = VBoxContainer.new()
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_notes)
	_build_band()
	triumph = OmgTriumph.new()
	root.add_child(triumph)
	if Omg.mod("hand"):
		_pointer = preload("res://modules/hud/pointer.gd").new()
		root.add_child(_pointer)
	var q := Omg.mod("quests")
	if q != null and not q.chapter.is_connected(_chapter):
		q.chapter.connect(_chapter)
	var f := Omg.mod("faith")
	if f != null and not f.spoke.is_connected(_shout):
		f.spoke.connect(_shout)
	var a := Omg.mod("advisors")
	if a != null and not a.said.is_connected(_say):
		a.said.connect(_say)
		a.hushed.connect(func() -> void: _speaker = "")


func world_end() -> void:
	_speaker = ""
	_target = {}
	_rows.clear()
	_miracles.clear()
	_stats.clear()
	_band = null
	_end = null
	triumph = null
	bar = null
	_folk = null
	_land_button = null
	_air_row = null
	layer.queue_free()
	layer = null
	root = null


func _row(gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _build_stats() -> Control:
	var p := PanelContainer.new()
	p.theme_type_variation = "Card"
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 18)
	root.add_child(p)
	Art.inlay(p)
	var strip := _row(12)
	p.add_child(strip)
	var crest := TextureRect.new()
	crest.texture = preload("res://modules/shell/sigil.svg")
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.custom_minimum_size = Vector2(66,66)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(crest)
	Art.crest(crest)
	if Omg.mod("book") != null:
		crest.mouse_filter = Control.MOUSE_FILTER_STOP
		crest.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		OmgLoc.bind(crest,"tooltip_text","hud.map")
		crest.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				crest.accept_event()
				Omg.mod("book").open("map"))
		crest.mouse_entered.connect(func() -> void: crest.modulate = Color(1.35,1.35,1.35))
		crest.mouse_exited.connect(func() -> void: crest.modulate = Color.WHITE)
	var v := VBoxContainer.new()
	strip.add_child(v)
	var top := _row(14)
	v.add_child(top)
	var name_ := OmgStyle.label("", "Strong")
	name_.theme_type_variation = "Heading"
	_stats.name = name_
	top.add_child(name_)
	_clock = OmgStyle.label("", "Small")
	_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_child(_clock)
	_calendar = preload("res://modules/hud/portent.gd").new()
	top.add_child(_calendar)
	var row := _row(18)
	v.add_child(row)
	for s in ["people", "food", "wood", "stone", "mood"]:
		var h := _row(6)
		h.mouse_filter = Control.MOUSE_FILTER_PASS
		OmgLoc.bind(h, "tooltip_text", "hud.stat." + s)
		h.add_child(OmgKit.medal(s, 34, Art.hue(s)))
		var l := OmgStyle.label("", "Strong")
		l.add_theme_font_size_override("font_size", 20)
		l.custom_minimum_size.x = 44
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(l)
		_stats[s] = l
		row.add_child(h)
	_dial = OmgDial.new()
	_dial.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	OmgLoc.bind(_dial, "tooltip_text", "hud.dial")
	if Omg.mod("ascent") != null:
		_dial.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_dial.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				_dial.accept_event()
				Omg.mod("ascent").open())
		if Omg.mod("ascent").on():
			_build_folk()
	root.add_child(_dial)
	if Omg.mod("faith") != null:
		_foe_button = Button.new()
		_foe_button.custom_minimum_size = Vector2(60, 60)
		_foe_button.focus_mode = Control.FOCUS_NONE
		Art.socket(_foe_button, "horns")
		_foe_button.material.set_shader_parameter("hue", Color("c79bff"))
		var g := OmgGlyph.make("horns", 34, Color("d9bcff"))
		g.position = Vector2(13, 13)
		g.size = Vector2(34, 34)
		_foe_button.add_child(g)
		OmgLoc.bind(_foe_button, "tooltip_text", "faith.talk.open")
		_foe_button.pressed.connect(func() -> void: Omg.mod("faith").parley.open())
		_foe_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
		_foe_button.offset_right -= _dial.get_combined_minimum_size().x + 12.0
		_foe_button.offset_left = _foe_button.offset_right - 60.0
		_foe_button.offset_top += 18.0
		_foe_button.offset_bottom = _foe_button.offset_top + 60.0
		_foe_button.visible = false
		root.add_child(_foe_button)
	return p


## Kleine Marke unter der Kraftanzeige: so viele Gläubige bis zum nächsten Rang.
func _build_folk() -> void:
	_folk = Button.new()
	_folk.theme_type_variation = "Row"
	_folk.focus_mode = Control.FOCUS_NONE
	_folk.custom_minimum_size = Vector2(150, 44)
	_folk.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	_folk.offset_top += 110
	_folk.offset_bottom += 110
	_folk.pressed.connect(func() -> void: Omg.mod("ascent").open())
	OmgLoc.bind(_folk, "tooltip_text", "hud.folk")
	var h := OmgKit.box(false, 8)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	_folk.add_child(h)
	h.add_child(OmgKit.medal("people", 28, OmgKit.SKY))
	var v := OmgKit.box(true, 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	OmgKit.text(v, "", "Small", {}, false).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	OmgKit.bar(v, OmgKit.SKY, 8.0)
	root.add_child(_folk)


func _show_folk() -> void:
	if _folk == null:
		return
	var g: Dictionary = Omg.mod("ascent").view()[0]
	var v := _folk.get_child(0).get_child(1)
	(v.get_child(0) as Label).text = "%d / %d" % [int(g.have), int(g.need)]
	(v.get_child(1) as OmgKit.Gauge).value = clampf(g.have / maxf(g.need, 1.0), 0.0, 1.0)


func _build_miracles() -> void:
	var m := Omg.mod("miracles")
	if m == null:
		return
	var row := _row(10)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(row)
	var band:=OmgBand.make(Color("0b0c1ad4"),Color("eab564da"),78.,78.,Vector2.ZERO,3,true)
	row.draw.connect(func()->void:
		band.draw(row.get_canvas_item(),Rect2(Vector2(-65.,-4.),row.size+Vector2(130.,8.))))
	row.resized.connect(row.queue_redraw)
	_spells = _row(10)
	row.add_child(_spells)
	_fill_miracles()
	_build_plans(row)
	_tip = PanelContainer.new()
	_tip.theme_type_variation = "Card"
	_tip.visible = false
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_text = OmgStyle.label("")
	_tip_text.custom_minimum_size.x = 330
	_tip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.add_child(_tip_text)
	root.add_child(_tip)
	Art.inlay(_tip)


## Die Reihe der Wunder; eigene stehen hinten, danach der Zugang zur Werkstatt.
func _fill_miracles() -> void:
	var m := Omg.mod("miracles")
	for c in _spells.get_children():
		_spells.remove_child(c)
		c.queue_free()
	_miracles.clear()
	var i := 0
	for k in m.info:
		i += 1
		var b := Button.new()
		b.custom_minimum_size = Vector2(82, 82)
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		var own: bool = m.info[k].get("own", false)
		var tint: Color = Color(str(m.info[k].tint)) if own else Art.hue(k)
		b.pressed.connect(func() -> void: m.arm(k))
		b.mouse_entered.connect(func() -> void: _hint(k))
		b.mouse_exited.connect(func() -> void: _tip.visible = false)
		Art.socket(b,k)
		b.material.set_shader_parameter("hue",tint)
		var g := OmgGlyph.make(m.info[k].get("sign", k), 44, tint)
		g.position = Vector2(19, 12)
		g.size = Vector2(44, 44)
		b.add_child(g)
		var key := OmgStyle.label("", "Small")
		key.text = str(i)
		key.position = Vector2(0, 1)
		key.size = Vector2(20,20)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.add_theme_color_override("font_color",Color("ffdb90"))
		b.add_child(key)
		var cost := OmgStyle.label("", "Small")
		cost.text = str(roundi(m.cost(k)))
		cost.add_theme_color_override("font_color",Omg.look.color("light_text"))
		cost.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		cost.offset_top = -20
		cost.offset_bottom = 0
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(cost)
		_spells.add_child(b)
		_miracles[k] = b
	_forge = Button.new()
	_forge.custom_minimum_size = Vector2(56, 56)
	_forge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_forge.focus_mode = Control.FOCUS_NONE
	Art.socket(_forge,"star")
	var plus := OmgGlyph.make("plus", 26, Art.hue("star"))
	plus.position = Vector2(15, 15)
	plus.size = Vector2(26, 26)
	_forge.add_child(plus)
	_forge.pressed.connect(m.open_forge)
	_spells.add_child(_forge)


## Bauplätze: ein Knopf neben den Wundern öffnet die Reihe darüber.
func _build_plans(row: HBoxContainer) -> void:
	var m := Omg.mod("plans")
	if m == null:
		return
	var tile := func(glyph: String, _tint: Color) -> Button:
		var b := Button.new()
		b.custom_minimum_size = Vector2(64, 64)
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		Art.socket(b,glyph)
		var g := OmgGlyph.make(glyph, 36, Art.hue(glyph))
		g.position = Vector2(14, 14)
		g.size = Vector2(36, 36)
		b.add_child(g)
		return b
	_plan_button = tile.call("build", Omg.look.color("accent"))
	_plan_button.custom_minimum_size = Vector2(82, 82)
	_plan_button.get_child(0).position = Vector2(23, 23)
	OmgLoc.bind(_plan_button, "tooltip_text", "hud.build")
	_plan_button.pressed.connect(func() -> void: open_plans(not plans_open()))
	row.add_child(_plan_button)
	_plan_row = OmgPlanBar.new()
	_plan_row.tip = func(b: Control, text: String) -> void:
		_tip.visible = false
		if text != "":
			_show_tip(b, text)
	_plan_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	_plan_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_plan_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plan_row.offset_top = -216
	_plan_row.offset_bottom = -116
	_plan_row.visible = false
	root.add_child(_plan_row)
	Art.plans(_plan_row)
	_plan_row.show_group("home")
	if Omg.mod("land") != null and Omg.mod("land").bar != null:
		_land_button = tile.call("land", Color.WHITE)
		_land_button.custom_minimum_size = Vector2(82, 82)
		_land_button.get_child(0).position = Vector2(23, 23)
		OmgLoc.bind(_land_button, "tooltip_text", "land.open_tip")
		_land_button.pressed.connect(func() -> void: Omg.mod("land").bar.open(not Omg.mod("land").bar.is_open()))
		row.add_child(_land_button)
	_build_air(row, tile)


## Wetter: ein Knopf zeigt, was gerade herrscht, und öffnet die Reihe zum Rufen.
func _build_air(row: HBoxContainer, tile: Callable) -> void:
	if Omg.mod("sky") == null or Omg.mod("miracles") == null:
		return
	_air_button = tile.call("sun", Color.WHITE)
	_air_button.custom_minimum_size = Vector2(82, 82)
	_air_button.get_child(0).position = Vector2(23, 23)
	OmgLoc.bind(_air_button, "tooltip_text", "hud.weather")
	_air_button.pressed.connect(func() -> void: open_air(not air_open()))
	row.add_child(_air_button)
	_air_row = OmgWeatherBar.new()
	_air_row.tip = _plan_row.tip
	_air_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	_air_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_air_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_air_row.offset_top = -204
	_air_row.offset_bottom = -116
	_air_row.visible = false
	root.add_child(_air_row)


## Öffnet, was eine Aufgabe verlangt: Karte, Bauplan, Landformung, Himmel oder das Gespräch mit Grollmar.
func act(what: String) -> void:
	match what:
		"map": Omg.mod("book").open("map")
		"build": open_plans(true)
		"air": open_air(true)
		"land": Omg.mod("land").bar.open(true)
		"parley": Omg.mod("faith").parley.open()


func dismiss() -> bool:
	if air_open():
		open_air(false)
		return true
	if plans_open() and (Omg.mod("plans") == null or Omg.mod("plans").kind == ""):
		open_plans(false)
		return true
	return false


func air_open() -> bool:
	return _air_row != null and Art.showing(_air_row)


func open_air(on: bool) -> void:
	if _air_row == null or on == air_open():
		return
	if on:
		open_plans(false)
		if Omg.mod("land") != null and Omg.mod("land").bar != null:
			Omg.mod("land").bar.open(false)
	_tip.visible = false
	Art.fold(_air_row, on)


func plans_open() -> bool:
	return _plan_row!=null and Art.showing(_plan_row)


func open_plans(on: bool) -> void:
	if _plan_row == null:
		return
	if on:
		open_air(false)
	Art.fold(_plan_row,on)
	if not on:
		_tip.visible = false
		Omg.mod("plans").drop()


## Sprechband am oberen Rand: der Rivale meldet sich.
func _build_band() -> void:
	_band = Grollmar.new()
	_band.hide()
	root.add_child(_band)
	Art.inlay(_band)


## Gesichtsausdruck zu einem Satz des Rivalen.
static func mood_of(key: String) -> String:
	match key.get_slice(".",2):
		"ask_help","mock","helped","betrayed": return key.get_slice(".",2)
		"punish","raid","hit","truce_no","tribute_no","refused": return "angry"
		"losing","raid_lost","truce_yes","tribute_yes","paid","bet_lost","gift","ask_peace": return "impressed"
		"beaten": return "beaten"
		"talk": return "angry" if key.ends_with("furious") else "impressed" if key.ends_with("friendly") else "mocking"
	return "mocking"


func _shout(key: String) -> void:
	if not _band or Omg.mod("faith").parley.is_shown(): return
	_band.speak(OmgLoc.t(key),mood_of(key))
	if shown and Omg.mod("fx") != null:
		Omg.mod("fx").ui("thud", -10.0)


## Abschluss eines Kapitels: was war, und die Welt läuft weiter.
func _chapter(number: int) -> void:
	# In der Kampagne schließt der Sternenpfad das Kapitel ab (shell.gd).
	if root == null or _end != null or Omg.world.has("campaign"):
		return
	triumph.hush()
	_end = PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_end.add_child(v)
	var q := Omg.mod("quests")
	var ends: Array = q.done.values()
	var good := ends.count("good")
	var bad := ends.count("bad")
	var town := Omg.mod("settlement")
	for l in [["hud.chapter.title", "Title", {"n": number}], ["hud.chapter.good" if good >= bad else "hud.chapter.bad", "", {}], ["hud.chapter.facts", "Small", {"days": Omg.mod("sky").day, "people": town.people.count(), "good": good, "bad": bad}]]:
		var t := OmgStyle.label("", l[1])
		t.text = OmgLoc.t(l[0], l[2])
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 460
		v.add_child(t)
	v.add_child(OmgStyle.button("hud.chapter.on", func() -> void:
		_end.queue_free()
		_end = null))
	_end.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_end.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_end.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(_end)
	Art.inlay(_end)


func _hint(k: String) -> void:
	var m := Omg.mod("miracles")
	var text := "%s\n%s" % [OmgLoc.t("miracles.kind." + k), m.about(k)]
	if m.asleep(k) > 0:
		text += "\n" + OmgLoc.t("miracles.asleep", {"n": m.asleep(k)})
	for p: Array in m.partners(k):
		text += "\n" + OmgLoc.t("miracles.with", {"other": OmgLoc.t("miracles.kind." + p[0]), "what": OmgLoc.t("miracles.combo." + p[1]) if p[1] in m.found else "???"})
	_show_tip(_miracles[k], text)


func _show_tip(b: Button, text: String) -> void:
	_tip_text.text = text
	_tip.visible = true
	_tip.reset_size()
	_tip.position = b.global_position + Vector2(b.size.x / 2 - _tip.size.x / 2, -_tip.size.y - 10)
	_tip.position.x = clampf(_tip.position.x,8.,root.size.x-_tip.size.x-8.)


func _build_card() -> void:
	_card = PanelContainer.new()
	_card.theme_type_variation = "Card"
	_card.position = Vector2(18, 118)
	_card.custom_minimum_size.x = 300
	_card.visible = false
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_box = VBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 5)
	_card.add_child(_card_box)
	root.add_child(_card)
	Art.inlay(_card)


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.theme_type_variation = "Bubble"
	_bubble.visible = false
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_bubble.add_child(v)
	_bubble_name = OmgStyle.label("", "Small")
	v.add_child(_bubble_name)
	_bubble_text = OmgStyle.label("")
	_bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_text.add_theme_font_size_override("font_size", 19)
	v.add_child(_bubble_text)
	root.add_child(_bubble)
	Art.inlay(_bubble)


func _say(who: String, text: String, _seconds: float) -> void:
	_speaker = who
	_bubble_name.theme_type_variation = "Strong"
	_bubble_name.text = OmgLoc.t("advisors." + who)
	_bubble_text.text = text
	_bubble_text.custom_minimum_size.x = clampf(text.length() * 9.0, 150.0, 400.0)
	_bubble.reset_size()


## Kurze Meldung am rechten Rand.
func note(text: String, tone := "") -> void:
	if _notes == null:
		return
	var p := PanelContainer.new()
	p.theme_type_variation = "Card"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	var l := OmgStyle.label("")
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = minf(text.length() * 9.0 + 10.0, 330.0)
	if tone != "":
		l.theme_type_variation = "Strong"
	p.add_child(l)
	_notes.add_child(p)
	Art.inlay(p)
	while _notes.get_child_count() > 3:
		_notes.get_child(0).free()
	var t := p.create_tween()
	if not Omg.config.get_value("access/reduced_motion"):
		t.tween_property(p,"modulate:a",1.,.22).from(0.)
	t.tween_interval(5.0)
	t.tween_property(p, "modulate:a", 0.0, 0.7)
	t.tween_callback(p.queue_free)


func _process(delta: float) -> void:
	if root == null or not shown:
		return
	_place_bubble()
	_card.reset_size()
	if _band.visible:
		_band.reset_size()
		_band.position = Vector2((root.size.x - _band.size.x) / 2, 22)
	if _plan_row != null:
		_plan_button.set_pressed_no_signal(plans_open())
		if _land_button != null:
			_land_button.set_pressed_no_signal(Omg.mod("land").bar.is_open())
			if air_open() and (_land_button.button_pressed or not Omg.mod("camera").enabled):
				open_air(false)
	if _foe_button != null:
		_foe_button.visible = Omg.mod("faith").parley.open_()
		if Omg.mod("faith").parley.is_shown():
			_band.hide()                     # sein Gesicht ist schon im Gesprächsfenster
	if _air_row != null:
		_air_button.set_pressed_no_signal(air_open())
		var now: String = OmgWeatherBar.sign_of(Omg.mod("sky").weather)
		var g: OmgGlyph = _air_button.get_child(0)
		if g.kind != now:
			g.kind = now
			g.tint = Color(OmgWeatherBar.HUES[Omg.mod("sky").weather])
	var m := Omg.mod("miracles")
	if m != null:
		if is_instance_valid(_air_button): preload("res://modules/hud/awakening.gd").mark(_air_button,m.asleep("weather"))
		_dial.power = m.power
		_dial.limit = m.limit()
		for k in _miracles:
			_miracles[k].set_pressed_no_signal(m.kind == k)
			var need: int = m.asleep(k)
			preload("res://modules/hud/awakening.gd").mark(_miracles[k],need)
			_miracles[k].disabled = need > 0 or m.power < m.cost(k)
			# Der Preis folgt Rang, Wesen und Akademien; ein schlafendes Wunder nennt stattdessen, wie viele Gläubige es weckt.
			var tag: Label = _miracles[k].get_child(2)
			var text := OmgLoc.t("hud.sleeps", {"n": need}) if need > 0 else str(roundi(m.cost(k)))
			if tag.text != text:
				tag.text = text
				_miracles[k].queue_redraw()
	_due -= delta
	if _due > 0.0:
		return
	_due = 0.2
	if m != null and is_instance_valid(_forge):
		_forge.disabled = not m.can_forge()
		_forge.tooltip_text = OmgLoc.t("miracles.forge.locked" if _forge.disabled else "miracles.forge.tip")
	var town := Omg.mod("settlement")
	if town != null and town.towns.size() > 0:
		var s: PackedFloat32Array = town.people.stock(0)
		var sum: PackedFloat32Array = town.people.summary(0)
		_stats.name.text = town.towns[0].name
		_stats.people.text = str(int(sum[0]))
		_stats.food.text = str(int(s[0]))
		_stats.wood.text = str(int(s[1]))
		_stats.stone.text = str(int(s[2]))
		_stats.mood.text = "%d %%" % int(sum[1] * 100)
	var sky := Omg.mod("sky")
	if sky != null:
		var state: String = OmgLoc.t("hud.paused") if Omg.speed <= 0.0 else ("%d×" % int(Omg.speed) if Omg.speed >= 2.0 else "")
		_calendar.season(sky.quarter() if sky.calendar_visible() else -1)
		_clock.text = "%s   %s" % [OmgLoc.t("hud.time.year" if sky.calendar_visible() else "hud.time", {"season": OmgLoc.t("year." + sky.SEASONS[sky.quarter()]), "day": sky.day, "hour": "%02d:%02d" % [int(sky.hour), int(fmod(sky.hour, 1.0) * 6) * 10]}), state]
		var year := Omg.mod("year")
		_clock.tooltip_text = year.outlook() if year != null else ""
	_goals.refresh()
	_show_folk()
	_show_target()


func _place_bubble() -> void:
	var a := Omg.mod("advisors")
	_bubble.visible = _speaker != "" and a != null and a.figures.has(_speaker)
	if not _bubble.visible:
		return
	_bubble.reset_size()
	var at: Vector2 = a.anchor(_speaker)
	var view := root.size
	var x := at.x + (40.0 if _speaker == "good" else -40.0 - _bubble.size.x)
	_bubble.position = Vector2(clampf(x, 14.0, view.x - _bubble.size.x - 14.0), clampf(at.y - _bubble.size.y - 6.0, 120.0, view.y - _bubble.size.y - 110.0))


## Infokarte zum Ziel unter der Hand. Sie erscheint erst nach kurzem Verweilen und bleibt
## einen Moment stehen, damit sie beim Überfahren nicht flackert.
func _show_target() -> void:
	if Omg.mod("book") != null and Omg.mod("book").is_shown():
		_card.visible = false
		return
	var hand := Omg.mod("hand")
	if hand == null:
		return
	var t: Dictionary = hand.target
	if hand.held != null and is_instance_valid(hand.held):
		t = {"type": "thing", "ref": hand.held, "id": 0}
	elif t.get("type", "ground") == "ground" and Omg.mod("mending") != null:
		# Eine eingestürzte Ruine hat keine Wände mehr, auf die man zeigen könnte.
		var ruin: int = Omg.mod("mending").aimed(t)
		if ruin > 0:
			t = {"type": "building", "id": ruin}
	var good: bool = t.get("type", "ground") in ["person", "creature", "building", "thing", "stock", "find", "beast", "field"] and hand.enabled
	if good:
		var same: bool = _target.get("type") == t.type and _target.get("id") == t.id and _target.get("ref") == t.get("ref")
		_rest = _rest + 1 if same else 0
		_target = {"type": t.type, "id": t.id, "ref": t.get("ref")}
		_stay = 2
		if _rest < 1 and not _card.visible:
			return
	else:
		_rest = 0
		_stay -= 1
		if _stay <= 0 or not hand.enabled:
			_card.visible = false
			_target = {}
			return
		t = _target
	if t.has("ref") and not is_instance_valid(t.ref):  # ein gelöschtes Objekt gilt hier schon als null
		_card.visible = false
		return
	_row_no = 0
	_line(hand.label(t), "Strong")
	match t.type:
		"person":
			_person(Omg.mod("settlement").person(t.id))
		"thing":
			if is_instance_valid(t.ref) and t.ref.kind == "person":
				_line(OmgLoc.t("hud.flying"))
			elif is_instance_valid(t.ref) and t.ref.kind == "goods":
				_line(OmgLoc.t("hud.amount", {"n": int(t.ref.data.amount)}))
			elif is_instance_valid(t.ref) and t.ref.kind == "piece" and Omg.mod("mending") != null:
				var home: int = Omg.mod("mending").origin(t.ref)
				if home > 0:
					_line(OmgLoc.t("mending.from", {"what": OmgLoc.t("structures.kind." + Omg.mod("structures").list[home].kind)}))
					for text in Omg.mod("mending").about(home):
						_line(text)
			elif is_instance_valid(t.ref) and t.ref.kind == "prop":
				_line(Omg.mod("mishaps").hint(t.ref.id))
			elif is_instance_valid(t.ref) and t.ref.kind == "beast":
				_line(OmgLoc.t("wild.dead.hint", {"n": int(Omg.mod("wild").meat(t.ref.data))}) if t.ref.data.dead else OmgLoc.t("wild.held"))
		"stock":
			_line(OmgLoc.t("hud.amount", {"n": int(Omg.mod("settlement").people.stock(t.id / 4)[t.id % 4])}))
			_line(OmgLoc.t("hud.stock_hint"))
		"building":
			var b: Object = Omg.mod("structures").list.get(t.id)
			if b != null:
				_meter("hud.condition", Omg.mod("structures").whole(t.id), "good")
				if b.fire > 0.02:
					_meter("hud.fire", b.fire, "bad")
				if Omg.mod("mending") != null:
					for text in Omg.mod("mending").about(t.id):
						_line(text)
				if b.kind == "harbour" and b.done and Omg.mod("works") != null:
					for text in Omg.mod("works").fishers.about(t.id):
						_line(text)
				if Omg.mod("works") != null and b.town >= 0:
					for text in Omg.mod("works").about(t.id):
						_line(text)
				if b.kind == "lodge" and Omg.mod("wild") != null:
					for text in Omg.mod("wild").hunters.about(t.id):
						_line(text)
		"creature":
			_creature(Omg.mod("life").list.get(t.id))
		"beast":
			_line(Omg.mod("wild").doing(t.id))
			_line(OmgLoc.t("wild.hint"))
		"field":
			var f: Dictionary = Omg.mod("settlement").crops.find(t.id)
			if not f.is_empty():
				if f.ripe < 1.0:
					_meter("settlement.field.ripe", f.ripe, "good")
				else:
					_meter("settlement.field.cut", f.cut, "accent")
				_line(OmgLoc.t("settlement.field.hint" if f.ripe < 1.0 else "settlement.field.reap"))
		"find":
			var finds := Omg.mod("finds")
			if finds.list.has(t.id):
				var f: Dictionary = finds.list[t.id]
				_line(OmgLoc.t("finds.about." + f.kind) if f.used == "" else OmgLoc.t("finds.use.%s.tip" % f.used))
				if f.used == "":
					_line(OmgLoc.t("finds.hint"))
	for i in range(_row_no, _rows.size()):
		_rows[i].visible = false
	_card.visible = true


## Zeilen der Karte bleiben bestehen und wechseln nur ihren Inhalt; neu gebaut würde sie springen.
func _slot(kind: String) -> Control:
	while _row_no < _rows.size() and _rows[_row_no].get_meta("kind") != kind:
		_rows[_row_no].free()
		_rows.remove_at(_row_no)
	if _row_no == _rows.size():
		var c: Control
		if kind == "meter":
			c = _row()
			var l := OmgStyle.label("", "Small")
			l.custom_minimum_size.x = 118
			c.add_child(l)
			var bar := ProgressBar.new()
			bar.max_value = 1.0
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(130, 10)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var f := StyleBoxFlat.new()
			f.set_corner_radius_all(5)
			bar.add_theme_stylebox_override("fill", f)
			c.add_child(bar)
		else:
			c = OmgStyle.label("", kind)
			c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			c.custom_minimum_size.x = 262
		c.set_meta("kind", kind)
		_card_box.add_child(c)
		_rows.append(c)
	_row_no += 1
	_rows[_row_no - 1].visible = true
	return _rows[_row_no - 1]


func _line(text: String, look := "Small") -> void:
	(_slot(look) as Label).text = text


func _meter(key: String, value: float, tone := "accent") -> void:
	var h := _slot("meter")
	(h.get_child(0) as Label).text = OmgLoc.t(key)
	var bar := h.get_child(1) as ProgressBar
	bar.value = clampf(value, 0.0, 1.0)
	(bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Omg.look.color(tone)


func _person(p: Dictionary) -> void:
	if p.is_empty():
		return
	_line("%s, %s" % [OmgLoc.t("settlement.job.%d" % p.job), OmgLoc.t("hud.age", {"n": int(p.age)})] + ("" if p.folk == "vale" else ", " + OmgLoc.t("settlement.folk." + p.folk)))
	_line(OmgLoc.t("hud.doing", {"what": OmgLoc.t("settlement.act.%d" % p.act)}))
	_meter("hud.mood", p.mood, "good")
	_meter("hud.hunger", p.hunger, "bad")
	_meter("hud.belief", p.belief)
	if p.fear > 0.15:
		_meter("hud.fear", p.fear, "bad")
	var best := 0
	for i in p.traits.size():
		if p.traits[i] > p.traits[best]:
			best = i
	_line(OmgLoc.t("hud.trait", {"what": OmgLoc.t("settlement.trait.%d" % best)}))
	if p.partner > 0:
		_line(OmgLoc.t("hud.partner", {"name": Omg.mod("settlement").full_name(p.partner)}))
	if Omg.mod("mishaps") != null and Omg.mod("mishaps").fame.has(p.id):
		_line(Omg.mod("mishaps").nickname(p.id))


func _creature(c: OmgCreature) -> void:
	if c == null:
		return
	var t := OmgSoul.thought(c)
	_line(OmgLoc.t("life.think.quote", {"what": OmgLoc.t(t[0], t[1])}))
	_line(OmgLoc.t("life.act." + c.act) if c.act != "" else OmgLoc.t("hud.thinking"))
	_line(OmgLoc.t("life.body." + OmgPhysique.word(c)) + " · " + OmgKin.line(c))
	if c.ends >= 0.0:
		_line(OmgLoc.t("alerts.farewell", {"name": c.name}))
	if c.spent > 0.0:
		_meter("life.spent.meter", c.spent / OmgKin.SPENT, "bad")
	if c.plan != "":
		_line(OmgLoc.t("life.plan.line", {"what": OmgLoc.t("life.plan." + c.plan)}))
	_meter("life.why.mood.bond", c.mind.mood.bond)
	_meter("life.why.need.hunger", c.mind.need.hunger, "bad")
	_meter("life.why.need.fatigue", c.mind.need.fatigue, "bad")
	_meter("life.why.need.lonely", c.mind.need.lonely, "bad")
	if c.health < 0.85:
		_meter("life.why.hurt", 1.0 - c.health, "bad")
	for e: String in OmgMagic.ELEMENTS:
		if c.craft[e] > 0.08:
			_meter("miracles.kind." + OmgMagic.SPELL[e], c.craft[e])
	_line(OmgLoc.t("hud.character.good" if c.mind.moral > 0.15 else ("hud.character.bad" if c.mind.moral < -0.15 else "hud.character.open")))
	var why: Array = Omg.mod("life").explain(c.id, 1)
	if why.size() > 0:
		_line(OmgLoc.t("hud.because", {"why": ", ".join(PackedStringArray(why[0].why.map(func(x: String) -> String: return x.rsplit(" ", true, 1)[0])))}))
	_line(OmgLoc.t("hud.train"))
	_line(OmgLoc.t("life.lift.hint"))
