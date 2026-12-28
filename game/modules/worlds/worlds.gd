extends OmgModule
## Welten: liest handgemachte Karten von der Platte oder lässt sie aus einem Startwert
## entstehen. Kennt alle Welteinstellungen und die Regeln, die sich im Spiel ändern lassen.
##
## Eine Wahl (`choice`) ist ein Dictionary aus `map` ("genesis" oder "random"), `seed` (Text)
## und beliebigen Schlüsseln aus settings.json. `params()` macht daraus die Weltangaben,
## die im Spielstand landen; Startwert und Einstellungen genügen, um die Welt neu zu bauen.

signal previewed(result: Dictionary)

const KINDS := ["oak", "birch", "pine", "gold", "blossom", "dead", "snowpine", "palm", "bush", "berry", "fern", "herb", "flax", "reed", "mushroom", "log", "stump", "rock_s", "rock_m", "rock_l"]
const SPOTS := ["village", "temple", "quarry", "harbour", "fields", "clearing", "ruin", "nest", "crater", "hamlet", "outpost", "hideout"]
## Reihenfolge der Einstellungen im Generator, siehe `Set` in native/worldgen.cpp
const ORDER := ["points", "shape", "land", "relief", "volcano", "river", "climate", "forest", "rich", "towns", "apart"]
const CODE := "OMG1-"

var info: Dictionary = {}
var presets: Dictionary = {}
var _last: Dictionary = {}              ## zuletzt erzeugte Welt: {key, map}
var _thread: Thread
var _next: Dictionary = {}              ## wartender Vorschauwunsch


func setup() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://modules/worlds/settings.json"))
	presets = JSON.parse_string(FileAccess.get_file_as_string("res://modules/worlds/presets.json"))
	Omg.rights.define("rules", ["admin"])
	Omg.events.define("rule_changed", {"key": TYPE_STRING})
	Omg.actions.define("rule", func(e: Dictionary, _who: int) -> bool: return set_rule(e.key, e.value), {"right": "rules", "rate": 5.0, "check": func(e: Dictionary, _who: int) -> bool:
		return e.get("key") is String and info.has(e.key) and info[e.key].has("rule") and (e.get("value") is float or e.get("value") is bool or e.get("value") is int)})
	Omg.tools.add_command("rule", "worlds.command.rule", func(a: Array) -> String:
		if a.size() > 1 and info.has(a[0]) and info[a[0]].has("rule"):
			Omg.actions.request("rule", {"key": str(a[0]), "value": str(a[1]) in ["true", "an", "1", "1.0", "on"] if info[a[0]].std is bool else float(a[1])})
		return ", ".join(info.keys().filter(func(k: String) -> bool: return info[k].has("rule")).map(func(k: String) -> String: return "%s=%s" % [k, Omg.rule(k, info[k].std)])))


func _exit_tree() -> void:
	if _thread != null:
		_thread.wait_to_finish()


# ---------------------------------------------------------------- Einstellungen

func defaults() -> Dictionary:
	var out := {"map": "random", "seed": ""}
	for k in info:
		var v: Variant = info[k].std
		out[k] = int(v) if v is float and (info[k].has("of") or info[k].get("step", 0.0) >= 1.0) else v
	return out


## Berichtigt fremde Angaben: Unbekanntes fällt weg, Werte bleiben in ihren Grenzen.
func clean(choice: Dictionary) -> Dictionary:
	var out := defaults()
	out.map = "genesis" if str(choice.get("map", "random")) == "genesis" else "random"
	out.seed = str(choice.get("seed", "")).strip_edges().left(40)
	for k in info:
		var v: Variant = choice.get(k, info[k].std)
		var s: Dictionary = info[k]
		if s.std is bool:
			out[k] = bool(v) if v is bool or v is int or v is float else s.std
		elif not (v is int or v is float) or not is_finite(float(v)):
			continue
		elif s.has("of"):
			if s.of[0] is String:
				out[k] = clampi(int(v), 0, s.of.size() - 1)
			else:
				var best: int = int(s.of[0])
				for o in s.of:
					if absf(float(o) - float(v)) < absf(best - float(v)):
						best = int(o)
				out[k] = best
		else:
			var x := clampf(snappedf(float(v), float(s.get("step", 0.01))), s.from, s.to)
			out[k] = int(x) if s.get("step", 0.0) >= 1.0 else x
	return out


