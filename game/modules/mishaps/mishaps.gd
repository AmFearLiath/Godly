class_name OmgMishaps
extends OmgModule
## Situationskomik als Baukasten: Jemand tut etwas, dabei bleibt ein Ding liegen, ein anderer sieht es
## und versteht es falsch. Aus Tat, Ding, Zeuge und Irrtum entsteht jedes Mal ein anderer Vorfall.
##
## Alles Inhaltliche steht in `mishaps.json`; ein neuer Baustein braucht keinen Code:
## `deeds` Taten: `on`/`if` Anlass aus der Welt (ohne: Alltag), `cast` Felder des Ereignisses, `who` wer es
##   sein kann, `when` Lage, `thing` eines dieser Merkmale, `trace` welche Spuren die Tat hinterlässt.
## `twists` Irrtümer: `trace` und `thing` müssen zur Tat passen, `witness` wer so denkt, `crowd` wie viele
##   mitmachen, `form` wie sie sich aufstellen (`ring`, `line` als Schlange, `round` im Kreis laufend), dazu die Folgen für die Ausgänge `true` (der Gott bestätigt) und `clear` (klärt sich).
## `things` greifbare Dinge, `witnesses` Arten von Zeugen, `taken` was man sagt, wenn der Gott das Ding nimmt.
##
## Keine Tat, kein Irrtum und kein Ding kommt innerhalb von `HOUR` ein zweites Mal vor. Passt nichts, bleibt es still.

const HOUR := 36000                     ## Takte einer Spielstunde: so lange ruht jeder Baustein
const FIRST := 1500                     ## Takt des ersten Vorfalls
const GAP := [1500, 2700]               ## Takte zwischen zwei Vorfällen
const PATIENCE := 500                   ## so lange wartet ein Vorfall auf einen Anlass, dann genügt der Alltag
const STALE := 1500                     ## ältere Anlässe sind kein Gesprächsstoff mehr
const TIME := 950                       ## so lange hält sich ein Irrtum von allein
const AFTER := 170                      ## so lange steht man danach noch beisammen
const WAIT := 60                        ## erst ab hier zählt ein Zeichen des Gottes
const EAR := 45.0                       ## so nah muss das Zeichen sein
const CALL := 48.0                      ## aus diesem Umkreis kommen Zeugen und Neugierige
const CLEAR := 34.0                     ## so weit ringsum muss das Land entdeckt sein
const HOME := 120.0                     ## Alltag spielt sich so nah an der Dorfmitte ab
const KEEP := 2400                      ## so lange liegen die Dinge danach noch herum
const GLAD := 3600                      ## so lange wirkt die Stimmung nach
const PLACE := 960000                   ## Nummern der Schauplätze in der Bewohnersimulation, dahinter die der Schlange
const RING := 3.2
const STEP := 1.15                      ## Abstand in der Schlange
const LAP := 4.6                        ## Halbmesser der Laufrunde
const TREAD := 2100                     ## niedergetretenes Gras, siehe OmgTrails
const CUES := 8
const TRIES := 2                        ## so viele Taten probiert er je Versuch
const FOLK := 45                        ## so viele Leute sieht sich der Baukasten höchstens an
const LORE := 4                         ## so viele Gewissheiten hält sich ein Dorf
const FAME := 40                        ## Leute mit Beinamen
const RES := ["food", "wood", "stone", "goods"]
const KIND := "prop"                    ## Art der greifbaren Dinge in `things`
const TALK := 7
const CHEER := 9

var info: Dictionary = {}
var now: Dictionary = {}                ## laufender Vorfall, leer, wenn keiner läuft
var lore: Dictionary = {}               ## Dorf -> [Angaben bestätigter Irrtümer], ältester zuerst
var fame: Dictionary = {}               ## Bewohner -> Angaben des Vorfalls, der den Beinamen brachte
var glad: Dictionary = {}               ## Dorf -> [Takt bis, Stimmung]
var past: Dictionary = {}               ## "teil:name" -> Takt, zu dem der Baustein zuletzt dran war
var left: Array = []                    ## [Ding, Takt]: was nach einem Vorfall noch herumliegt
var town: OmgModule
var rng := OmgRng.new()
var _cues: Array = []                   ## {deed, who, other, beast, town, pos, until}
var _next := FIRST
var _no := 0
var _greeted := false
var _sky: OmgModule
var _ground: OmgModule
var _things: OmgModule
var _view: CanvasLayer


func setup() -> void:
	use_content("mishaps", func(d: Dictionary) -> void: info = d)
	town = Omg.mod("settlement")
	Omg.events.define("mishap", {"town": TYPE_INT, "step": TYPE_STRING, "deed": TYPE_STRING, "twist": TYPE_STRING, "thing": TYPE_STRING, "pos": TYPE_VECTOR3, "args": TYPE_DICTIONARY})
	Omg.tools.add_command("mishap", "mishaps.command", _command)


