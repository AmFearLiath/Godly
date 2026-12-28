class_name OmgChronicle
extends OmgModule
## Lebende Chronik: schreibt auf, was in der Welt geschieht, und merkt sich, was die Leute daraus machen.
## Was aufgeschrieben wird, steht in `chronicle.json`. Große Ereignisse werden zu Sagen: Ihr Dorf baut ein
## Denkmal und begeht den Jahrestag, und mit jedem Fest wird die Geschichte ein wenig größer.
##
## Eintrag: {n, day, kind, args, pos, tone, weight, town, pet, count, told, fest, mark, wait}
## Texte: chronicle.<art>.title, .true (was geschah), .told.1 bis .3 (was man erzählt), .day (Name des Festtags)

signal changed

const MOST := 160                       ## Einträge der Weltchronik
const MOST_PET := 40                    ## Einträge je Kreatur
const LEGEND := 4                       ## ab diesem Gewicht wird ein Ereignis von selbst zur Sage
const DAYS := 4                         ## Festtage, die ein Dorf höchstens pflegt
const MARKS := 3                        ## Denkmäler je Dorf
const CUSTOM := 3                       ## so oft gefeiert, wird ein Fest zum Brauch
const PARTY := 1500                     ## Takte, die ein Fest dauert
const PLACE := 940000                   ## Nummern der Festplätze in der Bewohnersimulation
const SQUARE := 9
const BLOAT := [1, 7, 40, 300]          ## um so viel wachsen Zahlen beim Weitererzählen
const STONES := {"good": "memorial", "dark": "memorial_dark", "beast": "memorial_beast"}

var rules: Dictionary = {}
var list: Array = []                    ## alle Einträge, ältester zuerst
var parties: Dictionary = {}            ## Eintrag -> Takt, zu dem das Fest endet
var _no := 0
var _town: OmgModule
var _sky: OmgModule
var _build: OmgModule
var _square := SQUARE


func setup() -> void:
	use_content("chronicle", func(d: Dictionary) -> void: rules = d)
	Omg.events.define("chronicle", {"id": TYPE_INT, "kind": TYPE_STRING, "pos": TYPE_VECTOR3, "tone": TYPE_INT})
	Omg.events.define("saga", {"id": TYPE_INT, "kind": TYPE_STRING, "pos": TYPE_VECTOR3})
	Omg.events.define("holiday", {"id": TYPE_INT, "town": TYPE_INT, "pos": TYPE_VECTOR3, "years": TYPE_INT, "tone": TYPE_INT})
	Omg.tools.add_command("chronicle", "chronicle.command", _command, true)


func start() -> void:
	_town = Omg.mod("settlement")
	_sky = Omg.mod("sky")
	_build = Omg.mod("structures")
	_square = _town.ROLE.get("square", SQUARE)
	var heard: Dictionary = {}
	for k in rules:
		if rules[k].has("on"):
			heard.get_or_add(rules[k].on, []).append(k)
	for e in heard:
		Omg.events.on(e, _hear.bind(heard[e]))
	Omg.events.on("legend", _on_legend)
	Omg.actions.define("chronicle_mark", func(e: Dictionary, _who: int) -> bool: return mark(int(e.id), true), {"right": "act", "rate": 2.0, "check": func(e: Dictionary, _who: int) -> bool:
		return e.get("id") is int and not entry(e.id).is_empty()})


func world_begin(_p: Dictionary) -> void:
	list = []
	parties = {}
	_no = 0


func world_ready() -> void:
	if list.is_empty() and not _town.towns.is_empty():
		var t: Dictionary = _town.towns[0]
		note("founded", {"town": t.name}, t.center, t.id)


# ---------------------------------------------------------------- Aufschreiben

func today() -> int:
	return int(_sky.day)


func year_length() -> int:
	return maxi(int(_sky.length()), 1)


## Jahr und Tag im Jahr zu einem Tag der Welt, beide ab 1 gezählt.
func date(day: int) -> Array:
	return [(day - 1) / year_length() + 1, (day - 1) % year_length() + 1]


func entry(n: int) -> Dictionary:
	for e: Dictionary in list:
		if e.n == n:
			return e
	return {}