## Startwert aus Zahl oder Text; leer würfelt.
func seed_of(text: String) -> int:
	text = text.strip_edges()
	if text == "":
		return randi() & 0x7FFFFFFF
	return text.to_int() if text.is_valid_int() else text.to_lower().hash()


## Weltangaben für `Omg.begin_world`.
func params(choice: Dictionary, more: Dictionary = {}) -> Dictionary:
	var c := clean(choice)
	var out := {"id": c.map, "seed": seed_of(c.seed), "people": int(c.people), "stock": float(c.stock), "power": float(c.power), "creature": c.creature, "story": c.story, "awaken": c.awaken, "year": int(c.year), "folk": str(info.folk.of[c.folk]), "rules": {}}
	if c.map == "random":
		out.gen = {"v": int(ClassDB.instantiate("OmgWorldgen").version()), "seed": out.seed}
		for k in ORDER:
			out.gen[k] = float(c[k])
	for k in info:
		if info[k].has("rule") and c[k] != info[k].std:
			out.rules[k] = c[k]
	out.merge(more, true)
	return out


## Teilbarer Text: nur, was von der Vorgabe abweicht.
func to_code(choice: Dictionary) -> String:
	var c := clean(choice)
	var std := defaults()
	var out := {"v": 1}
	for k in c:
		if c[k] != std[k]:
			out[k] = c[k]
	return CODE + Marshalls.raw_to_base64(JSON.stringify(out).to_utf8_buffer()).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


## Liest einen geteilten Text; leer, wenn er nicht passt.
func from_code(code: String) -> Dictionary:
	code = code.strip_edges()
	if RegEx.create_from_string("^OMG1-[A-Za-z0-9_-]{4,3000}$").search(code) == null:
		return {}
	var raw := code.trim_prefix(CODE).replace("-", "+").replace("_", "/")
	while raw.length() % 4:
		raw += "="
	var got: Variant = JSON.parse_string(Marshalls.base64_to_raw(raw).get_string_from_utf8())
	return clean(got) if got is Dictionary and int(got.get("v", 0)) == 1 else {}


# ---------------------------------------------------------------- Regeln im laufenden Spiel

func set_rule(key: String, value: Variant) -> bool:
	var s: Dictionary = info[key]
	if not Omg.world.has("rules"):
		Omg.world.rules = {}
	Omg.world.rules[key] = bool(value) if s.std is bool else (clampi(int(value), 0, s.of.size() - 1) if s.has("of") else clampf(float(value), s.from, s.to))
	Omg.events.send("rule_changed", {"key": key})
	return true


# ---------------------------------------------------------------- Karten

## Karte zu den Weltangaben: {info, height, splat, cover, plants}.
func map(p: Dictionary) -> Dictionary:
	return _build(p.gen) if p.has("gen") else _read(str(p.get("map", "genesis")))


func _read(id: String) -> Dictionary:
	var dir := "res://worlds/%s" % id
	var about: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/map.json"))
	var n := int(about.n)
	var raw := func(what: String, size: int) -> PackedByteArray: return FileAccess.get_file_as_bytes("%s/%s.bin" % [dir, what]).decompress(size, FileAccess.COMPRESSION_DEFLATE)
	return {"info": about, "height": raw.call("height", n * n * 4).to_float32_array(), "splat": raw.call("splat", n * n * 4), "cover": raw.call("cover", n * n * 4), "plants": raw.call("plants", int(about.plants) * 20).to_float32_array()}


func _build(gen: Dictionary) -> Dictionary:
	var key := var_to_str(gen)
	if _thread != null and _thread.is_alive():
		_thread.wait_to_finish()
		_thread = null
	if _last.get("key", "") != key:
		_last = {"key": key, "map": _make(gen)}
	return _last.map.duplicate()


