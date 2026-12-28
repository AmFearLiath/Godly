extends OmgModule
## Landformung: Der Gott hebt, senkt, glättet und ebnet den Boden, baut Rampen, malt Wege
## und legt Teiche an. Jeder Pinselstrich ist eine Aktion und damit im Netz verbindlich.
## Bebautes, Felder und Ufer sind geschützt; bezahlt wird das wirklich bewegte Erdreich.

const TERRACE := 3.0                    ## Höhe einer Stufe in Metern
const FREE := 170.0                     ## im eigenen Umland gilt der einfache Preis
const FAR := 2.5                        ## so viel mehr kostet es weit draußen
const MOST := 32.0                      ## größte Abweichung vom ursprünglichen Boden
const LOW := -14.0
const HIGH := 260.0
const BACK := 6                         ## so viele Striche je Spieler lassen sich zurücknehmen

var info: Dictionary = {}
var strokes: Array = []                 ## [{who, tool, spent, was: {Punkt: Höhe}, now, paint: {Punkt: [Boden, Bewuchs]}, pond}]
var tool := ""
var radius := 11.0
var power := 0.6                        ## Stärke 0.1 .. 1
var bar: OmgLandBar
var _banks: Array[Vector3] = []         ## Uferpunkte: x, z, geschützter Umkreis
var _ground: OmgModule
var _from := Vector3.INF                ## Anfang des laufenden Strichs
var _due := 0.0
var _new := false
var _told := 0.0


func setup() -> void:
	use_content("land", func(d: Dictionary) -> void: info = d)
	Omg.events.define("land_shaped", {"tool": TYPE_STRING, "pos": TYPE_VECTOR3, "who": TYPE_INT})


func start() -> void:
	_ground = Omg.mod("terrain")
	Omg.actions.define("shape", func(e: Dictionary, who: int) -> bool: return shape(e.tool, e.at, e.to, e.radius, e.power, e.new, who), {"right": "act", "rate": 14.0, "check": _check})
	Omg.actions.define("shape_undo", func(_e: Dictionary, who: int) -> bool: return undo(who), {"right": "act", "rate": 4.0, "check": func(_e: Dictionary, _who: int) -> bool: return true})
	if not Omg.is_headless():
		bar = OmgLandBar.new()
		bar.land = self
		add_child(bar)


func _check(e: Dictionary, _who: int) -> bool:
	if not (e.get("tool") is String and info.has(e.tool) and e.get("at") is Vector3 and e.at.is_finite() and e.get("to") is Vector3 and e.to.is_finite() and e.get("radius") is float and e.get("power") is float and e.get("new") is bool):
		return false
	e.radius = clampf(e.radius, info[e.tool].size[0], info[e.tool].size[1])
	e.power = clampf(e.power, 0.1, 1.0)
	return _ground.inside(e.at.x, e.at.z) and _ground.inside(e.to.x, e.to.z) and Vector2(e.at.x - e.to.x, e.at.z - e.to.z).length() < 160.0


func world_begin(_p: Dictionary) -> void:
	_shores()


func world_end() -> void:
	strokes.clear()
	drop()


func _shores() -> void:
	_banks.clear()
	for p in _ground.info.river:
		_banks.append(Vector3(p[0], p[1], p[3] * 1.25))
	for l in ([_ground.info.lake] if _ground.info.lake.size() > 0 else []) + _ground.ponds:
		_shore(l)


func _shore(l: Array) -> void:
	for i in 28:
		_banks.append(Vector3(l[0] + cos(i * TAU / 28) * l[3] * 0.85, l[2] + sin(i * TAU / 28) * l[4] * 0.85, minf(l[3], l[4]) * 0.3))


func allowed() -> bool:
	return bool(Omg.rule("shaping", true))


## Preisfaktor an dieser Stelle.
func dear(at: Vector3) -> float:
	var town := Omg.mod("settlement")
	var near := 1e9
	if town != null:
		for t in town.towns:
			if t.god == 0:
				near = minf(near, t.center.distance_to(at))
	return clampf(remap(near, FREE, FREE * 2.5, 1.0, FAR), 1.0, FAR) * float(Omg.rule("land_cost"))


