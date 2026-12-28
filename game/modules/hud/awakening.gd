extends Control
## Der schlafende Halbmond öffnet sich in den Strahlen des ersten Rufs.
var _asleep := true
var _time := .0


static func mark(button: Button, need: int) -> void:
	var seal: Control = button.get_meta("asleep",null) if button.has_meta("asleep") else null
	if not seal and need>0:
		seal = new()
		button.add_child(seal)
		button.set_meta("asleep",seal)
		seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal.set_process(false)
	if seal and seal._asleep!=(need>0):
		seal._asleep = need>0
		seal._time = .0
		seal.visible = seal._asleep or not Omg.config.get_value("access/reduced_motion")
		seal.set_process(not seal._asleep and seal.visible)
		seal.queue_redraw()


func _process(dt: float) -> void:
	_time += dt
	if _time>.83:
		hide()
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var at := size*Vector2(.5,.422)
	var r := minf(size.x,size.y)*.262
	if _asleep:
		draw_circle(at,r,Color("142139eb"),true,-1.,true)
		draw_arc(at,r,0.,TAU,48,Color("aaa1b9"),1.7,true)
		draw_circle(at-Vector2(.13,-.04)*r,r*.641,Color("fff1bd"),true,-1.,true)
		draw_circle(at+Vector2(.126,-.23)*r,r*.604,Color("182342"),true,-1.,true)
		draw_arc(at+Vector2(.081,-.24)*r,.48*r,.59,2.52,12,Color("d8eafa"),1.5,true)
		draw_circle(at+Vector2(.56,-.44)*r,r*.113,Color("fff4d8"),true,-1.,true)
	else:
		var t:=smoothstep(.0,.83,_time)
		var gold:=Color(1.,.823,.431,1.-t)
		draw_arc(at,r*(.58+1.3*t),0.,TAU,54,gold,3.,true)
		for j in 12:
			var ray:=Vector2.from_angle(j*PI/6.+.38*t)*r
			draw_line(at+ray*(.49+t),at+ray*(1.12+1.31*t),gold,2.6,true)
