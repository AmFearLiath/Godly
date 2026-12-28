extends OmgTriumph
## Siegel hinter dem Schlussemblem. Der Epilog besitzt bereits Text, Ton und Kamera.
var hue: Color


func _init(finish: String,color: Color) -> void:
	super()
	show_behind_parent=true
	hue=color
	now={"dark":finish=="horns","emblem":-1,"head":""}
	_calm=Omg.config.get_value("access/reduced_motion")


func _process(dt: float) -> void:
	_time+=dt
	queue_redraw()
	if _calm or _time>3.32: set_process(false)


func _draw() -> void:
	var t:=2.46 if _calm else _time
	var open:=smoothstep(.0,.72,t)
	var p:=size*.5
	var ink:=Color("1b1032") if now.dark else Color("091637")
	var pale:=Color("fff6cb")
	var scale_:=minf(.91,get_viewport_rect().size.x/920.)*(.86+.14*open)
	draw_set_transform(p-CENTER*scale_,0.,Vector2.ONE*scale_)
	if open>.31: _rays(hue,pale,t,open)
	for side in [-1.,1.]:
		draw_set_transform(p,side*.54*(1.-open),Vector2(side*open,1.)*scale_)
		if open>.0: draw_texture_rect(NIGHTFALL if now.dark else PINION,Rect2(0,-133,320,204),false)
	draw_set_transform(p-CENTER*scale_,0.,Vector2.ONE*scale_)
	_seal(ink,hue,pale,t,open)
	draw_set_transform(Vector2.ZERO)