# ---------------------------------------------------------------- Formen

## Führt einen Pinselstrich aus. `to` ist je nach Werkzeug Zielhöhe oder Endpunkt.
func shape(what: String, at: Vector3, to: Vector3, r: float, strong: float, new: bool, who: int) -> bool:
	if not allowed():
		return false
	var purse := Omg.mod("miracles")
	if purse != null and purse.power < 1.0:
		return _no(who, "miracles.too_weak")
	var k: Dictionary = info[what]
	var plan := _plan(what, at, to, r, strong * float(k.get("rate", 1.0)))
	var price: float = plan.work * k.price * dear(at)
	if plan.work <= 0.001:
		return _no(who, plan.get("fault", "land.fault.kept"))
	if purse != null and price > purse.power:
		return _no(who, "miracles.too_weak")
	var s := _stroke(what, new or k.get("drag", false) or k.get("once", false), who)
	for i in plan.h:
		if not s.was.has(i):
			s.was[i] = _ground.heights[i]
		s.now[i] = plan.h[i]
	for i in plan.paint:
		if not s.paint.has(i):
			s.paint[i] = _ground.soil(i)
	_ground.put(plan.h, plan.paint)
	if what == "pond":
		s.pond = plan.pond
		_ground.add_pond(plan.pond)
		_shore(plan.pond)
		_block(plan.pond, 1)
	if what == "road" and Omg.mod("settlement") != null:
		Omg.mod("settlement").people.mark_road(at.x, at.z, r * 0.5, 1)
	s.spent += price
	if purse != null:
		purse.power -= price
	_after(at, to if k.get("drag", false) else at, r)
	if new or k.get("drag", false) or k.get("once", false):
		Omg.events.send("land_shaped", {"tool": what, "pos": at, "who": who})
	return true


func _no(who: int, key: String) -> bool:
	if who == Omg.actions.me and Time.get_ticks_msec() / 1000.0 > _told:
		_told = Time.get_ticks_msec() / 1000.0 + 3.0
		Omg.events.send("notice", {"key": key, "args": {}, "tone": "bad"})
	return false


func _stroke(what: String, new: bool, who: int) -> Dictionary:
	if not new:
		for i in range(strokes.size() - 1, -1, -1):
			if strokes[i].who == who:
				if strokes[i].tool == what:
					return strokes[i]
				break
	var mine: Array = strokes.filter(func(s: Dictionary) -> bool: return s.who == who)
	if mine.size() >= BACK:
		strokes.erase(mine[0])
	strokes.append({"who": who, "tool": what, "spent": 0.0, "was": {}, "now": {}, "paint": {}, "pond": []})
	return strokes[-1]


