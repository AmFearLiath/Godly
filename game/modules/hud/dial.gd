class_name OmgDial
extends Control
## Zeigt Gesinnung und Glaubenskraft in einem Rund: außen die drei Seiten, innen die Kraft.

var power := 0.0
var shown := 0.0
var limit := 300.0


func _init() -> void:
	custom_minimum_size = Vector2(104, 104)


func _process(delta: float) -> void:
	shown = lerpf(shown, power, 1.0 - exp(-delta * 6.0))
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 4.0
	var w: Vector3 = Omg.look.weights
	draw_circle(c, r, Color(Omg.look.color("panel"), 0.94))
	var from := -PI / 2
	for part in [[w.x, Color("#f2c45c")], [w.y, Color("#6f9fb4")], [w.z, Color("#d8432b")]]:
		if part[0] > 0.004:
			draw_arc(c, r - 4.0, from, from + TAU * part[0], 48, part[1], 8.0, true)
			from += TAU * part[0]
	draw_arc(c, r, 0, TAU, 64, Omg.look.color("metal"), 2.0, true)
	# Kraft als Füllstand einer Kugel
	var q := r - 13.0
	draw_circle(c, q, Color(Omg.look.color("panel_deep").darkened(0.45), 1.0))
	var level := clampf(shown / limit, 0.0, 1.0)
	var top := c.y + q - level * q * 2.0
	var pts := PackedVector2Array()
	var t := Time.get_ticks_msec() * 0.002
	for i in 25:
		var x := -q + q * 2.0 * i / 24.0
		var y := top + sin(x * 0.12 + t) * 2.2 * sin(level * PI)
		var edge := sqrt(maxf(q * q - x * x, 0.0))
		pts.append(c + Vector2(x, clampf(y - c.y, -edge, edge)))
	for i in 25:
		var x := q - q * 2.0 * i / 24.0
		pts.append(c + Vector2(x, sqrt(maxf(q * q - x * x, 0.0))))
	if level > 0.01:
		var glow: Color = Omg.look.color("glow")
		for i in 24:
			var quad := PackedVector2Array([pts[i], pts[i + 1], pts[48 - i], pts[49 - i]])
			if quad[0].distance_to(quad[3]) + quad[1].distance_to(quad[2]) > 0.6 and not Geometry2D.triangulate_polygon(quad).is_empty():
				draw_colored_polygon(quad, glow)
	draw_arc(c + Vector2(-q * 0.12, -q * 0.12), q * 0.72, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, 0.35), 3.0, true)
	var font: Font = load("res://assets/fonts/Inter-schwer.ttf")
	var text := str(int(shown))
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 24)
	draw_string_outline(font, c + Vector2(-ts.x / 2, 8.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0, 0, 0, 0.65))
	draw_string(font, c + Vector2(-ts.x / 2, 8.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
