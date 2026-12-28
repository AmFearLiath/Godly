extends Control
## Ebenbild: das eigene Tier auf dem Podest, lebendig und mit seiner echten Stimmung. Daneben in Worten,
## was es gerade denkt, wie es ihm geht, was man schon über es weiß und woran es sich erinnert.

const TRAITS := 4                       ## so viele Eigenheiten zeigt die Seite zugleich, die neuesten zuerst
const PAST := 3

var book: OmgBook
var hall: OmgHall
var _main: VBoxContainer
var _id := -1
var _does: Label
var _thinks: Label
var _about: VBoxContainer
var _shown := -1                        ## Zahl der gezeigten Eigenheiten und Erinnerungen
var _bars: Array = []                   ## [Balken, Callable]
var _due := 0.0
var _sky: OmgLineage                     ## Sternbild der Ahnen, nur bei gehobenem Blick
var _kin: VBoxContainer


func _ready() -> void:
	_main = OmgKit.column(self, false, 560.0, 12)
	_choose(hall.pet_id if Omg.mod("life").list.has(hall.pet_id) else Omg.mod("life").own().id)


func _choose(id: int) -> void:
	# Das Tier kann gegangen sein, während die Seite offen lag.
	if not Omg.mod("life").list.has(id):
		if Omg.mod("life").own() == null:
			return book.close()
		id = Omg.mod("life").own().id
	_id = id
	var c: OmgCreature = Omg.mod("life").list[id]
	hall.model(c)
	OmgKit.clear(_main)
	_bars.clear()
	OmgKit.text(_main, "book.hall.creature", "Caption")
	_title(c)
	OmgKit.thread(_main)
	OmgKit.text(_main, "", "Strong").text = _family(c)
	_thinks = OmgKit.text(_main, "", "Heading")
	_does = OmgKit.text(_main, "")
	OmgKit.text(_main, "life.body." + OmgPhysique.word(c))
	OmgKit.gap(_main, 4.0)
	if c.spent > 0.0:
		_ray("life.spent.meter", OmgKit.EMBER, func() -> float: return c.spent / OmgKin.SPENT)
	for e: Array in [
			["life.why.mood.bond", "faith", OmgKit.GOLD, func() -> float: return c.mind.mood.bond],
			["hud.mood", "mood", OmgKit.LEAF, func() -> float: return (c.mind.happiness() + 1.0) * 0.5],
			["life.why.need.hunger", "food", OmgKit.EMBER, func() -> float: return c.mind.need.hunger],
			["life.why.need.fatigue", "night", OmgKit.SKY, func() -> float: return c.mind.need.fatigue]]:
		_ray(e[0], e[2], e[3])
	OmgKit.gap(_main, 4.0)
	_about = OmgKit.box(true, 6)
	_main.add_child(_about)
	_shown = -1
	OmgKit.gap(_main, 8.0)
	var foot := OmgKit.flow(_main, 12)
	OmgKit.rune(foot, "book.creature.visit", func() -> void:
		if Omg.mod("life").list.has(_id):
			book.visit(Omg.mod("life").list[_id].pos, 40.0))
	OmgKit.rune(foot, "book.creature.lineage", func() -> void: _look_up(_id))
	var ids: Array = Omg.mod("life").list.keys()
	if ids.size() > 1:
		OmgKit.rune(foot, "book.creature.next", func() -> void: _choose(ids[(ids.find(_id) + 1) % ids.size()]))
	_refresh()


func _ray(key: String, tint: Color, fn: Callable) -> void:
	var h := OmgKit.box(false, 14)
	_main.add_child(h)
	var l := OmgKit.text(h, key, "Strong", {}, false)
	l.custom_minimum_size.x = 170
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bars.append([OmgKit.ray(h, tint), fn])


## Der Name ist zugleich ein Eingabefeld: anklicken, tippen, Eingabe.
func _title(c: OmgCreature) -> void:
	var e := LineEdit.new()
	e.text = c.name
	e.max_length = 16
	e.context_menu_enabled = false
	e.flat = true
	for state in ["normal", "focus", "read_only"]:
		e.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	e.add_theme_font_override("font", preload("res://assets/fonts/CrimsonText.ttf"))
	e.add_theme_font_size_override("font_size", 62)
	e.add_theme_color_override("font_color", Color("ffe3a6"))
	e.add_theme_color_override("caret_color", Color("ffe3a6"))
	e.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.07, 0.62))
	e.add_theme_constant_override("outline_size", 7)
	e.custom_minimum_size.y = 74
	OmgLoc.bind(e, "tooltip_text", "book.creature.rename")
	var done := func() -> void:
		var now: String = Omg.mod("life").clean_name(e.text)
		if now != "" and now != c.name:
			Omg.actions.request("creature_name", {"id": c.id, "name": now})
		else:
			e.text = c.name
	e.text_submitted.connect(func(_t: String) -> void: e.release_focus())
	e.focus_exited.connect(done)
	_main.add_child(e)


## Lebensabschnitt, Alter, Eltern und Partner in einer Zeile.
func _family(c: OmgCreature) -> String:
	var life := Omg.mod("life")
	var out := OmgKin.line(c)
	var up: Array = life.kin.parents(c.id).map(func(p: int) -> String: return life.label(p)).filter(func(n: String) -> bool: return n != "")
	if not up.is_empty():
		out += "  ·  " + OmgLoc.t("book.lineage.child", {"who": OmgLoc.t("book.lineage.and").join(PackedStringArray(up))})
	if c.mate > 0:
		out += "  ·  " + _mate(c)
	return out


