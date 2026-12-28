class_name OmgChart
extends Control
## Zeichen und Eingaben über dem Weltenbecken: alles, was das Volk kennt, liegt auf dem Relief der Insel.

signal picked(at: Vector3, known: bool)

const Gold = preload("res://modules/shell/regalia.gd")
const HUE := {"own": Color("f6c465"), "free": Color("f4ead2"), "foe": Color("f46547"), "find": Color("8fe07a"), "cave": Color("ffb25a"), "creature": Color("73deff"), "scout": Color("8fe07a"), "goal": Color("ffe27a")}
const SIGN := {"own": "hut", "free": "hut", "foe": "horns", "find": "star", "cave": "heal", "creature": "paw", "scout": "people", "goal": "plus"}

var hall: OmgHall
var _mouse := Vector2.INF
var _flash: Array = []                  ## [Ort, Beginn, geglückt]
var _font := preload("res://assets/fonts/CrimsonText.ttf")


func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_exited.connect(func() -> void: _mouse = Vector2.INF)


## Nur das Becken nimmt Klicks an.
func _has_point(p: Vector2) -> bool:
	return to_world(p).is_finite()


func _process(_delta: float) -> void:
	queue_redraw()


func to_map(p: Vector3) -> Vector2:
	return hall.on_screen(hall.to_bowl(p))


func to_world(p: Vector2) -> Vector3:
	return hall.to_island(p)


## Land unter einem Punkt der Karte; Küste zählt dazu, offenes Meer ist INF.
func land_at(p: Vector2) -> Vector3:
	var at := to_world(p)
	if not at.is_finite():
		return at
	return at if Omg.mod("discovery") == null else Omg.mod("discovery").landfall(at)


func _knows(at: Vector3) -> bool:
	return Omg.mod("discovery") == null or Omg.mod("discovery").knows(at)


## Alles Bekannte: [Art, Ort, Name], bei Dörfern dazu die Nummer.
func places() -> Array:
	var out: Array = []
	if Omg.mod("life") != null:
		for c in Omg.mod("life").list.values():
			out.append(["creature", c.pos, c.name])
	if Omg.mod("finds") != null:
		for f in Omg.mod("finds").list.values():
			if f.found:
				out.append(["foe" if f.kind == "bandits" and f.used == "" else "find", f.at, OmgLoc.t("finds.kind." + f.kind)])
	var nest: Vector3 = Omg.mod("terrain").place("nest")
	if Omg.mod("life") != null and _knows(nest):
		out.append(["cave", nest, OmgLoc.t("book.map.cave")])
	for t in Omg.mod("settlement").towns:
		if _knows(t.center):
			out.append(["own" if t.god == 0 else "foe" if t.god == 1 else "free", t.center, t.name, t.id])
	return out


## Bekannter Ort unter dem Zeiger, sonst INF.
func hover() -> Vector3:
	if not _mouse.is_finite():
		return Vector3.INF
	for e in places():
		if to_map(e[1]).distance_to(_mouse) < 20.0:
			return e[1]
	var at := land_at(_mouse)
	return at if at.is_finite() and _knows(at) else Vector3.INF


## Was unter dem Zeiger liegt und was ein Klick dort bewirkt.
func about() -> String:
	if not _mouse.is_finite() or not to_world(_mouse).is_finite():
		return ""
	for e in places():
		if to_map(e[1]).distance_to(_mouse) < 20.0:
			return OmgLoc.t("book.map.to", {"what": e[2]})
	var at := land_at(_mouse)
	if not at.is_finite():
		return OmgLoc.t("book.map.sea")
	if _knows(at):
		return OmgLoc.t("book.map.fly")
	return OmgLoc.t("book.map.send" if Omg.mod("discovery").spare() > 0 else "book.map.away")


func flash(at: Vector3, good: bool) -> void:
	_flash = [at, Time.get_ticks_msec(), good]


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_mouse = e.position
		for p in places():
			if to_map(p[1]).distance_to(e.position) < 20.0:
				picked.emit(p[1], true)
				return
		var at := land_at(e.position)
		if at.is_finite():
			picked.emit(at, _knows(at))


