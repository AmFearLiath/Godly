class_name OmgHunters
extends RefCounted
## Was die Jäger eines Dorfs vorhaben. Zu jeder Jagdhütte gehört eine Gesellschaft, die einmal je
## Sekunde nachdenkt. Laufen, Warten und Tragen erledigt der Bewohnerkern; er kennt nur den
## Jagdplatz, den das Skript in den Wald legt.
##
## Launen: idle (nichts zu tun), snare (Fallen, bringt immer etwas ein), stalk (auf ein Rudel
## pirschen), fetch (Beute heimholen).
## Gesetz des Gottes: Mit Schonung bleiben Kitze, kleine Rudel und der ganze Frühling verschont.

const SITES := 720000                   ## Nummern der Jagdplätze: SITES + Gebäude
const REACH := 175.0                    ## so weit ziehen sie für ein Rudel
const STAND := 15.0                     ## Abstand, aus dem geworfen wird
const CARE := 6                         ## kleinere Rudel bleiben verschont
const LEAST := 10                       ## so viele Hirsche sollen auf der Insel bleiben
const SNARE := 8.0                      ## Nahrung je Gang zu den Fallen; an einem kurzen Tag schafft man ein oder zwei
const DRESSED := 1.4                    ## in der Hütte wird nichts verschwendet
const WRAPS := 5.0                      ## Bewohner, die ein Fell warm hält
const WEAR := 0.94                      ## so viel bleibt davon von Tag zu Tag
const THRUST := 20                      ## Gebärde: mit dem Speer ausholen

var w: OmgModule
var bands: Dictionary = {}              ## Gebäude -> Gesellschaft
var furs: Dictionary = {}               ## Dorf -> Felle in Gebrauch


func _init(home: OmgModule) -> void:
	w = home


func clear() -> void:
	bands = {}
	furs = {}


# ---------------------------------------------------------------- Auskunft

## Jagdhütten in Betrieb.
func lodges() -> Array:
	var works := Omg.mod("works")
	return works.all("hunt") if works != null else []


func lodge_of(town: int) -> int:
	for id in bands:
		if bands[id].town == town:
			return id
	return 0


## Anteil der Bewohner, die im Winter ein Fell haben, 0..1.
func warm(town: int) -> float:
	var n: float = w._town.people.summary(town)[0] if furs.has(town) else 0.0
	return clampf(furs.get(town, 0.0) * WRAPS / n, 0.0, 1.0) if n > 0.0 else 0.0


## Zeilen für die Infokarte einer Jagdhütte.
func about(id: int) -> Array[String]:
	var out: Array[String] = []
	var band: Dictionary = bands.get(id, {})
	if band.is_empty():
		return out
	var n: int = w._town.people.jobs(band.town)[9]
	out.append(OmgLoc.t("wild.lodge.empty") if n == 0 else OmgLoc.t("wild.lodge." + str(band.mood), {"n": n}))
	out.append(OmgLoc.t("wild.lodge.furs", {"n": roundi(warm(band.town) * 100.0)}))
	out.append(OmgLoc.t("wild.lodge.spare" if band.spare else "wild.lodge.all"))
	return out


## Der Gott gibt die Jagd frei oder verlangt Schonung.
func law(id: int, spare: bool) -> void:
	if bands.has(id):
		bands[id].spare = spare
		bands[id].until = 0


## Zerlegt ein erlegtes Tier. In einem Dorf mit Jagdhütte gibt es mehr Fleisch und ein Fell.
func dress(d: Dictionary, town: int) -> float:
	var much: float = w.meat(d)
	if lodge_of(town) == 0:
		return much
	furs[town] = furs.get(town, 0.0) + clampf(w.scale_of(d.beast), 0.3, 1.0)
	# Hat jeder eines, wird der Rest zu Ware.
	var folk: float = w._town.people.summary(town)[0]
	if furs[town] * WRAPS > folk * 1.1 + WRAPS:
		furs[town] -= 1.0
		w._town.people.add_stock(town, 3, 3.0)
	return much * DRESSED