## Rechnet aus, was sich ändern würde, ohne etwas zu ändern: {h, paint, work, pond}.
func _plan(what: String, at: Vector3, to: Vector3, r: float, much: float) -> Dictionary:
	var out := {"h": {}, "paint": {}, "work": 0.0, "pond": []}
	var n: int = _ground.n
	var cell: float = _ground.cell
	var half: float = _ground.half
	var hs: PackedFloat32Array = _ground.heights
	var a2 := Vector2(at.x, at.z)
	var line := Vector2(to.x, to.z) - a2
	var ramp := what == "ramp"
	if ramp and line.length() < 4.0:
		return out
	var h0: float = _ground.height(at.x, at.z)
	var h1: float = _ground.height(to.x, to.z)
	var edge := r + (minf(absf(h1 - h0) * 0.4, 8.0) + 3.0 if ramp else 0.0)
	var mid := a2 + line * 0.5 if ramp else a2
	var reach := edge + (line.length() * 0.5 if ramp else 0.0)
	if what == "pond":
		reach = r * 1.35
		var rim := PackedFloat32Array()
		for i in 24:
			rim.append(_ground.height(at.x + cos(i * TAU / 24) * r * 1.1, at.z + sin(i * TAU / 24) * r * 1.1))
		rim.sort()
		if rim[23] - rim[0] > r * 0.8:
			out.fault = "land.fault.steep"
			return out
		# Am Hang wird die Talseite zum Damm aufgeschüttet, neben Geschütztem nur gegraben.
		h0 = maxf((rim[0] if _kept(mid, reach, what).size() > 0 else minf(rim[8], rim[0] + 3.0)) - 0.35, 0.0)
		out.pond = [at.x, h0, at.z, r, r]
	var keep := _kept(mid, reach, what)
	var u0 := clampi(floori((mid.x - reach + half) / cell), 1, n - 2)
	var u1 := clampi(ceili((mid.x + reach + half) / cell), 1, n - 2)
	var v0 := clampi(floori((mid.y - reach + half) / cell), 1, n - 2)
	var v1 := clampi(ceili((mid.y + reach + half) / cell), 1, n - 2)
	var area := cell * cell
	var paint: bool = info[what].group == "paint"
	for v in range(v0, v1 + 1):
		for u in range(u0, u1 + 1):
			var p := Vector2(u * cell - half, v * cell - half)
			var k := v * n + u
			var h := hs[k]
			var w := 0.0
			var goal := h
			if ramp:
				var t := clampf((p - a2).dot(line) / line.length_squared(), 0.0, 1.0)
				w = 1.0 - smoothstep(r, edge, p.distance_to(a2 + line * t))
				goal = lerpf(h0, h1, t)
			elif what == "pond":
				var d := p.distance_to(a2) / r
				if d < 1.0:
					goal = minf(h, h0 - minf(r * 0.22, 3.2) * (1.0 - d * d) - 0.12)
					w = 1.0
				elif d < 1.35:
					goal = maxf(h, h0 + 0.35)
					w = 1.0 - smoothstep(1.15, 1.35, d)
			else:
				var d := p.distance_to(a2) / r
				if d >= 1.0:
					continue
				w = (1.0 - d * d) * (1.0 - d * d)
				match what:
					"raise": goal = h + 1.0
					"lower": goal = h - 1.0
					"smooth", "road": goal = (hs[k - 1] + hs[k + 1] + hs[k - n] + hs[k + n] + hs[k - n - 1] + hs[k + n + 1] + hs[k - n + 1] + hs[k + n - 1]) * 0.125
					"level": goal = to.y
					"terrace":
						var f := h / TERRACE
						goal = (floorf(f) + smoothstep(0.7, 1.0, f - floorf(f))) * TERRACE
				w = (w if what in ["raise", "lower"] else minf(w * 1.6, 1.0)) * much
			if w <= 0.001:
				continue
			for q in keep:
				w *= smoothstep(q.z, q.z + 5.0, p.distance_to(Vector2(q.x, q.y)))
			if w <= 0.001 or _ground.levels[k] > 0.0 and h < _ground.levels[k]:
				continue
			if paint:
				var c: Array = _ground.soil(k)
				var ground: Color = c[0]
				var cover: Color = c[1]
				match what:
					"road":
						ground.g = maxf(ground.g, minf(w * 2.2, 1.0))
						cover.r *= 1.0 - minf(w * 1.6, 1.0)
					"meadow":
						ground = Color(ground.r, ground.g * (1.0 - w), ground.b * (1.0 - w), ground.a * (1.0 - w))
						cover = Color(lerpf(cover.r, 1.0, w), cover.g * (1.0 - w), cover.b, cover.a * (1.0 - w))
					"sand":
						ground = Color(ground.r * (1.0 - w), ground.g, lerpf(ground.b, 1.0, w), ground.a * (1.0 - w))
						cover.r *= 1.0 - w
				var moved := absf(ground.g - c[0].g) + absf(ground.b - c[0].b) + absf(ground.a - c[0].a) + absf(cover.r - c[1].r)
				if moved > 0.004:
					out.paint[k] = [ground, cover]
					out.work += moved * area
				if what != "road":
					continue
				w *= 0.5
			var y: float = clampf(lerpf(h, goal, minf(w, 1.0)), maxf(_ground.origin(k) - MOST, LOW), minf(_ground.origin(k) + MOST, HIGH))
			if absf(y - h) > 0.002:
				out.h[k] = y
				out.work += absf(y - h) * area
	return out