func _draw() -> void:
	var clock := 0.0 if Omg.config.get_value("access/reduced_motion") else Time.get_ticks_msec() * 0.001
	_trails(clock)
	_goal(clock)
	for e in places():
		var p := to_map(e[1])
		if e[0] in ["own", "free", "foe"]:
			# Fähnchen: ein Lichtfaden verbindet das Zeichen mit seinem Ort
			draw_line(p, p - Vector2(0, 30), Color(HUE[e[0]], 0.9), 2.0, true)
			draw_circle(p, 3.5, HUE[e[0]], true, -1.0, true)
			p.y -= 30.0
		var big: float = {"own": 19.0, "free": 17.0, "foe": 17.0}.get(e[0], 13.0)
		var over := _mouse.is_finite() and p.distance_to(_mouse) < 20.0
		stamp(self, p, big * (1.18 if over else 1.0), e[0])
		if big > 14.0 or over:
			_name(p - Vector2(0, big + 9.0), e[2])
	var cam := Omg.mod("camera")
	if cam != null:
		var c := to_map(cam.focus)
		var dir := Vector2(-sin(cam.yaw), -cos(cam.yaw))
		draw_arc(c, 13.0, 0.0, TAU, 40, Color(Gold.NIGHT, 0.7), 4.0, true)
		draw_arc(c, 13.0, 0.0, TAU, 40, Color.WHITE, 2.0, true)
		draw_colored_polygon(PackedVector2Array([c + dir * 14.0 + dir.orthogonal() * 6.0, c + dir * 24.0, c + dir * 14.0 - dir.orthogonal() * 6.0]), Color.WHITE)
	_pointer(clock)


## Rundes Zeichen in der Farbe seiner Art.
static func stamp(c: Control, p: Vector2, r: float, kind: String) -> void:
	c.draw_circle(p + Vector2(0, 1.5), r + 1.5, Color(0, 0, 0, 0.4), true, -1.0, true)
	c.draw_circle(p, r, HUE[kind], true, -1.0, true)
	c.draw_circle(p, r - maxf(r * 0.14, 1.5), Gold.NIGHT, true, -1.0, true)
	if kind in ["own", "free", "foe"]:
		var w := r * 0.42
		var y := p.y + r * 0.05
		c.draw_colored_polygon(PackedVector2Array([Vector2(p.x - w * 1.35, y), Vector2(p.x, y - r * 0.55), Vector2(p.x + w * 1.35, y)]), HUE[kind])
		c.draw_rect(Rect2(p.x - w, y, w * 2.0, r * 0.42), HUE[kind])
		c.draw_rect(Rect2(p.x - w * 0.28, y + r * 0.12, w * 0.56, r * 0.3), Gold.NIGHT)
	elif kind == "cave":
		c.draw_circle(p + Vector2(0, r * 0.12), r * 0.42, HUE[kind], true, -1.0, true)
		c.draw_circle(p - Vector2(0, r * 0.22), r * 0.3, HUE[kind], true, -1.0, true)
	elif kind == "creature":
		c.draw_circle(p + Vector2(0, r * 0.2), r * 0.32, HUE[kind], true, -1.0, true)
		for i in 4:
			c.draw_circle(p + Vector2.from_angle(-PI * 0.86 + i * PI * 0.24) * r * 0.5, r * 0.14, HUE[kind], true, -1.0, true)
	else:
		Gold._diamond(c, p, r * 0.44, r * 0.56, HUE[kind])


func _name(p: Vector2, words: String) -> void:
	var w := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	var at := Vector2(clampf(p.x - w * 0.5, 8.0, size.x - w - 8.0), minf(p.y, size.y - 10.0))
	draw_string_outline(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, 7, Color(Gold.NIGHT, 0.9))
	draw_string(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Gold.IVORY)


## Kundschafter: gestrichelter Weg, Ziel und wo sie gerade sind.
func _trails(clock: float) -> void:
	var map := Omg.mod("discovery")
	if map == null:
		return
	for s in map.scouts:
		var way: PackedVector2Array = s.way
		var line := PackedVector2Array()
		for q in way:
			line.append(to_map(Vector3(q.x, 0, q.y)))
		var run := -fposmod(clock * 18.0, 16.0)
		for i in range(1, line.size()):
			var a := line[i - 1]
			var b := line[i]
			var far := a.distance_to(b)
			while run < far:
				draw_line(a.lerp(b, clampf(run / maxf(far, 0.01), 0.0, 1.0)), a.lerp(b, clampf((run + 9.0) / maxf(far, 0.01), 0.0, 1.0)), Color(HUE.scout, 0.9), 2.6, true)
				run += 16.0
			run -= far
		var here: Vector2 = map.spot(s, s.at)
		_scout(to_map(Vector3(here.x, 0, here.y)),clock)
		if not s.back:
			draw_arc(line[-1], 9.0 + 2.0 * sin(clock * 3.0), 0.0, TAU, 32, HUE.scout, 2.4, true)


