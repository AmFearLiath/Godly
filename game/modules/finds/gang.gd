class_name OmgGang
extends Node3D
## Die Leute aus dem Lager der Wegelagerer: sitzen am Feuer, springen auf, wenn jemand
## vorbeikommt, und ziehen zum Stehlen ins Dorf und zurück. Unterwegs sind sie angreifbar.
## Tagsüber stellen sich ihnen beherzte Bewohner entgegen; nachts schläft das Dorf.
## Der Zug gehört zur Simulation und steht im Fund unter `gang`; die Figuren sind nur Bild.

const MEN := 4
const PACE := 2.1                       ## Meter je Sekunde beim Anschleichen
const RUN := 3.6                        ## mit Beute oder auf der Flucht
const LOOK_BACK := 60                   ## Takte im Dorf, bis alles verladen ist
const WARN := 130.0                     ## so nah am Dorf fallen sie auf
const HIT := 8.0                        ## so nah muss ein Wunder einschlagen
const NEAR := 46.0                      ## so nah am Platz treten ihnen Bewohner entgegen
const PLACE := 700000                   ## Nummern der Kampfplätze: PLACE + Fund
const RING := 3.6                       ## Halbmesser des Kampfplatzes
const NERVE := 0.012                    ## so schnell verlieren sie je Gegner und Sekunde den Mut
const BLOW := 0.026                     ## so viel richtet jeder von ihnen je Sekunde an
const PATIENCE := 45                    ## Sekunden, bis sie einem Kampf aus dem Weg gehen
const ENOUGH := 3                       ## nach so vielen Niederlagen geben sie das Lager auf
const LEAP := 3.4                       ## Meter je Sekunde beim Überfall am Weg
## Plätze am Feuer: [Winkel, Abstand, Bewegung]
const SEATS := [[0.4, 1.7, 7], [2.2, 1.6, 8], [3.6, 1.9, 7], [5.3, 3.2, 0]]
const SPREAD := [Vector2(0.0, 0.0), Vector2(1.1, -1.2), Vector2(-1.0, -1.7), Vector2(0.2, -3.0)]

var finds: OmgFinds
var _men: Dictionary = {}               ## Fund -> [Figur, ...]
var _long: Dictionary = {}              ## Fund -> [Weg, Länge]
var _clock := 0.0


func _init(home: OmgFinds) -> void:
	finds = home


func clear() -> void:
	for id in _men.keys():
		_dismiss(id)
	_long.clear()


# ---------------------------------------------------------------- Ablauf

## Zieht aus, um Essen zu holen. Falsch, wenn kein Weg hinführt.
func set_out(f: Dictionary, t: Dictionary) -> bool:
	var gate: Vector3 = f.at + (t.center - f.at).normalized() * (float(finds.info.bandits.size) + 1.5)
	var to: Vector3 = t.center + (f.at - t.center).normalized() * 9.0
	var pts: PackedFloat32Array = finds._town.people.route(gate.x, gate.z, to.x, to.z)
	if pts.size() < 6:
		return false
	var way := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		way.append(Vector2(pts[i], pts[i + 1]))
	f.gang = {"town": t.id, "way": way, "at": 0.0, "back": false, "wait": 0, "loot": 0.0, "seen": false}
	return true


func step(f: Dictionary, dt: float) -> void:
	var g: Dictionary = f.get("gang", {})
	if g.is_empty():
		return
	if g.wait > 0:
		g.wait -= 1
		return
	if g.has("stand") and g.at >= g.stand.at:
		if Omg.tick % 10 == 2:
			_fight(f, g)
		return
	g.at += (RUN if g.back else PACE) * dt
	if Omg.tick % 10 == 2:
		_alarm(f, g)
		if _faces_creature(f, g):
			return
		if not g.back and not g.has("met"):
			_meet(f, g)
	if g.at < length(f):
		return
	if g.back:
		f.gang = {}
		finds.home(f, g)
		return
	g.loot = finds.grab(f, g.town, 1.5 if g.has("met") else 1.0)
	turn(f, g, g.at)
	g.wait = LOOK_BACK if g.loot > 0.0 else 0


## Kehrt an Ort und Stelle um, auf dem Weg, den sie kamen.
func turn(f: Dictionary, g: Dictionary, at: float) -> void:
	var left := at
	var past := PackedVector2Array([g.way[0]])
	for i in range(1, g.way.size()):
		left -= g.way[i].distance_to(g.way[i - 1])
		if left <= 0.0:
			break
		past.append(g.way[i])
	past.append(OmgWay.spot(g.way, at))
	past.reverse()
	g.way = past
	g.at = 0.0
	g.back = true
	_long.erase(f.id)


## Einmal je Zug: Das Dorf sieht sie kommen.
func _alarm(f: Dictionary, g: Dictionary) -> void:
	if g.seen or g.back or f.used == "hire":
		return
	var t: Dictionary = finds._town.town(g.town)
	var p := here(f)
	if t.god != 0 or p.distance_to(Vector2(t.center.x, t.center.z)) > WARN:
		return
	g.seen = true
	if finds._map != null:
		finds._map.reveal(Vector3(p.x, 0, p.y), 30.0)
	finds._say("finds.coming", {"town": t.name}, "bad")
	Omg.events.send("gang_near", {"id": f.id, "town": t.id, "pos": finds._ground.on(p.x, p.y)})