## Einmal am Tag: Felle nutzen sich ab.
func new_day() -> void:
	for t in furs:
		furs[t] *= WEAR


# ---------------------------------------------------------------- Ablauf

func tick() -> void:
	var now := lodges()
	for id in bands.keys():
		if not id in now:
			w._town.people.remove_site(SITES + id)
			bands.erase(id)
	for id in now:
		if not bands.has(id):
			bands[id] = {"id": id, "town": w._build.list[id].town, "mood": "idle", "at": Vector2.ZERO, "aim": 0, "until": 0, "rest": 0, "move": 0, "shot": [], "bag": [], "kills": 0, "spare": true}
		_step(bands[id])


func _light() -> bool:
	var sky := Omg.mod("sky")
	return sky == null or sky.hour > 5.0 and sky.hour < 19.5


func _step(band: Dictionary) -> void:
	if not band.bag.is_empty() and Omg.tick > band.bag[3]:
		band.bag = []
	match band.mood:
		"stalk":
			_stalk(band)
		"fetch":
			_fetch(band)
		_:
			if Omg.tick >= band.until and _light():
				_choose(band)


## Legt den Jagdplatz an oder versetzt ihn. `gain` ist der Ertrag je Gang, 0 auf der Pirsch.
func _post(band: Dictionary, mood: String, at: Vector2, gain := 0.0, r := 3.0) -> void:
	var people: Object = w._town.people
	var id: int = SITES + band.id
	if people.has_site(id) == 1 and band.mood == "stalk" and gain == 0.0:
		people.move_site(id, at.x, at.y)
	else:
		people.remove_site(id)
		people.set_site(id, 15, at.x, at.y, r, 4, gain, band.town)
	band.mood = mood
	band.at = at


func _end(band: Dictionary, pause: int) -> void:
	band.aim = 0
	band.shot = []
	band.rest = maxi(band.rest, Omg.tick + pause)
	if band.mood == "stalk" and _light():
		# Wer schon draußen ist, kommt nicht mit leeren Händen heim: Fallen gleich hier.
		_post(band, "snare", band.at, SNARE, 6.0)
		band.until = Omg.tick + 400
		return
	w._town.people.remove_site(SITES + band.id)
	band.mood = "idle"
	band.until = Omg.tick + 10


func _choose(band: Dictionary) -> void:
	band.until = Omg.tick + 100
	if w._town.people.jobs(band.town)[9] == 0:
		return
	var b: Object = w._build.list[band.id]
	var home := Vector2(b.at.origin.x, b.at.origin.z)
	if not band.bag.is_empty():
		_post(band, "fetch", band.bag[0], 0.0, 2.0)
		band.until = band.bag[3]
		return
	var body := _lying(home)
	if body != null:
		_post(band, "fetch", Vector2(body.global_position.x, body.global_position.z), 0.0, 2.0)
		band.until = Omg.tick + 1200
		return
	if Omg.tick >= band.rest:
		var herd := _quarry(band, home)
		if herd > 0:
			var at := _stand(w.herds[herd], home)
			if at != Vector2.INF and _walk(home, at) < REACH * 1.4:
				_post(band, "stalk", at)
				band.aim = herd
				band.until = Omg.tick + 1300
				band.move = Omg.tick + 80
				return
			band.rest = Omg.tick + 300
	if band.mood != "snare" or w.rng.chance(0.15):
		_set_snares(band, home)
	else:
		band.until = Omg.tick + 300


## Ein stiller Platz abseits der Häuser. Die Suche nach einem Weg ist teuer, daher höchstens zwei je Mal.
func _set_snares(band: Dictionary, home: Vector2) -> void:
	var tries := 0
	for i in 60:
		var p: Vector2 = home + Vector2.from_angle(w.rng.f() * TAU) * w.rng.between(26.0, 62.0)
		if not w.acts.meadow(p, 45.0):
			continue
		if _walk(home, p) < 110.0:
			_post(band, "snare", p, SNARE, 6.0)
			band.until = Omg.tick + 300
			return
		tries += 1
		if tries > 1:
			break