## Geschützte Kreise im Umkreis: Gebäude, Felder und Ufer. Wege dürfen näher heran.
func _kept(at: Vector2, r: float, what: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var p := Vector3(at.x, 0, at.y)
	var build := Omg.mod("structures")
	if build != null:
		for id in build.near(p, r + 12.0):
			var b: Object = build.list[id]
			out.append(Vector3(b.at.origin.x, b.at.origin.z, b.radius * (0.7 if what == "road" else 1.0) - (2.5 if what == "road" else 0.0)))
	var town := Omg.mod("settlement")
	if town != null:
		for f in town.fields:
			if Vector2(f.at.x, f.at.z).distance_to(at) < r + 20.0:
				out.append(Vector3(f.at.x, f.at.z, 12.0))
	for b in _banks:
		if Vector2(b.x, b.y).distance_to(at) < r + b.z + 5.0:
			out.append(b)
	return out


## Was auf dem Boden steht, geht mit; was unter Wasser gerät, vergeht.
func _after(a: Vector3, b: Vector3, r: float) -> void:
	var mid := (a + b) * 0.5
	var reach := r * 1.4 + a.distance_to(b) * 0.5 + 6.0
	var flora := Omg.mod("flora")
	if flora != null:
		for id in flora.around(mid, reach):
			var p: Vector3 = flora.pos[id]
			if _ground.water(p.x, p.z) - _ground.height(p.x, p.z) > 0.35 and flora.kinds[flora.kind[id]] != "reed" and not flora.props(id).has("stone"):
				flora.take(id)
	for t in Omg.mod("things").list:
		if is_instance_valid(t) and not t.held and Vector2(t.global_position.x - mid.x, t.global_position.z - mid.z).length() < reach:
			var y: float = _ground.height(t.global_position.x, t.global_position.z)
			if t.global_position.y < y:
				t.global_position.y = y + 0.15
			t.sleeping = false


func _block(l: Array, on: int) -> void:
	if Omg.mod("settlement") != null:
		Omg.mod("settlement").people.mark_block(l[0], l[2], l[3] * 0.95, on)


## Nimmt den letzten Strich eines Spielers zurück, soweit dort seither nichts anderes geschah.
func undo(who: int) -> bool:
	for i in range(strokes.size() - 1, -1, -1):
		var s: Dictionary = strokes[i]
		if s.who != who:
			continue
		strokes.remove_at(i)
		var back := {}
		for k in s.was:
			if is_equal_approx(_ground.heights[k], s.now[k]):
				back[k] = s.was[k]
		var keep: Array[Vector3] = []
		if s.pond.size() > 0:
			_ground.drop_pond(s.pond)
			_block(s.pond, 0)
			_shores()
		var build := Omg.mod("structures")
		if build != null and back.size() > 0:
			var box := _box(back.keys())
			for id in build.near(Vector3(box.get_center().x, 0, box.get_center().y), box.size.length() * 0.5 + 10.0):
				keep.append(Vector3(build.list[id].at.origin.x, build.list[id].at.origin.z, build.list[id].radius))
			for k in back.keys():
				var p := _spot(k)
				if keep.any(func(q: Vector3) -> bool: return p.distance_to(Vector2(q.x, q.y)) < q.z):
					back.erase(k)
		_ground.put(back, s.paint)
		if back.size() > 0:
			var b := _box(back.keys())
			var c := Vector3(b.get_center().x, 0, b.get_center().y)
			_after(c, c, b.size.length() * 0.5)
		if Omg.mod("miracles") != null:
			Omg.mod("miracles").add_power(s.spent)
		return true
	return false


func _spot(k: int) -> Vector2:
	return Vector2((k % int(_ground.n)) * _ground.cell - _ground.half, (k / int(_ground.n)) * _ground.cell - _ground.half)


func _box(keys: Array) -> Rect2:
	var b := Rect2(_spot(keys[0]), Vector2.ZERO)
	for k in keys:
		b = b.expand(_spot(k))
	return b


# ---------------------------------------------------------------- Hand

func arm(what: String) -> void:
	var hand := Omg.mod("hand")
	var again := what == tool
	if hand == null or hand.held != null or not allowed():
		return
	drop()
	if again:
		return
	if Omg.mod("miracles") != null:
		Omg.mod("miracles").disarm()
	if Omg.mod("plans") != null:
		Omg.mod("plans").drop()
	tool = what
	radius = info[what].size[2]
	hand.capture = _touch


func drop() -> void:
	if tool != "" and Omg.mod("hand") != null and Omg.mod("hand").capture == _touch:
		Omg.mod("hand").capture = Callable()
	tool = ""
	_from = Vector3.INF


func _touch(phase: String, at: Vector3) -> void:
	if tool == "":
		return
	var k: Dictionary = info[tool]
	match phase:
		"press":
			_from = _ground.on(at.x, at.z)
			_new = true
			_due = 0.0
		"release":
			if _from != Vector3.INF and (k.get("drag", false) or k.get("once", false)):
				_send(_from if k.get("drag", false) else at, at)
			_from = Vector3.INF


func _send(at: Vector3, to: Vector3) -> void:
	Omg.actions.request("shape", {"tool": tool, "at": at, "to": to, "radius": radius, "power": power, "new": _new})
	_new = false


func _process(delta: float) -> void:
	if tool == "":
		return
	var hand := Omg.mod("hand")
	if hand == null or not hand.enabled or hand.capture != _touch:
		drop()
		return
	_due -= delta
	if _from != Vector3.INF and _due <= 0.0 and not info[tool].get("drag", false) and not info[tool].get("once", false):
		_due = 0.125
		var at: Vector3 = hand.spot
		if _ground.inside(at.x, at.z):
			_send(at, Vector3(at.x, _from.y, at.z))


## Voraussichtliche Kosten am Zeiger, für Rampe und Teich genau, sonst je Sekunde.
func quote(at: Vector3) -> float:
	var k: Dictionary = info[tool]
	if k.get("drag", false) and _from == Vector3.INF:
		return 0.0
	var from := _from if k.get("drag", false) else at
	var p := _plan(tool, from, at if k.get("drag", false) else Vector3(at.x, _from.y if _from != Vector3.INF else at.y, at.z), radius, power * float(k.get("rate", 1.0)))
	return p.work * k.price * dear(from) * (1.0 if k.get("drag", false) or k.get("once", false) else 8.0)


func _input(e: InputEvent) -> void:
	if tool == "" or not e is InputEventMouseButton or not e.pressed or not e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	var up := 1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
	if e.shift_pressed:
		radius = clampf(radius * (1.0 + up * 0.1), info[tool].size[0], info[tool].size[1])
	elif e.ctrl_pressed:
		power = clampf(power + up * 0.1, 0.1, 1.0)
	else:
		return
	get_viewport().set_input_as_handled()


func dismiss() -> bool:
	if tool != "":
		drop()
		return true
	if bar != null and bar.is_open():
		bar.open(false)
		return true
	return false


func _unhandled_input(e: InputEvent) -> void:
	var hand := Omg.mod("hand")
	if hand == null or not hand.enabled or Omg.world.is_empty() or bar == null:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_L and not e.ctrl_pressed:
		bar.open(not bar.is_open())
	elif bar.is_open() and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_Z and e.ctrl_pressed:
		Omg.actions.request("shape_undo")
	elif bar.is_open() and (e.is_action_pressed("ui_cancel") or tool != "" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT):
		if tool != "":
			drop()
		else:
			bar.open(false)
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- Speichern

func save_state() -> Dictionary:
	return {"strokes": strokes}


func load_state(s: Dictionary) -> void:
	strokes.assign(s.strokes)
	_shores()
