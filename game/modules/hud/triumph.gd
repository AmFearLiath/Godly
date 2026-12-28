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
func proclaim(head: String, title: String, line := "", dark := false, emblem := -1) -> void:
	if not Omg.config.get_value("game/triumph"):
		return
	_queue.append({"head": head, "title": title, "line": line, "dark": dark, "age": 0.0, "emblem":emblem})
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
			Omg.mod("fx").ui("triumph_bad" if now.dark else "triumph_good", -7.0)
	_time += delta
	if _time >= TIME:
		now = {}
	modulate.a = smoothstep(0.0, 0.35, _time) * (1.0 - smoothstep(TIME - 0.9, TIME, _time))
	queue_redraw()


# ---------------------------------------------------------------- Bild

const PINION := preload("res://modules/hud/seraph.svg")
const NIGHTFALL := preload("res://modules/hud/eclipse.svg")
const CENTER := Vector2(0,-82)


func _draw() -> void:
	if now.is_empty(): return
	var shade := Color("180b20") if now.dark else Color("0d1738")
	var warm := EMBER if now.dark else GOLD
	var pale := ASH if now.dark else PALE
	var t := 1.65 if _calm else _time
	var bloom := 1.-pow(1.-clampf(t/.72,0.,1.),3.)
	var unit := minf(size.x/930.,minf(size.y/872.,1.62))
	var here := Vector2(size.x*.5,size.y*.40)
	draw_set_transform(here,0.,Vector2.ONE*unit)
	_glow(warm,bloom)
	_rays(warm,pale,t,bloom)
	for side: float in [-1.,1.]:
		var drift := 0. if _calm else .019*sin(t*2.7)
		var flap := side*(.49*(1.-bloom)+drift)
		draw_set_transform(here+CENTER*unit,flap,Vector2(side*(.33+.67*bloom),1.)*unit)
		draw_texture_rect(NIGHTFALL if now.dark else PINION,Rect2(0,-133,320,204),false)
	draw_set_transform(here,0.,Vector2.ONE*unit)
	_ribbon(shade,warm,pale,bloom)
	_seal(shade,warm,pale,t,bloom)
	_words(warm,pale,shade,bloom)
	_sparks(pale,warm,t)
	draw_set_transform(Vector2.ZERO)


func _ribbon(shade: Color, warm: Color, pale: Color, opened: float) -> void:
	var w := 404.*(.86+.14*opened)
	for s: float in [-1.,1.]:
		var points := PackedVector2Array([Vector2(0,-2),Vector2(s*(w-54),9),Vector2(s*w,54),Vector2(s*(w-54),103),Vector2(0,116)])
		var fade := Color(shade,.04)
		var ink := Color(shade,.96)
		draw_polygon(points,PackedColorArray([ink,Color(shade,.74),fade,Color(shade,.74),ink]))
		for y in [-1.,1.]:
			var a := Vector2(0,56.+y*56.)
			var b := Vector2(w*s,56.+y*43.)
			draw_polygon(PackedVector2Array([a,a+Vector2.UP*y*2.9,b]),PackedColorArray([pale,warm,Color(warm,0.)]))
		for i in 3:
			var at := Vector2(s*(w-29.+14.*i),55.)
			_stone(at,Vector2(6.-i,14.-i*4.),shade,warm,pale)
		# Ausgebrochene Basaltplatten am dunklen Rand.
		if now.dark:
			for i in 8:
				var p := Vector2(s*(w-37.+34.*sin(11.*i)),11.+i*12.)
				var tip := p+Vector2(s*(37.+21.*cos(float(i))),sin(i*3.)*14.)
				draw_polygon(PackedVector2Array([p,tip,p+Vector2(-s*9.,12.)]),PackedColorArray([warm,Color(shade,.03),shade]))
	_stone(Vector2(0,113),Vector2(11.,6.),shade,warm,pale)


func _stone(at: Vector2, axis: Vector2, shade: Color, warm: Color, pale: Color) -> void:
	var u := Vector2(axis.x,0)
	var v := Vector2(0,axis.y)
	draw_polygon(PackedVector2Array([at-u,at-v,at+u,at+v]),PackedColorArray([warm,pale,warm,shade]))
	draw_line(at-u,at+v,warm,1.3,true)