func start() -> void:
	_sky = Omg.mod("sky")
	_ground = Omg.mod("terrain")
	_things = Omg.mod("things")
	_things.makers[KIND] = _loose
	var heard: Dictionary = {}
	for k: String in info.deeds:
		if info.deeds[k].has("on"):
			heard.get_or_add(info.deeds[k].on, []).append(k)
	for e: String in heard:
		if Omg.events.schemas.has(e):
			Omg.events.on(e, _hear.bind(heard[e]))
	Omg.events.on("hand_grab", func(e: Dictionary) -> void:
		if e.type == "thing" and not now.is_empty() and now.step == "start" and e.id == now.id:
			_finish("taken"))
	Omg.events.on("hand_throw", func(e: Dictionary) -> void: _sign(e.pos))
	Omg.events.on("gift", func(e: Dictionary) -> void: _sign(e.pos))
	Omg.events.on("person_died", func(e: Dictionary) -> void: fame.erase(e.id))
	if Omg.events.schemas.has("miracle"):
		Omg.events.on("miracle", func(e: Dictionary) -> void:
			if e.god == 0:
				_sign(e.pos))


func world_begin(p: Dictionary) -> void:
	rng = OmgRng.new(int(p.seed) + 4711)
	now = {}
	for d in [lore, fame, glad, past]:
		d.clear()
	left = []
	_cues = []
	_next = FIRST
	_no = 0
	_greeted = false
	if not Omg.is_headless():
		_view = preload("res://modules/mishaps/band.gd").new()
		_view.mishaps = self
		add_child(_view)


## Lädt die Modelle vorab, damit beim ersten Auftritt eines Dings nichts stockt.
func world_ready() -> void:
	for k: String in info.things:
		Omg.mod("structures").box(info.things[k].model)


func world_end() -> void:
	now = {}
	if _view != null:
		_view.queue_free()
		_view = null


func active() -> bool:
	return Omg.rule("mishaps", true)


# ---------------------------------------------------------------- Dinge

func _model(kind: String) -> Dictionary:
	return info.things.get(kind, info.things.values()[0])


## Greifbares Ding aus der Liste; so lässt es sich auch laden. Sein Fuß liegt im Ursprung.
func _loose(data: Dictionary) -> Dictionary:
	var d := _model(data.thing)
	var k := float(d.get("size", 1.0))
	var build := Omg.mod("structures")
	# Flaches wird aufgestellt (`turn`), sonst verschwände es im Gras. Der Schwerpunkt liegt tief, damit es steht.
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(float(d.get("turn", 0.0))))
	var box: AABB = Transform3D(tilt) * build.box(d.model)
	var shape := BoxShape3D.new()
	shape.size = (box.size * k).max(Vector3.ONE * 0.16)
	var mid := box.get_center() * k
	mid.y = shape.size.y * 0.5
	var view := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = build.mesh(d.model)
	m.basis = tilt.scaled(Vector3.ONE * k)
	m.position.y = -box.position.y * k
	view.add_child(m)
	return {"mass": float(d.mass), "volume": float(d.mass) / 450.0, "hard": 0.4, "friction": 1.0, "center": Vector3(mid.x, shape.size.y * 0.15, mid.z), "shapes": [[shape, Transform3D(Basis.IDENTITY, mid)]], "view": view}


func noun(kind: String) -> String:
	return OmgLoc.t("mishaps.thing." + (kind if info.things.has(kind) else info.things.keys()[0]))


## Zeile für die Infokarte eines Dings.
func hint(id: int) -> String:
	return OmgLoc.t("mishaps.prop" if not now.is_empty() and now.id == id and now.step == "start" else "mishaps.prop.old")


# ---------------------------------------------------------------- Anlässe

## Merkt sich ein Ereignis der Welt als Anlass. Ob daraus etwas wird, entscheidet sich später.
func _hear(e: Dictionary, deeds: Array) -> void:
	if not active() or town.towns.is_empty():
		return
	for k: String in deeds:
		var d: Dictionary = info.deeds[k]
		if not _fits(d.get("if", {}), e):
			continue
		var c: Dictionary = d.get("cast", {})
		_cues.append({"deed": k, "who": int(e.get(c.get("who", ""), 0)), "other": int(e.get(c.get("other", ""), 0)), "beast": int(e.get(c.get("beast", ""), 0)), "town": int(e.get(c.get("town", ""), -1)), "pos": e.get("pos", Vector3.INF), "until": Omg.tick + STALE})
		if _cues.size() > CUES:
			_cues.pop_front()


static func _fits(want: Dictionary, e: Dictionary) -> bool:
	for f in want:
		var v: Variant = e.get(f)
		if want[f] is Array and not v in want[f] or not want[f] is Array and (int(v) != int(want[f]) if v is int else v != want[f]):
			return false
	return true


## Lage der Welt, wie Taten und Irrtümer sie verlangen können.
func _when(d: Dictionary) -> bool:
	for w: String in d.get("when", []):
		var good := true
		match w:
			"dark": good = _sky.hour >= 20.0 or _sky.hour < 5.5 or _sky.weather == "fog"
			"day": good = _sky.hour >= 6.0 and _sky.hour < 20.0
			"fog": good = _sky.weather == "fog"
			"wind": good = _sky.weather in ["cloudy", "storm"]
			"dry": good = not _sky.weather in ["rain", "storm"]
			"snow": good = _sky.calendar_visible() and _sky.quarter() == 3
			"warm": good = not _sky.calendar_visible() or _sky.quarter() != 3
			"rival": good = town.towns.any(func(t: Dictionary) -> bool: return t.god == 1)
		if not good:
			return false
	return true


