class_name OmgBlocks
extends RefCounted
## Bausteine der Wunder. Ein Wunder ist eine Liste solcher Bausteine mit Werten; neue Wunder
## brauchen darum keinen Code. Module melden eigene Bausteine über `define` an.
## Hier steht auch, was ein eigenes Wunder darf, was es kostet und wie man es weitergibt.

const CODE := "OMGW1-"
const MOST := 4                         ## Bausteine je eigenem Wunder
const RADIUS := [4.0, 40.0, 14.0, 1.0]
const SIGNS := ["star", "sun", "moon", "leaf", "heal", "food", "forest", "rain", "lightning", "fireball", "paw", "mood", "people", "build", "guard", "stone"]
const TINTS := ["#ffd873", "#9dff9a", "#8fd0ff", "#c2abff", "#ff9ad0", "#ff8a3c", "#ff5a4d", "#f2f4ff"]
const PLANTS := {
	"wood": [["oak", "birch", "blossom", "pine"], 0.45], "berry": [["berry"], 0.7],
	"blossom": [["blossom"], 0.6], "jungle": [["oak", "berry", "birch", "blossom"], 0.8],
}
const RES := ["food", "wood", "stone"]

var specs: Dictionary = {}              ## Name -> {args, price, ref, element, deed}
var _fns: Dictionary = {}               ## Name -> Callable(e: Baustein, at, r, force)
var _m: OmgModule


func _init(home: OmgModule) -> void:
	_m = home
	var own: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/miracles/blocks.json"))
	for k in own:
		define(k, own[k], Callable(self, "_" + k))


## `spec`: args {Name: [von, bis, Vorgabe, Schritt] oder [Auswahl, ...]}, price je Einheit des
## ersten Zahlenwerts, ref = Radius, für den der Preis gilt (fehlt er, zählt die Fläche nicht),
## element für Verbindungen, deed = [Tat, Wertung, Stärke, Ehrfurcht].
func define(name: String, spec: Dictionary, fn: Callable) -> void:
	specs[name] = spec
	_fns[name] = fn


func run(effects: Array, at: Vector3, r: float, force := 1.0) -> void:
	for e: Dictionary in effects:
		if _fns.has(e.get("do", "")):
			_fns[e["do"]].call(e, at, r * float(e.get("wide", 1.0)), force)


# ---------------------------------------------------------------- Eigene Wunder

## Bringt fremde oder selbst gebaute Angaben in erlaubte Grenzen; leer, wenn nichts Brauchbares übrig bleibt.
func clean(from: Variant) -> Dictionary:
	if not from is Dictionary or not from.get("effects") is Array:
		return {}
	var out := {"name": _word(from.get("name", "")), "sign": from.get("sign"), "tint": from.get("tint"), "radius": _number(from.get("radius"), RADIUS), "effects": []}
	if not out.sign in SIGNS:
		out.sign = SIGNS[0]
	if not out.tint is String or not Color.html_is_valid(out.tint):
		out.tint = TINTS[0]
	for e in from.effects.slice(0, MOST):
		if not e is Dictionary or not e.get("do") is String or not specs.has(e["do"]):
			continue
		var b := {"do": e["do"]}
		var args: Dictionary = specs[e["do"]].args
		for a in args:
			b[a] = _number(e.get(a), args[a]) if not args[a][0] is String else (e.get(a) if e.get(a) in args[a] else args[a][0])
		out.effects.append(b)
	return {} if out.effects.is_empty() else out


func _number(v: Variant, span: Array) -> float:
	var f: float = float(v) if (v is float or v is int) and is_finite(float(v)) else float(span[2])
	return snappedf(clampf(f, span[0], span[1]), span[3])


func _word(v: Variant) -> String:
	var s := ""
	for c in str(v).left(60) if v is String else "":
		if c.unicode_at(0) >= 32 and not c in "{}[]|\\":
			s += c
	return s.strip_edges().left(22)


## Grundgerüst eines Bausteins mit seinen Vorgaben.
func fresh(name: String) -> Dictionary:
	var out := {"do": name}
	for a in specs[name].args:
		var s: Array = specs[name].args[a]
		out[a] = s[0] if s[0] is String else float(s[2])
	return out


