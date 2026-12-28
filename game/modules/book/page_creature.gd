extends Control
## Ebenbild: das eigene Tier auf dem Podest, lebendig und mit seiner echten Stimmung. Daneben in Worten,
## was es gerade denkt, wie es ihm geht, was man schon über es weiß und woran es sich erinnert.

const TRAITS := 5                       ## so viele Eigenheiten zeigt die Seite zugleich, die neuesten zuerst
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


func _ready() -> void:
	_main = OmgKit.column(self, false, 560.0, 12)
	_choose(hall.pet_id if Omg.mod("life").list.has(hall.pet_id) else Omg.mod("life").list.keys()[0])


func _choose(id: int) -> void:
	_id = id
	var c: OmgCreature = Omg.mod("life").list[id]
	hall.model(c)
	OmgKit.clear(_main)
	_bars.clear()
	OmgKit.text(_main, "book.hall.creature", "Caption")
	OmgKit.text(_main, "", "Huge").text = c.name
	OmgKit.thread(_main)
	_thinks = OmgKit.text(_main, "", "Heading")
	_does = OmgKit.text(_main, "")
	OmgKit.text(_main, "life.body." + OmgPhysique.word(c))
	OmgKit.gap(_main, 4.0)
	for e: Array in [
			["life.why.mood.bond", "faith", OmgKit.GOLD, func() -> float: return c.mind.mood.bond],
			["hud.mood", "mood", OmgKit.LEAF, func() -> float: return (c.mind.happiness() + 1.0) * 0.5],
			["life.why.need.hunger", "food", OmgKit.EMBER, func() -> float: return c.mind.need.hunger],
			["life.why.need.fatigue", "night", OmgKit.SKY, func() -> float: return c.mind.need.fatigue]]:
		var h := OmgKit.box(false, 14)
		_main.add_child(h)
		var l := OmgKit.text(h, e[0], "Strong", {}, false)
		l.custom_minimum_size.x = 170
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_bars.append([OmgKit.ray(h, e[2]), e[3]])
	OmgKit.gap(_main, 4.0)
	_about = OmgKit.box(true, 6)
	_main.add_child(_about)
	_shown = -1
	OmgKit.gap(_main, 8.0)
	var foot := OmgKit.box(false, 16)
	_main.add_child(foot)
	OmgKit.rune(foot, "book.creature.visit", func() -> void:
		if Omg.mod("life").list.has(_id):
			book.visit(Omg.mod("life").list[_id].pos, 40.0))
	var ids: Array = Omg.mod("life").list.keys()
	if ids.size() > 1:
		OmgKit.rune(foot, "book.creature.next", func() -> void: _choose(ids[(ids.find(_id) + 1) % ids.size()]))
	_refresh()


func _process(delta: float) -> void:
	_due -= delta
	if _due <= 0.0:
		_due = 0.3
		_refresh()


func _refresh() -> void:
	var c: OmgCreature = Omg.mod("life").list.get(_id)
	if c == null:
		return
	var t := OmgSoul.thought(c)
	_thinks.text = OmgLoc.t("life.think.quote", {"what": OmgLoc.t(t[0], t[1])})
	_does.text = OmgLoc.t("life.act." + c.act) if c.act != "" else OmgLoc.t("hud.thinking")
	_tell(c)
	for b: Array in _bars:
		b[0].value = clampf(b[1].call(), 0.0, 1.0)


## Was sich schon gezeigt hat, in ganzen Sätzen. Der Rest bleibt eine Entdeckung.
func _tell(c: OmgCreature) -> void:
	var traits: Array = c.soul.known.filter(func(w: String) -> bool: return not w.begins_with("friend"))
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
		line.text = OmgLoc.t("life.day", {"n": int(e.day)}) + "  ·  " + OmgLoc.t("life.past." + e.what, e.args.merged({"name": c.name}))
