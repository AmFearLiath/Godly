class_name OmgGlyph
extends Control
## Gezeichnete Zeichen der Oberfläche, scharf in jeder Größe und in der Farbe der Gesinnung.

var kind := ""
var follow_ink := false
var tint := Color.WHITE:
	set(v):
		tint = v
		queue_redraw()


static func make(which: String, size_: float, color := Color.WHITE) -> OmgGlyph:
	var g := OmgGlyph.new()
	g.kind = which
	g.tint = color
	g.custom_minimum_size = Vector2.ONE * size_
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _draw() -> void:
	if kind.begins_with("mind_"):
		_mind(kind.trim_prefix("mind_"))
		return
	var s := minf(size.x, size.y)
	var o := size * 0.5
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s * 0.5
	var c := get_theme_color("font_color","Button") if follow_ink else tint
	var w := maxf(s * 0.075, 1.5)
	if follow_ink and s>=20.:
		# Kleine Emaille-Raute an der Fassung der Rubrikzeichen.
		var at: Vector2 = p.call(.69,-.61)
		var u := Vector2.RIGHT*s*.083
		var h := Vector2.UP*s*.13
		draw_polygon(PackedVector2Array([at-u,at+h,at+u,at-h]),PackedColorArray([Omg.look.color("metal_edge"),Color.WHITE,Omg.look.color("jewel"),c]))
	var poly := func(pts: Array, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array(pts.map(func(v: Array) -> Vector2: return p.call(v[0], v[1]))), col)
	match kind:
		"heal":
			poly.call([[-0.2, -0.8], [0.2, -0.8], [0.2, -0.2], [0.8, -0.2], [0.8, 0.2], [0.2, 0.2], [0.2, 0.8], [-0.2, 0.8], [-0.2, 0.2], [-0.8, 0.2], [-0.8, -0.2], [-0.2, -0.2]], c)
			poly.call([[-.13,-.73],[.11,-.73],[.04,-.05],[-.73,.1],[-.73,-.12],[-.13,-.12]],Color("eaffd8"))
			for q in [-1,1]:
				draw_arc(o,s*.46,.31+PI*float(q+1)*.5,1.26+PI*float(q+1)*.5,12,c,w*.41,true)
		"rain":
			draw_circle(p.call(-0.32, -0.28), s * 0.17, c)
			draw_circle(p.call(0.05, -0.42), s * 0.22, c)
			draw_circle(p.call(0.42, -0.24), s * 0.16, c)
			draw_rect(Rect2(p.call(-0.34, -0.3), Vector2(s * 0.4, s * 0.16)), c)
			draw_circle(p.call(.06,-.53),s*.13,c.lightened(.68))
			draw_circle(p.call(-.28,-.38),s*.098,c.lightened(.55))
			for x in [-0.4, 0.0, 0.4]:
				draw_line(p.call(x + 0.08, 0.25), p.call(x - 0.08, 0.75), c.lightened(.4), w, true)
		"food":
			for i in 5:
				var a := -PI / 2 + (i - 2) * 0.42
				draw_line(p.call(0.0, 0.8), p.call(cos(a) * 0.95, 0.35 + sin(a) * 1.1), c, w * 0.7, true)
				draw_circle(p.call(cos(a) * 0.85, 0.35 + sin(a) * 1.02), s * 0.085, c)
				draw_circle(p.call(cos(a)*.69,.34+sin(a)*.76),s*.057,c.lightened(.34))
			draw_line(p.call(-0.3, 0.42), p.call(0.3, 0.42), Color("ff915c"), w, true)
		"forest":
			poly.call([[0, -0.9], [0.5, -0.2], [0.24, -0.2], [0.66, 0.42], [-0.66, 0.42], [-0.24, -0.2], [-0.5, -0.2]], c)
			draw_rect(Rect2(p.call(-0.11, 0.42), Vector2(s * 0.11, s * 0.2)), c)
			poly.call([[0,-.9],[0,.42],[-.66,.42],[-.24,-.2],[-.5,-.2]],c.darkened(.29))
			poly.call([[0,-.89],[.49,-.2],[0,-.41],[-.49,-.2]],c.lightened(.4))
			draw_line(p.call(0.,.49),p.call(0.,.81),Color("ffc875"),w,true)
		"fireball":
			draw_circle(p.call(-0.12, 0.24), s * 0.25, c)
			poly.call([[-0.52, -0.02], [-0.1, -0.4], [0.02, -0.12], [0.45, -0.72], [0.36, -0.2], [0.86, -0.42], [0.35, 0.42], [0.0, 0.1]], c)
			draw_circle(p.call(-.14,.28),s*.172,Color("ffb237"))
			poly.call([[-.45,.32],[-.08,-.14],[-.06,.08],[.48,-.29],[.1,.38]],Color("ffb237"))
			draw_circle(p.call(-.18,.34),s*.11,Color("fff3b1"))
			draw_circle(p.call(-.69,-.38),s*.052,c)
			draw_circle(p.call(-.28,-.68),s*.033,Color("ffb237"))
		"lightning":
			poly.call([[0.2, -0.92], [-0.5, 0.12], [-0.06, 0.12], [-0.22, 0.92], [0.52, -0.2], [0.08, -0.2]], c)
			poly.call([[.18,-.89],[-.12,.01],[.28,-.08],[-.2,.89],[-.06,.12],[-.5,.12]],Color("fff6d8"))
			draw_arc(o,s*.405,3.38,4.36,10,c,w*.46,true)
			draw_arc(o,s*.405,.25,1.23,10,c,w*.46,true)
		"people":
			draw_circle(p.call(0, -0.42), s * 0.16, c)
			poly.call([[-0.42, 0.7], [-0.3, 0.02], [0.3, 0.02], [0.42, 0.7]], c)
		"wood":
			draw_line(p.call(-0.6, 0.35), p.call(0.5, -0.3), c, s * 0.2, true)
			draw_circle(p.call(0.5, -0.3), s * 0.13, c.lightened(0.35))
		"stone":
			poly.call([[-0.75, 0.5], [-0.5, -0.3], [0.05, -0.6], [0.6, -0.25], [0.78, 0.5]], c)
			poly.call([[-.75,.5],[-.5,-.3],[.05,-.6],[-.09,.5]],c.darkened(.26))
			poly.call([[-.5,-.3],[.05,-.6],[.6,-.25],[-.09,0]],c.lightened(.52))
		"star":
			var pts: Array = []
			for i in 10:
				var r := 0.86 if i % 2 == 0 else 0.36
				pts.append([sin(i * TAU / 10) * r, -cos(i * TAU / 10) * r])
			poly.call(pts, c)
		"leaf":
			poly.call([[-.48,.43],[-.67,.04],[-.55,-.36],[-.13,-.55],[.29,-.57],[.75,-.81],[.65,-.04],[.48,.36],[.16,.58],[-.18,.59]],c)
			poly.call([[-.48,.43],[.69,-.73],[.57,.013],[.29,.34],[-.08,.51]],c.darkened(.24))
			draw_line(p.call(-.73,.79),p.call(.44,-.38),c.lightened(.61),w*.72,true)
		"build":
			draw_line(p.call(-0.55, 0.7), p.call(0.2, -0.15), c, s * 0.12, true)
			poly.call([[-0.25, -0.5], [0.15, -0.85], [0.8, -0.1], [0.4, 0.25]], c)
			poly.call([[-.25,-.5],[.15,-.85],[.66,-.28],[.24,-.02]],Color("fff4d3"))
			draw_line(p.call(-.49,.62),p.call(-.11,.16),Color("ba713e"),s*.086,true)
		"land":
			poly.call([[-0.85, 0.5], [-0.3, -0.35], [0.1, 0.12], [0.36, -0.12], [0.85, 0.5]], c.darkened(0.2))
			poly.call([[-0.85, 0.5], [-0.3, -0.35], [-0.12, 0.5]], c)
			poly.call([[-0.47, -0.09], [-0.3, -0.35], [-0.12, -0.13], [-0.28, -0.02]], c.lightened(0.6))
			draw_line(p.call(-0.85, 0.66), p.call(0.85, 0.66), Color("ba713e"), w, true)
			draw_line(p.call(0.55, -0.3), p.call(0.55, -0.82), Color("fff4d3"), w, true)
			poly.call([[0.3, -0.6], [0.55, -0.95], [0.8, -0.6]], Color("fff4d3"))
		"hut", "house", "manor", "workshop":
			var w_: float = {"hut": 0.45, "house": 0.58, "manor": 0.78, "workshop": 0.7}[kind]
			poly.call([[-w_, -0.05], [w_, -0.05], [w_, 0.65], [-w_, 0.65]], c.darkened(0.12))
			poly.call([[-w_ - 0.14, 0.0], [0.0, -0.75], [w_ + 0.14, 0.0]], c)
			draw_rect(Rect2(p.call(-.14,.2),Vector2(.14,.225)*s),Color("4b2933"))
			if kind!="hut":
				for side in [-.39,.39]:
					draw_circle(p.call(side,.29),s*.058,Color("fff5be"))
			if kind == "manor" or kind == "workshop":
				poly.call([[w_ * 0.45, -0.85], [w_ * 0.72, -0.85], [w_ * 0.72, -0.2], [w_ * 0.45, -0.2]], c)
		"field":
			for i in 4:
				draw_line(p.call(-0.75 + i * 0.36, 0.6), p.call(-0.35 + i * 0.36, -0.6), c, w * 1.3, true)
		"well":
			draw_arc(p.call(0, 0.25), s * 0.24, 0, TAU, 24, c, w * 1.3, true)
			draw_line(p.call(-0.6, 0.2), p.call(-0.6, -0.5), c, w, true)
			draw_line(p.call(0.6, 0.2), p.call(0.6, -0.5), c, w, true)
			poly.call([[-0.8, -0.4], [0.0, -0.85], [0.8, -0.4]], c)
		"brazier":
			poly.call([[-0.5, 0.1], [0.5, 0.1], [0.25, 0.5], [-0.25, 0.5]], c)
			poly.call([[-0.3, 0.0], [0.0, -0.8], [0.3, 0.0]], c.lightened(0.25))
			draw_line(p.call(0, 0.5), p.call(0, 0.85), c, w, true)
		"statue":
			draw_circle(p.call(0, -0.6), s * 0.11, c)
			poly.call([[-0.28, 0.4], [-0.2, -0.35], [0.2, -0.35], [0.28, 0.4]], c)
			poly.call([[-0.5, 0.45], [0.5, 0.45], [0.5, 0.75], [-0.5, 0.75]], c.darkened(0.12))
		"mood":
			draw_arc(o, s * 0.36, 0, TAU, 28, c, w, true)
			draw_circle(p.call(-0.24, -0.16), s * 0.05, c)
			draw_circle(p.call(0.24, -0.16), s * 0.05, c)
			draw_arc(p.call(0, 0.05), s * 0.17, 0.3, PI - 0.3, 14, c, w, true)
		"guard":
			poly.call([[0,-.85],[.77,-.54],[.6,.37],[0,.91],[-.6,.37],[-.77,-.54]],c)
			draw_line(p.call(0,-.52),p.call(0,.54),c.lightened(.55),w,true)
		"sun":
			draw_circle(o,s*.194,c,true,-1,true)
			for i in 8:
				var ray := Vector2.from_angle(i*TAU/8.)
				draw_line(o+ray*s*.279,o+ray*s*.443,c,w,true)
		"paw":
			draw_circle(p.call(0,.31),s*.247,c,true,-1,true)
			for i in 4:
				draw_circle(p.call((i-1.5)*.436,-.49+.18*absf(i-1.5)),s*.094,c,true,-1,true)
		"douse":
			poly.call([[0,-.96],[.58,-.06],[.59,.41],[.31,.72],[-.31,.72],[-.59,.41],[-.58,-.06]],c)
			draw_arc(p.call(0,.14),.205*s,.51,2.77,14,c.darkened(.56),w,true)
			draw_line(p.call(-.77,.8),p.call(.77,.8),c,w*.74,true)
		"faith":
			for side in [-1.,1.]:
				poly.call([[.07*side,.88],[.06*side,-.41],[.19*side,-.73],[.32*side,.14],[.75*side,-.24],[.57*side,.48]],c)
			draw_circle(p.call(0,-.68),.112*s,c,true,-1,true)
		"blast":
			var rim := PackedVector2Array()
			for i in 18:
				rim.append(o+Vector2.from_angle(i*PI/9.)*s*(.212 if i%2 else .48))
			draw_colored_polygon(rim,c)
			draw_circle(o,.12*s,c.darkened(.53),true,-1,true)
		"storm":
			for j in 3:
				var pos: Vector2 = p.call(-.13+.14*j,-.49+.43*j)
				var width := s*(.41-.079*j)
				draw_line(pos-Vector2(width,0),pos+Vector2(width,0),c,w*1.35,true)
				draw_arc(pos+Vector2(width,-w),w,-PI*.5,PI*.5,12,c,w*.81,true)
			draw_line(p.call(.29,.72),p.call(.48,.72),c,w,true)
		"wolf":
			poly.call([[-.72,-.86],[-.3,-.44],[.3,-.44],[.72,-.86],[.7,.02],[.3,.42],[.12,.84],[-.12,.84],[-.3,.42],[-.7,.02]],c)
			poly.call([[-.3,-.44],[.3,-.44],[.1,.3],[-.1,.3]],c.lightened(.38))
			for side in [-1.,1.]:
				poly.call([[.46*side,-.11],[.12*side,.02],[.24*side,.17],[.39*side,.1]],Color("301f29"))
				draw_circle(p.call(.29*side,.045),s*.038,Color("ffd36b"))
				poly.call([[.4*side,-.35],[.64*side,-.66],[.6*side,-.19]],c.darkened(.44))
			draw_circle(p.call(0.,.72),s*.07,Color("2a1c22"))
		"deer":
			poly.call([[-.26,-.2],[.26,-.2],[.2,.42],[.1,.86],[-.1,.86],[-.2,.42]],c)
			for side in [-1.,1.]:
				poly.call([[.24*side,-.18],[.62*side,-.3],[.3*side,.02]],c.darkened(.15))
				draw_line(p.call(.14*side,-.22),p.call(.46*side,-.9),c,w,true)
				draw_line(p.call(.27*side,-.5),p.call(.7*side,-.66),c,w*.8,true)
				draw_line(p.call(.2*side,-.36),p.call(.06*side,-.74),c,w*.8,true)
				draw_circle(p.call(.15*side,.1),s*.049,Color("2a1c22"))
			poly.call([[-.14,.61],[.14,.61],[.09,.8],[-.09,.8]],Color("39242a"))
		"sword":
			poly.call([[-.43,.17],[.48,-.77],[.81,-.81],[.77,-.48],[-.17,.43]],c)
			draw_line(p.call(-.71,.71),p.call(-.17,.17),c,w,true)
			draw_line(p.call(-.73,-.13),p.call(.13,.73),c,w,true)
		"watch":
			draw_arc(o,s*.33,0,TAU,24,c,w,true)
			draw_circle(o,s*.135,c,true,-1,true)
		"horns":
			draw_arc(p.call(0,.2),s*.2,0,TAU,24,c,w*1.6,true)
			for side in [-1.,1.]:
				poly.call([[.12*side,-.12],[.52*side,-.3],[.6*side,-.86],[.84*side,-.34],[.7*side,.02],[.3*side,.1]],c)
				draw_circle(p.call(.15*side,.14),s*.045,c,true,-1,true)
		"cloud":
			draw_circle(p.call(-.36,.14),s*.17,c,true,-1,true)
			draw_circle(p.call(.02,-.1),s*.24,c,true,-1,true)
			draw_circle(p.call(.42,.16),s*.16,c,true,-1,true)
			draw_rect(Rect2(p.call(-.36,.1),Vector2(s*.39,s*.19)),c)
			draw_circle(p.call(.02,-.24),s*.13,c.lightened(.6),true,-1,true)
		"fog":
			draw_circle(p.call(.21,-.35),s*.189,Color("f9d690"),true,-1,true)
			for i in 3:
				var wave := PackedVector2Array()
				var y := -.24+.329*i
				for j in 18:
					var f := j/17.
					wave.append(p.call(-.753+1.36*f+.15*(i%2),y+.081*sin(f*TAU+.73*i)))
				draw_polyline(wave,Color("25384d"),w*1.96,true)
				draw_polyline(wave,c.lightened(.12*i),w*1.25,true)
				draw_circle(wave[0],w*.68,c,true,-1,true)
		"thunder":
			draw_circle(p.call(-.34,-.3),s*.16,c.darkened(.18),true,-1,true)
			draw_circle(p.call(.04,-.46),s*.21,c.darkened(.18),true,-1,true)
			draw_circle(p.call(.42,-.28),s*.15,c.darkened(.18),true,-1,true)
			draw_rect(Rect2(p.call(-.34,-.32),Vector2(s*.38,s*.17)),c.darkened(.18))
			poly.call([[.2,-.12],[-.26,.42],[.02,.42],[-.12,.94],[.36,.26],[.1,.26]],Color("fff1b8"))
		"snow":
			for i in 3:
				var arm := Vector2.from_angle(i*PI/3.+PI*.5)
				draw_line(o-arm*s*.42,o+arm*s*.42,c,w,true)
				for j in [-1.,1.]:
					for q in [-1.,1.]:
						draw_line(o+arm*s*.24*j,o+arm*s*.24*j+arm.rotated(q*.8)*s*.15*j,c,w*.8,true)
		"book":
			for m: float in [-1.0, 1.0]:
				poly.call([[0.0, -0.42], [0.30 * m, -0.58], [0.80 * m, -0.50], [0.80 * m, 0.48], [0.30 * m, 0.40], [0.0, 0.58]], c if m > 0.0 else c.darkened(0.12))
				for k in 3:
					draw_line(p.call(0.18 * m, -0.24 + k * 0.24), p.call(0.62 * m, -0.28 + k * 0.24), Color("4b2933"), w * 0.7, true)
		"moon":
			draw_arc(o,s*.306,.06,4.14,24,c,w*2.,true)
		"grab":
			draw_arc(o,s*.31,-.42,3.54,16,c,w*1.52,true)
			draw_line(p.call(-.52,-.65),p.call(-.52,.04),c,w,true)
			draw_line(p.call(0,-.8),p.call(0,.1),c,w,true)
			draw_line(p.call(.46,-.56),p.call(.46,.13),c,w,true)
		"throw":
			draw_arc(p.call(-.01,.44),s*.39,PI,TAU-.64,18,c,w,true)
			poly.call([[.15,-.04],[.87,.46],[.82,-.4]],c)
		"plus":
			draw_line(p.call(-0.7, 0), p.call(0.7, 0), c, w * 1.6, true)
			draw_line(p.call(0, -0.7), p.call(0, 0.7), c, w * 1.6, true)
		"cross":
			draw_line(p.call(-.62,-.62),p.call(.62,.62),c,w,true)
			draw_line(p.call(-.62,.62),p.call(.62,-.62),c,w,true)
		_:
			draw_arc(o,s*.36,0,TAU,20,c,w,true)
			draw_circle(o,s*.127,c,true,-1,true)


