class_name OmgAscent
extends OmgModule
## Aufstieg eines Gottes: Je mehr Menschen an ihn glauben, desto höher sein Rang. Jeder Rang fasst mehr
## Glaubenskraft und weckt neue Wunder. Einmal Erreichtes geht nicht wieder verloren, der stete Strom der
## Kraft folgt dagegen dem Volk, wie es gerade ist (siehe `miracles.gain`).
##
## Gilt nur in Welten mit `awaken`; in allen anderen sind alle Wunder wach und der Rang bleibt ohne Wirkung.
## Hier wohnen auch die Startsequenz (`arrival.gd`) und das Fenster „Dein Weg“ (`path.gd`).

var ranks: Array = []
var rank := 0                           ## höchster erreichter Rang
var folk := 0                           ## Menschen in allen Dörfern des Spielers
var _data: Dictionary = {}
var _fresh := true                      ## noch kein Takt seit dem Weltstart: Ränge gelten dann ohne Feier
var _path: OmgPath


func setup() -> void:
	_data = JSON.parse_string(FileAccess.get_file_as_string("res://modules/ascent/ascent.json"))
	ranks = _data.ranks
	Omg.events.define("ascended", {"rank": TYPE_INT})
	Omg.events.define("path_opened", {})
	Omg.tools.add_command("rank", "ascent.command", func(a: Array) -> String:
		if a.size() > 0 and a[0].is_valid_int() and Omg.authority and not Omg.shared:
			Omg.world.awaken = true
			_rise(clampi(int(a[0]), 0, ranks.size() - 1))
		return "%d (%d)" % [rank, folk])


func world_begin(_p: Dictionary) -> void:
	rank = 0
	folk = 0
	_fresh = true


func world_end() -> void:
	close()


## Zählt der Aufstieg in dieser Welt?
func on() -> bool:
	return Omg.world.get("awaken", false)


func followers() -> int:
	var n := 0.0
	var town := Omg.mod("settlement")
	for t in town.towns:
		if t.god == 0:
			n += town.people.summary(t.id)[0]
	return int(n)


func rank_for(n: int) -> int:
	var r := 0
	while r + 1 < ranks.size() and n >= int(ranks[r + 1].folk):
		r += 1
	return r


func sim_tick(_dt: float) -> void:
	if Omg.tick % 10 != 6 and not _fresh:
		return
	folk = followers()
	var r := rank_for(folk)
	if r > rank:
		if _fresh or not on():
			rank = r
		else:
			_rise(r)
	_fresh = false


func _rise(r: int) -> void:
	rank = r
	var m := Omg.mod("miracles")
	if m != null:
		m.add_power(float(_data.gift))
	Omg.events.send("ascended", {"rank": r})
	var a := Omg.mod("advisors")
	if a != null:
		a.tell([["good", "cheer", "ascent.rise.%d.1" % r], ["bad", "laugh", "ascent.rise.%d.2" % r]])


# ---------------------------------------------------------------- Wirkung

## So viele Gläubige fehlen einem Wunder noch zum Erwachen, als nötige Gesamtzahl; 0 heißt, es ist wach.
func needs(what: String) -> int:
	if on():
		for i in range(rank + 1, ranks.size()):
			if what in ranks[i].get("wakes", []):
				return int(ranks[i].folk)
	return 0


## Fassungsvermögen für Glaubenskraft, ohne Bauten.
func limit(otherwise: float) -> float:
	return float(ranks[rank].limit) if on() else otherwise


## Faktor aus allen erreichten Rängen: `reach` Reichweite, `thrift` Preis, `gain` Kraftstrom.
func factor(what: String) -> float:
	var f := 1.0
	if on():
		for i in rank + 1:
			f *= float(ranks[i].get(what, 1.0))
	return f


## Was ein Rang bringt, in Worten.
func gives(r: int) -> String:
	var d: Dictionary = ranks[r]
	return OmgLoc.t("ascent.gives.%d" % r, {"max": int(d.limit), "reach": roundi((float(d.get("reach", 1.0)) - 1.0) * 100.0),
		"thrift": roundi((1.0 - float(d.get("thrift", 1.0))) * 100.0), "gain": roundi((float(d.get("gain", 1.0)) - 1.0) * 100.0)})


# ---------------------------------------------------------------- Auftrag und Fenster

## Der große Auftrag für die Aufgabenleiste: das Volk bis zum nächsten Rang vergrößern.
func view() -> Array:
	if not on():
		return []
	var last := rank + 1 >= ranks.size()
	var need := int(ranks[rank].folk if last else ranks[rank + 1].folk)
	return [{"id": "ascent", "open": open, "sign": "people", "side": false, "title": "ascent.goal.title", "text": "ascent.goal.last" if last else "ascent.goal.%d" % (rank + 1),
		"args": {"n": need}, "have": float(folk), "need": float(need), "count": true, "bar": false}]


func is_shown() -> bool:
	return _path != null


func open() -> void:
	if Omg.is_headless() or _path != null:
		return
	_path = OmgPath.new()
	_path.setup(self)
	add_child(_path)


func close() -> void:
	if _path != null:
		_path.queue_free()
		_path = null


## Esc schließt zuerst das Fenster, bevor das Menü es als Pause versteht.
func _input(e: InputEvent) -> void:
	if is_shown() and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _unhandled_input(e: InputEvent) -> void:
	var cam := Omg.mod("camera")
	if cam == null or not cam.enabled or Omg.world.is_empty():
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_P:
		get_viewport().set_input_as_handled()
		if is_shown():
			close()
		else:
			open()


func save_state() -> Dictionary:
	return {"rank": rank}


func load_state(s: Dictionary) -> void:
	rank = clampi(int(s.rank), 0, ranks.size() - 1)
	folk = followers()
	_fresh = false
