class_name OmgPlates
extends Control
## Schilder über den Dörfern (Name, wem es glaubt) und Pfeile am Rand zu den Zielen.

const Patina = preload("res://modules/hud/patina.gd")
const GOLD := Color(1.0, 0.80, 0.36)
const RED := Color(0.93, 0.27, 0.18)
var reserved: Control
const BLUE := Color(0.55, 0.80, 1.0)


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	var cam_ := Omg.mod("camera")
	var town := Omg.mod("settlement")
	if cam_ == null or town == null or Omg.world.is_empty():
		return
	var cam: Camera3D = cam_.node
	var font := get_theme_font("font", "Heading")
	var faith := Omg.mod("faith")
	for t in town.towns:
		if Omg.mod("discovery") != null and not Omg.mod("discovery").knows(t.center):
			continue
		var at: Vector3 = t.center + Vector3.UP * 24.0
		var d := cam.global_position.distance_to(at)
		if d < 95.0 or cam.is_position_behind(at):
			continue
		var fade := clampf((d - 95.0) / 40.0, 0.0, 1.0)
		var p := cam.unproject_position(at)
		var wide := maxf(font.get_string_size(t.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 26.0, 116.0)
		if faith == null or not faith.grip.has(t.id) or p.x < -wide or p.x > size.x + wide:
			continue
		var r := Rect2(p - Vector2(wide / 2, 20), Vector2(wide, 40))
		if reserved and reserved.get_rect().grow(5.).intersects(r):
			r.position.y = reserved.get_rect().end.y+6.
		var tint := Color({0: GOLD, 1: RED}.get(t.god, Color(0.7, 0.72, 0.74)), fade)
		OmgBand.strip(get_canvas_item(), r.grow_individual(26, 0, 26, 0), Color(Omg.look.color("panel"), 0.78 * fade), 40.0, 40.0)
		for y in [r.position.y, r.end.y - 1.5]:
			OmgBand.strip(get_canvas_item(), Rect2(r.position.x - 26, y, r.size.x + 52, 1.5), tint, 60.0, 60.0)
		draw_string(font, r.position + Vector2(0, 22), t.name, HORIZONTAL_ALIGNMENT_CENTER, wide, 21, Color(Color("ffe7b4"), fade))
		var g: Array = faith.grip[t.id]
		var bar := Rect2(r.position + Vector2(12, 28), Vector2(wide - 24, 5))
		draw_rect(bar.grow(1.), Color(Omg.look.color("rim_shadow"),fade))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * g[0], 5)), Color(GOLD, fade))
		draw_rect(Rect2(bar.position + Vector2(bar.size.x * (1.0 - g[1] * (1.0 - g[0])), 0), Vector2(bar.size.x * g[1] * (1.0 - g[0]), 5)), Color(RED, fade))
	var q := Omg.mod("quests")
	if q == null or not q.go:
		return
	for id in q.open:
		var at: Vector3 = q.way(id)
		if at.is_finite():
			_arrow(cam, at + Vector3.UP * 3.0, BLUE if q.data[id].get("side", false) else GOLD)


## Pfeil am Bildrand, sobald das Ziel nicht im Bild ist.
func _arrow(cam: Camera3D, at: Vector3, tint: Color) -> void:
	var p := cam.unproject_position(at)
	var back := cam.is_position_behind(at)
	var mid := size / 2
	if not back and Rect2(Vector2.ZERO, size).grow(-30.0).has_point(p):
		return
	var dir := (p - mid) * (-1.0 if back else 1.0)
	if dir.length() < 1.0:
		dir = Vector2.DOWN
	var room := mid - Vector2(64, 129)
	var k := minf(room.x / maxf(absf(dir.x), 0.01), room.y / maxf(absf(dir.y), 0.01))
	p = mid + dir * k
	dir = dir.normalized()
	var side := dir.orthogonal()
	var push := 0. if Omg.config.get_value("access/reduced_motion") else 3.0 * sin(Time.get_ticks_msec() * 0.005)
	p += dir * push
	draw_circle(p, 19.0, Color(0.08, 0.09, 0.10, 0.6))
	draw_colored_polygon(PackedVector2Array([p + dir * 13.0, p - dir * 7.0 + side * 9.0, p - dir * 3.0, p - dir * 7.0 - side * 9.0]), tint)
