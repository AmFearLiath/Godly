class_name OmgDial
extends Control
## Der Rand zeigt die drei Gesinnungen. Der Shader füllt das Glas, nur
## Änderungen der Zahl oder der Segmente erfordern neue Zeichenbefehle.
const Gold = preload("res://modules/shell/regalia.gd")
var power := 0.0
var shown := 0.0
var limit := 300.0
var _liquid := ShaderMaterial.new()
var _last := Vector3.ZERO
var _font := preload("res://assets/fonts/Inter-schwer.ttf")


func _init() -> void:
	custom_minimum_size = Vector2(104,104)
	var glass := ColorRect.new()
	glass.mouse_filter = MOUSE_FILTER_IGNORE
	glass.position = Vector2(15,15)
	glass.size = Vector2(74,74)
	glass.show_behind_parent = true
	_liquid.shader = preload("res://shaders/faith_glass.gdshader")
	glass.material = _liquid
	add_child(glass)


func _process(delta: float) -> void:
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	var before := int(shown)
	shown = power if calm else lerpf(shown,power,1.-exp(-delta*6.))
	if absf(power-shown)<.02:
		shown = power
	_liquid.set_shader_parameter("still",calm)
	_liquid.set_shader_parameter("level",clampf(shown/maxf(1.,limit),0.,1.))
	if not _last.is_equal_approx(Omg.look.weights) or int(shown)!=before:
		_last = Omg.look.weights
		_liquid.set_shader_parameter("hue",Omg.look.color("glow").lerp(Gold.CYAN,_last.y*.55))
		queue_redraw()


func _draw() -> void:
	var c := size*.5
	var l := Omg.look
	var metal := l.color("metal_edge")
	for i in 18:
		var dir := Vector2.from_angle(i*TAU/18.)
		var rise := 5.*l.weights.x+12.*l.weights.z
		var tangent := dir.orthogonal()*4.
		draw_polygon(PackedVector2Array([c+dir*46.-tangent,c+dir*(50.+rise)+tangent*l.weights.x,c+dir*46.+tangent]),PackedColorArray([metal,l.color("jewel"),l.color("mount")]))
	draw_arc(c,44.,0.,TAU,80,l.color("seal"),17.,true)
	draw_arc(c,50.,0.,TAU,80,metal,3.,true)
	draw_arc(c,49.,PI,TAU,48,l.color("jewel"),2.,true)
	draw_arc(c,37.,0.,TAU,72,Gold.GOLD,2.,true)
	var start := -PI*.5
	for part in [[_last.x,Gold.GOLD],[_last.y,Gold.CYAN],[_last.z,Color("ff5932")]]:
		var end: float = start+TAU*part[0]
		if end-start>.01:
			draw_arc(c,42.8,start,end,64,part[1],5.,true)
		start = end
	for i in 16:
		var dir := Vector2.from_angle(i*TAU/16.)
		draw_line(c+dir*39.,c+dir*47.,Color("171525"),1.8,true)
		if i%4==0:
			Gold._diamond(self,c+dir*48.,6,8,Gold.GOLD)
			Gold._diamond(self,c+dir*48.,3,5,Gold.IVORY)
	var text := str(int(shown))
	var pos := c+Vector2(-_font.get_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,-1,25).x*.5,9)
	draw_string_outline(_font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,25,6,Color("090d20e0"))
	draw_string(_font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color.WHITE)
