extends Control
## Beleuchtetes Fenster über Grollmars Insel. Die Büste sitzt vor der Lehne.
var mood := "calm"
var clock := .0
var still := false
var _step := .0


func _process(dt: float) -> void:
	if still or not is_visible_in_tree(): return
	clock += dt
	_step += dt
	if _step>.058:
		_step = .0
		queue_redraw()


func _draw() -> void:
	var gold := Color("eabf77")
	var ink := Color("1b1031")
	var fierce := mood=="furious"
	var warm := mood=="friendly"
	var tint := Color("e35f42") if fierce else (Color("a484ec") if mood=="tense" else (Color("f9b062") if warm else Color("4aabab")))
	draw_set_transform(Vector2.ZERO,0.,size/Vector2(342.,222.))
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(342,0),Vector2(342,222),Vector2(0,222)]),PackedColorArray([ink,ink,tint,tint]))
	for i in 41:
		var s := .71+.29*sin(clock+i)
		draw_circle(Vector2(5+(i*137)%330,5+(i*47)%87),s,Color(gold,.72),true,-1,true)
	draw_circle(Vector2(48,57),31.,Color(tint,.21),true,-1,true)
	draw_circle(Vector2(48,57),23.,Color("ffe7ba"),true,-1,true)
	draw_circle(Vector2(56,52),21.,ink.lerp(tint,.21),true,-1,true)
	if fierce or mood=="tense":
		var pulse := .4 if still else pow(maxf(.0,cos(clock*2.7)),18.)
		for side: int in [0,1]:
			var x := 36.+261.*side
			var path := PackedVector2Array([Vector2(x+8,1),Vector2(x-8,43),Vector2(x+9,37),Vector2(x-16,89),Vector2(x+3,79),Vector2(x-19,123)])
			draw_polyline(path,Color("d4a3ff",pulse*.5),7.,true)
			draw_polyline(path,Color("fff5bf",pulse),2.,true)
	for i in 2:
		var ridge := PackedVector2Array([Vector2(0,215)])
		for j in 35:
			ridge.append(Vector2(j*10,129+28*i+16*cos(j*.69+i)+10*sin(j*4.)))
		ridge.append(Vector2(342,215))
		draw_colored_polygon(ridge,ink.lerp(tint,.38-.225*i))
	# Treppengiebel und erleuchtete Fenster über dem Meer.
	for i in 6:
		var x := 252.+i*15.
		var y := 119.+22.*cos(4.*i)
		draw_rect(Rect2(x-6,y,12.,47.),ink)
		draw_colored_polygon(PackedVector2Array([Vector2(x-9,y),Vector2(x,y-22),Vector2(x+9,y)]),ink)
		draw_rect(Rect2(x-1,y+4,3.,5.),gold)
	draw_rect(Rect2(0,154,342,68),ink.lerp(tint,.18))
	for i in 32:
		draw_line(Vector2((i*73)%333,155+i*2),Vector2((i*73)%333+8+4*sin(clock+i),155+i*2),Color(tint,.49),1.5)
	var throne := Vector2(171,117)
	draw_circle(throne,114.,ink,true,-1,true)
	for r in [111,104,94]:
		draw_arc(throne,r,PI,TAU,72,gold if r!=104 else tint,2.,true)
	for i in 19:
		var a := PI+i*PI/18.
		draw_line(throne+Vector2.from_angle(a)*93.,throne+Vector2.from_angle(a)*111.,gold,2.,true)
	for side: int in [-1,1]:
		for i in 3:
			var x := 171.+side*(111.+22.*i)
			var y := 156.+17.*i-21.*(i%2)
			draw_rect(Rect2(x-9,y,18,221-y),Color("efbb76"))
			draw_rect(Rect2(x-3,y,10,218-y),Color("ffeabe"))
			var b := Vector2(x+1.7*sin(clock*4.+i),y-12)
			draw_circle(b,23.+2.8*sin(clock*5.+i),Color("ffb42039"),true,-1,true)
			draw_circle(b,6.,Color("ff9c2b"),true,-1,true)
			draw_colored_polygon(PackedVector2Array([b-Vector2(6,1),b+Vector2(2,-16),b+Vector2(6,0)]),Color("ff9c2b"))
			draw_circle(b,4.,Color("fff6b8"),true,-1,true)
	draw_rect(Rect2(1,1,340,220),gold,false,2.,true)