## Länge des Fußwegs, auch über Brücken; unendlich, wenn keiner hinführt.
func _walk(from: Vector2, to: Vector2) -> float:
	var pts: PackedFloat32Array = w._town.people.route(from.x, from.y, to.x, to.y)
	var long := 0.0 if pts.size() > 3 else INF
	for i in range(2, pts.size(), 2):
		long += Vector2(pts[i] - pts[i - 2], pts[i + 1] - pts[i - 1]).length()
	return long


## Ein Rudel in Reichweite, das gejagt werden darf; 0 wenn keines.
func _quarry(band: Dictionary, home: Vector2) -> int:
	var sky := Omg.mod("sky")
	if band.spare and (sky != null and sky.quarter() == 0 and Omg.rule("seasons", true) or w.count("deer") <= LEAST * Omg.rule("wildlife", 1.0)):
		return 0
	var best := 0
	var near_ := REACH
	for h in w.herds.values():
		if h.kind != "deer" or h.mood == "flee" or band.spare and h.ids.size() < CARE:
			continue
		var d: float = _goal(h).distance_to(home)
		if d < near_:
			near_ = d
			best = h.id
	return best


## Wo ein Rudel gleich äsen wird: Zieht es, warten die Jäger am Ende seines Wegs.
func _goal(h: Dictionary) -> Vector2:
	return h.way[-1] if h.mood == "move" and not h.way.is_empty() else h.mid


## Standplatz vor einem Rudel, möglichst auf der Dorfseite.
func _stand(h: Dictionary, home: Vector2) -> Vector2:
	var goal := _goal(h)
	var to: Vector2 = (home - goal).normalized() * STAND
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7]:
		var p: Vector2 = goal + to.rotated(turn)
		if w.acts.open(p):
			return p
	return Vector2.INF


func _stalk(band: Dictionary) -> void:
	var h: Dictionary = w.herds.get(band.aim, {})
	if not band.shot.is_empty():
		_strike(band, h)
		return
	if h.is_empty() or Omg.tick >= band.until or not _light():
		_end(band, 300)
		return
	var goal := _goal(h)
	var d: float = goal.distance_to(band.at)
	if d > STAND + 9.0 or d < 6.0:
		if Omg.tick < band.move:
			return
		band.move = Omg.tick + 80
		var b: Object = w._build.list[band.id]
		var home := Vector2(b.at.origin.x, b.at.origin.z)
		if h.mood != "flee":
			var at := _stand(h, home)
			if goal.distance_to(home) > REACH * 1.3 or at == Vector2.INF:
				_end(band, 300)
				return
			_post(band, "stalk", at)
		return
	w._town.people.face_site(SITES + band.id, atan2(h.mid.x - band.at.x, h.mid.y - band.at.y))
	var crew: PackedInt32Array = w._town.people.crew(SITES + band.id)
	if crew.is_empty() or h.mood == "flee" or h.mid.distance_to(band.at) > STAND + 9.0:
		return
	# Einer wirft, auf das nächste ausgewachsene Tier. Kitze nur, wenn der Gott es erlaubt.
	var who: int = crew[w.rng.below(crew.size())]
	var from3: Vector3 = w._town.person(who).pos
	var from := Vector2(from3.x, from3.z)
	var prey := 0
	var near_ := 26.0
	for b in w.members(h):
		var far: float = w.pos(b).distance_to(from)
		if far < near_ and (not band.spare or b.age >= w.GROWN):
			near_ = far
			prey = b.id
	if prey == 0:
		return
	var skill := 0.6 + 0.25 * (1.0 - exp(-band.kills / 7.0))
	var hit: bool = w.rng.chance(skill * clampf(1.45 - near_ / 32.0, 0.4, 1.0))
	var to: Vector2 = w.pos(w.beasts[prey], Omg.tick + 9.0)
	w._town.people.pose(who, THRUST, atan2(to.x - from.x, to.y - from.y), 1.4)
	band.shot = [prey, hit, who]
	Omg.events.send("spear", {"from": from3 + Vector3.UP * 1.5, "to": w._ground.on(to.x, to.y) + Vector3.UP * (0.7 if hit else 0.05), "hit": hit})