## Trägt etwas ein; auch für andere Module und Mods. Liefert die Nummer des Eintrags, 0 wenn nichts Neues dazukam.
func note(kind: String, args: Dictionary, at: Vector3, town := -1, pet := 0) -> int:
	var r: Dictionary = rules[kind]
	var day := today()
	var many: String = r.get("add", "")
	for i in range(list.size() - 1, -1, -1):
		var o: Dictionary = list[i]
		if o.kind != kind or o.town != town or o.pet != pet:
			continue
		if r.get("once", false) or r.has("first") and (r.first == "" or o.args.get(r.first) == args.get(r.first)):
			return 0
		if day - int(o.day) >= int(r.get("merge", 1)):
			break
		if o.args == args or r.has("merge") and (not r.has("text") or o.args.get("what") == args.get("what")):
			o.count += 1
			if many != "" and args.has(many):
				o.args[many] = int(o.args[many]) + int(args[many])
			changed.emit()
			return 0
	_no += 1
	list.append({"n": _no, "day": day, "kind": kind, "args": args, "pos": at, "tone": int(r.tone), "weight": int(r.weight), "town": town, "pet": pet, "count": 1, "told": 0, "fest": 0, "mark": 0, "wait": 0})
	_trim()
	Omg.events.send("chronicle", {"id": _no, "kind": kind, "pos": at, "tone": int(r.tone)})
	changed.emit()
	return _no


## Wird es zu viel, fällt zuerst das Leichteste und Älteste weg. Sagen bleiben immer.
func _trim() -> void:
	var last: Dictionary = list[-1]
	var private_: bool = rules[last.kind].get("private", false)
	var same: Array = list.filter(func(e: Dictionary) -> bool: return rules[e.kind].get("private", false) == private_ and (not private_ or e.pet == last.pet))
	if same.size() <= (MOST_PET if private_ else MOST):
		return
	var out: Dictionary = {}
	for e: Dictionary in same:
		if e.told == 0 and e != last and (out.is_empty() or e.weight < out.weight):
			out = e
	list.erase(out if not out.is_empty() else same[0])


## Prüft ein Ereignis gegen alle Regeln, die darauf hören. Die erste passende gewinnt; Eigenes der Kreatur zählt extra.
func _hear(e: Dictionary, kinds: Array) -> void:
	if _town.towns.is_empty():
		return
	for k: String in kinds:
		if _fits(rules[k], e) and _write(k, rules[k], e) and not rules[k].get("private", false):
			return


func _fits(r: Dictionary, e: Dictionary) -> bool:
	var want: Dictionary = r.get("if", {})
	for f in want:
		var v: Variant = e.get(f)
		var w: Variant = want[f]
		if w is Array:
			if not v in w:
				return false
		elif w is String or w is bool:
			if v != w:
				return false
		elif f in ["seen", "count"]:
			if v < w:
				return false
		elif int(v) != int(w):
			return false
	return true


func _write(k: String, r: Dictionary, e: Dictionary) -> bool:
	var at: Vector3 = e.get("pos", Vector3.INF)
	var t: Dictionary = {}
	if r.has("building"):
		var b: Object = _build.list.get(int(e[r.building]))
		if b == null:
			return false
		t = _town.town(b.town)
		at = b.at.origin
	elif r.has("person"):
		var p: Dictionary = _town.person(int(e[r.person]))
		if p.is_empty():
			return false
		t = _town.town(int(p.get("town", 0)))
		at = p.pos
	elif r.get("home", false) or r.get("private", false):
		t = _town.town(0)
	elif r.get("town", "town") != "pos" and e.has(r.get("town", "town")):
		t = _town.town(int(e[r.get("town", "town")]))
	elif at.is_finite():
		t = _town.town_at(at, 160.0)
	if t.is_empty() or t.god != 0 and not r.get("any", false):
		return false
	if r.has("during"):
		var m := Omg.mod(r.during[0])
		if m == null or not m.get(r.during[1]).has(t.id):
			return false
	var pet := int(e[r.pet]) if r.has("pet") else 0
	var args := {"town": t.name, "folk": int(_town.people.summary(t.id)[0])} if not r.get("private", false) else {}
	if pet > 0:
		args.name = Omg.mod("life").label(pet)
	if r.has("take"):
		args.merge(e[r.take], true)
	if r.has("text"):
		args.what = str(e.get("what", ""))
	for a in r.get("args", {}):
		args[a] = _value(r.args[a], e)
	note(k, args, at if at.is_finite() else t.center, t.id, pet)
	return true