## Gedanken der Kreatur. Gleiche Zeichen in der Sprechblase und im Buch.
func _mind(k: String) -> void:
	var u:=minf(size.x,size.y)/32.
	draw_set_transform(size*.5,0.,Vector2.ONE*u)
	var ink:=tint
	var amber:=Color("ee9f26")
	var scarlet:=Color("cb493e")
	var jade:=Color("299e89")
	var line:=func(x: float,y: float,a: float,b: float,col: Color=Color.TRANSPARENT,w:=2.5):
		draw_line(Vector2(x,y),Vector2(a,b),ink if col==Color.TRANSPARENT else col,w,true)
	var dot:=func(x: float,y: float,r: float,c: Color): draw_circle(Vector2(x,y),r,c,true,-1,true)
	var gem:=func(pts: Array,c: Color): draw_colored_polygon(PackedVector2Array(pts),c)
	match k:
		"hunger":
			line.call(-10,10,5,-4,ink,5.)
			for p in [Vector2(-12,7),Vector2(-8,11)]: draw_circle(p,3.,ink)
			dot.call(4,-4,9.,scarlet)
			dot.call(6,-6,5.,amber)
		"thirst":
			gem.call([Vector2(-9,2),Vector2(0,-14),Vector2(9,2)],jade)
			dot.call(0,3,9.,jade)
			dot.call(-3,4,2.,Color.WHITE)
		"sleep":
			dot.call(-1,0,12.,ink)
			dot.call(4,-5,10.,Color("fff1cb"))
			dot.call(6,-5,3.,amber)
		"treasure":
			gem.call([Vector2(-14,-4),Vector2(-7,-11),Vector2(7,-11),Vector2(14,-4),Vector2(0,13)],jade)
			gem.call([Vector2(-7,-4),Vector2(0,-11),Vector2(7,-4),Vector2(0,13)],Color("93e1bc"))
			line.call(-12,-4,12,-4)
		"friend":
			dot.call(-3,-6,6.,ink)
			draw_arc(Vector2(-3,11),9.,PI,TAU,19,ink,6.,true)
			for x in [7,11]: dot.call(x,0,3.,scarlet)
			gem.call([Vector2(4,1),Vector2(14,1),Vector2(9,7)],scarlet)
		"curiosity":
			draw_arc(Vector2(-6,-5),6.,PI,TAU*1.25,21,ink,3.,true)
			line.call(-6,0,-6,5)
			dot.call(-6,11,2.,ink)
			dot.call(7,4,6.,jade)
			dot.call(5,4,3.,ink)
		"idea":
			dot.call(0,-3,8.,amber)
			for i in 5:
				var p:=Vector2.from_angle(PI+i*PI*.25)
				draw_line(p*10.4-Vector2(0,2),p*14.-Vector2(0,2),scarlet,2.,true)
			for y in [6,10]: line.call(-4,y,4,y)
		_:
			dot.call(0,1,13.,jade if k=="jealousy" else amber)
			for side in [-1,1]:
				dot.call(5*side,0,2.,ink)
				if k in ["defiance","jealousy"]: line.call(2*side,-3,10*side,-7)
				if k=="fear": line.call(2*side,-7,9*side,-4)
				if k=="pride": line.call(6*side,-6,10*side,-9,scarlet)
			match k:
				"fear": dot.call(0,7,3.8,ink)
				"boredom":
					line.call(-9,-1,9,-1)
					line.call(-5,7,4,7)
				"jealousy","defiance": line.call(-5,8,4,5)
				_: draw_arc(Vector2(0,3),5.,.13,PI-.13,16,ink,2.5,true)
