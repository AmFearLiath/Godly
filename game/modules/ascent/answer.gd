extends Control
## Gestochene Strahlen und Emaille zwischen den beiden Zeilen der Titelkarte.
func _draw() -> void:
	var center := Vector2(size.x*.5,0.)
	var u := clampf(size.y/720.,.75,1.8)
	var gilt := Color("f6c166")
	var ivory := Color("fff7db")
	var m := center-Vector2(0,114.*u)
	for s: float in [-1.,1.]:
		for i in 3:
			var end := m+Vector2(s*(67.-i*11.),4.+i*5.)*u
			var start := m+Vector2(s*23.,i*4.9)*u
			draw_line(start,end,gilt,2.4*u,true)
		var bar:=Vector2(center.x+11.*s*u,6.*u)
		for i in 5:
			var d:=Vector2(59.*s*u,0)
			draw_line(bar+d*i,bar+d*(i+1),Color(gilt,1.-i*.18),u*(1.9-.18*i),true)
	for i in 17:
		var v:=Vector2.from_angle(PI*i/16.+PI)
		draw_line(m+v*22.*u,m+v*(28.+8.*float(i%2))*u,gilt,1.8*u,true)
	draw_circle(m,20.*u,Color("18243d"),true,-1.,true)
	draw_arc(m,20.*u,0,TAU,64,gilt,2.*u,true)
	preload("res://modules/hud/rank.gd").engrave(self,m,14.*u,5,ivory,gilt)
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-1)*u,center+Vector2(8,6)*u,center+Vector2(0,13)*u,center+Vector2(-8,6)*u]),ivory)
