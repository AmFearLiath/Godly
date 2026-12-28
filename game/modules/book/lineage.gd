class_name OmgLineage
extends Control
## Sternbild der Ahnen: Jedes Tier ist ein Stern, Eltern und Junge verbindet ein goldener Faden. Wer lebt,
## leuchtet warm in seiner Fellfarbe, wer gegangen ist, kühl und fern. Ein Klick wählt aus.

signal picked(id: int)

const MOST := 22                        ## mehr Sterne wären ein Haufen und kein Bild
const R := 33.0

var focus := 0
var life: OmgModule
var _spot: Dictionary = {}              ## Nummer -> Platz 0..1 im Himmelsfeld
var _over := 0
var _state := -1
var _clock := 0.0
var _born := 0.0                        ## 0..1, so weit ist das Bild aufgegangen
var _serif: Font = preload("res://assets/fonts/CrimsonText.ttf")
var _bold: Font = preload("res://assets/fonts/Inter-fett.ttf")
var _signs: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	life = Omg.mod("life")
	if Omg.config.get_value("access/reduced_motion"):
		_born = 1.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	_born = minf(_born + delta / 1.4, 1.0)
	var now := hash([life.book.size(), life.list.keys(), life.chosen, focus])
	if now != _state:
		_state = now
		_order()
	queue_redraw()


# ---------------------------------------------------------------- Ordnung

func _order() -> void:
	var ids := _pick()
	var level: Dictionary = {}
	for id: int in ids:
		level[id] = life.kin.generation(id)
	# Zugezogene ohne Eltern stehen neben ihrem Partner, nicht bei den Urahnen.
	for i in 3:
		for id: int in ids:
			var kids: Array = life.kin.young(id).filter(func(k: int) -> bool: return level.has(k))
			if life.kin.parents(id).is_empty() and not kids.is_empty():
				level[id] = kids.map(func(k: int) -> int: return level[k]).min() - 1
	var rows: Dictionary = {}
	for id: int in ids:
		rows.get_or_add(level[id], []).append(id)
	var keys: Array = rows.keys()
	keys.sort()
	_spot.clear()
	for r in keys.size():
		var row: Array = rows[keys[r]]
		var want: Dictionary = {}
		for id: int in row:
			var up: Array = life.kin.parents(id).filter(func(p: int) -> bool: return _spot.has(p))
			want[id] = 0.5 + 0.01 * (id % 7 - 3) if up.is_empty() else up.reduce(func(sum: float, p: int) -> float: return sum + _spot[p].x, 0.0) / up.size()
		row.sort_custom(func(a: int, b: int) -> bool: return want[a] < want[b] or want[a] == want[b] and a < b)
		# Wer eingeheiratet hat, steht neben dem Partner, und zwar auf der Außenseite der Geschwister.
		for id: int in row.duplicate():
			var up: Array = life.kin.parents(id)
			var to: Array = row.filter(func(o: int) -> bool: return o != id and _couple(id, o))
			if to.is_empty() or up.any(func(p: int) -> bool: return _spot.has(p)) or life.kin.parents(to[0]).is_empty() and to[0] > id:
				continue
			row.erase(id)
			var i: int = row.find(to[0])
			var kin_: Array = row.filter(func(o: int) -> bool: return o == to[0] or life.kin.siblings(to[0]).has(o))
			row.insert(i if kin_.find(to[0]) * 2 < kin_.size() - 1 else i + 1, id)
			want[id] = want[to[0]]
		# Gleichmäßig verteilt, aber so nah wie möglich unter den Eltern.
		var gap := minf(0.21, 0.94 / maxf(row.size(), 1.0))
		var mid: float = clampf(want.values().reduce(func(sum: float, x: float) -> float: return sum + x, 0.0) / row.size(), gap * (row.size() - 1) * 0.5 + 0.03, 0.97 - gap * (row.size() - 1) * 0.5)
		for i in row.size():
			var id: int = row[i]
			var stray := Vector2(sin(id * 12.9), cos(id * 7.7)) * Vector2(0.016, 0.022)
			_spot[id] = Vector2(mid + (i - (row.size() - 1) * 0.5) * gap, (r + 0.5) / keys.size() if keys.size() < 3 else 0.06 + 0.88 * r / (keys.size() - 1)) + stray