## Der Speer kommt an.
func _strike(band: Dictionary, h: Dictionary) -> void:
	var id: int = band.shot[0]
	var hit: bool = band.shot[1]
	band.shot = []
	if h.is_empty() or not w.beasts.has(id):
		_end(band, 300)
		return
	if not hit:
		if w.rng.chance(0.65):
			w.acts.bolt(h, band.at, 7.0)
			_end(band, 500)
		return
	var b: Dictionary = w.beasts[id]
	var at: Vector2 = w.pos(b)
	band.kills += 1
	band.bag = [at, w._keep(b), b.yaw, Omg.tick + w.ROT * 3]
	_judge(band, b, h)
	w.acts.bolt(h, band.at, 8.0)
	w.drop(id)
	Omg.events.send("kill", {"kind": w.model(b), "by": "hunter", "who": 0, "pos": w._ground.on(at.x, at.y)})
	_post(band, "fetch", at, 0.0, 2.0)
	band.aim = 0
	band.until = band.bag[3]


## Wer die Jagd freigibt, steht für jedes Kitz und jedes ausgeblutete Rudel gerade.
func _judge(band: Dictionary, b: Dictionary, h: Dictionary) -> void:
	var sky := Omg.mod("sky")
	if band.spare or w._town.town(band.town).get("god", -1) != 0 or Omg.mod("alignment") == null:
		return
	if b.age < w.GROWN or h.ids.size() < CARE or sky != null and sky.quarter() == 0:
		Omg.mod("alignment").judge("poach")


## Ein erlegtes Tier, das schon eine Weile herumliegt und das keine Kreatur im Auge hat.
func _lying(home: Vector2) -> OmgThing:
	var best: OmgThing = null
	var near_ := REACH * 0.8
	for t in w._things.list if w._things != null else []:
		if not is_instance_valid(t) or t.held or not w.dead(t) or t.data.until - Omg.tick > w.ROT - 200 or t.data.until - Omg.tick < 500:
			continue
		var p := Vector2(t.global_position.x, t.global_position.z)
		if p.distance_to(home) < near_ and w.acts.open(p) and not _pet_near(t.global_position):
			near_ = p.distance_to(home)
			best = t
	return best


func _pet_near(at: Vector3) -> bool:
	var life := Omg.mod("life")
	return life != null and life.list.values().any(func(c: OmgCreature) -> bool: return c.pos.distance_to(at) < 22.0)


func _fetch(band: Dictionary) -> void:
	var body: OmgThing = null
	if band.bag.is_empty():
		for t in w._things.list if w._things != null else []:
			if is_instance_valid(t) and w.dead(t) and not t.held and Vector2(t.global_position.x, t.global_position.z).distance_to(band.at) < 5.0:
				body = t
				break
	if band.bag.is_empty() and body == null or Omg.tick >= band.until:
		_end(band, 100)
		return
	if not _light() and w._town.people.site_use(SITES + band.id) == 0:
		_end(band, 100)
		return
	var crew: PackedInt32Array = w._town.people.crew(SITES + band.id)
	if crew.is_empty():
		return
	var beast: Dictionary = {"beast": band.bag[1]} if body == null else body.data
	var t: Dictionary = w._town.town(band.town)
	if w._town.people.burden(crew[0], 0, dress(beast, band.town)) == 1:
		if body != null:
			w._things.remove(body)
		band.bag = []
		if t.get("god", -1) == 0 and not w.met.has("bag"):
			w.met.bag = Omg.tick
			w.say("wild.lodge.first", {"town": t.name, "name": w._town.full_name(crew[0])}, "good")
	_end(band, 1000)


func save_state() -> Dictionary:
	return {"bands": bands, "furs": furs}


func load_state(s: Dictionary) -> void:
	bands = s.get("bands", {})
	furs = s.get("furs", {})