func _mate(c: OmgCreature) -> String:
	var b: Dictionary = Omg.mod("life").book[c.mate]
	return OmgLoc.t("book.lineage.mate", {"who": b.name, "sex": "f" if b.female else "m"})


# ---------------------------------------------------------------- Sternbild der Ahnen

## Hebt den Blick in den Himmel; 0 senkt ihn wieder zum Podest.
func _look_up(id: int) -> void:
	hall.gaze = id > 0
	_main.visible = id <= 0
	if _sky != null:
		_sky.queue_free()
		_kin.queue_free()
		_sky = null
		_kin = null
	if id <= 0:
		if not Omg.mod("life").list.has(_id):
			_choose(_id)
		return
	_sky = OmgLineage.new()
	_sky.focus = id
	add_child(_sky)
	_kin = OmgKit.column(self, true, 420.0, 12)
	_sky.picked.connect(_about_kin)
	_about_kin(id)


func _about_kin(id: int) -> void:
	var life := Omg.mod("life")
	var b: Dictionary = life.book[id]
	var c: OmgCreature = life.list.get(id)
	OmgKit.clear(_kin)
	OmgKit.text(_kin, "book.lineage.title", "Caption")
	OmgKit.text(_kin, "", "Huge").text = b.name
	OmgKit.thread(_kin)
	OmgKit.text(_kin, "", "Strong").text = OmgKin.line(c) if c != null else _sky.when(id)
	var names := func(ids: Array) -> String: return ", ".join(PackedStringArray(ids.map(func(k: int) -> String: return life.book[k].name if life.book.has(k) else OmgLoc.t("life.genes.unknown"))))
	if life.kin.parents(id).is_empty():
		OmgKit.text(_kin, "book.lineage.first")
	for e: Array in [["book.lineage.parents", life.kin.parents(id)], ["book.lineage.siblings", life.kin.siblings(id)], ["book.lineage.young", life.kin.young(id)]]:
		if not e[1].is_empty():
			OmgKit.text(_kin, e[0], "", {"who": names.call(e[1])})
	if c != null and c.mate > 0:
		OmgKit.text(_kin, "", "").text = _mate(c)
	if c != null and not c.soul.known.is_empty():
		var t := OmgSoul.trait_text(c, c.soul.known.filter(func(w: String) -> bool: return not w.begins_with("friend") and w != "taught").back() if c.soul.known.any(func(w: String) -> bool: return not w.begins_with("friend") and w != "taught") else "")
		if Omg.loc.has(t[0]):
			OmgKit.text(_kin, t[0], "", t[1].merged({"name": c.name}))
	OmgKit.gap(_kin, 8.0)
	if c != null:
		OmgKit.rune(_kin, "book.lineage.show", func() -> void:
			_look_up(0)
			_choose(id))
		if life.own() != c:
			OmgKit.rune(_kin, "book.lineage.choose", func() -> void:
				Omg.actions.request("creature_chosen", {"id": id})
				_about_kin.call_deferred(id))
	if Omg.mod("chronicle") != null and not Omg.mod("chronicle").book(id).is_empty():
		OmgKit.rune(_kin, "book.lineage.story", func() -> void:
			hall.story = id
			book.open("chronicle"))
	if c == null and b.has("grave"):
		OmgKit.rune(_kin, "book.lineage.tree", func() -> void: book.visit(b.grave, 40.0))
	OmgKit.rune(_kin, "book.lineage.back", func() -> void: _look_up(0))


func _process(delta: float) -> void:
	_due -= delta
	if _due <= 0.0:
		_due = 0.3
		_refresh()


func _refresh() -> void:
	var c: OmgCreature = Omg.mod("life").list.get(_id)
	if c == null:
		if _sky == null and Omg.mod("life").book.has(_id):
			_look_up(_id)
		return
	var t := OmgSoul.thought(c)
	_thinks.text = OmgLoc.t("life.think.quote", {"what": OmgLoc.t(t[0], t[1])})
	_does.text = OmgLoc.t("life.act." + c.act) if c.act != "" else OmgLoc.t("hud.thinking")
	_tell(c)
	for b: Array in _bars:
		b[0].value = clampf(b[1].call(), 0.0, 1.0)


## Was sich schon gezeigt hat, in ganzen Sätzen. Der Rest bleibt eine Entdeckung.
func _tell(c: OmgCreature) -> void:
	var traits: Array = c.soul.known.filter(func(w: String) -> bool: return not w.begins_with("friend") and w != "taught")
	var now: int = c.soul.known.size() * 100 + c.soul.past.size() + (hash(c.soul.past[-1]) & 0xffff) * 10000 if not c.soul.past.is_empty() else c.soul.known.size() * 100
	if now == _shown:
		return
	_shown = now
	OmgKit.clear(_about)
	OmgKit.text(_about, "book.creature.traits", "Strong", {"name": c.name})
	traits.reverse()
	for w: String in traits.slice(0, TRAITS):
		var t := OmgSoul.trait_text(c, w)
		OmgKit.text(_about, t[0], "", t[1].merged({"name": c.name}))
	if traits.size() < TRAITS:
		OmgKit.text(_about, "book.creature.none" if traits.is_empty() else "book.creature.more", "Small", {"name": c.name})
	if c.soul.past.is_empty():
		return
	OmgKit.gap(_about, 4.0)
	OmgKit.text(_about, "book.creature.past", "Strong")
	var past: Array = c.soul.past.slice(-PAST)
	past.reverse()
	for e: Dictionary in past:
		var line := OmgKit.text(_about, "")
		line.text = OmgLoc.t("life.day", {"n": int(e.day)}) + "  ·  " + OmgSoul.past_text(c, e)