func _couple(a: int, b: int) -> bool:
	return life.book.values().any(func(e: Dictionary) -> bool: return a in [e.mother, e.father] and b in [e.mother, e.father]) or life.list.has(a) and life.list[a].mate == b


## Alle Lebenden und die Verwandten des gewählten Tiers; bei Platzmangel fallen die Fernsten weg.
func _pick() -> Array:
	var out: Array = []
	var next: Array = [focus]
	while not next.is_empty() and out.size() < MOST:
		var id: int = next.pop_front()
		if id in out or not life.book.has(id):
			continue
		out.append(id)
		next.append_array(life.kin.parents(id) + life.kin.young(id))
	for id: int in life.list:
		if not id in out and out.size() < MOST + 6:
			out.append(id)
	out.sort()
	return out


func field() -> Rect2:
	return Rect2(size.x * 0.36, 92.0, size.x * 0.60, maxf(size.y - 330.0, 200.0))


func at(id: int) -> Vector2:
	var f := field()
	return f.position + _spot[id] * f.size


# ---------------------------------------------------------------- Bedienung

func _hit(p: Vector2) -> int:
	for id: int in _spot:
		if at(id).distance_to(p) < R + 12.0:
			return id
	return 0


func _has_point(p: Vector2) -> bool:
	return _hit(p) > 0


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_over = _hit(e.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _hit(e.position) > 0:
		accept_event()
		focus = _hit(e.position)
		picked.emit(focus)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_over = 0


# ---------------------------------------------------------------- Zeichnen

func _draw() -> void:
	# Zwischen Weltende und Schließen des Buchs gibt es die Ahnen nicht mehr.
	if not _spot.keys().all(func(id: int) -> bool: return life.book.has(id)):
		return
	var done: Dictionary = {}
	for id: int in _spot:
		var up: Array = life.kin.parents(id).filter(func(p: int) -> bool: return _spot.has(p))
		if up.is_empty():
			continue
		var from := at(up[0])
		if up.size() == 2:
			var other := at(up[1])
			var pair := "%d:%d" % [mini(up[0], up[1]), maxi(up[0], up[1])]
			if not done.has(pair):
				done[pair] = true
				_thread([from, from.lerp(other, 0.5) + Vector2(0, 12), other], 1.6, up.all(func(p: int) -> bool: return life.list.has(p)))
			from = from.lerp(other, 0.5) + Vector2(0, 9)
		var to := at(id)
		_thread([from, Vector2(from.x, lerpf(from.y, to.y, 0.55)), Vector2(to.x, lerpf(from.y, to.y, 0.5)), to], 2.2, life.list.has(id))
	for id: int in life.list:
		var m: int = life.list[id].mate
		if _spot.has(id) and _spot.has(m) and id < m and not done.has("%d:%d" % [id, m]):
			_thread([at(id), at(id).lerp(at(m), 0.5) + Vector2(0, 12), at(m)], 1.6, true)
	for id: int in _spot:
		_star(id)


## Weicher Faden mit wandernden Funken.
func _thread(p: Array, wide: float, warm: bool) -> void:
	var line := PackedVector2Array()
	var n := 26
	var upto := int(n * clampf(_born * 1.6 - 0.3, 0.0, 1.0))
	if upto < 2:
		return
	for i in upto + 1:
		var t := float(i) / n
		var q := p.duplicate()
		while q.size() > 1:
			for k in q.size() - 1:
				q[k] = q[k].lerp(q[k + 1], t)
			q.pop_back()
		line.append(q[0])
	var tint := Color(1.0, 0.82, 0.47) if warm else Color(0.66, 0.78, 1.0)
	draw_polyline(line, Color(tint, 0.10), wide * 5.0, true)
	draw_polyline(line, Color(tint, 0.72 if warm else 0.42), wide, true)
	var s := line[int(fposmod(_clock * 7.0 + p[0].x, float(line.size())))]
	draw_circle(s, 2.6, Color(1, 1, 1, 0.8), true, -1.0, true)


func _star(id: int) -> void:
	var b: Dictionary = life.book[id]
	var c := at(id)
	var alive: bool = life.list.has(id)
	var on := id == focus
	var k := clampf(_born * 2.2 - 0.12 * (absi(id * 7) % 9), 0.0, 1.0)
	var r := (R + (7.0 if on else 3.0 if id == _over else 0.0)) * (1.0 if alive else 0.8) * smoothstep(0.0, 1.0, k)
	if r < 1.0:
		return
	var beat := 0.85 + 0.15 * sin(_clock * 1.7 + id * 2.3)
	var glow := Color(1.0, 0.80, 0.42) if alive else Color(0.62, 0.78, 1.0)
	for i in 6:
		draw_circle(c, r + 4.0 + i * (7.0 if on else 5.0), Color(glow, (0.085 if on else 0.05) * beat), true, -1.0, true)
	# Vier lange Strahlen machen aus der Münze einen Stern.
	for i in 4:
		var d := Vector2.from_angle(i * PI * 0.5)
		var far := r * (1.95 if on else 1.6) * beat
		draw_polygon(PackedVector2Array([c + d * far, c + d.orthogonal() * r * 0.16, c - d.orthogonal() * r * 0.16]), PackedColorArray([Color(glow, 0.0), Color(glow, 0.75), Color(glow, 0.75)]))
	draw_circle(c, r, Color("0d1128"), true, -1.0, true)
	var coat: Color = b.get("coat", Color("8a7f74"))
	if not alive:
		coat = coat.lerp(Color("aebde0"), 0.62)
	draw_circle(c, r - 3.5, coat.darkened(0.42), true, -1.0, true)
	draw_circle(c + Vector2(-r, -r) * 0.10, r * 0.72, coat.darkened(0.12), true, -1.0, true)
	draw_circle(c + Vector2(-r, -r) * 0.20, r * 0.42, coat.lightened(0.16), true, -1.0, true)
	if b.kind == "ringel":
		for i in 3:
			draw_arc(c, r * (0.86 - i * 0.2), 0.35, 1.5, 16, Color("fff2d6", 0.75), 3.0, true)
	draw_arc(c, r, 0.0, TAU, 64, Color(glow.lightened(0.25 if on else 0.0), 0.95), 3.0 if on else 2.2, true)
	var g: OmgGlyph = _signs.get(id)
	if g == null:
		g = OmgGlyph.make("paw", 30)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(g)
		_signs[id] = g
	g.visible = true
	g.tint = Color(0.06, 0.04, 0.05, 0.85) if coat.get_luminance() > 0.35 else Color(1.0, 0.93, 0.80, 0.9)
	g.size = Vector2.ONE * r * 1.05
	g.position = c - g.size * 0.5
	g.queue_redraw()
	if life.own() != null and life.own().id == id:
		_crown(c - Vector2(0, r + 13.0), 13.0)
	var tint := Color("ffedc4") if alive else Color("c3d2f4")
	_words(c + Vector2(0, r + 25.0), b.name, _serif, 26 if on else 22, tint)
	_words(c + Vector2(0, r + 43.0), when(id), _bold, 14, Color(tint, 0.82))


## Alter der Lebenden, Lebensjahre der Gegangenen.
func when(id: int) -> String:
	var b: Dictionary = life.book[id]
	if life.list.has(id):
		var c: OmgCreature = life.list[id]
		return OmgLoc.t("book.lineage.age", {"n": OmgKin.years(c)}) if c.lived >= OmgKin.year() else OmgLoc.t("book.lineage.days", {"n": floori(c.lived)})
	return OmgLoc.t("book.lineage.was", {"n": b.years}) if b.has("years") else OmgLoc.t("book.lineage.gone")


func _crown(c: Vector2, r: float) -> void:
	var gold := Color("ffd873")
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.45), c + Vector2(-r * 1.1, -r * 0.45), c + Vector2(-r * 0.5, r * 0.02), c + Vector2(0, -r * 0.8), c + Vector2(r * 0.5, r * 0.02), c + Vector2(r * 1.1, -r * 0.45), c + Vector2(r, r * 0.45)]), gold)
	for x in [-1.1, 0.0, 1.1]:
		draw_circle(c + Vector2(x * r, -r * (0.8 if x == 0.0 else 0.45)), 2.6, Color("fff6d8"), true, -1.0, true)


func _words(p: Vector2, words: String, font: Font, px: int, tint: Color) -> void:
	p.x -= font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5
	draw_string_outline(font, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(0.02, 0.02, 0.07, 0.8))
	draw_string(font, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