## Sieht das Dorf sie kommen, stellt es sich ihnen ein Stück voraus in den Weg.
func _meet(f: Dictionary, g: Dictionary) -> void:
	var t: Dictionary = finds._town.town(g.town)
	if t.is_empty() or here(f).distance_to(Vector2(t.center.x, t.center.z)) > NEAR:
		return
	var people: Object = finds._town.people
	var at := minf(g.at + 13.0, length(f) - 1.0)
	var p := OmgWay.spot(g.way, at)
	people.set_site(PLACE + f.id, 0, p.x, p.y, RING, 12, 0.0, g.town)
	var n: int = people.rally(PLACE + f.id, 55.0, 5 + roundi(_shield(g.town) * 6.0))
	if n == 0:
		people.remove_site(PLACE + f.id)
		return
	g.met = n
	g.stand = {"at": at, "left": PATIENCE, "nerve": 1.0, "on": false}


func _shield(town: int) -> float:
	return Omg.mod("works").guard.get(town, 0.0) if Omg.mod("works") != null else 0.0


## Einmal je Sekunde: Beide Seiten teilen aus, bis eine genug hat.
func _fight(f: Dictionary, g: Dictionary) -> void:
	var people: Object = finds._town.people
	var s: Dictionary = g.stand
	var t: Dictionary = finds._town.town(g.town)
	s.left -= 1
	var side: PackedFloat32Array = people.brawl(PLACE + f.id, BLOW * MEN * s.nerve if s.on else 0.0)
	if side[0] > 0.0 and not s.on:
		s.on = true
		if t.god == 0:
			finds._say("finds.fight", {"town": t.name}, "bad")
		var p := here(f)
		Omg.events.send("gang_fight", {"id": f.id, "town": t.id, "pos": finds._ground.on(p.x, p.y)})
	s.nerve -= side[1] * (1.0 + _shield(g.town)) * NERVE
	if side[2] <= 0.0:
		# Niemand steht mehr im Weg.
		over(f, false)
		Omg.events.send("gang_over", {"id": f.id, "town": t.id, "beaten": false})
		if t.god == 0:
			finds._say("finds.overrun", {"town": t.name}, "bad")
	elif s.nerve <= 0.0 or s.left <= 0:
		f.lost = f.get("lost", 0) + 1
		scatter(f, "", {})
		Omg.events.send("gang_over", {"id": f.id, "town": t.id, "beaten": true})
		if t.god == 0:
			finds._say("finds.beaten", {"town": t.name}, "good")


## Beendet den Kampf und schickt die Verteidiger nach Hause.
func over(f: Dictionary, won: bool) -> void:
	var g: Dictionary = f.get("gang", {})
	if not g.has("stand"):
		return
	g.erase("stand")
	finds._town.people.disband(PLACE + f.id, int(won))
	finds._town.people.remove_site(PLACE + f.id)


func _faces_creature(f: Dictionary, g: Dictionary) -> bool:
	var life := Omg.mod("life")
	if life == null or g.back and g.loot <= 0.0:
		return false
	var p := here(f)
	var c: OmgCreature = life.closest(Vector3(p.x, 0, p.y))
	if c == null or Vector2(c.pos.x, c.pos.z).distance_to(p) > 7.0 + 2.0 * c.size():
		return false
	scatter(f, "finds.fled.creature", {"name": c.name})
	return true


## Wo der Zug gerade ist, sonst INF.
func here(f: Dictionary) -> Vector2:
	var g: Dictionary = f.get("gang", {})
	return Vector2.INF if g.is_empty() else OmgWay.spot(g.way, g.at)


func length(f: Dictionary) -> float:
	if not _long.has(f.id) or _long[f.id][0] != f.gang.way:
		_long[f.id] = [f.gang.way, OmgWay.length(f.gang.way)]
	return _long[f.id][1]


## Trifft ein Schlag den Zug, lässt er alles fallen und rennt nach Hause.
func struck(f: Dictionary, at: Vector3, r: float) -> bool:
	var p := here(f)
	if p == Vector2.INF or p.distance_to(Vector2(at.x, at.z)) > r:
		return false
	scatter(f, "finds.fled.wrath", {})
	return true


func scatter(f: Dictionary, key: String, args: Dictionary) -> void:
	var g: Dictionary = f.gang
	over(f, true)
	if g.loot > 0.0:
		finds._town.people.add_stock(g.town, 0, g.loot)
		g.loot = 0.0
	if not g.back:
		turn(f, g, g.at)
	g.wait = 0
	finds._theft = maxi(finds._theft, Omg.tick + finds.EVERY * 2)
	if key != "":
		finds._say(key, args, "good" if f.used != "hire" else "bad")


# ---------------------------------------------------------------- Bild

