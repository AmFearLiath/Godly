extends Control
## Kleiner Hinweis am Kontaktpunkt der 3D-Hand. Keine Eingabeumleitung.
var _mode := ""
var _icon: OmgGlyph


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon = OmgGlyph.make("star",18.,Omg.look.color("jewel"))
	_icon.size = Vector2.ONE*18.
	_icon.position = Vector2(-9,-9)
	add_child(_icon)
	Omg.look.changed.connect(_change)
	hide()


func _change() -> void:
	_icon.tint = Omg.look.color("jewel")
	queue_redraw()


func _process(_dt: float) -> void:
	var hand := Omg.mod("hand")
	if not hand or not hand.enabled or not get_parent().is_visible_in_tree():
		hide()
		return
	var over := get_viewport().gui_get_hovered_control()
	var new_mode := ""
	var wonder := Omg.mod("miracles")
	if over and over is BaseButton:
		new_mode = "star"
	elif hand.held:
		new_mode = "throw"
	elif wonder and wonder.kind!="":
		new_mode = wonder.info[wonder.kind].get("sign",wonder.kind)
	elif Omg.mod("plans") and Omg.mod("plans").kind!="":
		new_mode = "build"
	elif Omg.mod("land") and Omg.mod("land").tool!="":
		new_mode = "land"
	else:
		match hand.target.get("type",""):
			"creature": new_mode = "paw"
			"person","thing","plant","stock","building","beast": new_mode = "grab"
	visible = new_mode!=""
	if visible:
		var mouse := get_viewport().get_mouse_position()
		position = mouse+Vector2(-19. if mouse.x>get_viewport_rect().size.x-45. else 19.,-19. if mouse.y>45. else 19.)
		if new_mode!=_mode:
			_mode = new_mode
			_icon.kind = _mode
			_icon.queue_redraw()


func _draw() -> void:
	var l := Omg.look
	draw_circle(Vector2.ZERO,14.,l.color("rim_shadow"),true,-1,true)
	draw_arc(Vector2.ZERO,13.,0.,TAU,32,l.color("metal_edge"),2.,true)
	for i in 4:
		var dir := Vector2.from_angle(PI*.5*i+.785)
		var spike := l.weights.z*6.+l.weights.x*3.
		draw_line(dir*12.,dir*(13.+spike),l.color("jewel"),2.,true)