## Preis eines Bausteins: erster Zahlenwert mal Stückpreis, bei Flächenwirkung mal Reichweite.
func share(e: Dictionary, radius: float) -> float:
	var spec: Dictionary = specs[e["do"]]
	var n := 1.0
	for a in spec.args:
		if not spec.args[a][0] is String:
			n = float(e.get(a, spec.args[a][2]))
			break
	return float(spec.price) * n * (clampf(radius / float(spec.ref), 0.4, 6.0) if spec.has("ref") else 1.0)


func price(def: Dictionary) -> int:
	var sum := 2.0
	for e in def.effects:
		sum += share(e, def.radius)
	return maxi(roundi(sum), 10)


## Der teuerste Baustein prägt das Wunder: Er bestimmt Element und Ruf.
func lead(def: Dictionary) -> Dictionary:
	var best := {}
	var high := -1.0
	for e in def.effects:
		var c := share(e, def.radius)
		if c > high:
			high = c
			best = specs[e["do"]]
	return best


## Vollständiger Eintrag für `miracles.info`.
func entry(def: Dictionary) -> Dictionary:
	var l := lead(def)
	return def.merged({"cost": price(def), "deed": l.deed, "element": l.element, "own": true})


## Kurzer Text zum Weitergeben.
func to_code(def: Dictionary) -> String:
	var raw := Marshalls.raw_to_base64(JSON.stringify(clean(def)).uri_encode().to_ascii_buffer())
	return CODE + raw.replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


func from_code(code: String) -> Dictionary:
	code = code.strip_edges()
	if RegEx.create_from_string("^" + CODE + "[A-Za-z0-9_-]{4,1500}$").search(code) == null:
		return {}
	var raw := code.trim_prefix(CODE).replace("-", "+").replace("_", "/")
	while raw.length() % 4:
		raw += "="
	var json := JSON.new()
	return clean(json.data) if json.parse(Marshalls.base64_to_raw(raw).get_string_from_ascii().uri_decode()) == OK else {}


## Ein Baustein als lesbarer Text: "Regen, 18 s".
func tell(e: Dictionary) -> String:
	var out := Omg.loc.text("miracles.block." + e["do"])
	var args: Dictionary = specs[e["do"]].args
	for a in args:
		out += " · " + show(e["do"], a, e.get(a))
	return out


func show(name: String, arg: String, v: Variant) -> String:
	var span: Array = specs[name].args[arg]
	if span[0] is String:
		return Omg.loc.text("miracles.pick." + str(v))
	if arg == "seconds":
		return "%d s" % int(v)
	return "%d %%" % roundi(float(v) / float(span[1]) * 100.0) if arg == "power" else str(int(v))


# ---------------------------------------------------------------- Wirkungen

func _heal(e: Dictionary, at: Vector3, r: float, force: float) -> void:
	var town := Omg.mod("settlement")
	if town != null:
		town.people.heal(at.x, at.z, r, e.power * force)
	if Omg.mod("life") != null:
		for c in Omg.mod("life").list.values():
			if c.pos.distance_to(at) < r:
				c.health = minf(c.health + e.power * 1.25 * force, 1.0)
				Omg.mod("life").kin.soothe(c, 0.5 * e.power * force)


func _bless(e: Dictionary, at: Vector3, r: float, _f: float) -> void:
	if Omg.mod("flora") != null:
		Omg.mod("flora").bless(at, r, e.power)


func _rain(e: Dictionary, at: Vector3, r: float, force: float) -> void:
	_m.clouds.append([at, r, e.seconds * force])
	_douse(e, at, r, force)


func _douse(_e: Dictionary, at: Vector3, r: float, _f: float) -> void:
	Omg.mod("flora").douse(at, r)
	Omg.mod("structures").douse(at, r)


func _plant(e: Dictionary, at: Vector3, r: float, _f: float) -> void:
	var ground := Omg.mod("terrain")
	var flora := Omg.mod("flora")
	var build := Omg.mod("structures")
	if flora == null:
		return
	var town := Omg.mod("settlement")
	var kinds: Array = PLANTS[e.what][0]
	var n := int(e.n)
	for i in n:
		var a := i * 2.4 + fmod(absf(at.x * 7.31 + at.z * 3.17), TAU)
		var d := r * sqrt((i + 0.5) / n)
		var p := ground.on(at.x + cos(a) * d, at.z + sin(a) * d) as Vector3
		if not ground.is_wet(p.x, p.z) and build.near(p, 1.0).is_empty() and not (town != null and town.way_under(p, 1.6)):
			flora.plant(kinds[i % kinds.size()], p, 0.85 + fmod(i * 0.37, 0.4) + (0.2 if e.what == "jungle" else 0.0), PLANTS[e.what][1], a)