# ---------------------------------------------------------------- Ablauf

func sim_tick(_dt: float) -> void:
	if Omg.tick % 10 != 6 or town.people == null:
		return
	for id: int in glad.keys():
		if glad[id][0] < Omg.tick:
			glad.erase(id)
	if not now.is_empty():
		_lead()
		return
	if Omg.tick % 50 != 6:
		return
	_tidy()
	_cues = _cues.filter(func(c: Dictionary) -> bool: return c.until > Omg.tick)
	if not active() or Omg.tick < _next:
		return
	# Der frischeste Anlass zuerst; ist lange nichts passiert, reicht jemand, der gerade irgendetwas tut.
	# Je Versuch nur zwei, damit kein einzelner Takt lange dauert. Was nicht passt, stellt sich hinten an.
	for i in mini(TRIES, _cues.size()):
		var c: Dictionary = _cues.pop_back()
		if _from(c):
			return
		_cues.push_front(c)
	if Omg.tick >= _next + PATIENCE:
		var t := _somewhere()
		if not t.is_empty():
			_everyday(t)


## Ein Dorf, in dem gerade Ruhe ist. Das eigene kommt öfter an die Reihe.
func _somewhere() -> Dictionary:
	var out: Array = []
	for t: Dictionary in town.towns:
		if _calm(t):
			for i in 3 if t.god == 0 else 1:
				out.append(t)
	return {} if out.is_empty() else rng.pick(out)


func _calm(t: Dictionary) -> bool:
	if t.is_empty() or town.people.summary(t.id)[0] < 12:
		return false
	if Omg.mod("discovery") != null and t.god != 0 and not Omg.mod("discovery").knows(t.center):
		return false
	var c := Omg.mod("customs")
	return c == null or not c.feasts.has(t.id) and c.peaceful(t)


func _from(c: Dictionary) -> bool:
	if _rests("deeds", c.deed) or not _when(info.deeds[c.deed]):
		return false
	var at: Vector3 = c.pos
	if c.who > 0:
		var p: Dictionary = town.person(c.who)
		if p.is_empty() or not _idle(c.who):
			return false
		at = p.pos
	elif c.town >= 0:
		at = town.town(c.town).get("center", Vector3.INF)
	if not at.is_finite():
		return false
	var t: Dictionary = town.town_at(at, 170.0)
	return _calm(t) and _build(t, c.deed, _around(t, at, 90.0), c)


func _everyday(t: Dictionary) -> bool:
	var folk := _around(t, t.center, HOME)
	if folk.size() < 4:
		return false
	for k: String in _order("deeds").filter(func(d: String) -> bool: return not info.deeds[d].has("on") and _when(info.deeds[d])).slice(0, TRIES):
		if _build(t, k, folk, {}):
			return true
	return false


## Kann jemand gerade aufgehalten werden: steht frei draußen und betet, flieht oder kämpft nicht.
func _idle(id: int) -> bool:
	return _loafs(town.people.info_i(id))


static func _loafs(i: PackedInt32Array) -> bool:
	return i.size() > 12 and i[12] == 0 and i[11] == 0 and not i[4] in [1, 6, 13] and i[3] != 8


## Leute eines Dorfs, die gerade draußen unterwegs sind, höchstens `FOLK`.
func _around(t: Dictionary, at: Vector3, r: float) -> Array:
	var ids: PackedInt32Array = town.people.ids()
	var out: Array = []
	var from := rng.below(maxi(ids.size(), 1))
	for n in ids.size():
		var id := ids[(from + n) % ids.size()]
		var i: PackedInt32Array = town.people.info_i(id)
		if i[10] != t.id or not _loafs(i):
			continue
		# Erst Alter und Ort, dann der Rest: Alle Angaben samt Namen zu holen ist teuer.
		var f: PackedFloat32Array = town.people.info_f(id)
		if f[3] >= 6.0 and Vector2(f[0] - at.x, f[2] - at.z).length() < r:
			out.append(town.person(id))
			if out.size() >= FOLK:
				break
	return out


# ---------------------------------------------------------------- Der Baukasten

func _rests(part: String, k: String) -> bool:
	return Omg.tick - int(past.get(part + ":" + k, -HOUR)) < HOUR


## Ausgeruhte Bausteine: zuerst nie benutzte in zufälliger Folge, dann die, die am längsten her sind.
func _order(part: String) -> Array:
	var out: Array = []
	for k: String in info[part]:
		if not _rests(part, k):
			out.append([int(past.get(part + ":" + k, -1)), rng.below(1 << 20), k])
	out.sort()
	return out.map(func(e: Array) -> String: return e[2])


static func _any(have: Array, want: Array) -> bool:
	return want.any(func(x: Variant) -> bool: return x in have)


## Hat jemand das Alter und den Beruf, die ein Baustein verlangt?
static func _is(p: Dictionary, d: Dictionary) -> bool:
	if d.has("age") and (p.age < d.age[0] or p.age >= d.age[1]):
		return false
	if d.has("job") and not d.job.any(func(j: float) -> bool: return int(j) == p.job):
		return false
	return not d.has("trait") or p.traits[int(d.trait[0])] >= d.trait[1] and p.traits[int(d.trait[0])] <= d.trait[2]


