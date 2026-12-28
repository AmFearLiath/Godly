extends Control
## Ein gemaltes Blatt je Auftrag. Die Chronik verwendet dieselbe Fassung.
const QUESTS := ["offer","stone","pet","homes","child","fire","scout","finds","grove","tasks","egg","land","rival","raid","raven","young"]
const EVENTS := ["miracle","storm","build","rescue","destruction","birth","wedding","contest","dispute","conversion","feast","find","chance","disgrace"]
var cell:int
var ink: Texture2D
var wax: String


func _init(key: String, edge:=56., stamp:="",chronicle:=false) -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	cell=(EVENTS if chronicle else QUESTS).find(key)
	ink=load("res://assets/ui/"+("annals" if chronicle else "errands")+".jpg")
	wax=stamp
	custom_minimum_size=Vector2.ONE*edge
	size_flags_vertical=SIZE_SHRINK_CENTER
	size_flags_horizontal=SIZE_SHRINK_CENTER


func _draw() -> void:
	var c:=size*.5
	var r:=minf(c.x,c.y)
	draw_circle(c,r,Color("583c37"),true,-1,true)
	draw_circle(c,r-1,Color("edbf65"),true,-1,true)
	var pts:=PackedVector2Array()
	var tex:=PackedVector2Array()
	for i in 48:
		var n:=Vector2.from_angle(i*TAU/48.)
		pts.append(c+n*(r-3.))
		tex.append((Vector2(cell%4,cell/4)+Vector2(.5,.5)+n*.488)*.25)
	if cell>=0:
		draw_polygon(pts,PackedColorArray([Color.WHITE]),tex,ink)
	else:
		draw_arc(c,.43*r,.0,TAU,32,Color.WHITE,2.,true)
	draw_arc(c,r-2.,PI,TAU,32,Color("fff0b0"),1.8,true)
	if wax in ["","?"]: return
	var p:=c+Vector2(.67,.58)*r
	var a:=r*.5
	var bad:=wax=="bad"
	var color:=Color("af3736") if bad else Color("238273")
	for i in 9: draw_circle(p+Vector2.from_angle(i*TAU/9.)*a*.77,a*.42,color)
	draw_circle(p,a,color,true,-1,true)
	draw_arc(p,a*.82,.0,TAU,24,Color("fbd281"),1.3,true)
	if bad:
		for i in [-1,1]: draw_line(p-Vector2(1,i)*a*.41,p+Vector2(1,i)*a*.41,Color.WHITE,2.,true)
	else:
		draw_polyline(PackedVector2Array([p+Vector2(-.52,0)*a,p+Vector2(-.13,.37)*a,p+Vector2(.51,-.39)*a]),Color.WHITE,2.,true)
