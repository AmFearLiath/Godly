class_name OmgFields
extends RefCounted
## Zustand der Felder. Jeder Eintrag in `settlement.fields` trägt
##   kind  "wheat", "cabbage" oder "pumpkin"
##   ripe  0 frisch gepflügt … 1 reif
##   cut   0 … 1, wie weit ein reifes Feld schon abgeerntet ist
## Solange die Frucht wächst, werfen die Beete wenig ab, zur Ernte viel. Über einen ganzen
## Umlauf gerechnet bleibt der Ertrag gleich, erst Pflege, Regen und Wunder machen das Dorf satter.

const KINDS := ["wheat", "cabbage", "pumpkin"]
const GROW := 620.0                     ## Sekunden bis zur Reife bei gutem Wetter und voller Pflege
const REAP := 0.0035                    ## Anteil der Ernte je Person und Sekunde
const LEAN := 0.8                       ## Ertrag, solange die Frucht wächst
const RICH := 1.9                       ## und während der Ernte

var list: Array[Dictionary]
var _people: Object


func _init(fields: Array[Dictionary], people: Object) -> void:
	list = fields
	_people = people


## Angaben für ein neues Feld oder eines aus einem alten Spielstand.
func fit(f: Dictionary) -> void:
	if not f.has("kind"):
		f.kind = KINDS[int(f.site) % KINDS.size()]
		f.ripe = fmod(int(f.site) * 0.37, 1.0)
		f.cut = 0.0
	_yield(f)


## Einmal je Sekunde.
func tick(sky: Object) -> void:
	var sun: float = sky.along(sky.GROWTH) if sky != null else 1.0
	if sky != null and sky.weather in ["rain", "storm"]:
		sun *= 1.3
	for f in list:
		var hands: int = mini(_people.site_use(f.site), 6)
		if f.ripe < 1.0:
			_grow(f, sun / GROW * (0.6 + 0.1 * hands))
		else:
			_reap(f, REAP * hands + 0.0002)


## Pflege, Regen oder ein Wunder lässt wachsen, was in diesem Umkreis steht. Negativ frisst es weg.
func tend(at: Vector3, r: float, amount: float) -> int:
	var n := 0
	for f in list:
		if Vector2(f.at.x - at.x, f.at.z - at.z).length() < r + 8.0:
			_grow(f, amount)
			n += 1
	return n


## Feuer und Blitz vernichten die Frucht.
func burn(at: Vector3, r: float) -> int:
	var n := 0
	for f in list:
		if Vector2(f.at.x - at.x, f.at.z - at.z).length() < r + 6.0 and (f.ripe > 0.0 or f.cut > 0.0):
			_clear(f)
			n += 1
	return n


## Feld unter diesem Punkt oder {}.
func under(at: Vector3) -> Dictionary:
	for f in list:
		if absf(f.at.x - at.x) < 10.5 and absf(f.at.z - at.z) < 8.5:
			return f
	return {}


func find(site: int) -> Dictionary:
	for f in list:
		if f.site == site:
			return f
	return {}


func _grow(f: Dictionary, amount: float) -> void:
	if f.ripe >= 1.0:
		# Was Hirsche oder die Kreatur vom reifen Feld fressen, fehlt bei der Ernte.
		_reap(f, maxf(-amount, 0.0))
		return
	f.ripe = clampf(f.ripe + amount, 0.0, 1.0)
	_yield(f)


func _reap(f: Dictionary, amount: float) -> void:
	f.cut += amount
	if f.cut >= 1.0:
		_clear(f)


func _clear(f: Dictionary) -> void:
	f.ripe = 0.0
	f.cut = 0.0
	_yield(f)


func _yield(f: Dictionary) -> void:
	_people.set_work(f.site, RICH if f.ripe >= 1.0 else LEAN)