## Werte einer Regel: „town:feld“, „person:feld“, „beast:feld“, „building:feld“ oder ein Text mit {feldern}.
func _value(spec: String, e: Dictionary) -> Variant:
	var at := spec.find(":")
	if at > 0:
		var id := int(e[spec.substr(at + 1)])
		match spec.left(at):
			"town": return _town.town(id).get("name", "")
			"person": return _town.full_name(id)
			"beast": return Omg.mod("life").label(id)
			"building": return "@structures.kind." + str(_build.list[id].kind)
	var out := spec.format(e)
	return int(out) if out.is_valid_int() else out


# ---------------------------------------------------------------- Vorlesen

func title(e: Dictionary) -> String:
	return OmgLoc.t("chronicle.%s.title" % e.kind, words(e))


## Was wirklich geschah.
func truth(e: Dictionary) -> String:
	var r: Dictionary = rules[e.kind]
	return OmgLoc.t(r.text.format({"what": e.args.what}) if r.has("text") else "chronicle.%s.true" % e.kind, words(e))


## Was man sich erzählt; leer, solange niemand eine Geschichte daraus gemacht hat.
func told(e: Dictionary) -> String:
	for i in range(int(e.told), 0, -1):
		if Omg.loc.has("chronicle.%s.told.%d" % [e.kind, i]):
			return OmgLoc.t("chronicle.%s.told.%d" % [e.kind, i], words(e, int(e.told)))
	return ""


func day_name(e: Dictionary) -> String:
	return OmgLoc.t("chronicle.%s.day" % e.kind if Omg.loc.has("chronicle.%s.day" % e.kind) else "chronicle.day", words(e).merged({"title": title(e)}))


## Angaben eines Eintrags in der Sprache des Lesers. In Erzählungen sind die Zahlen größer.
func words(e: Dictionary, level := 0) -> Dictionary:
	var out: Dictionary = {}
	for a in e.args:
		var v: Variant = e.args[a]
		if v is String and v.begins_with("@"):
			v = OmgLoc.t(v.substr(1), e.args) if Omg.loc.has(v.substr(1)) else ""
		elif v is int:
			v = v * BLOAT[clampi(level, 0, 3)]
		out[a] = v
	# Was sich nur im Zusammenhang sagen lässt, formuliert das Modul, das `by` nennt.
	var by: String = rules[e.kind].get("by", "")
	if by != "":
		out.merge(Omg.mod(by).tell(e.args), true)
	out.count = e.count
	return out


## Einträge für das Buch, neueste zuerst. `pet` 0 zeigt die Welt, sonst den Lebenslauf einer Kreatur.
func book(pet := 0, sagas := false) -> Array:
	var out: Array = list.filter(func(e: Dictionary) -> bool:
		if pet > 0:
			return e.pet == pet
		return not rules[e.kind].get("private", false) and (not sagas or e.told > 0))
	out.reverse()
	return out


## Zeilen für die Infokarte eines Denkmals.
func about(building: int) -> Array[String]:
	for e: Dictionary in list:
		if e.mark == building and building > 0:
			var out: Array[String] = [title(e), told(e) if e.told > 0 else truth(e)]
			return out
	return []


# ---------------------------------------------------------------- Sagen, Denkmäler und Feste

func sim_tick(_dt: float) -> void:
	if Omg.tick % 50 != 21 or _town.towns.is_empty():
		return
	for n in parties.keys():
		if Omg.tick >= parties[n]:
			_town.people.remove_site(PLACE + int(n))
			parties.erase(n)
	var day := today()
	for e: Dictionary in list:
		if e.told == 0:
			if e.weight >= LEGEND and day > e.day:
				_saga(e)
		elif e.mark == 0 and e.wait <= day and _calm(e.town, day):
			mark(e.n)
		elif e.mark > 0 and not _build.list.has(e.mark):
			e.mark = 0
			e.wait = day + 1
	if float(_sky.hour) >= 15.0 and Omg.rule("holidays", true):
		for t in _town.towns:
			if t.god == 0:
				_honour(t, day)


## Aus einem Ereignis wird eine Geschichte.
func _saga(e: Dictionary) -> void:
	e.told = 1
	Omg.events.send("saga", {"id": e.n, "kind": e.kind, "pos": e.pos})
	changed.emit()


## Ein Dorf setzt höchstens ein Denkmal im Jahr, und nie zwei zugleich. Nur der Gott darf drängeln.
func _calm(town: int, day: int) -> bool:
	return list.all(func(o: Dictionary) -> bool: return o.town != town or o.mark == 0 or day - int(o.get("raised", 0)) >= year_length())


