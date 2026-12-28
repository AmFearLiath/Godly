extends RefCounted
## Zeichnet Beschläge unter dem nativen Buttontext. Fokus, Bedienung und
## Sprachwechsel bleiben damit bei Godot und OmgLoc.
const IVORY := Color("fff3d4")
const NIGHT := Color("101422")
const GOLD := Color("f6c465")
const CYAN := Color("73deff")

static func decorate(b: Button, key: String, playing := false) -> void:
	var blank := StyleBoxEmpty.new()
	blank.content_margin_left = 44
	blank.content_margin_right = 44
	for state in ["normal","focus","pressed","hover","disabled"]:
		b.add_theme_stylebox_override(state,blank)
	for name in ["font_color","font_focus_color","font_pressed_color","font_hover_color"]:
		b.add_theme_color_override(name,IVORY)
	b.add_theme_font_override("font",load("res://assets/fonts/Inter-fett.ttf"))
	b.add_theme_color_override("font_outline_color",Color("080914"))
	b.add_theme_constant_override("outline_size",5)
	var plate := Control.new()
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.show_behind_parent = true
	b.add_child(plate)
	plate.draw.connect(_plate.bind(plate,key.get_slice(".",2),playing))
	b.draw.connect(plate.queue_redraw)
	b.focus_entered.connect(_animate.bind(b,true))
	b.focus_exited.connect(_animate.bind(b,false))
	b.mouse_entered.connect(b.grab_focus)
	Omg.look.changed.connect(b.queue_redraw)

static func _animate(b: Button, target: bool) -> void:
	if not b.is_inside_tree() or Omg.config.get_value("access/reduced_motion"):
		return
	if b.has_meta("motion"):
		b.get_meta("motion").kill()
	var tween := b.create_tween()
	b.set_meta("motion",tween)
	b.pivot_offset = b.size*.5
	tween.tween_property(b,"scale",Vector2.ONE*(1.042 if target else 1.),.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func _rim(b: Control, pad: float, top: Color, mid: Color, low: Color) -> void:
	var w := b.size.x
	var h := b.size.y
	var r := h*.31
	var p := PackedVector2Array([Vector2(pad,h*.5),Vector2(pad+r,pad),Vector2(w-pad-r,pad),Vector2(w-pad,h*.5),Vector2(w-pad-r,h-pad),Vector2(pad+r,h-pad)])
	b.draw_polygon(p,PackedColorArray([mid,top,top,mid,low,low]))

static func _diamond(b: Control, at: Vector2, width: float, height: float, tint: Color) -> void:
	var x := Vector2(width,0)
	var y := Vector2(0,height)
	b.draw_polygon(PackedVector2Array([at-y,at+x,at+y,at-x]),PackedColorArray([Color.WHITE,tint,tint.darkened(.65),tint.lightened(.42)]))

static func _plate(b: Control, kind: String, playing: bool) -> void:
	var button := b.get_parent() as Button
	var active := button.has_focus() or button.is_hovered()
	var hot := Omg.look.color("glow").lerp(CYAN,Omg.look.weights.y*.58)
	var metal := Omg.look.color("metal").lerp(GOLD,.47)
	if playing:
		metal = Omg.look.color("metal_edge").lerp(Omg.look.color("jewel"),.42)
		hot = Omg.look.color("jewel")
	var shine := Color("ffedaf") if active else metal
	var h := b.size.y
	var w := b.size.x
	_rim(b,-4,Color("22122566"),Color("140c13ad"),Color("03050de0"))
	_rim(b,-1,shine,Color("856038"),metal if playing else Color("f6ac3c"))
	_rim(b,1,Color("474769"),Color("151633"),Color("303047"))
	_rim(b,3,Color("ffefb0"),Color("bb8646"),shine)
	_rim(b,5,Color("605985"),Color("111325"),Color("293456"))
	var glow := hot if active else Color("4a4050")
	var core := Color("182033").lerp(glow,.3 if active else .08)
	if playing:
		core = Omg.look.color("seal").lerp(glow,.23 if active else .02)
		if Omg.look.weights.x>0.:
			for side in [0,1]:
				var at := Vector2(w*side,h*.5)
				var bird := Vector2(-1. if side==0 else 1.,0.)
				for i in 3:
					var v := at+bird*(11.+6.*i)*Omg.look.weights.x-Vector2(0,16.-8.*i)*Omg.look.weights.x
					b.draw_line(at,v,Color(Omg.look.color("panel"),Omg.look.weights.x),5.-i,true)
		if Omg.look.weights.z>0.:
			for side in [0,1]:
				var at := Vector2(w*side,h*.5)
				var point := Vector2(-1. if side==0 else 1.,0.)*Omg.look.weights.z
				b.draw_polygon(PackedVector2Array([at-Vector2(0,6),at+point*21.-Vector2(0,17),at+point*11.,at+Vector2(0,7)]),PackedColorArray([metal,hot,metal,core]))
	if button.button_pressed:
		core = core.darkened(.54)
	_rim(b,6,core.lightened(.12),core,NIGHT)
	for side in [0,1]:
		var d := 1. if side==0 else -1.
		var at := Vector2(w*side,h*.5)
		_diamond(b,at+Vector2(d*9,0),6,h*.21,metal)
		if active:
			_diamond(b,at-Vector2(d*13,0),10,h*.27,GOLD)
			_diamond(b,at-Vector2(d*13,0),6,h*.18,hot)
			for i in 3:
				b.draw_line(at+Vector2(d*24,h*.5-7-i),at+Vector2(d*(w*.5),h*.5-7-i),Color(hot,.65/(i+1)),2.)
	var text_width := button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_CENTER,-1,button.get_theme_font_size("font_size")).x
	var room := (w-text_width)*.5
	if room<48.:
		return
	var icon := Vector2(minf(h*.91,room*.51+4.),h*.5)
	b.draw_set_transform(icon,0,Vector2.ONE*minf(h/56.,(room-icon.x-8.)/16.))
	_insignia(b,kind,shine)
	b.draw_set_transform(Vector2.ZERO)

