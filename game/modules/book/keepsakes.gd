extends Control
## Fünf Andenken. Ein freier Platz bleibt als vertiefte Fassung sichtbar.
var items: Array[Texture2D]=[]


func _init() -> void:
	custom_minimum_size=Vector2(268,71)
	mouse_filter=MOUSE_FILTER_IGNORE


func arrange(pictures: Array[Texture2D]) -> void:
	items=pictures.slice(0,5)
	queue_redraw()


func _draw() -> void:
	var g:=Color("d89b48")
	for i in 5:
		var c:=Vector2(32+i*68,35)
		for j in 8:
			var d:=Vector2.from_angle(j*PI/4.)
			draw_circle(c+24.*d,4.,g,true,-1,true)
		draw_circle(c,27.,Color("4e2c32"),true,-1,true)
		draw_circle(c,23.,Color("13182f"),true,-1,true)
		draw_arc(c,25.,0.,TAU,40,g,2.,true)
		draw_arc(c,21.,.0,PI,24,Color("ebcc85"),1.4,true)
		if i<items.size() and items[i]:
			draw_texture_rect(items[i],Rect2(c-Vector2.ONE*15.,Vector2.ONE*30.),false)
		else:
			draw_colored_polygon(PackedVector2Array([c+Vector2(-6,0),c+Vector2(0,10),c+Vector2(6,0),c+Vector2(0,-10)]),Color("444362"))
