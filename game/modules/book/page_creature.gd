extends Control
## Ebenbild: das eigene Tier auf dem Podest, lebendig und mit seiner echten Stimmung. Daneben in Worten,
## wer es ist, was es gerade treibt und wie es ihm geht.

var book: OmgBook
var hall: OmgHall
var _main: VBoxContainer
var keepsakes: Control
var _id := -1
var _does: Label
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
	_does = OmgKit.text(_main, "", "Heading")
	OmgKit.text(_main, "life.body." + OmgPhysique.word(c))
	OmgKit.text(_main, "life.diet." + OmgDiet.side(c.mind.moral))
	OmgKit.gap(_main, 8.0)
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
	keepsakes=preload("res://modules/book/keepsakes.gd").new()
	_main.add_child(keepsakes)
	OmgKit.gap(_main, 4.0)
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
	_does.text = OmgLoc.t("life.act." + c.act) if c.act != "" else OmgLoc.t("hud.thinking")
	for b: Array in _bars:
		b[0].value = clampf(b[1].call(), 0.0, 1.0)
