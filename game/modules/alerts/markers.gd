extends CanvasLayer
## Siegel über dem Ort und am Bildrand. Der Kern zeigt den Anlass, der Rahmen die Gesinnung.
## Marken über einem nahen Ort lassen die Maus durch, damit man dort weiter zielen und greifen kann.

const Patina := preload("res://modules/hud/patina.gd")
const SIZE := 46.0
const EDGE := 58.0                      ## Abstand der Randpfeile vom Bildrand
const TOP := 118.0
const FOOT := 132.0
const NEAR := 110.0                     ## näher als das gilt der Ort als schon besucht

var alerts: OmgAlerts
var _root: Control
var _marks: Dictionary = {}


func _ready() -> void:
	layer = 4
	_root = Control.new()
	_root.theme = Patina.skin()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.add_to_group("omg_skin")


func _process(_delta: float) -> void:
	var hud := Omg.mod("hud")
	visible = alerts.on() and (hud == null or hud.shown)
	var cam := get_viewport().get_camera_3d()
	if not visible or cam == null:
		return
	for id in _marks.keys():
		if not alerts.list.has(id):
			_marks[id].queue_free()
			_marks.erase(id)
	var taken: Array[Vector2] = []
	for a in alerts.view():
		if not _marks.has(a.id):
			_marks[a.id] = Mark.new()
			_marks[a.id].setup(alerts, a)
			_root.add_child(_marks[a.id])
		_place(_marks[a.id], a, cam, taken)


func _place(m: Mark, a: Dictionary, cam: Camera3D, taken: Array[Vector2]) -> void:
	var far := cam.global_position.distance_to(a.pos)
	var up := (5.0 if a.level == 0 else 9.0) + far * 0.05
	var back := cam.is_position_behind(a.pos + Vector3.UP * up)
	var p := cam.unproject_position(a.pos + Vector3.UP * up)
	var room := Rect2(Vector2(EDGE, TOP), _root.size - Vector2(EDGE * 2.0, TOP + FOOT))
	m.away = back or not room.has_point(p)
	m.visible = not (m.away and a.level == 0)
	if not m.visible:
		return
	if m.away:
		var mid := _root.size * 0.5
		var dir := (p - mid) * (-1.0 if back else 1.0)
		dir = dir.normalized() if dir.length() > 1.0 else Vector2.DOWN
		var half := room.size * 0.5
		var c := room.get_center()
		p = c + dir * minf(half.x / maxf(absf(dir.x), 0.01), half.y / maxf(absf(dir.y), 0.01))
		p = _clear(p)
		m.dir = dir
		# Vom ersten freien Platz aus abwechselnd nach beiden Seiten suchen.
		var anchor := p
		var axis := Vector2.DOWN if absf(p.x - c.x) > half.x * 0.78 else Vector2.RIGHT
		for i in 12:
			if not taken.any(func(q: Vector2) -> bool: return q.distance_to(p) < SIZE + 6.0):
				break
			var shift := (SIZE + 10.0) * (1 + floorf(i * 0.5)) * (1.0 if i % 2 == 0 else -1.0)
			p = _clear((anchor + axis * shift).clamp(room.position, room.end))
		taken.append(p)
	m.far = far
	m.show_(a, p, alerts.clock - a.born < OmgAlerts.FRESH)


## Neben den Köpfen Platz für die Sprechblasen lassen, ebenso für Karte und Aufgaben.
func _clear(p: Vector2) -> Vector2:
	var hud := Omg.mod("hud")
	var guide := Omg.mod("advisors")
	var left := p.x < _root.size.x * 0.5
	if guide and guide.figures.has("good") and guide.figures.good.visible:
		if p.x < _root.size.x * 0.22 or p.x > _root.size.x * 0.78:
			p.y = minf(p.y, _root.size.y * 0.425)
	if left and hud and hud._atlas and hud._atlas.visible:
		var map_rect: Rect2 = hud._atlas.get_global_rect().grow(SIZE * 0.68)
		if map_rect.has_point(p): p.x = map_rect.end.x
	if hud != null and hud.side != null:
		var r: Rect2 = hud.side.get_global_rect().grow(SIZE * 0.6)
		if r.has_point(p):
			p.x = r.position.x if r.end.y > _root.size.y * 0.6 else p.x
			p.y = p.y if r.end.y > _root.size.y * 0.6 else r.end.y
	return p


