extends Control
## Vergoldetes Zeichen für den Wechsel der Gesinnung. Nur während des
## Übergangs im Baum. Das kleine Kalenderbild zeichnet nur beim Wechsel.
const SUN := Color("ffce59")
const LIGHT := Color("fff5c3")
const CREST := preload("res://modules/shell/sigil.svg")
var _season := -2
var _good := true
var _calm := false
var _time := .0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(23,23)

func _ready() -> void:
	set_process(false)

func season(q: int) -> void:
	if q==_season: return
	_season = q
	visible = q>=0
	queue_redraw()

func herald(good: bool, calm: bool) -> void:
	_good = good
	_calm = calm
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(true)

func _process(dt: float) -> void:
	_time += dt
	if _time>1.92:
		queue_free()
		return
	modulate.a = smoothstep(0.,.19,_time)*(1.-smoothstep(1.13,1.92,_time))
	if not _calm: queue_redraw()

func _draw() -> void:
	if _season>=0:
		_calendar()
		return
	if not is_processing(): return
	var t := .68 if _calm else _time
	var wide := smoothstep(.02,.53,t)
	var ink := Color("372518") if _good else Color("210e22")
	var fire := Color("ff7429")
	var glow := Color("fff1a7") if _good else fire
	draw_set_transform(Vector2(size.x*.5,maxf(124.,size.y*.195)),0.,Vector2.ONE*minf(1.27,size.x/1280.)*(.79+.21*wide))
	for i in 12:
		draw_circle(Vector2.ZERO,39.+4.4*i,Color(glow,.035),true,-1.,true)
	for side: float in [-1.,1.]:
		for i in 7:
			var a := -.95+i*.314
			var d := Vector2(side*cos(a),sin(a))
			var tip := d*(62.+wide*(13.+19.*sin(i*13.4))+t*18.)
			var k := 1.8+1.6*sin(i+5.*t)
			draw_line(d*38.,tip,Color(glow,.44),1.1,true)
			draw_circle(tip,k,LIGHT,true,-1,true)
		for j in 5:
			var y := 27.-j*9.
			var x := 42.+8.*j
			var rise := 12.-j*(5.+j*1.95)
			var points := PackedVector2Array()
			for p: Vector2 in [Vector2(12.,y-7.),Vector2(32.,y-11.),Vector2(x-5.,rise-1.),Vector2(x+11.,rise-11.),Vector2(x+5.,rise+6.),Vector2(x-6.,y+3.),Vector2(15.,y+4.)]:
				points.append(p*Vector2(side*wide,1.))
			if not _good:
				points[3].y -= 9.
				points[4].x -= side*wide*9.
			if wide>.01:
				draw_polygon(points,PackedColorArray([ink,SUN,LIGHT,LIGHT,SUN,SUN,ink] if _good else [ink,fire,Color("be3220"),SUN,fire,Color("811727"),ink]))
				points.append(points[0])
				draw_polyline(points,ink,1.8,true)
	for r in [38.,35.,32.,29.]:
		draw_circle(Vector2.ZERO,r,ink if r==38. or r==29. else SUN if r==32. else LIGHT,true,-1,true)
	draw_circle(Vector2.ZERO,26.,Color("176482") if _good else Color("971921"),true,-1,true)
	draw_texture_rect(CREST,Rect2(-24.,-24.,48.,48.),false,LIGHT if _good else Color("ffab6e"))
	if _good:
		var halo := PackedVector2Array()
		for j in 41: halo.append(Vector2(24.*cos(j*TAU/40.),-45.+6.*sin(j*TAU/40.)))
		draw_polyline(halo,SUN,5.,true)
		draw_polyline(halo,LIGHT,2.,true)
func _calendar() -> void:
	var c := size*.5
	draw_circle(c,11.,Color("392617"),true,-1.,true)
	var frost := Color("a6e8ff")
	match _season:
		0:
			for i in 6:
				draw_circle(c+Vector2.from_angle(i*TAU/6.)*6.,3.45,Color("ffcee0"),true,-1,true)
			draw_circle(c,4.,SUN,true,-1,true)
		1:
			draw_circle(c,5.4,SUN,true,-1,true)
			for i in 8:
				var d := Vector2.from_angle(i*TAU/8.)
				draw_line(c+d*7.,c+d*10.,LIGHT,1.5,true)
		2:
			var leaf := PackedVector2Array([c+Vector2(-6,6),c+Vector2(-7,-3),c+Vector2(8,-9),c+Vector2(6,3),c+Vector2(2,7)])
			draw_polygon(leaf,PackedColorArray([SUN,Color("ff7528"),LIGHT,SUN,Color("cf5420")]))
			draw_line(c+Vector2(-9,9),c+Vector2(6,-6),LIGHT,1.4,true)
		3:
			for i in 6:
				var d := Vector2.from_angle(i*TAU/6.+PI*.5)
				draw_line(c,c+d*10.,frost,1.8,true)
				for s in [-1,1]:
					draw_line(c+d*5.,c+d.rotated(.373*s)*8.,frost,1.4,true)
