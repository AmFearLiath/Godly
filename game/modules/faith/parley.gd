class_name OmgParley
extends RefCounted
## Verhandeln mit dem Rivalen: Geschenk, Waffenruhe, Tribut, Wette, Spott, und was er selbst verlangt.
##
## Alles steht in `foe.deal`, liegt damit im Spielstand und ist bei allen Mitspielern gleich. Grollmar
## hält jede Abmachung, der Spieler kann sie brechen: Wer in der Waffenruhe seine Leute quält oder seine
## Hand trifft, bekommt den ganzen Zorn und den Ruf eines Wortbrüchigen.

const WAYS := ["gift", "truce", "tribute", "bet", "mock"]
const PACT := 9600                      ## Takte Waffenruhe, zwei Tage
const BET := 4800                       ## Takte bis zur Entscheidung einer Wette
const STAKE := 40.0                     ## Kraft, die jeder setzt
const GIFT := 40.0                      ## Nahrung je Geschenk
const PATIENCE := 1800                  ## so lange wartet er auf Antwort
const GAP := [3000, 5200]               ## Takte zwischen zwei eigenen Vorstößen
const REST := {"gift": 900, "truce": 1200, "tribute": 2400, "bet": 1200, "mock": 700}

var w: OmgModule
var _window: CanvasLayer


func _init(faith: OmgModule) -> void:
	w = faith


## Der Stand der Dinge. Ältere Spielstände kennen ihn nicht und beginnen unbelastet.
func deal() -> Dictionary:
	if not w.foe.has("deal"):
		w.foe.deal = {"respect": 0.0, "pact": 0, "ask": {}, "bet": {}, "rest": {}, "next": Omg.tick + int(GAP[0])}
	return w.foe.deal


func open_() -> bool:
	return not w.foe.is_empty() and w.foe.awake and not w.foe.beaten


## Verbleibende Takte der Waffenruhe.
func peace() -> int:
	return maxi(int(w.foe.get("deal", {}).get("pact", 0)) - Omg.tick, 0)


## Wer steht besser da? -1 (er) bis 1 (du), nach Köpfen und der Kraft der Kreatur.
func lead() -> float:
	var sum := [1.0, 1.0]
	for t in w._town.towns:
		if t.god in [0, 1]:
			sum[t.god] += w._town.people.summary(t.id)[0]
	var life := Omg.mod("life")
	if life != null:
		for c: OmgCreature in life.list.values():
			sum[0] += 9.0 * c.heft()
	return (sum[0] - sum[1]) / (sum[0] + sum[1])


## Haltung als Wort: `friendly`, `calm`, `tense` oder `furious`.
func mood() -> String:
	var a: float = w.foe.anger
	return "furious" if a > 0.6 else "tense" if a > 0.3 else "friendly" if deal().respect > 0.3 else "calm"


func _score() -> float:
	var weary := 0.25 if w.foe.rest > 0 and w.foe.raid.is_empty() else 0.0
	return 0.15 + 0.35 * deal().respect + 0.5 * lead() - 0.8 * w.foe.anger + weary


## Warum etwas gerade nicht geht, als Textschlüssel; leer, wenn es geht.
func fault(what: String) -> String:
	if not open_():
		return "faith.talk.gone"
	var d := deal()
	if what in ["yes", "no"]:
		if d.ask.is_empty():
			return "faith.talk.nothing"
		return "faith.talk.poor" if what == "yes" and d.ask.get("n", 0) > _food(0) else ""
	var why := ""
	match what:
		"gift": why = "faith.talk.poor" if _food(0) < GIFT else ""
		"truce": why = "faith.talk.has_pact" if peace() > 0 else "faith.talk.raid" if not w.foe.raid.is_empty() else ""
		"tribute": why = "faith.talk.has_pact" if peace() > 0 else ""
		"bet": why = "faith.talk.has_bet" if not d.bet.is_empty() else "faith.talk.no_town" if _prize() < 0 else "faith.talk.weak" if Omg.mod("miracles").power < STAKE else ""
	return why if why != "" else "faith.talk.later" if int(d.rest.get(what, 0)) > Omg.tick else ""


func _food(god: int) -> float:
	var own: Array = w._town.towns.filter(func(t: Dictionary) -> bool: return t.god == god)
	return w._town.people.stock(own[0].id)[0] if not own.is_empty() else 0.0


func _home(god: int) -> int:
	for t in w._town.towns:
		if t.god == god:
			return t.id
	return -1