## Welche der gewünschten Zeugenarten trifft auf jemanden zu? Bloße Passanten nur, wenn sonst nichts passt.
func _nature(p: Dictionary, wanted: Array) -> String:
	var fit := wanted.filter(func(w: String) -> bool:
		return (p.age >= 16.0 or info.witnesses[w].has("age")) and _is(p, info.witnesses[w]))
	var real := fit.filter(func(w: String) -> bool: return not info.witnesses[w].is_empty())
	return rng.pick(real) if not real.is_empty() else fit[0] if not fit.is_empty() else ""


## Setzt aus einer Tat und den Leuten ringsum einen Vorfall zusammen. `c` ist der Anlass, leer im Alltag.
func _build(t: Dictionary, deed: String, folk: Array, c: Dictionary, want := "") -> bool:
	var d: Dictionary = info.deeds[deed]
	var who := {}
	var other := {}
	var at: Vector3 = c.get("pos", Vector3.INF)
	if c.get("beast", 0) > 0:
		var pet: Object = Omg.mod("life").list.get(c.beast) if Omg.mod("life") != null else null
		if pet == null:
			return false
		who = {"id": 0, "name": pet.name, "female": pet.female, "pos": pet.pos, "age": 0.0, "folk": ""}
		at = pet.pos
	elif c.get("who", 0) > 0:
		who = town.person(c.who)
		other = town.person(c.other) if c.other > 0 else {}
		if who.is_empty() or c.other > 0 and other.is_empty():
			return false
		at = who.pos
	else:
		var spec: Dictionary = d.get("who", {})
		var fit := folk.filter(func(p: Dictionary) -> bool: return _is(p, spec) and (not at.is_finite() or p.pos.distance_to(at) < CALL))
		if fit.is_empty() and spec.get("any", false):
			fit = folk.filter(func(p: Dictionary) -> bool: return p.age >= 16.0 and (not at.is_finite() or p.pos.distance_to(at) < CALL))
		if fit.is_empty():
			return false
		who = rng.pick(fit)
		at = who.pos
	var near := folk.filter(func(p: Dictionary) -> bool: return p.id != who.id and p.id != other.get("id", 0) and p.pos.distance_to(at) < CALL)
	if near.size() < 3:
		return false
	var spot := _spot(at)
	if not spot.is_finite():
		return false
	# Zuerst Paare aus Tat und Irrtum, die es noch nie gab.
	var order := [want] if want != "" else _order("twists")
	var stock := _order("things").filter(func(k: String) -> bool: return (not c.has("thing") or k == c.thing) and (not d.has("thing") or _any(info.things[k].tags, d.thing)))
	if stock.is_empty():
		return false
	for fresh in [true, false]:
		for w: String in order:
			if want == "" and fresh == past.has("pair:%s:%s" % [deed, w]):
				continue
			var v: Dictionary = info.twists[w]
			if not _any(d.trace, v.trace) or not _when(v) or v.get("human", false) and who.id == 0:
				continue
			var things := stock.filter(func(k: String) -> bool:
				var tags: Array = info.things[k].tags
				return (not v.has("thing") or _any(tags, v.thing)) and not _any(tags, v.get("not", [])))
			if things.is_empty():
				continue
			var seen: Array = []
			for p: Dictionary in near:
				if v.get("single", false) and not _could_marry(who, p) or v.get("strangers", false) and p.folk == who.folk:
					continue
				var nature := _nature(p, v.witness)
				if nature != "":
					seen.append([p, nature])
			if not seen.is_empty():
				# Wer eine Eigenart hat, erzählt sich besser als ein Passant.
				var real := seen.filter(func(s: Array) -> bool: return not info.witnesses[s[1]].is_empty())
				_begin(t, deed, w, things[0], who, other, rng.pick(real if not real.is_empty() else seen), spot, mini(near.size(), int(v.crowd)), int(c.get("beast", 0)))
				return true
		if want != "":
			break
	return false


static func _could_marry(a: Dictionary, b: Dictionary) -> bool:
	return a.id > 0 and a.partner == 0 and b.partner == 0 and a.female != b.female and a.age >= 18.0 and b.age >= 18.0 and absf(a.age - b.age) < 18.0 and a.mother != b.id and a.father != b.id and b.mother != a.id and b.father != a.id and (a.mother == 0 or a.mother != b.mother) and (a.father == 0 or a.father != b.father)


## Freier Platz in der Nähe, auf dem das Ding stehen und eine Runde Leute zusehen kann, nie am Rand der Wolken.
func _spot(at: Vector3) -> Vector3:
	var map := Omg.mod("discovery")
	if map != null:
		for i in 6:
			if not map.knows(at + Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * CLEAR):
				return Vector3.INF
	for i in 22:
		var a := i * 2.4
		var r := 2.0 + i * 0.75
		var q: Vector3 = _ground.on(at.x + cos(a) * r, at.z + sin(a) * r)
		if _ground.inside(q.x, q.z) and town._free(q, 2.6):
			return q
	return Vector3.INF


