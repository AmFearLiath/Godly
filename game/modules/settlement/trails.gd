class_name OmgTrails
extends RefCounted
## Trampelpfade: Wo die Leute immer wieder gehen, wird das Gras niedergetreten, dann ein Erdweg und
## schließlich eine gepflasterte Straße. Die Bewohnersimulation zählt die Schritte und zieht solche Spuren
## bei der Wegsuche vor; hier wird die Stufe in den Boden gemalt. Was niemand mehr geht, wächst zu.

const PACE := 300                        ## Takte zwischen zwei Blicken auf den Boden
const FADE := 1200                       ## so oft verblasst alles ein wenig
const ROAD := [0.0, 0.36, 0.50, 0.92]    ## Weganteil des Bodens je Stufe
const GRASS := [1.0, 0.45, 0.08, 0.0]    ## was vom Gras bleibt

var _town: OmgModule
var _ground: OmgModule
var _build: OmgModule
var _flora: OmgModule
var under: Dictionary = {}               ## Punkt -> [Stufe, Weganteil vorher, Gras vorher] in 0..255


func _init(town: OmgModule) -> void:
	_town = town
	_ground = Omg.mod("terrain")
	_build = Omg.mod("structures")
	_flora = Omg.mod("flora")


func tick() -> void:
	if Omg.tick % PACE != 120:
		return
	var news: PackedInt32Array = _town.people.traces(int(Omg.tick % FADE == 120))
	for i in range(0, news.size(), 2):
		_step(news[i], news[i + 1])


## Stufe der Spur an einem Ort, 0 bis 3.
func level(at: Vector3) -> int:
	var c: Vector2i = _ground._index(at.x, at.z)
	return under.get(c.y * int(_ground.n) + c.x, [0])[0]


func spot(k: int) -> Vector3:
	var n: int = _ground.n
	return _ground.on(k % n * _ground.cell - _ground.half, k / n * _ground.cell - _ground.half)


func _step(k: int, to: int) -> void:
	var at := spot(k)
	var now: Array = _ground.soil(k)
	var road: Color = now[0]
	var grass: Color = now[1]
	if not under.has(k):
		if to == 0 or _ground.is_wet(at.x, at.z) or grass.b > 0.1 or not _build.near(at, -1.4).is_empty():
			return
		under[k] = [0, roundi(road.g * 255.0), roundi(grass.r * 255.0)]
	var was: Array = under[k]
	# Wurde hier inzwischen gebaut oder geackert, gilt das Neue.
	var mine: bool = absf(road.g - maxf(was[1] / 255.0, ROAD[was[0]])) < 0.02 and grass.b < 0.1
	if mine:
		road.g = maxf(was[1] / 255.0, ROAD[to])
		grass.r = was[2] / 255.0 * GRASS[to]
		_ground.put({}, {k: [road, grass]})
	if to == 0 or not mine:
		under.erase(k)
		return
	was[0] = to
	if to >= 2:
		_clear(at, to)
	if to == 3 and was[1] < 90:
		_tell(at)


## Auf einem Weg steht nichts: erst weichen Blumen und Geröll, auf der Straße auch Bäume am Rand.
func _clear(at: Vector3, to: int) -> void:
	for id: int in _flora.around(at, 1.2):
		var f: Dictionary = _flora.props(id)
		var far := Vector2(_flora.pos[id].x - at.x, _flora.pos[id].z - at.z).length()
		if not f.has("wood") or far < 0.9:
			_flora.take(id)
	if to == 3:
		_town._clear_way(Vector2(at.x, at.z), 0.4)


## Die erste Straße, die sich ein Dorf selbst getreten hat, ist eine Meldung wert.
func _tell(at: Vector3) -> void:
	var best: Dictionary = {}
	for t in _town.towns:
		if t.center.distance_to(at) < 130.0 and (best.is_empty() or t.center.distance_to(at) < best.center.distance_to(at)):
			best = t
	if best.is_empty() or best.has("trod") or best.god != 0:
		return
	best["trod"] = true
	Omg.events.send("notice", {"key": "settlement.trail", "args": {"town": best.name}, "tone": "good"})


func save() -> Dictionary:
	var at := PackedInt32Array()
	var was := PackedByteArray()
	for k: int in under:
		at.append(k)
		was.append_array([under[k][0], under[k][1], under[k][2]])
	var raw: PackedByteArray = _town.people.keep_traces()
	return {"wear": raw.compress(FileAccess.COMPRESSION_ZSTD), "size": raw.size(), "at": at, "was": was}


func load_(s: Dictionary) -> void:
	under.clear()
	var raw := PackedByteArray()
	if int(s.get("size", 0)) > 0:
		raw = (s.wear as PackedByteArray).decompress(int(s.size), FileAccess.COMPRESSION_ZSTD)
	_town.people.take_traces(raw)
	for i in s.get("at", PackedInt32Array()).size():
		under[s.at[i]] = [s.was[i * 3], s.was[i * 3 + 1], s.was[i * 3 + 2]]
