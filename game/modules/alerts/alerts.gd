class_name OmgAlerts
extends OmgModule
## Sagt dem Spieler, wo gerade etwas los ist: Zeichen über dem Ort, Pfeil am Bildrand, Punkt auf der Karte.
##
## Jedes Modul darf melden, indem es `alerts() -> Array` anbietet. Eine Meldung ist
## {id, pos, sign, tone, text, args, level, open}: `level` 0 nur vor Ort, 1 wissenswert, 2 dringend,
## 3 jetzt; `open` (freiwillig) öffnet etwas, statt nur hinzufliegen. Die Liste entsteht laufend aus
## der Welt, steht also nie im Spielstand und stimmt nach dem Laden und bei Mitspielern von selbst.

const EVERY := 0.25
const FRESH := 9.0                      ## so viele Sekunden trägt eine neue Meldung ihren Text
const BELL := 2                         ## ab dieser Dringlichkeit läutet es

var list: Dictionary = {}               ## Nummer -> Meldung, dazu `born` in Sekunden
var clock := 0.0
var _due := 0.0
var _last := ""                         ## zuletzt angeflogene Meldung
var _told := false
var _view: CanvasLayer
var _beacons: Node3D


func setup() -> void:
	Omg.config.define("game/alerts", true, {"group": "game", "label": "alerts.option"})


func world_begin(_p: Dictionary) -> void:
	list = {}
	clock = 0.0
	_due = 1.0
	_told = false
	if Omg.is_headless():
		return
	_view = preload("res://modules/alerts/markers.gd").new()
	_view.alerts = self
	add_child(_view)
	_beacons = preload("res://modules/alerts/beacon.gd").new()
	_beacons.alerts = self
	add_child(_beacons)


func world_end() -> void:
	list = {}
	for n in [_view, _beacons]:
		if n != null:
			n.queue_free()
	_view = null
	_beacons = null


func _process(delta: float) -> void:
	if Omg.world.is_empty():
		return
	clock += delta
	_due -= delta
	if _due <= 0.0:
		_due = EVERY
		refresh()


## Fragt alle Module, was gerade los ist.
func refresh() -> void:
	var now: Dictionary = {}
	for m: OmgModule in Omg.modules.ordered():
		if m != self and m.has_method("alerts"):
			for a: Dictionary in m.call("alerts"):
				now[a.id] = a
	for id in now:
		var a: Dictionary = now[id]
		a.born = list[id].born if list.has(id) else clock
		if not list.has(id):
			_announce(a)
	list = now


func _announce(a: Dictionary) -> void:
	if a.level < BELL or not on():
		return
	if Omg.mod("fx") != null:
		Omg.mod("fx").play("bell", a.pos + Vector3.UP * 6.0, 0.8, 4.0)
	var guide := Omg.mod("advisors")
	if not _told and guide != null and guide.guide < 0:
		_told = true
		guide.tell([["good", "point", "alerts.hint"]])


func on() -> bool:
	return Omg.config.get_value("game/alerts", true)


## Alle Meldungen, das Dringendste zuerst.
func view() -> Array:
	var out: Array = list.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.level > b.level if a.level != b.level else a.born > b.born)
	return out


## Fliegt zu einer Meldung und öffnet, was dazugehört.
func open(id: String) -> void:
	var a: Dictionary = list.get(id, {})
	if a.is_empty():
		return
	_last = id
	if a.has("open"):
		(a.open as Callable).call()
	elif Omg.mod("camera") != null:
		Omg.mod("camera").fly(Omg.mod("terrain").on(a.pos.x, a.pos.z), 62.0, 1.3)


## Zur dringendsten Meldung; noch einmal gedrückt zur nächsten.
func jump() -> void:
	var all := view().filter(func(a: Dictionary) -> bool: return a.level > 0)
	if all.is_empty():
		return
	var i := all.find_custom(func(a: Dictionary) -> bool: return a.id == _last)
	open(all[(i + 1) % all.size()].id)


func _unhandled_input(e: InputEvent) -> void:
	if _view != null and _view.visible and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_N:
		jump()
		get_viewport().set_input_as_handled()