## Das freie Dorf, um das gewettet wird: das umkämpfteste, das der Spieler schon kennt.
func _prize() -> int:
	var map := Omg.mod("discovery")
	var best := -1
	var top := -1.0
	for t in w._town.towns:
		if t.god < 0 and (map == null or map.knows(t.center)):
			var g: Array = w.grip[t.id]
			if g[0] + g[1] > top:
				top = g[0] + g[1]
				best = t.id
	return best


# ---------------------------------------------------------------- Der Spieler spricht

func say(what: String) -> bool:
	if fault(what) != "":
		return false
	var d := deal()
	if what in WAYS:
		d.rest[what] = Omg.tick + int(REST[what])
	match what:
		"yes", "no": _answer(what == "yes")
		"gift":
			_send(0, 1, GIFT)
			_warm(0.12, -0.25)
			_deed("gift")
			w._say("gift")
		"truce":
			var s := _score()
			if s > 0.1:
				_make_peace()
				w._say("truce_yes")
			elif s > -0.4:
				_ask("price", roundi(30.0 + 90.0 * (0.1 - s)))
				w._say("truce_price")
			else:
				w._say("truce_no")
		"tribute":
			_deed("threat")
			if 0.6 * lead() + 0.5 * d.respect - 0.3 > 0.1:
				_send(1, 0, 40.0)
				_warm(0.05, 0.12)
				w._say("tribute_yes")
			else:
				_warm(-0.05, 0.25)
				w._say("tribute_no")
		"bet":
			if w.foe.power < STAKE:
				w._say("bet_broke")
			else:
				_start_bet()
		"mock":
			_warm(0.04 if lead() > 0.0 else -0.05, 0.2)
			w._town.people.sway(0, 0.04, 0.03)
			w._say("mock")
	return true


func _answer(yes: bool) -> void:
	var d := deal()
	var a: Dictionary = d.ask
	d.ask = {}
	match a.kind:
		"price", "tribute":
			if yes:
				_send(0, 1, a.n)
				_warm(-0.04 if a.kind == "tribute" else 0.05, -0.4)
				if a.kind == "price":
					_make_peace()
				w._say("paid")
			else:
				_warm(0.05, 0.25 if a.kind == "tribute" else 0.05)
				if a.kind == "tribute":
					w.foe.rest = 0
				w._say("refused")
		"peace":
			if yes:
				_make_peace()
				w._say("truce_yes")
			else:
				_warm(-0.05, 0.15)
				w._say("refused")
		"bet":
			if yes and _prize() >= 0 and d.bet.is_empty() and Omg.mod("miracles").power >= STAKE and w.foe.power >= STAKE:
				_start_bet()
			else:
				w._say("bet_broke" if yes else "coward")
		"help":
			if yes:
				_send(0, 1, a.n)
				_warm(0.3, -0.5)
				_deed("mercy")
				w._say("helped")
			else:
				_warm(-0.15, 0.12)
				w._say("refused")


## Verschiebt Vorräte zwischen den Stammdörfern.
func _send(from: int, to: int, n: float) -> void:
	var a := _home(from)
	var b := _home(to)
	if a < 0 or b < 0:
		return
	n = minf(n, w._town.people.stock(a)[0])
	w._town.people.add_stock(a, 0, -n)
	w._town.people.add_stock(b, 0, n)


func _warm(respect: float, anger: float) -> void:
	var d := deal()
	d.respect = clampf(d.respect + respect, -1.0, 1.0)
	w.foe.anger = clampf(w.foe.anger + anger, 0.0, 1.0)


func _deed(kind: String) -> void:
	if Omg.mod("alignment") != null:
		Omg.mod("alignment").judge(kind)


func _ask(kind: String, n := 0) -> void:
	deal().ask = {"kind": kind, "n": n, "until": Omg.tick + PATIENCE}


# ---------------------------------------------------------------- Waffenruhe und Wette

func _make_peace() -> void:
	deal().pact = Omg.tick + PACT
	w.foe.anger = minf(w.foe.anger, 0.2)
	if w.foe.plan.get("why", "") == "punish":
		w.foe.plan = {}
	_deed("treaty")
	Omg.events.send("notice", {"key": "faith.pact.made", "args": {}, "tone": "good"})


## Der Spieler hat sich an Grollmars Leuten oder seiner Hand vergriffen.
func broke() -> void:
	if peace() <= 0:
		return
	deal().pact = 0
	_warm(-0.4, 1.0)
	w.foe.rest = 0
	_deed("oathbreak")
	w._say("betrayed")
	Omg.events.send("notice", {"key": "faith.pact.broken", "args": {}, "tone": "bad"})


