class_name OmgTriumph
extends Control
## Feierliche Meldung in der Bildmitte, wenn ein Auftrag, eine Geschichte oder ein Ereignis zu Ende ist:
## Strahlenkranz, Wappen, Titel und ein Satz. Sie blendet ein, steht kurz und vergeht von selbst, fängt
## keine Maus und wartet, solange ein Fenster offen ist. Mehrere stellen sich an.
##
## Astra gestaltet hier alles unter „Bild“ frei. Der Ablauf darüber und `proclaim` bleiben.

const TIME := 4.2                       ## Dauer einer Meldung in Sekunden
const ROOM := 4                         ## so viele warten höchstens, die ältesten entfallen
const STALE := 40.0                     ## so lange lohnt eine wartende noch

const CREST := preload("res://modules/shell/sigil.svg")
const GOLD := Color("ffce59")
const PALE := Color("fff5c3")
const EMBER := Color("ff6a2a")
const ASH := Color("ffb48a")

var now: Dictionary = {}                ## {head, title, line, dark}; leer heißt, es ist Ruhe
var _queue: Array[Dictionary] = []
var _time := 0.0
var _calm := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## `head` ist die kleine Zeile darüber, `line` der Satz darunter. `dark` nimmt Glut statt Gold.
func proclaim(head: String, title: String, line := "", dark := false) -> void:
	if not Omg.config.get_value("game/triumph"):
		return
	_queue.append({"head": head, "title": title, "line": line, "dark": dark, "age": 0.0})
	if _queue.size() > ROOM:
		_queue.pop_front()


## Verwirft, was noch wartet; etwa wenn ein Fenster dasselbe feiert.
func hush() -> void:
	_queue.clear()


func waiting() -> int:
	return _queue.size()


func _process(delta: float) -> void:
	for e in _queue:
		e.age += delta
	if now.is_empty():
		_queue = _queue.filter(func(e: Dictionary) -> bool: return e.age < STALE)
		var cam := Omg.mod("camera")
		if _queue.is_empty() or cam != null and not cam.enabled:
			return
		now = _queue.pop_front()
		_time = 0.0
		_calm = Omg.config.get_value("access/reduced_motion")
		if Omg.mod("fx") != null:
			Omg.mod("fx").ui("gong" if now.dark else "level", -7.0)
	_time += delta
	if _time >= TIME:
		now = {}
	modulate.a = smoothstep(0.0, 0.35, _time) * (1.0 - smoothstep(TIME - 0.9, TIME, _time))
	queue_redraw()


# ---------------------------------------------------------------- Bild

func _draw() -> void:
	if now.is_empty():
		return
	var warm: Color = EMBER if now.dark else GOLD
	var pale: Color = ASH if now.dark else PALE
	var ink := Color("2a0f0c") if now.dark else Color("33210f")
	var t := 1.2 if _calm else _time
	var open := 1.0 if _calm else 1.0 - pow(1.0 - clampf(t / 0.7, 0.0, 1.0), 3.0)
	var unit := clampf(size.y / 900.0, 0.62, 1.6)
	var mid := Vector2(size.x * 0.5, size.y * 0.36)
	draw_set_transform(mid, 0.0, Vector2.ONE * unit * lerpf(0.86, 1.0, open))
	_glow(warm, open)
	_rays(warm, pale, t, open)
	_wreath(warm, pale, ink, open)
	draw_texture_rect(CREST, Rect2(-44, -124, 88, 88), false, pale)
	_words(warm, pale, ink, open)
	if not _calm:
		_sparks(pale, t)
	draw_set_transform(Vector2.ZERO)


## Weicher Schein, der auch vor hellem Himmel Halt gibt.
func _glow(warm: Color, open: float) -> void:
	var rim := PackedVector2Array()
	var ink := PackedColorArray()
	for ring: Array in [[Vector2(620, 215), Color(0.04, 0.03, 0.05), 0.62], [Vector2(330, 190), warm, 0.30]]:
		rim.clear()
		ink.clear()
		var steps := 48
		for i in steps:
			var a := Vector2.from_angle(i * TAU / steps) * (ring[0] as Vector2) * open
			var b := Vector2.from_angle((i + 1) * TAU / steps) * (ring[0] as Vector2) * open
			draw_polygon(PackedVector2Array([Vector2.ZERO, a, b]), PackedColorArray([Color(ring[1], ring[2]), Color(ring[1], 0.0), Color(ring[1], 0.0)]))


