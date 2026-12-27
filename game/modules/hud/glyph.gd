class_name OmgGlyph
extends Control
## Gezeichnete Zeichen der Oberfläche, scharf in jeder Größe und in der Farbe der Gesinnung.

var kind := ""
var tint := Color.WHITE:
	set(v):
		tint = v
		queue_redraw()


static func make(which: String, size_: float, color := Color.WHITE) -> OmgGlyph:
	var g := OmgGlyph.new()
	g.kind = which
	g.tint = color
	g.custom_minimum_size = Vector2.ONE * size_
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := size * 0.5
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s * 0.5
	var c := tint
	var w := maxf(s * 0.075, 1.5)
	var poly := func(pts: Array, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array(pts.map(func(v: Array) -> Vector2: return p.call(v[0], v[1]))), col)
	match kind:
		"heal":
			poly.call([[-0.2, -0.8], [0.2, -0.8], [0.2, -0.2], [0.8, -0.2], [0.8, 0.2], [0.2, 0.2], [0.2, 0.8], [-0.2, 0.8], [-0.2, 0.2], [-0.8, 0.2], [-0.8, -0.2], [-0.2, -0.2]], c)
		"rain":
			draw_circle(p.call(-0.32, -0.28), s * 0.17, c)
			draw_circle(p.call(0.05, -0.42), s * 0.22, c)
			draw_circle(p.call(0.42, -0.24), s * 0.16, c)
			draw_rect(Rect2(p.call(-0.34, -0.3), Vector2(s * 0.4, s * 0.16)), c)
			for x in [-0.4, 0.0, 0.4]:
				draw_line(p.call(x + 0.08, 0.25), p.call(x - 0.08, 0.75), c, w, true)
		"food":
			for i in 5:
				var a := -PI / 2 + (i - 2) * 0.42
				draw_line(p.call(0.0, 0.8), p.call(cos(a) * 0.95, 0.35 + sin(a) * 1.1), c, w * 0.7, true)
				draw_circle(p.call(cos(a) * 0.85, 0.35 + sin(a) * 1.02), s * 0.085, c)
			draw_line(p.call(-0.3, 0.42), p.call(0.3, 0.42), c, w, true)
		"forest":
			poly.call([[0, -0.9], [0.5, -0.2], [0.24, -0.2], [0.66, 0.42], [-0.66, 0.42], [-0.24, -0.2], [-0.5, -0.2]], c)
			draw_rect(Rect2(p.call(-0.11, 0.42), Vector2(s * 0.11, s * 0.2)), c)
		"fireball":
			draw_circle(p.call(-0.12, 0.24), s * 0.25, c)
			poly.call([[-0.52, -0.02], [-0.1, -0.4], [0.02, -0.12], [0.45, -0.72], [0.36, -0.2], [0.86, -0.42], [0.35, 0.42], [0.0, 0.1]], c)
		"lightning":
			poly.call([[0.2, -0.92], [-0.5, 0.12], [-0.06, 0.12], [-0.22, 0.92], [0.52, -0.2], [0.08, -0.2]], c)
		"people":
			draw_circle(p.call(0, -0.42), s * 0.16, c)
			poly.call([[-0.42, 0.7], [-0.3, 0.02], [0.3, 0.02], [0.42, 0.7]], c)
		"wood":
			draw_line(p.call(-0.6, 0.35), p.call(0.5, -0.3), c, s * 0.2, true)
			draw_circle(p.call(0.5, -0.3), s * 0.13, c.lightened(0.35))
		"stone":
			poly.call([[-0.75, 0.5], [-0.5, -0.3], [0.05, -0.6], [0.6, -0.25], [0.78, 0.5]], c)
		"mood":
			draw_arc(o, s * 0.36, 0, TAU, 28, c, w, true)
			draw_circle(p.call(-0.24, -0.16), s * 0.05, c)
			draw_circle(p.call(0.24, -0.16), s * 0.05, c)
			draw_arc(p.call(0, 0.05), s * 0.17, 0.3, PI - 0.3, 14, c, w, true)