func _start_bet() -> void:
	var t := _prize()
	Omg.mod("miracles").power -= STAKE
	w.foe.power -= STAKE
	deal().bet = {"town": t, "until": Omg.tick + BET}
	w._say("bet")
	Omg.events.send("notice", {"key": "faith.bet.made", "args": {"town": w._town.town(t).name, "n": int(STAKE)}, "tone": ""})


func _settle_bet() -> void:
	var d := deal()
	var t: Dictionary = w._town.town(d.bet.town)
	var g: Array = w.grip[t.id]
	d.bet = {}
	var mine: bool = t.god == 0 or t.god != 1 and g[0] > g[1]
	if mine:
		Omg.mod("miracles").add_power(STAKE * 2.0)
		_warm(0.15, 0.1)
	else:
		w.foe.power = minf(w.foe.power + STAKE * 2.0, w.data.rival.limit)
		_warm(-0.05, -0.1)
	w._say("bet_lost" if mine else "bet_won")
	Omg.events.send("notice", {"key": "faith.bet.won" if mine else "faith.bet.lost", "args": {"town": t.name, "n": int(STAKE * 2.0)}, "tone": "good" if mine else "bad"})


# ---------------------------------------------------------------- Grollmar meldet sich

## Einmal je Sekunde, solange er wach ist.
func tick() -> void:
	var d := deal()
	if not d.ask.is_empty() and Omg.tick >= int(d.ask.until):
		_answer(false)
	if int(d.pact) > 0 and Omg.tick >= int(d.pact):
		d.pact = 0
		w._say("pact_over")
		Omg.events.send("notice", {"key": "faith.pact.over", "args": {}, "tone": ""})
	if not d.bet.is_empty() and (Omg.tick >= int(d.bet.until) or w._town.town(d.bet.town).god >= 0):
		_settle_bet()
	if Omg.tick < int(d.next) or not d.ask.is_empty() or not w.foe.raid.is_empty():
		return
	d.next = Omg.tick + int(GAP[0]) + w._rng.below(int(GAP[1]) - int(GAP[0]))
	var topic := _wish()
	if topic == "":
		return
	var n := 0
	match topic:
		"tribute": n = roundi(clampf(_food(0) * 0.2, 20.0, 80.0))
		"help": n = 50
	_ask(topic, n)
	w._say("ask_" + topic)
	Omg.events.send("notice", {"key": "faith.talk.wants", "args": {}, "tone": "bad" if topic == "tribute" else ""})


## Was ihm gerade am wichtigsten ist.
func _wish() -> String:
	var home := _home(1)
	var folk: float = maxf(w._town.people.summary(home)[0], 1.0)
	if _food(1) < folk * 0.6 and _food(0) > 90.0:
		return "help"
	if peace() <= 0:
		if w.foe.anger > 0.25 and lead() < 0.35:
			return "tribute"
		if lead() > 0.3 and w.foe.anger < 0.5 and w._rng.chance(0.6):
			return "peace"
	if deal().bet.is_empty() and _prize() >= 0 and w.foe.power >= STAKE:
		return "bet"
	return ""


# ---------------------------------------------------------------- Anzeige

## Zeilen für die Aufgabentafel: offene Frage, laufende Wette, Waffenruhe.
func view() -> Array:
	if not open_():
		return []
	var out: Array = []
	var row := func(id: String, sign_: String, text: String, have: float, need: float) -> void:
		out.append({"id": "rival:" + id, "open": open, "sign": sign_, "side": true, "title": "faith.row." + id, "text": text, "have": have, "need": need, "count": false, "bar": true})
	var d := deal()
	if not d.ask.is_empty():
		row.call("ask", "horns", "faith.row.ask.text", float(d.ask.until) - Omg.tick, float(PATIENCE))
	if not d.bet.is_empty():
		row.call("bet", "star", "faith.row.bet.ahead" if w.grip[d.bet.town][0] > w.grip[d.bet.town][1] else "faith.row.bet.behind", float(d.bet.until) - Omg.tick, float(BET))
	if peace() > 0:
		row.call("pact", "faith", "faith.row.pact.text", float(peace()), float(PACT))
	return out


func open() -> void:
	close()
	if not open_() or Omg.is_headless():
		return
	_window = preload("res://modules/faith/parley_window.gd").new()
	_window.parley = self
	w.add_child(_window)


func close() -> void:
	if _window != null:
		_window.queue_free()
		_window = null


func is_shown() -> bool:
	return _window != null