func _rays(warm: Color, pale: Color, t: float, open: float) -> void:
	var c := Vector2(0, -80)
	for i in 24:
		var a := i * TAU / 24.0 + t * 0.07
		var far := (250.0 if i % 2 else 170.0) * open * (1.0 + 0.10 * sin(t * 2.1 + i * 1.7))
		var wide := 0.060 if i % 2 else 0.034
		var d := Vector2.from_angle(a)
		draw_polygon(PackedVector2Array([c + d.rotated(-wide * 0.5) * 50.0, c + d.rotated(-wide) * far, c + d.rotated(wide) * far, c + d.rotated(wide * 0.5) * 50.0]), PackedColorArray([Color(pale, 0.55), Color(warm, 0.0), Color(warm, 0.0), Color(pale, 0.55)]))


## Zwei Zweige um das Wappen; bei finsteren Taten werden aus den Blättern Dornen.
func _wreath(warm: Color, pale: Color, ink: Color, open: float) -> void:
	var c := Vector2(0, -80)
	draw_arc(c, 56.0, 0.0, TAU, 64, Color(ink, 0.85), 7.0, true)
	draw_arc(c, 56.0, 0.0, TAU, 64, warm, 3.0, true)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var k := float(i) / 8.0
			if k > open:
				break
			var a := PI * 0.5 - side * lerpf(0.18, 2.55, k)
			var at := c + Vector2.from_angle(a) * 72.0
			var along := Vector2.from_angle(a - side * PI * 0.5)
			var out := Vector2.from_angle(a)
			var long := lerpf(25.0, 15.0, k)
			for lean: float in [0.55, -0.45]:
				var tip := at + (along + out * lean).normalized() * long
				var belly := (tip - at).orthogonal() * (0.10 if now.dark else 0.24)
				var leaf := PackedVector2Array([at, (at + tip) * 0.5 + belly, tip, (at + tip) * 0.5 - belly])
				draw_polygon(leaf, PackedColorArray([warm.darkened(0.35), pale, warm, warm.darkened(0.2)]))
				leaf.append(at)
				draw_polyline(leaf, Color(ink, 0.7), 1.2, true)


func _words(warm: Color, pale: Color, ink: Color, open: float) -> void:
	var strong := get_theme_font("font", "Strong")
	var title := get_theme_font("font", "Title")
	var plain := get_theme_font("font", "Label")
	var wide := 760.0
	var put := func(font: Font, y: float, text: String, px: int, tint: Color, edge: int) -> void:
		# Lange Titel werden kleiner statt abgeschnitten.
		while px > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
			px -= 2
		draw_string_outline(font, Vector2(-wide * 0.5, y), text, HORIZONTAL_ALIGNMENT_CENTER, wide, px, edge, Color(ink, 0.92))
		draw_string(font, Vector2(-wide * 0.5, y), text, HORIZONTAL_ALIGNMENT_CENTER, wide, px, tint)
	put.call(strong, 26.0, str(now.head).to_upper(), 17, warm, 7)
	put.call(title, 74.0, now.title, 46, pale, 12)
	# Zierlinie mit Raute
	var reach := 210.0 * open
	for side: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([Vector2(side * 12, 92), Vector2(side * (12 + reach), 93), Vector2(side * 12, 94.5)]), PackedColorArray([pale, Color(warm, 0.0), warm]))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 86), Vector2(7, 93), Vector2(0, 100), Vector2(-7, 93)]), warm)
	if now.line != "":
		put.call(plain, 124.0, now.line, 20, Color.WHITE, 7)


func _sparks(pale: Color, t: float) -> void:
	for i in 26:
		var life := fposmod(t * (0.24 + 0.012 * (i % 7)) + i * 0.137, 1.0)
		var x := sin(i * 12.9898) * 330.0
		var y := lerpf(90.0, -190.0, life) + sin(i * 4.1) * 24.0
		draw_circle(Vector2(x + sin(t * 1.6 + i) * 9.0, y), 1.2 + 1.6 * absf(sin(i * 7.7)), Color(pale, 0.8 * sin(life * PI)), true, -1.0, true)