func _dismiss(id: int) -> void:
	for m in _men.get(id, []):
		m.queue_free()
	_men.erase(id)


func show_(delta: float) -> void:
	_clock += delta
	for id in _men.keys():
		if not finds.list.has(id):
			_dismiss(id)
	var cam := get_viewport().get_camera_3d()
	for f in finds.list.values():
		if f.kind != "bandits":
			continue
		var g: Dictionary = f.get("gang", {})
		var mid := here(f) if not g.is_empty() else Vector2(f.at.x, f.at.z)
		var close: bool = cam == null or cam.global_position.distance_to(Vector3(mid.x, f.at.y, mid.y)) < 340.0
		if not close or finds._map != null and not finds._map.knows(Vector3(mid.x, 0, mid.y)):
			_dismiss(f.id)
			continue
		if not _men.has(f.id):
			_men[f.id] = []
			for i in MEN:
				var m := OmgCrowd.single(1 if i == 2 else 0, Color(0, 0, 0, 8), 1.0)
				OmgCrowd.outfit_outlaw(m)
				add_child(m)
				_men[f.id].append(m)
		for i in MEN:
			_place(_men[f.id][i], f, g, i, delta)
		if g.has("stand") and g.stand.on and fmod(_clock, 0.7) < delta and Omg.mod("fx") != null:
			var a := _clock * 5.3
			var at: Vector3 = finds._ground.on(mid.x + cos(a) * 1.9, mid.y + sin(a) * 1.9) + Vector3.UP * 0.8
			Omg.mod("fx").burst("dust", at, 0.5)
			Omg.mod("fx").play(["chop", "hammer", "hurt"][int(_clock) % 3], at, 1.1, -6.0)


func _place(m: MultiMeshInstance3D, f: Dictionary, g: Dictionary, i: int, delta: float) -> void:
	var part := clampf(Omg._acc * Omg.SIM_HZ, 0.0, 1.0) / Omg.SIM_HZ
	var spot := Vector2.ZERO
	var face := Vector2.ZERO
	var clip := 7
	var walked := 0.0
	var pack := 0
	var raid: Array = f.get("ambush", [])
	if g.has("stand") and g.at >= g.stand.at:
		# Rücken an Rücken im Ring der Verteidiger.
		var a := i * TAU / MEN + sin(_clock * 0.9 + i * 2.0) * 0.35
		face = Vector2(cos(a), sin(a))
		spot = here(f) + face * (0.85 + 0.25 * sin(_clock * 3.1 + i * 1.7))
		clip = 25 if g.stand.on else 0
	elif not g.is_empty():
		var speed := RUN if g.back else PACE
		var at: float = g.at + (speed * part if g.wait == 0 else 0.0)
		var p := OmgWay.spot(g.way, at)
		var dir := OmgWay.spot(g.way, at + 1.2) - OmgWay.spot(g.way, at - 1.2)
		dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.DOWN
		spot = p + dir.orthogonal() * SPREAD[i].x + dir * SPREAD[i].y
		face = dir
		clip = (2 if g.back else 1) if g.wait == 0 else [4, 4, 3, 0][i]
		walked = at + i * 0.37
		pack = 1 if g.loot > 0.0 and i != 1 else 0
	elif not raid.is_empty() and (Omg.tick - raid[1]) / Omg.SIM_HZ < 30.0:
		# Aufspringen, hinlaufen, zupacken, zurück ans Feuer.
		var seat := _seat(f, i)
		var goal: Vector2 = raid[0] + SPREAD[i]
		var t: float = (Omg.tick - raid[1]) / Omg.SIM_HZ + part - i * 0.3
		var far := seat.distance_to(goal)
		var there := far / LEAP
		var run := clampf(t, 0.0, there) - clampf(t - there - 3.0, 0.0, there)
		spot = seat.lerp(goal, run / maxf(there, 0.01))
		face = (goal - seat).normalized() * (1.0 if t < there + 3.0 else -1.0)
		walked = run * LEAP
		clip = 2 if run > 0.0 and run < there else (3 if t > 0.0 and t < there + 3.0 else SEATS[i][2])
		pack = 1 if t > there + 1.5 and i != 1 else 0
	else:
		spot = _seat(f, i)
		face = Vector2(f.at.x, f.at.z) - spot
		clip = SEATS[i][2]
	m.position = Vector3(spot.x, finds._town.people.height(spot.x, spot.y), spot.y)
	m.rotation.y = lerp_angle(m.rotation.y, atan2(face.x, face.y), 1.0 - exp(-delta * 8.0))
	var stride: float = {1: 1.275, 2: 2.779}.get(clip, 0.0)
	m.multimesh.set_instance_custom_data(0, Color(clip, fposmod(walked / stride, 1.0) if stride > 0.0 else i * 0.23, 0.13 + 0.21 * i + pack, 8.0))


func _seat(f: Dictionary, i: int) -> Vector2:
	var a: float = SEATS[i][0] - f.yaw
	return Vector2(f.at.x, f.at.z) + Vector2(cos(a), sin(a)) * float(SEATS[i][1])