func _stock(e: Dictionary, at: Vector3, _r: float, _f: float) -> void:
	var town := Omg.mod("settlement")
	var t: Dictionary = town.town_at(at, e.get("reach", 1e9)) if town != null else {}
	if not t.is_empty():
		town.people.add_stock(t.id, RES.find(e.what), float(e.n))


## Baut auf, was in Trümmern liegt, und treibt Baustellen voran.
func _mend(e: Dictionary, at: Vector3, r: float, force: float) -> void:
	var town := Omg.mod("settlement")
	_douse(e, at, r, force)
	for id in Omg.mod("structures").near(at, r):
		if town != null and town._projects.has(id):
			town.help_build(id, town._projects[id] * e.power * force)


func _cheer(e: Dictionary, at: Vector3, _r: float, _f: float) -> void:
	var town := Omg.mod("settlement")
	var t: Dictionary = town.town_at(at, 90.0) if town != null else {}
	if not t.is_empty() and Omg.mod("works") != null:
		Omg.mod("works").cheer[t.id] = [Omg.tick + 1800, float(e.power)]


func _belief(e: Dictionary, at: Vector3, _r: float, _f: float) -> void:
	var town := Omg.mod("settlement")
	var t: Dictionary = town.town_at(at, 90.0) if town != null else {}
	if t.is_empty():
		return
	town.people.sway(t.id, e.power, e.power * 0.5)
	if t.id > 0 and Omg.mod("faith") != null:
		Omg.mod("faith").push(t.id, 0, e.power)


func _calm(e: Dictionary, at: Vector3, r: float, _f: float) -> void:
	if Omg.mod("life") != null:
		for c in Omg.mod("life").list.values():
			if c.pos.distance_to(at) < r:
				for k in ["fear", "anger", "stress"]:
					c.mind.feel(k, -e.power)
	if Omg.mod("settlement") != null:
		Omg.mod("settlement").people.heal(at.x, at.z, r, e.power * 0.1)


func _warm(e: Dictionary, at: Vector3, r: float, _f: float) -> void:
	for t in Omg.mod("things").list:
		if is_instance_valid(t) and t.kind == "egg" and t.spot.distance_to(at) < r:
			t.data.warm = float(t.data.warm) + e.power


func _grove(e: Dictionary, at: Vector3, r: float, _f: float) -> void:
	_m.groves.append([at, r, Omg.tick + int(e.seconds * Omg.SIM_HZ)])


func _strike(e: Dictionary, at: Vector3, r: float, force: float) -> void:
	var wet := 1.0
	for c in _m.clouds:
		if c[0].distance_to(at) < c[1]:
			wet = 1.7
	_m.strike(at, e.power * wet * force, r * wet)
	if Omg.mod("sky") != null:
		Omg.mod("sky").flash()
	_m.bolt(at)
	if Omg.mod("fx") != null:
		Omg.mod("fx").play("thunder", at, 1.0, 8.0)


func _ignite(e: Dictionary, at: Vector3, r: float, _f: float) -> void:
	for i in 9:
		var p := at + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * r * sqrt((i + 0.5) / 9.0)
		for id in Omg.mod("structures").near(p, 3.0):
			Omg.mod("structures").ignite(id, e.power)
		for id in Omg.mod("flora").around(p, 5.0, "wood"):
			Omg.mod("flora").ignite(id)
		if Omg.mod("fx") != null:
			Omg.mod("fx").burst("spark", Omg.mod("terrain").on(p.x, p.z) + Vector3.UP * 2.0, 2.0)


func _blast(e: Dictionary, at: Vector3, r: float, _f: float) -> void:
	Omg.mod("things").blast(at, r, e.power)
	if Omg.mod("settlement") != null:
		Omg.mod("settlement").people.impact(at.x, at.z, r * 0.4, 0.3)
	if Omg.mod("camera") != null:
		Omg.mod("camera").shake(0.4)


func _storm(e: Dictionary, at: Vector3, r: float, _f: float) -> void:
	_m.storms.append([at, r, int(e.n), Omg.tick + 12])