static func _insignia(b: Control, kind: String, c: Color) -> void:
	var v := Vector2.ZERO
	match kind:
		"brumm":
			for side in [-1,1]:
				b.draw_circle(Vector2(4*side,-8),3.3,c,true,-1,true)
				b.draw_circle(Vector2(10*side,-3),2.7,c,true,-1,true)
				b.draw_circle(Vector2(4*side,7),4.6,c,true,-1,true)
			b.draw_circle(Vector2(0,4),6.2,c,true,-1,true)
		"ringel":
			var coil := PackedVector2Array()
			for i in 45:
				var u := i/44.
				coil.append(Vector2.from_angle(2.44+u*TAU*1.35)*(1.7+u*10.4))
			coil.append(Vector2(6,-13))
			b.draw_polyline(coil,c,3.8,true)
			b.draw_circle(coil[0],2.2,c,true,-1,true)
		"resume","continue","intro":
			if kind=="intro":
				b.draw_arc(v,12,0,TAU,32,c,1.8,true)
			var s := .59 if kind=="intro" else 1.
			b.draw_colored_polygon(PackedVector2Array([Vector2(-7,-12)*s,Vector2(12,0)*s,Vector2(-7,12)*s]),c)
		"settings":
			for i in 8:
				var p := Vector2.from_angle(i*TAU/8.)
				b.draw_line(p*7,p*12,c,4.,true)
			b.draw_arc(v,7.,0,TAU,32,c,4.,true)
		"quit":
			b.draw_arc(v,10,-1.,PI+1.,36,c,3.,true)
			b.draw_line(Vector2(0,-13),Vector2(0,0),c,3.,true)
		"multi","host","players":
			for i in [-1,1,0]:
				var p := Vector2(8*i,-5-abs(i)*2)
				b.draw_circle(p,4,c,true,-1,true)
				b.draw_arc(p+Vector2(0,12),4,PI,TAU,18,c,5,true)
		"campaign":
			var star := PackedVector2Array()
			for i in 10:
				star.append(Vector2.from_angle(-PI*.5+i*PI*.2)*(14. if i%2==0 else 5.6))
			b.draw_colored_polygon(star,c)
		"credits":
			b.draw_circle(v,11,c,true,-1,true)
			b.draw_circle(Vector2(0,-5),2,NIGHT)
			b.draw_line(Vector2(0,-1),Vector2(0,6),NIGHT,3)
		"new","main":
			b.draw_arc(v,8.,0,TAU,32,c,1.5,true)
			for i in 4:
				var p := Vector2.from_angle(i*PI*.5)
				b.draw_colored_polygon(PackedVector2Array([p*14,p.orthogonal()*4,-p.orthogonal()*4]),c)
		_:
			b.draw_colored_polygon(PackedVector2Array([Vector2(-12,8),Vector2(-12,-9),Vector2(-4,-9),Vector2(-1,-6),Vector2(11,-6),Vector2(11,7)]),c)
			b.draw_line(Vector2(-11,6),Vector2(-7,-3),NIGHT,2.)
			b.draw_line(Vector2(-8,-3),Vector2(12,-3),NIGHT,2.)

static func panel(p: PanelContainer) -> void:
	const Patina = preload("res://modules/hud/patina.gd")
	p.theme = Patina.skin()
	p.theme_type_variation = "Sheet"
	Patina.frame(p)
	p.add_to_group("omg_skin")


## Schlussstein der Menüachse. Liegt außerhalb der Trefferflächen.
static func flourish(menu: VBoxContainer) -> void:
	var center := Vector2(menu.size.x*.5,menu.size.y+19.)
	var w := menu.size.x
	for side in [-1,1]:
		var d := Vector2(side,0)
		var points := PackedVector2Array([center+d*14.,center+d*w*.43-Vector2(0,7),center+d*w*.18+Vector2(0,1),center+d*15.+Vector2(0,8)])
		menu.draw_colored_polygon(points,Color("421e0c"))
		menu.draw_polyline(points,GOLD,2.,true)
		menu.draw_line(center+d*22.,center+d*w*.32-Vector2(0,4),IVORY,1.,true)
	_diamond(menu,center,16.,19.,GOLD)
	_diamond(menu,center,10.,13.,Omg.look.color("glow"))
