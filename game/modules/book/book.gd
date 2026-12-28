class_name OmgBook
extends OmgModule
## Das Götterbuch: ein Fenster für alles, was man in Ruhe nachsieht. Vier Seiten: Karte (M), Aufträge (O),
## Macht (P) und Wesen. Es greift nie selbst in die Welt ein, sondern stellt Handlungen über `Omg.actions`.

const PAGES := {
	"map": ["cloud", KEY_M, preload("res://modules/book/page_map.gd")],
	"tasks": ["star", KEY_O, preload("res://modules/book/page_tasks.gd")],
	"power": ["faith", KEY_P, preload("res://modules/book/page_power.gd")],
	"being": ["mood", 0, preload("res://modules/book/page_being.gd")],
}

var page := ""                          ## aufgeschlagene Seite, leer = zu
var _sheet: OmgBookSheet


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
	close()


func is_shown() -> bool:
	return _sheet != null


## Seiten, die es in dieser Welt gibt.
func pages() -> Array:
	return PAGES.keys().filter(func(k: String) -> bool:
		match k:
			"tasks": return Omg.mod("quests") != null and Omg.mod("quests").go
			"power": return Omg.mod("ascent") != null
			"being": return Omg.mod("alignment") != null
		return true)


func open(which: String) -> void:
	if Omg.is_headless() or Omg.world.is_empty() or not which in pages():
		return
	if page == which:
		return
	page = which
	if _sheet == null:
		_sheet = OmgBookSheet.new()
		_sheet.book = self
		add_child(_sheet)
	_sheet.turn(which)
	if which in ["power", "being"]:
		Omg.events.send("path_opened", {})
	Omg.events.send("book_opened", {"page": which})


func close() -> void:
	page = ""
	if _sheet != null:
		_sheet.fade()
		_sheet = null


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