func _begin(t: Dictionary, deed: String, twist: String, kind: String, who: Dictionary, other: Dictionary, seer: Array, spot: Vector3, n: int, beast: int) -> void:
	var s: Dictionary = seer[0]
	_no += 1
	for k in ["deeds:" + deed, "twists:" + twist, "things:" + kind, "pair:%s:%s" % [deed, twist]]:
		past[k] = Omg.tick
	var args := {"deed": deed, "twist": twist, "thing": kind, "nature": seer[1], "end": "start", "taken": "", "name": who.name, "first": str(who.name).get_slice(" ", 0), "g": "f" if who.female else "m", "age": int(who.age), "other": other.get("name", ""), "full": s.name, "sees": str(s.name).get_slice(" ", 0), "s": "f" if s.female else "m", "sage": int(s.age), "n": maxi(n, 3), "town": t.name}
	var thing: OmgThing = _things.make(KIND, {"thing": kind}, Transform3D(Basis(Vector3.UP, rng.between(0.0, TAU)), spot + Vector3.UP * 0.04))
	now = {"no": _no, "town": t.id, "step": "start", "id": thing.id, "who": who.id, "beast": beast, "other": other.get("id", 0), "seer": s.id, "pos": spot, "from": Omg.tick, "until": Omg.tick + TIME, "called": [], "form": info.twists[twist].get("form", "ring"), "dir": 0.0, "args": args}
	if now.form == "line":
		_line_up()
	town.people.set_site(PLACE, 0, spot.x, spot.z, RING, int(args.n) + 3, 1.0, t.id)
	# Wo so viele herumstehen, bleibt kein hohes Gras. Es wächst von selbst wieder nach.
	for i in 13:
		var ring := 0.0 if i == 0 else 1.3 if i < 5 else 2.6
		town.people.trace(spot.x + cos(i * 0.785) * ring, spot.z + sin(i * 0.785) * ring, TREAD)
	for id: int in [s.id] if now.form == "line" else [who.id, now.other, s.id]:
		if id > 0:
			_call(id)
	if who.id > 0:
		town.people.pose(who.id, int(info.deeds[deed].get("pose", 0)), _face(who.pos), 2.5)
	town.people.pose(s.id, TALK, _face(s.pos), 2.0)
	_send()
	if Omg.mod("fx") != null and not Omg.is_headless():
		Omg.mod("fx").burst("dust", spot, 1.2)
	var guide := Omg.mod("advisors")
	if not _greeted and t.god == 0:
		# Berater gibt es nur beim Spieler, der Merker muss aber überall gleich sein.
		_greeted = true
		if guide != null and guide.guide < 0:
			guide.tell([["good", "point", "mishaps.guide.good"], ["bad", "laugh", "mishaps.guide.bad"]])


func _send() -> void:
	Omg.events.send("mishap", {"town": now.town, "step": now.step, "deed": now.args.deed, "twist": now.args.twist, "thing": now.args.thing, "pos": now.pos, "args": now.args.duplicate()})


# ---------------------------------------------------------------- Ein laufender Vorfall

func _face(from: Vector3) -> float:
	return atan2(now.pos.x - from.x, now.pos.z - from.z)


## Schickt jemanden zum Schauplatz. Er behält seinen Beruf und geht danach wieder an die Arbeit.
func _call(id: int) -> void:
	if not id in now.called:
		now.called.append(id)
		if now.form == "line":
			var q := _post(now.dir, now.called.size() - 1)
			town.people.set_site(PLACE + now.called.size(), 0, q.x, q.z, 0.3, 1, 1.0, now.town)
	town.people.employ(id, town.people.info_i(id)[3], PLACE + (now.called.find(id) + 1 if now.form == "line" else 0))


## Platz in der Schlange, vom Ding aus gezählt.
func _post(dir: float, i: int) -> Vector3:
	return now.pos + Vector3(cos(dir), 0, sin(dir)) * (1.7 + STEP * i)


## Sucht eine Richtung, in der die ganze Schlange Platz hat, sonst die längste. Ist es überall eng, stehen alle im Kreis.
func _line_up() -> void:
	var want := int(now.args.n)
	var most := 0
	for k in 8:
		# Jede Schlange beginnt die Suche woanders, benachbarte Richtungen kommen nicht hintereinander.
		var dir := ((k * 3 + _no) % 8) * TAU / 8.0
		var n := 0
		while n < want:
			# Eine Prüfung reicht für zwei Plätze.
			var q := _post(dir, n) + Vector3(cos(dir), 0, sin(dir)) * STEP * 0.5
			if not town._free(_ground.on(q.x, q.z), STEP * 0.9):
				break
			n += 2
		if n > most:
			most = mini(n, want)
			now.dir = dir
		if most == want:
			break
	if most < 4:
		now.form = "ring"
	else:
		now.args.n = most


## Wer schon am Schauplatz steht.
func _present() -> PackedInt32Array:
	var out: PackedInt32Array = town.people.crew(PLACE)
	if now.form == "line":
		for i in now.called.size():
			out.append_array(town.people.crew(PLACE + 1 + i))
	return out


