extends Control
## Dieselben gravierten Wappen am Weg und am Himmel beim Aufstieg.
var rank := 0
var active := -1
const COLORS := ["67dbbd","78bffe","bc9bff","66ede9","ff9e59","f9d464"]


func _ready() -> void:
	custom_minimum_size = Vector2(62.,68.)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var light := rank<=active
	var tone := Color(COLORS[rank])
	if not light: tone = tone.lerp(Color("808fa2"),.57)
	var center := size*.5
	var crest := PackedVector2Array()
	for d in [Vector2(-24,-21),Vector2(-12,-19),Vector2(0,-29),Vector2(12,-19),Vector2(24,-21),Vector2(22,5),Vector2(17,17),Vector2(0,29),Vector2(-17,17),Vector2(-22,5),Vector2(-24,-21)]:
		crest.append(d+center)
	draw_colored_polygon(crest,Color("16213f"))
	draw_polyline(crest,Color("795644"),5.,true)
	draw_polyline(crest,Color("ffe5a7") if light else Color("ad9382"),2.,true)
	draw_circle(center,20.,Color(tone,.19),true,-1.,true)
	draw_arc(center,20.,0,TAU,50,tone,1.35,true)
	engrave(self,center,16.,rank,Color("fff0bc") if light else tone,tone)
	draw_circle(center-Vector2(0.,24.),3.,tone,true,-1.,true)


static func engrave(c: Control, p: Vector2, width: float, id: int, ink: Color, jewel: Color) -> void:
	var b := width*.134
	var line := func(a: Vector2, z: Vector2): c.draw_line(p+a*width,p+z*width,ink,b,true)
	match id:
		0:
			for i in 3:
				c.draw_arc(p+Vector2(-width*.73,0),(.46+.49*i)*width,-.71,.71,20,ink,b,true)
			c.draw_circle(p-Vector2(.73*width,0),b*1.41,jewel)
		1:
			line.call(Vector2(-.9,-.08),Vector2(0,-.89))
			line.call(Vector2(0,-.89),Vector2(.9,-.08))
			for s in [-.63,.63]: line.call(Vector2(s,-.3),Vector2(s,.71))
			line.call(Vector2(-.85,.71),Vector2(.85,.71))
			c.draw_circle(p,b*1.84,jewel)
		2:
			var bolt := PackedVector2Array()
			for q in [Vector2(.15,-.956),Vector2(.62,-.956),Vector2(.09,-.18),Vector2(.73,-.18),Vector2(-.47,1.),Vector2(-.13,.14),Vector2(-.73,.14)]: bolt.append(p+q*width)
			c.draw_colored_polygon(bolt,ink)
		3:
			for s in [-1.,1.]:
				var lid:=PackedVector2Array()
				for i in 17: lid.append(p+Vector2(i*.118-.944,s*.551*sin(i*PI/16.))*width)
				c.draw_polyline(lid,ink,b,true)
			c.draw_circle(p,.28*width,jewel,true,-1.,true)
			c.draw_circle(p-Vector2(.074,.11)*width,.091*width,Color.WHITE)
		4:
			for s in [-1.,1.]:
				line.call(Vector2(s*.64,.49),Vector2(s*.9,-.66))
				line.call(Vector2(s*.9,-.66),Vector2(s*.32,-.17))
				line.call(Vector2(s*.32,-.17),Vector2(0,-.91))
			for y in [.49,.76]: line.call(Vector2(-.64,y),Vector2(.64,y))
			c.draw_circle(p,.139*width,jewel)
		5:
			for i in 12:
				var v:=Vector2.from_angle(PI*i/6.)
				line.call(v*.64,v*(.98 if i%2==0 else .78))
			c.draw_circle(p,.44*width,ink,true,-1.,true)
			c.draw_circle(p,.26*width,jewel,true,-1.,true)
