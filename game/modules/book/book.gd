class_name OmgBook
extends OmgModule
## Der Göttersaal: ein Ort über den Wolken für alles, was man in Ruhe nachsieht. Sechs Stationen: Weltenbecken (M),
## Schicksalsfenster (O), Himmelstreppe (P), Seelenwaage, Ebenbild und das Buch der Erinnerung (I). Bühne und Kamera liegen in `hall.gd`, die
## Schrift jeder Station in `page_*.gd`. Der Saal greift nie selbst in die Welt ein, sondern über `Omg.actions`.

const PAGES := {
	"map": ["cloud", KEY_M, preload("res://modules/book/page_map.gd")],
	"tasks": ["star", KEY_O, preload("res://modules/book/page_tasks.gd")],
	"power": ["faith", KEY_P, preload("res://modules/book/page_power.gd")],
	"being": ["mood", 0, preload("res://modules/book/page_being.gd")],
	"creature": ["paw", 0, preload("res://modules/book/page_creature.gd")],
	"chronicle": ["book", KEY_I, preload("res://modules/book/page_chronicle.gd")],
}

var page := ""                          ## aufgeschlagene Seite, leer = zu
var _hall: OmgHall                       ## bleibt bis zum Weltende stehen, der zweite Besuch ist sofort da


func setup() -> void:
	Omg.events.define("path_opened", {})
	Omg.events.define("book_opened", {"page": TYPE_STRING})
	Omg.tools.add_command("book", "book.command", func(a: Array) -> String:
		if a.size() > 0 and PAGES.has(a[0]):
			open(a[0])
		else:
			close()
		return page)


func world_end() -> void:
	page = ""
	if _hall != null:
		_hall.queue_free()
		_hall = null


func is_shown() -> bool:
	return page != ""


## Seiten, die es in dieser Welt gibt.
func pages() -> Array:
	return PAGES.keys().filter(func(k: String) -> bool:
		match k:
			"tasks": return Omg.mod("quests") != null and Omg.mod("quests").go
			"power": return Omg.mod("ascent") != null
			"being": return Omg.mod("alignment") != null
			"chronicle": return Omg.mod("chronicle") != null
			"creature": return Omg.mod("life") != null and not Omg.mod("life").list.is_empty()
		return true)


func open(which: String) -> void:
	if Omg.is_headless() or Omg.world.is_empty() or not which in pages():
		return
	if page == which:
		return
	var fresh := page == ""
	page = which
	if _hall == null:
		_hall = OmgHall.new()
		_hall.book = self
		add_child(_hall)
	if fresh:
		_hall.enter()
	_hall.turn(which)
	if which in ["power", "being"]:
		Omg.events.send("path_opened", {})
	Omg.events.send("book_opened", {"page": which})


func close() -> void:
	if page != "":
		page = ""
		_hall.leave()


func toggle(which: String) -> void:
	if page == which:
		close()
	else:
		open(which)


## Schließt das Buch und fliegt hin.
func visit(at: Vector3, d := 60.0) -> void:
	if at.is_finite() and Omg.mod("camera") != null:
		close()
		Omg.mod("camera").visit(at, d)


## Esc schließt zuerst das Buch, bevor das Menü es als Pause versteht.
func _input(e: InputEvent) -> void:
	if is_shown() and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _unhandled_input(e: InputEvent) -> void:
	var cam := Omg.mod("camera")
	if cam == null or not cam.enabled or Omg.world.is_empty() or not (e is InputEventKey and e.pressed and not e.echo):
		return
	for k in pages():
		if PAGES[k][1] != 0 and e.keycode == PAGES[k][1]:
			get_viewport().set_input_as_handled()
			toggle(k)
			return