func _lead() -> void:
	var thing: OmgThing = _things.by_id(now.id)
	var going: bool = now.step == "start"
	if going and (thing == null or not thing.held and thing.global_position.distance_to(now.pos) > 14.0 or Omg.tick >= now.until or not active()):
		_finish("clear")
	elif not going and Omg.tick >= now.until:
		_close()
		return
	if now.form == "round" and going and Omg.tick % 20 == 6:
		# Der Treffpunkt wandert um das Ding, und alle laufen hinterher.
		now.dir = fposmod(now.dir + 1.0, TAU)
		town.people.move_site(PLACE, now.pos.x + cos(now.dir) * LAP, now.pos.z + sin(now.dir) * LAP)
	_gather()


## Nach und nach kommen Neugierige dazu. Wer da ist, sieht zum Ding und zeigt, was er davon hält.
func _gather() -> void:
	var here := _present()
	var show_ := int(info.twists[now.args.twist].get("pose", 0))
	for i in here.size():
		var f: PackedFloat32Array = town.people.info_f(here[i])
		var beat := (Omg.tick / 30 + here[i] * 7) % 6
		var clip := 0
		if now.step == "true":
			clip = CHEER if beat < 4 else 13
		elif now.step == "start" and beat < 2:
			clip = show_ if show_ > 0 and here[i] != now.who else TALK
		elif beat == 4:
			clip = TALK
		town.people.pose(here[i], clip, atan2(now.pos.x - f[0], now.pos.z - f[2]), 1.3)
	if now.step != "start" or Omg.tick % 30 != 6:
		return
	# Wer sich unterwegs ablenken ließ, wird noch einmal gerufen.
	for id: int in now.called:
		if not id in here and _idle(id) and town.people.info_i(id)[4] in [0, 5, 7, 10, 11]:
			_call(id)
	if now.called.size() < int(now.args.n):
		var best := 0
		var far := CALL
		for id in town.people.ids():
			var i: PackedInt32Array = town.people.info_i(id)
			if i[10] == now.town and _loafs(i) and not id in now.called:
				var f: PackedFloat32Array = town.people.info_f(id)
				var d := Vector2(f[0] - now.pos.x, f[2] - now.pos.z).length()
				if d < far and f[3] >= 6.0:
					far = d
					best = id
		if best > 0:
			_call(best)


## Ein Zeichen des Gottes in der Nähe: Damit ist der Irrtum wahr.
func _sign(at: Vector3) -> void:
	if not now.is_empty() and now.step == "start" and Omg.tick >= now.from + WAIT and at.is_finite() and Vector2(at.x - now.pos.x, at.z - now.pos.z).length() < EAR:
		_finish("true")


## Der Vorfall geht aus: `true` bestätigt, `taken` das Ding ist fort, `clear` hat sich geklärt.
func _finish(step: String) -> void:
	var a: Dictionary = now.args
	var t: Dictionary = town.town(now.town)
	var what: Dictionary = {}
	if step == "taken":
		var all := _order("taken")
		if all.is_empty():
			# So viel hat der Gott in dieser Stunde schon weggenommen: Es wiederholt sich lieber nichts.
			step = "clear"
		else:
			a.taken = all[0]
			past["taken:" + all[0]] = Omg.tick
			what = info.taken[all[0]]
	if step != "taken":
		what = info.twists[a.twist][step]
	now.step = step
	a.end = step
	now.until = Omg.tick + AFTER
	if now.form == "round":
		town.people.move_site(PLACE, now.pos.x, now.pos.z)
	_apply(what, t)
	if step == "true":
		_believe(t)
	_send()
	if step != "clear":
		if Omg.mod("fx") != null and not Omg.is_headless():
			Omg.mod("fx").burst("magic" if step == "true" else "dust", now.pos + Vector3.UP * 1.2, 1.6)
		if Omg.mod("advisors") != null:
			Omg.mod("advisors").remark("mishap_" + step)


func _apply(u: Dictionary, t: Dictionary) -> void:
	var people: Object = town.people
	for i in 4:
		if u.has(RES[i]):
			people.add_stock(t.id, i, float(u[RES[i]]))
	if u.has("love") or u.has("belief"):
		people.sway(t.id, float(u.get("belief", 0.0)), float(u.get("love", 0.0)))
	if u.has("mood"):
		glad[t.id] = [Omg.tick + GLAD, float(u.mood)]
	if u.has("heal"):
		people.heal(now.pos.x, now.pos.z, 60.0, float(u.heal))
	if u.has("brave"):
		people.hearten(t.id, float(u.brave))
	if u.has("power") and Omg.mod("miracles") != null:
		Omg.mod("miracles").add_power(float(u.power))
	# In fremden Dörfern wirbt jede bestätigte Dummheit für den, der sie bestätigt hat.
	if now.step == "true" and t.god != 0 and Omg.mod("faith") != null:
		Omg.mod("faith").push(t.id, 0, 0.08 + float(u.get("push", 0.0)))
	if u.has("weather"):
		_sky.summon(u.weather, 70.0)
	if u.get("marry", false):
		var a: Dictionary = town.person(now.who)
		var b: Dictionary = town.person(now.seer)
		if not a.is_empty() and not b.is_empty() and _could_marry(a, b):
			people.marry(a.id, b.id)
			Omg.events.send("wedding", {"a": a.id, "b": b.id})