class Mark extends Button:
	var away := false
	var dir := Vector2.DOWN
	var far := 0.0
	var tone := ""
	var level := 1
	var _icon: OmgGlyph
	var _text: PanelContainer
	var _label: Label

	func setup(alerts_: OmgAlerts, a: Dictionary) -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		size = Vector2.ONE * SIZE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pressed.connect(func() -> void: alerts_.open(a.id))
		_icon = OmgGlyph.make(a.sign, 24.0)
		_icon.size = Vector2.ONE * 24.0
		_icon.position = Vector2.ONE * (SIZE - 24.0) * 0.5
		add_child(_icon)
		_text = PanelContainer.new()
		_text.theme_type_variation = "Card"
		_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_text)
		_label = OmgStyle.label("", "Small")
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_text.add_child(_label)

	func show_(a: Dictionary, p: Vector2, fresh: bool) -> void:
		tone = a.tone
		level = a.level
		var small := 0.72 if level == 0 else 1.0
		scale = Vector2.ONE * small
		position = (p - Vector2.ONE * SIZE * 0.5 * small).round()
		mouse_filter = Control.MOUSE_FILTER_STOP if away or a.has("open") or far > NEAR and level > 0 else Control.MOUSE_FILTER_IGNORE
		modulate.a = 1.0 if away or far > NEAR or level == 0 else 0.8
		if _icon.kind != a.sign:
			_icon.kind = a.sign
			_icon.queue_redraw()
		_label.text = OmgLoc.t(a.text, a.args) + ("  ·  N" if level >= OmgAlerts.BELL and away else "")
		_text.visible = is_hovered() or fresh and level > 0
		if _text.visible:
			_text.reset_size()
			var room := get_parent_area_size()
			var x := SIZE + 8.0 if p.x < room.x * 0.5 else -_text.size.x - 8.0
			if not away:
				x = (SIZE - _text.size.x) * 0.5
			var y := (SIZE - _text.size.y) * 0.5 if away else -_text.size.y - 6.0
			var pad := Vector2.ONE * 6.0
			var origin := position + Vector2(x, y) * small
			_text.position = (origin.clamp(pad, room - pad - _text.size * small) - position) / small
		queue_redraw()

	func _draw() -> void:
		var c := Vector2.ONE * SIZE * 0.5
		var l := Omg.look
		var metal := l.color("metal_edge").lerp(Color("ffd377"), 0.28)
		var gold := metal.lightened(0.52)
		var base := Color("111225")
		var ring := Color("ff6745") if tone == "bad" else Color("98ee91") if tone == "good" else Color("ffcf68")
		var pulse: bool = level >= OmgAlerts.BELL and not Omg.config.get_value("access/reduced_motion")
		if pulse:
			var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * (0.005 if level > 2 else 0.003))
			draw_arc(c, 24.0 + beat * 6.0, 0.0, TAU, 48, Color(ring, 0.42 - beat * 0.32), 2.0, true)
		var way := dir if away else Vector2.DOWN
		var side := way.orthogonal()
		var reach := 41.0 if away else 34.0
		# Gefasste Pfeilspitze mit heller und schattiger Facette.
		draw_colored_polygon(PackedVector2Array([c + way * (reach + 2.5), c + way * 12.0 + side * 16.0, c + way * 12.0 - side * 16.0]), base)
		for sign_ in [-1.0, 1.0]:
			var wing: Vector2 = side * sign_
			var shade := gold if sign_ < 0.0 else metal
			draw_colored_polygon(PackedVector2Array([c + way * reach, c + way * 12.0 + wing * 14.0, c + way * 16.0]), shade)
			draw_colored_polygon(PackedVector2Array([c + way * (reach - 5.0), c + way * 18.0 + wing * 6.0, c + way * 18.0]), ring if sign_ < 0.0 else ring.darkened(0.27))
		draw_circle(c + Vector2.DOWN, 23.8, Color("0c0715d9"), true, -1.0, true)
		# Kleine Blätter oder lange Spitzen. Der Warnfarbton bleibt frei davon.
		for i in 8:
			var u := Vector2.from_angle(i * TAU / 8.0)
			if u.dot(way) > 0.8: continue
			var span := u.orthogonal() * (2.7 + 1.9 * l.weights.x)
			var tip := c + u * (24.5 + 2.0 * l.weights.x + 5.0 * l.weights.z)
			draw_polygon(PackedVector2Array([c + u * 19.0 - span, tip + span * l.weights.x, c + u * 19.0 + span]), PackedColorArray([metal, gold, l.color("mount")]))
		draw_circle(c, 21.8, base.lerp(ring, 0.14 if is_hovered() else 0.045), true, -1.0, true)
		draw_arc(c, 21.0, 0.0, TAU, 48, metal, 2.2, true)
		draw_arc(c, 21.0, PI, TAU, 24, gold, 1.6, true)
		draw_arc(c, 17.5, 0.0, TAU, 48, ring, 2.5 if level >= OmgAlerts.BELL else 1.5, true)
		draw_arc(c, 15.0, PI * 1.04, PI * 1.57, 14, Color("fff3d280"), 1.0, true)
