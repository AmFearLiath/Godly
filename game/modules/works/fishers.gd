class_name OmgFishers
extends RefCounted
## Fischer am Hafen. Das Skript sucht ihnen Plätze auf dem Steg und am Ufer daneben, der Bewohnerkern
## schickt sie hin, lässt sie angeln und den Fang ins Lager tragen. Fisch gibt es das ganze Jahr, auch
## wenn die Felder ruhen, aber mal beißen sie besser und mal schlechter.
## Alle Angaben ergeben sich aus Gebäude, Boden und Kalender; gespeichert wird hier nichts.

const SITES := 730000                   ## Nummern der Plätze: SITES + Gebäude * 8 + Platz
const JOB := 10
const SHORE := 16                       ## Art des Platzes im Bewohnerkern
const PIER := [[-0.75, 6.0, -1.57], [0.75, 8.0, 1.57], [-0.75, 9.6, -1.57], [0.3, 10.5, 0.0]]   ## seitlich, längs, Blick; vom Fuß des Stegs aus
const BANK := [-6.5, 6.5, -9.5, 9.5]    ## so weit seitlich am Ufer wird gesucht

var _town: OmgModule
var _build: OmgModule
var _ground: OmgModule
var _known: Dictionary = {}             ## Gebäude, die gerade Plätze haben


func _init(town: OmgModule, build: OmgModule, ground: OmgModule) -> void:
	_town = town
	_build = build
	_ground = ground


## Nach dem Laden: Auch ein inzwischen zerstörter Hafen kann noch Plätze im Bewohnerkern haben.
func recall() -> void:
	_known.clear()
	for id in _build.list:
		if _build.list[id].kind == "harbour":
			_known[id] = true


## Einmal je Sekunde; jeder Hafen kommt alle zehn Sekunden dran.
func tick(harbours: Array, beat: int) -> void:
	for id in _known.keys():
		if not id in harbours:
			for k in 8:
				_town.people.remove_site(SITES + id * 8 + k)
			_known.erase(id)
	for id in harbours:
		if (beat + id) % 10 == 0 or not _known.has(id):
			if not _known.has(id):
				# In alten Spielständen war der Hafen ein Feld für Bauern.
				_town.people.remove_site(id)
			_known[id] = true
			_place(id)


## Freie Plätze eines Hafens: [[Ort, Blickrichtung], …], höchstens acht.
func spots(id: int) -> Array:
	var b: Object = _build.list[id]
	var out: Array = []
	for p in b.pieces:
		if p.type == "decor_pier" and p.whole:
			for s in PIER:
				out.append([p.xf * Vector3(s[0], 0, s[1]), p.xf.basis.get_euler().y + s[2]])
	for side: float in BANK:
		# Vom Haus aus zum Wasser: der letzte trockene Fleck vor der Kante.
		var last := Vector3.INF
		for k in 44:
			var at: Vector3 = b.at * Vector3(side, 0, -7.0 + k * 0.6)
			if _ground.is_wet(at.x, at.z):
				if last != Vector3.INF and last.distance_to(at) < 6.0:
					out.append([last, b.at.basis.get_euler().y])
				break
			if _town.people.passable(at.x, at.z) > 0 and not _town.way_under(at, 0.8):
				last = at
	return out


## Wie gut es heute beißt, etwa 0,5 bis 1,4. Bei Regen kommen die Fische nach oben.
func bite(id: int) -> float:
	var sky := Omg.mod("sky")
	if sky == null:
		return 1.0
	var out := 0.95 + 0.25 * sin((sky.day + sky.hour / 24.0) * 2.1 + id * 1.7)
	if sky.weather in ["rain", "storm"]:
		out += 0.2
	return out - 0.25 * sky.along(sky.COLD)


## Zeilen für die Infokarte des Hafens.
func about(id: int) -> Array[String]:
	var out: Array[String] = []
	var n: int = _town.people.jobs(_build.list[id].town)[JOB]
	out.append(OmgLoc.t("works.fish.none") if n == 0 else OmgLoc.t("works.fish.one") if n == 1 else OmgLoc.t("works.fish.many", {"n": n}))
	var b := bite(id)
	out.append(OmgLoc.t("works.fish.good" if b > 1.08 else "works.fish.fair" if b > 0.8 else "works.fish.poor"))
	return out


func _place(id: int) -> void:
	var b: Object = _build.list[id]
	var free := spots(id)
	var gain := bite(id)
	for k in 8:
		var site: int = SITES + id * 8 + k
		if k < free.size():
			_town.people.set_site(site, SHORE, free[k][0].x, free[k][0].z, 0.3, 1, gain, b.town)
			_town.people.face_site(site, free[k][1])
		else:
			_town.people.remove_site(site)