## Rechnet eine Welt aus. Läuft auch abseits des Hauptfadens.
func _make(gen: Dictionary) -> Dictionary:
	var g: Object = ClassDB.instantiate("OmgWorldgen")
	if int(gen.v) > int(g.version()):
		push_warning("Welt stammt von Generatorfassung %d, vorhanden ist %d." % [int(gen.v), int(g.version())])
	# Ältere Spielstände bekommen ihre Landschaft von damals zurück.
	g.set_version(int(gen.v))
	var set_ := PackedFloat32Array()
	for k in ORDER:
		set_.append(float(gen[k]))
	var tries: int = g.build(int(gen.seed), set_)
	var about := {"id": "random", "n": int(g.points()), "cell": 1.5, "kinds": KINDS, "places": {}, "river": [], "lake": Array(g.lake()), "paths": [], "bridge": Array(g.bridge()), "snow": g.snow(), "tries": tries, "report": Array(g.report())}
	var r: PackedFloat32Array = g.river()
	for i in range(0, r.size(), 4):
		about.river.append([r[i], r[i + 1], r[i + 2], r[i + 3]])
	var s: PackedFloat32Array = g.places()
	for i in range(0, s.size(), 5):
		about.places[SPOTS[int(s[i])]] = [s[i + 1], s[i + 2], s[i + 3], s[i + 4]]
	for k in int(g.path_count()):
		var line: PackedFloat32Array = g.path(k)
		var out: Array = []
		for i in range(0, line.size(), 6):
			out.append([line[i], line[i + 1]])
		about.paths.append(out)
	about.towns = _towns(about.places, int(gen.towns), int(gen.seed))
	var plants: PackedFloat32Array = g.plants()
	about.plants = plants.size() / 5
	return {"info": about, "height": g.heights(), "splat": g.splat(), "cover": g.cover(), "plants": plants, "picture": g.picture(384)}


## Dörfer der Welt: das eigene, neutrale Nachbarn und das Dorf des Rivalen.
func _towns(places: Dictionary, want: int, seed_: int) -> Array:
	var rng := OmgRng.new(seed_ + 501)
	var names: Array = JSON.parse_string(FileAccess.get_file_as_string("res://modules/worlds/names.json"))
	var out: Array = []
	var looks := [["timber", "wood"], ["wood", "wood"], ["stone", "timber"], ["wood", "timber"], ["timber", "stone"], ["stone", "stone"]]
	for i in SPOTS.size():
		var spot: String = ["village", "clearing", "ruin", "hamlet", "outpost", "hideout"][i] if i < 6 else ""
		if i >= want or not places.has(spot):
			break
		var name_: String = names.pop_at(rng.below(names.size()))
		if i == 0:
			out.append({"id": 0, "name": name_, "place": spot, "temple": "temple", "fields": "fields", "style": looks[0][0], "rough": looks[0][1], "god": 0, "rings": 6, "greens": 6, "wells": 3, "works": ["hall", "den", "market", "tavern", "bakery", "mill", "sawmill", "smithy", "healer", "school", "weaver", "lodge"]})
		else:
			# Bei nur zwei Dörfern gehört das zweite dem Rivalen, sonst fehlte der Gegenspieler.
			var foe := i == 2 or want == 2
			out.append({"id": 2 if foe else i, "name": name_, "place": spot, "people": rng.below(24) + (48 if foe else 30), "style": looks[i][0], "rough": looks[i][1], "god": 1 if foe else -1, "rings": 4, "greens": 2, "wells": 1, "works": ["mason", "smithy", "watchtower", "altar"] if foe else [["sawmill", "tavern", "bakery", "lodge"], ["bakery", "weaver", "healer"], ["mill", "tavern", "mason"]][i % 3]})
	return out


# ---------------------------------------------------------------- Vorschau

## Rechnet im Hintergrund; das Ergebnis kommt über `previewed`: {seed, picture, report, tries, places, size}.
func preview(choice: Dictionary, seed_: int) -> void:
	var c := clean(choice)
	c.seed = str(seed_)
	_next = params(c).gen
	_work()


func busy() -> bool:
	return _thread != null


func _work() -> void:
	if _thread != null or _next.is_empty():
		return
	var gen := _next
	_next = {}
	_thread = Thread.new()
	_thread.start(func() -> void:
		var m := _make(gen) if _last.get("key", "") != var_to_str(gen) else _last.map as Dictionary
		_ready_.call_deferred(gen, m))


func _ready_(gen: Dictionary, m: Dictionary) -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	_last = {"key": var_to_str(gen), "map": m}
	if _next.is_empty():
		previewed.emit({"seed": gen.seed, "picture": Image.create_from_data(384, 384, false, Image.FORMAT_RGB8, m.picture), "report": m.info.report, "tries": m.info.tries, "places": m.info.places, "half": (m.info.n - 1) * m.info.cell * 0.5, "towns": m.info.towns})
	_work()