## Das Ziel der offenen Aufgabe pulsiert.
func _goal(clock: float) -> void:
	var q := Omg.mod("quests")
	if q == null or not q.go or q.open.is_empty():
		return
	var id: String = q.open.keys()[0]
	for at: Vector3 in [q.mark(id)] + q.sources(q.fetch(id)).slice(0, 1):
		if at.is_finite():
			var p := to_map(at)
			for k in 2:
				var t := fposmod(clock * 0.6 + k * 0.5, 1.0) if clock > 0.0 else 0.4
				draw_arc(p, 14.0 + 26.0 * t, 0.0, TAU, 48, Color(HUE.goal, 1.0 - t), 3.0, true)
			Gold._diamond(self, p, 7.0, 10.0, Gold.NIGHT)
			Gold._diamond(self, p, 5.0, 8.0, HUE.goal)


## Unter dem Zeiger: Wolken antworten mit einem Fadenkreuz, Land mit einem Ring.
func _pointer(clock: float) -> void:
	if not _flash.is_empty():
		var age: float = (Time.get_ticks_msec() - _flash[1]) / 900.0
		if age >= 1.0:
			_flash = []
		else:
			draw_arc(to_map(_flash[0]), 10.0 + 34.0 * age, 0.0, TAU, 48, Color(HUE.scout if _flash[2] else HUE.foe, 1.0 - age), 4.0, true)
	if not _mouse.is_finite():
		return
	var there := land_at(_mouse)
	if not there.is_finite():
		return
	var known := _knows(there)
	var tint: Color = Color.WHITE if known else HUE.scout if Omg.mod("discovery").spare() > 0 else HUE.foe
	draw_arc(_mouse, 15.0, 0.0, TAU, 40, Color(tint, 0.9), 2.0, true)
	if not known:
		for i in 4:
			var d := Vector2.from_angle(i * PI * 0.5 + clock * 0.5)
			draw_line(_mouse + d * 11.0, _mouse + d * 22.0, tint, 2.4, true)


## Muster für die Legende.
class Sample extends Control:
	var kind := "own"

	func _init() -> void:
		custom_minimum_size = Vector2(24, 24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		OmgChart.stamp(self, size * 0.5, minf(size.x, size.y) * 0.46, kind)


func _scout(at: Vector2, clock: float) -> void:
	# Roter Umhang, gerollte Decke, Schritt und Fernrohr.
	var gait:=sin(clock*8.)*2.
	var p:=at+Vector2(.0,-7.-absf(gait))
	draw_circle(at,10.,Color(.08,.08,.14,.53),true,-1,true)
	for j in [-1,1]:
		draw_line(p+Vector2(3*j,.0),at+Vector2((4+gait)*j,1),Color("382433"),4.,true)
	var cloak:=PackedVector2Array([p+Vector2(-4,-9),p+Vector2(-14,4),p+Vector2(7,3),p+Vector2(4,-9)])
	draw_colored_polygon(cloak,Color("ce3f27"))
	draw_polyline(cloak,Color("ffbf58"),1.6,true)
	draw_circle(p-Vector2(0,11),7.,Color("48243a"),true,-1,true)
	draw_circle(p-Vector2(-2,11),5.,Color("ffd390"),true,-1,true)
	draw_line(p-Vector2(8,15),p+Vector2(7,-15),Color("8b4028"),5.,true)
	draw_line(p+Vector2(3,-11),p+Vector2(16,-17),Color("3c2336"),6.,true)
	draw_line(p+Vector2(4,-11),p+Vector2(16,-17),Color("ffb64a"),3.,true)
	draw_circle(p+Vector2(16,-17),3.,Color("b1edf0"))