## Was bestätigt ist, weiß das Dorf für immer, und einer bekommt einen Beinamen.
func _believe(t: Dictionary) -> void:
	var a: Dictionary = now.args.duplicate()
	lore.get_or_add(t.id, []).append(a)
	if lore[t.id].size() > LORE:
		lore[t.id].pop_front()
	var id: int = now[info.twists[a.twist].get("fame", "seer")]
	if id > 0 and not town.person(id).is_empty():
		fame.erase(id)
		fame[id] = a
		if fame.size() > FAME:
			fame.erase(fame.keys()[0])


func _close() -> void:
	_disband()
	left.append([now.id, Omg.tick + KEEP])
	now = {}
	_next = Omg.tick + int(GAP[0]) + rng.below(int(GAP[1]) - int(GAP[0]))


func _disband() -> void:
	town.people.remove_site(PLACE)
	if now.form == "line":
		for i in now.called.size():
			town.people.remove_site(PLACE + 1 + i)


## Räumt weg, was lange genug herumlag. Was der Gott gerade hält, bleibt.
func _tidy() -> void:
	for e: Array in left.duplicate():
		var t: OmgThing = _things.by_id(e[0])
		if t == null:
			left.erase(e)
		elif Omg.tick >= e[1] and not t.held:
			_things.remove(t)
			left.erase(e)


# ---------------------------------------------------------------- Auskunft

## Zuschlag zur Zufriedenheit eines Dorfs. Wer etwas zu erzählen hat, ist besser gelaunt.
func mood(id: int) -> float:
	if not active():
		return 0.0
	return 0.01 * lore.get(id, []).size() + (float(glad[id][1]) if glad.has(id) else 0.0)


## Wörter eines Vorfalls in der Sprache des Lesers: Namen, Beugung des Dings, Zeuge mit Eigenart.
func words(a: Dictionary) -> Dictionary:
	var out := a.duplicate()
	var form := {"t": OmgLoc.t("mishaps.thing.%s.g" % a.thing), "noun": noun(a.thing), "s": a.s}
	for f in ["a", "a_acc", "a_dat", "the", "the_acc", "the_dat", "it", "it_acc", "it_dat", "who"]:
		out[f] = OmgLoc.t("mishaps.form." + f, form)
	for f in ["a", "the", "it"]:
		out[f.capitalize()] = _upper(out[f])
	out.aside = OmgLoc.t("mishaps.witness." + str(a.nature), out)
	out.seer = OmgLoc.t("mishaps.form.seer", out)
	return out


static func _upper(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


## Ein Satz des Vorfalls: `deed`, `title`, `start`, `true`, `clear`, `taken`, `lore` oder `fame`.
func line(a: Dictionary, part: String) -> String:
	var key := "mishaps.deed." + str(a.deed) if part == "deed" else "mishaps.taken." + str(a.taken) if part == "taken" else "mishaps.twist.%s.%s" % [a.twist, part]
	return OmgLoc.t(key, words(a))


## Der ganze Vorfall für die Chronik, siehe `by` in `chronicle.json`.
func tell(a: Dictionary) -> Dictionary:
	if not known(a):
		return {"title": "", "story": ""}
	return {"title": line(a, "title"), "story": "%s %s %s" % [line(a, "deed"), line(a, "start"), line(a, str(a.end)) if a.end != "start" else ""]}


## Kennt der Katalog alle Bausteine dieses Vorfalls noch? Nach dem Entfernen einer Mod vielleicht nicht.
func known(a: Dictionary) -> bool:
	return info.deeds.has(a.get("deed")) and info.twists.has(a.get("twist")) and info.things.has(a.get("thing")) and info.witnesses.has(a.get("nature")) and (a.get("end") != "taken" or info.taken.has(a.get("taken")))


## Was der Ausgang gebracht hat, in wenigen Wörtern; leer, wenn nichts Zählbares dabei war.
func gain(a: Dictionary) -> String:
	if a.end in ["start", "taken"]:
		return ""
	var u: Dictionary = info.twists[a.twist][a.end]
	var out: Array[String] = []
	for i in 4:
		if u.has(RES[i]):
			out.append(OmgLoc.t("mishaps.got", {"n": ("+%d" if u[RES[i]] > 0 else "%d") % int(u[RES[i]]), "what": OmgLoc.t("settlement.stock.%d" % i)}))
	return ", ".join(out)


func nickname(id: int) -> String:
	return OmgLoc.t("mishaps.known", {"what": line(fame[id], "fame")}) if fame.has(id) else ""


## Zeilen für die Infokarte eines Gebäudes: In der Schenke und am Lager redet man.
func about(id: int) -> Array[String]:
	var out: Array[String] = []
	var b: Object = Omg.mod("structures").list.get(id)
	var t: Dictionary = town.town(b.town) if b != null and b.town >= 0 else {}
	if t.is_empty() or not lore.has(t.id) or id != t.get("store", 0) and b.kind != "tavern":
		return out
	for a: Dictionary in lore[t.id].slice(-2 if b.kind == "tavern" else -1):
		out.append(OmgLoc.t("mishaps.lore", {"what": line(a, "lore")}))
	return out


## Hinweis über dem Schauplatz, siehe OmgAlerts. Fremde Dörfer melden sich nur, wenn man dort ist.
func alerts() -> Array:
	if now.is_empty() or now.step != "start":
		return []
	return [{"id": "mishap:%d" % now.no, "pos": now.pos, "sign": info.twists[now.args.twist].sign, "tone": "", "level": 1 if town.town(now.town).god == 0 else 0, "text": "mishaps.twist.%s.title" % now.args.twist, "args": words(now.args), "open": show_now}]


## Fliegt zum laufenden Vorfall, möglichst so, dass kein Haus davorsteht. Das Band zeigt sich dort von selbst.
func show_now(far := 25.0, seconds := 1.3) -> void:
	var cam := Omg.mod("camera")
	if now.is_empty() or cam == null:
		return
	var at: Vector3 = _ground.on(now.pos.x, now.pos.z)
	var turn: float = cam.yaw
	var tilt := maxf(cam.natural(far), 0.62)
	var space := get_viewport().world_3d.direct_space_state
	for i in 12:
		# Erst der jetzige Blick, dann abwechselnd immer weiter nach links und rechts.
		var yaw: float = cam.yaw + ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0) * TAU / 12.0
		var eye := at + Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -tilt) * Vector3(0, 0, far)
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.2, eye)
		ray.exclude = [_things.by_id(now.id).get_rid()] if _things.by_id(now.id) != null else []
		if eye.y > _ground.height(eye.x, eye.z) + 1.0 and space.intersect_ray(ray).is_empty():
			turn = yaw
			break
	cam.fly(at, far, seconds, turn, tilt)