## Reden viele über eine Tat, wird auch ein kleineres Ereignis zur Sage.
func _on_legend(ev: Dictionary) -> void:
	for i in range(list.size() - 1, -1, -1):
		var e: Dictionary = list[i]
		var r: Dictionary = rules[e.kind]
		if e.told > 0 or r.get("on", "") != "deed":
			continue
		var kinds: Variant = r["if"].kind
		for k: String in kinds if kinds is Array else [kinds]:
			if int(_town.DEEDS.get(k, 0)) == int(ev.kind):
				e.weight = maxi(e.weight, LEGEND)
				_saga(e)
				return


## Lässt ein Dorf das Denkmal zu einer Sage bauen. `wish`: Der Gott hat es selbst verlangt.
func mark(n: int, wish := false) -> bool:
	var e := entry(n)
	var works := Omg.mod("works")
	if e.is_empty() or works == null or e.mark > 0 or e.told == 0 or not wish and not Omg.rule("self_build", true):
		return false
	var t: Dictionary = _town.town(e.town)
	var kind: String = STONES.get(rules[e.kind].get("theme", ""), "")
	e.wait = today() + 1
	if t.is_empty() or t.god != 0 or kind == "" or list.filter(func(o: Dictionary) -> bool: return o.town == e.town and o.mark > 0).size() >= MARKS:
		return false
	var need: float = works.info[kind].work * 0.5
	if _town.people.stock(t.id)[2] < need:
		return false
	var id: int = works.place(kind, t, false)
	if id <= 0:
		return false
	_town.people.add_stock(t.id, 2, -need)
	e.mark = id
	e.raised = today()
	Omg.events.send("notice", {"key": "chronicle.mark", "args": {"town": t.name, "title": title(e)}, "tone": ""})
	changed.emit()
	return true


## Warum gerade kein Denkmal entstehen kann, sonst leer.
func hindrance(e: Dictionary) -> String:
	var kind: String = STONES.get(rules[e.kind].get("theme", ""), "")
	if e.told == 0 or kind == "" or e.mark > 0:
		return "none"
	if list.filter(func(o: Dictionary) -> bool: return o.town == e.town and o.mark > 0).size() >= MARKS:
		return "chronicle.mark.full"
	if _town.town(e.town).get("god", -1) != 0:
		return "none"
	return "chronicle.mark.poor" if _town.people.stock(e.town)[2] < Omg.mod("works").info[kind].work * 0.5 else ""


## Festtage eines Dorfs, die wichtigsten zuerst.
func holidays(town: int) -> Array:
	var out: Array = list.filter(func(e: Dictionary) -> bool: return e.town == town and e.told > 0 and not rules[e.kind].get("private", false))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.weight * 10 + a.fest > b.weight * 10 + b.fest if a.weight * 10 + a.fest != b.weight * 10 + b.fest else a.n < b.n)
	return out.slice(0, DAYS)


func _honour(t: Dictionary, day: int) -> void:
	for e: Dictionary in holidays(t.id):
		if day > e.day and (day - e.day) % year_length() == 0 and e.get("last", 0) != day:
			var busy := parties.keys().any(func(n: int) -> bool: return entry(n).get("town", -1) == t.id)
			if not busy:
				celebrate(e)
			return