func _seal(shade: Color, warm: Color, pale: Color, t: float, opened: float) -> void:
	var halo := 1.-smoothstep(.48,1.22,t)
	for i in 3:
		draw_circle(CENTER,72.+i*5.+halo*28.,Color(warm,.13),true,-1.,true)
	draw_circle(CENTER,73.,shade,true,-1.,true)
	draw_circle(CENTER,63.,Color("6d1222") if now.dark else Color("175691"),true,-1.,true)
	draw_circle(CENTER,55.,shade.lerp(warm,.058),true,-1.,true)
	for i in 2:
		var a := PI*i+PI*(1.-opened)
		for j in 15:
			var angle := a+PI*opened*j/15.
			var gleam := pow(maxf(.0,cos(angle*3.+t*1.67)),4.)
			var metal := warm.lerp(pale,gleam)
			draw_arc(CENTER,68.,angle,angle+PI*opened/15.+.002,6,metal,4.7,true)
			draw_arc(CENTER,57.,angle,angle+PI*opened/15.+.002,6,pale,1.2,true)
			var mark := CENTER+Vector2.from_angle(angle)*62.
			draw_circle(mark,1.77 if j%3==0 else .89,metal,true,-1.,true)
	if now.emblem>=0:
		var rank := preload("res://modules/hud/rank.gd")
		rank.engrave(self,CENTER,43.,now.emblem,pale,Color(rank.COLORS[now.emblem]))
	elif now.head==OmgLoc.t("hud.triumph.tale"):
		for s: float in [-1.,1.]:
			var x := Vector2(39.*s,0)
			var y := Vector2(0,24.)
			draw_colored_polygon(PackedVector2Array([CENTER-y,CENTER+x-y*1.32,CENTER+x+y*.76,CENTER+y*1.23]),pale)
			for i in 4:
				draw_line(CENTER+x*.16+y*(i*.38-.54),CENTER+x*.84+y*(i*.38-.82),shade,2.,true)
		draw_line(CENTER-Vector2(0,23),CENTER+Vector2(0,31),warm,3.,true)
	elif now.head==OmgLoc.t("hud.triumph.defence"):
		for s: float in [-1.,1.]:
			var sword := Vector2(.63*s,-.78)
			draw_line(CENTER-sword*41.,CENTER+sword*44.,pale,5.,true)
			var arm := sword.orthogonal()*11.
			draw_line(CENTER-sword*26.-arm,CENTER-sword*26.+arm,warm,5.,true)
		var shield := PackedVector2Array([CENTER+Vector2(-23,-20),CENTER+Vector2(0,-27),CENTER+Vector2(23,-20),CENTER+Vector2(19,11),CENTER+Vector2(0,32),CENTER+Vector2(-19,11)])
		draw_colored_polygon(shield,warm)
		_stone(CENTER,Vector2(13.,23.),shade,Color("3c457a"),Color("c9fffe"))
	elif now.head==OmgLoc.t("hud.triumph.faith"):
		draw_rect(Rect2(CENTER-Vector2(26.,5.),Vector2(52.,31.)),pale)
		draw_colored_polygon(PackedVector2Array([CENTER+Vector2(-39,-5),CENTER+Vector2(0,-35),CENTER+Vector2(39,-5)]),warm)
		draw_rect(Rect2(CENTER+Vector2(-6,4),Vector2(12.,23.)),shade)
		_stone(CENTER+Vector2.UP*17.,Vector2(6.,9.),shade,shade,pale)
	else:
		draw_texture_rect(CREST,Rect2(CENTER-Vector2.ONE*47.,Vector2.ONE*94.),false)
	_stone(CENTER+Vector2.DOWN*69.,Vector2(18.,18.),shade,warm,pale)
	_stone(CENTER+Vector2.DOWN*69.,Vector2(10.,12.),shade,EMBER if now.dark else Color("4ccfff"),Color.WHITE)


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


func _words(warm: Color, pale: Color, ink: Color, _open: float) -> void:
	var strong := get_theme_font("font", "Strong")
	var title := get_theme_font("font", "Title")
	var plain := get_theme_font("font", "Label")
	var wide := 692.0
	var put := func(font: Font, y: float, text: String, px: int, tint: Color, edge: int) -> void:
		# Lange Titel werden kleiner statt abgeschnitten.
		while px > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
			px -= 2
		draw_string_outline(font, Vector2(-wide * 0.5, y), text, HORIZONTAL_ALIGNMENT_CENTER, wide, px, edge, Color(ink, 0.92))
		draw_string(font, Vector2(-wide * 0.5, y), text, HORIZONTAL_ALIGNMENT_CENTER, wide, px, tint)
	put.call(strong, 32.0, str(now.head).to_upper(), 17, warm, 7)
	put.call(title, 80.0, now.title, 46, pale, 12)
	if now.line != "":
		put.call(plain, 145.0, now.line, 20, Color.WHITE, 7)


func _sparks(pale: Color, warm: Color, t: float) -> void:
	for i in 62:
		var life := fposmod(t*(.21+.013*(i%7))+i*.137,1.)
		var x := sin(i*12.9898)*384.
		var y := lerpf(170.,-211.,life) if now.dark else lerpf(-211.,198.,life)
		if absf(x)<330. and y>6. and y<166.: continue
		var point := Vector2(x+sin(t*1.6+i)*19.,y+sin(i*4.1)*12.)
		var h := (1.3+3.*absf(sin(i*7.7)))*sin(life*PI)
		if h<.13: continue
		var c := Color(pale,.92*sin(life*PI))
		if i%4==0:
			draw_line(point-Vector2.RIGHT*h,point+Vector2.RIGHT*h,c,1.,true)
			draw_line(point-Vector2.UP*h*2.,point+Vector2.UP*h*2.,c,1.4,true)
		draw_circle(point,h*.85,Color(warm,.18),true,-1,true)
		draw_circle(point,h*.43,c,true,-1,true)