# ---------------------------------------------------------------- Speichern und Werkzeuge

func save_state() -> Dictionary:
	return {"now": now.duplicate(true), "lore": lore.duplicate(true), "fame": fame.duplicate(true), "glad": glad.duplicate(true), "past": past.duplicate(), "left": left.duplicate(true), "cues": _cues.duplicate(true), "next": _next, "no": _no, "greeted": _greeted, "rng": rng.state}


func load_state(s: Dictionary) -> void:
	now = s.get("now", {}).duplicate(true)
	lore = s.get("lore", {}).duplicate(true)
	fame = s.get("fame", {}).duplicate(true)
	glad = s.get("glad", {}).duplicate(true)
	past = s.get("past", {}).duplicate()
	left = s.get("left", []).duplicate(true)
	_cues = s.get("cues", []).filter(func(c: Dictionary) -> bool: return info.deeds.has(c.deed)).duplicate(true)
	_next = int(s.get("next", Omg.tick + FIRST))
	_no = int(s.get("no", 0))
	_greeted = s.get("greeted", false)
	rng.state = int(s.get("rng", rng.state))
	for id: int in lore.keys():
		lore[id] = lore[id].filter(known)
	for id: int in fame.keys():
		if not known(fame[id]):
			fame.erase(id)
	if not now.is_empty() and not known(now.args):
		_disband()
		now = {}


## Stellt einen bestimmten Vorfall zusammen, für Werkzeuge und Prüfungen. Leere Angaben sucht der Baukasten aus.
func force(twist := "", deed := "", at := 0, thing := "") -> bool:
	var t: Dictionary = town.town(at)
	if t.is_empty():
		return false
	if not now.is_empty():
		_close()
	for k: String in ["deeds:" + deed, "twists:" + twist, "things:" + thing]:
		past.erase(k)
	var folk := _around(t, t.center, HOME)
	var all: Array = [deed] if deed != "" else _order("deeds")
	for i in 12:
		for d: String in all:
			var e: Dictionary = info.deeds[d]
			var c := {}
			if twist != "" and not _any(e.trace, info.twists[twist].trace):
				continue
			if e.get("cast", {}).has("beast"):
				if Omg.mod("life") == null or Omg.mod("life").own() == null:
					continue
				c = {"beast": Omg.mod("life").own().id}
			elif e.get("cast", {}).has("who"):
				if folk.size() < 6:
					return false
				c = {"who": rng.pick(folk).id, "other": rng.pick(folk).id}
				if c.who == c.other:
					continue
			if thing != "":
				c.thing = thing
			if _build(t, d, folk, c, twist):
				return true
	return false


## mishap [irrtum|-] [tat|-] [dorf] [ding], mishap true, mishap clear, mishap taken
func _command(a: Array) -> String:
	if town.towns.is_empty():
		return "-"
	if a.size() > 0 and a[0] in ["true", "clear", "taken"]:
		if now.is_empty() or now.step != "start":
			return "-"
		_finish(a[0])
	elif a.size() > 0:
		var twist: String = a[0] if info.twists.has(a[0]) else ""
		var deed: String = a[1] if a.size() > 1 and info.deeds.has(a[1]) else ""
		if twist == "" and a[0] != "-" or not force(twist, deed, int(a[2]) if a.size() > 2 else 0, a[3] if a.size() > 3 and info.things.has(a[3]) else ""):
			return "%s\n%s" % [", ".join(PackedStringArray(info.twists.keys())), ", ".join(PackedStringArray(info.deeds.keys()))]
	return describe()


func describe() -> String:
	if now.is_empty():
		return "%d" % maxi(_next - Omg.tick, 0)
	var e := tell(now.args)
	return "%s\n%s" % [e.title, e.story]