## Jahrestag: Das Dorf trifft sich am Denkmal oder auf dem Platz, isst, erzählt und übertreibt.
func celebrate(e: Dictionary) -> void:
	var t: Dictionary = _town.town(e.town)
	var at: Vector3 = _build.list[e.mark].at * Vector3(0, 0, 3.0) if _build.list.has(e.mark) else t.center
	var folk: float = _town.people.summary(t.id)[0]
	var rich: bool = _town.people.stock(t.id)[0] > folk * 1.5
	if rich and e.tone >= 0:
		_town.people.add_stock(t.id, 0, -folk * 0.4)
	e.last = today()
	e.fest += 1
	e.told = mini(e.told + 1, 3)
	parties[e.n] = Omg.tick + PARTY
	_town.people.set_site(PLACE + e.n, _square, at.x, at.z, 9.0, clampi(int(folk * 0.5), 6, 60), 1.0, t.id)
	var works := Omg.mod("works")
	if works != null and e.tone >= 0:
		works.cheer[t.id] = [Omg.tick + PARTY * 2, 0.20 if rich else 0.10]
	# Frohe Feste machen zufrieden, düstere Gedenktage lehren Ehrfurcht. Beides nährt den Glauben.
	# Es ist keine neue Tat, also kein Ereignis: Sonst schriebe sich das Fest selbst ins Buch.
	_town.people.witness(_town.DEEDS["feast" if e.tone >= 0 else "sacrifice"], at.x, at.z, 90.0, (0.5 if rich else 0.25) if e.tone >= 0 else -0.15, 0.35, 0.3 if e.tone >= 0 else 0.5)
	if Omg.mod("miracles") != null:
		Omg.mod("miracles").add_power(10.0 + 6.0 * mini(e.fest, 5))
	var years: int = (today() - int(e.day)) / year_length()
	Omg.events.send("holiday", {"id": e.n, "town": t.id, "pos": at, "years": years, "tone": e.tone})
	Omg.events.send("notice", {"key": "chronicle.feast.%s" % ("dark" if e.tone < 0 else "rich" if rich else "poor"), "args": {"town": t.name, "day": day_name(e), "years": years}, "tone": "good" if e.tone >= 0 else ""})
	if e.fest == CUSTOM:
		Omg.events.send("notice", {"key": "chronicle.custom", "args": {"town": t.name, "day": day_name(e)}, "tone": "good"})
	if Omg.mod("advisors") != null:
		Omg.mod("advisors").remark("holiday_dark" if e.tone < 0 else "holiday")
	var fx := Omg.mod("fx")
	if fx != null:
		for i in 5:
			fx.burst("magic", at + Vector3(cos(i * 1.26) * 6.0, 6.0 + i, sin(i * 1.26) * 6.0), 2.2, Color.from_hsv(i * 0.19, 0.6, 1.0) if e.tone >= 0 else Color("ff6a2a"))
	changed.emit()


## Hinweis in der Welt, solange gefeiert wird, siehe `alerts`.
func alerts() -> Array:
	var out: Array = []
	for n in parties:
		var e := entry(n)
		if not e.is_empty():
			out.append({"id": "holiday:%d" % n, "pos": _build.list[e.mark].at.origin if _build.list.has(e.mark) else _town.town(e.town).center, "sign": rules[e.kind].sign, "tone": "good" if e.tone >= 0 else "", "level": 1, "text": "chronicle.alert", "args": {"day": day_name(e), "town": _town.town(e.town).get("name", "")}})
	return out


# ---------------------------------------------------------------- Speichern und Werkzeuge

func save_state() -> Dictionary:
	return {"list": list.duplicate(true), "parties": parties.duplicate(), "no": _no}


func load_state(s: Dictionary) -> void:
	list = s.get("list", []).duplicate(true)
	list = list.filter(func(e: Dictionary) -> bool: return rules.has(e.kind) and (not rules[e.kind].has("by") or Omg.mod(rules[e.kind].by) != null and Omg.mod(rules[e.kind].by).known(e.args)))
	parties = s.get("parties", {}).duplicate()
	_no = int(s.get("no", 0))
	changed.emit()


## chronicle [art] trägt ein Beispiel ein, chronicle saga erhebt alles Große, chronicle fest feiert sofort.
func _command(a: Array) -> String:
	if a.is_empty():
		return "\n".join(PackedStringArray(book().map(func(e: Dictionary) -> String: return "%d · %d · %s · %d" % [e.n, e.day, title(e), e.told])))
	var t: Dictionary = _town.towns[0]
	if a[0] == "saga":
		for e: Dictionary in list:
			if e.told == 0 and e.weight >= LEGEND:
				_saga(e)
	elif a[0] == "fest":
		var h := holidays(t.id)
		if h.is_empty():
			return "-"
		celebrate(h[int(a[1]) % h.size() if a.size() > 1 else 0])
	elif rules.has(a[0]):
		var life := Omg.mod("life")
		var pet: int = life.own().id if rules[a[0]].has("pet") and life != null and not life.list.is_empty() else 0
		var some := {"town": t.name, "folk": int(_town.people.summary(t.id)[0]), "n": 7, "rank": "@ascent.rank.2", "what": "@structures.kind.cathedral", "title": "@tales.goat.title", "sign": "@customs.sign.wolfsong.name", "from": t.name, "a": _town.full_name(1), "b": _town.full_name(2), "how": "", "name": life.label(pet) if pet > 0 else ""}
		if rules[a[0]].has("text"):
			some.what = "treasure"
		return str(note(a[0], some, t.center, t.id, pet))
	return "ok"
