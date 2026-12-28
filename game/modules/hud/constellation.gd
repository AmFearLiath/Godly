extends Control
## Blattgold auf der Himmelskarte. Titel, Freischaltung und Eingabe bleiben bei OmgStarPath.
const RANK=preload("res://modules/hud/rank.gd")
const GOLD:=Color("e4b75b")
const PALE:=Color("fff3bc")
var _dial: Node3D
var _picture: TextureRect
var _chapter:=0
var _closed:=false
var _accent:=GOLD


func _init(number: int,closed: bool,hue: Color) -> void:
	mouse_filter=MOUSE_FILTER_IGNORE
	_chapter=clampi(number-1,0,5)
	_closed=closed
	_accent=hue
	custom_minimum_size=Vector2(0,242)
	_picture=TextureRect.new()
	_picture.texture=load("res://assets/ui/chapters/isle%d.jpg"%(_chapter+1))
	_picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode=TextureRect.STRETCH_SCALE
	_picture.material=ShaderMaterial.new()
	_picture.material.shader=preload("res://modules/hud/vignette.gdshader")
	_picture.material.set_shader_parameter("tint",hue)
	_picture.material.set_shader_parameter("locked",closed)
	_picture.material.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
	_picture.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(_picture)
	_picture.show_behind_parent=true
	_picture.set_anchors_preset(PRESET_FULL_RECT)


func _ready() -> void:
	var path:=get_canvas_layer_node() as OmgStarPath
	if path and _chapter<path._isles.size():
		_dial=preload("res://modules/hud/astrolabe.gd").new()
		_dial.plant(path._isles[_chapter],_chapter,path._camp.order[_chapter],_closed,_accent)
	# Englische und deutsche Langtexte, auch mit Rekord und Erbe, haben Vorrang.
	var v:=get_parent() as VBoxContainer
	if v:
		v.minimum_size_changed.connect(_fit)
		v.resized.connect(_fit)
		_fit.call_deferred()


func _exit_tree() -> void:
	if is_instance_valid(_dial):
		_dial.queue_free()


func _fit() -> void:
	var v:=get_parent() as VBoxContainer
	if not v or not v.get_parent(): return
	var free: float=v.get_parent().size.y+v.offset_bottom-v.offset_top
	var rest:=v.get_combined_minimum_size().y-custom_minimum_size.y
	custom_minimum_size.y=clampf(free-rest-10.,1.,242.)
	_picture.visible=custom_minimum_size.y>=80.
	_picture.material.set_shader_parameter("crop",clampf(custom_minimum_size.y*16./(9.*maxf(1.,v.size.x)),.32,1.))
	queue_redraw()


func _draw() -> void:
	if not _picture.visible: return
	var pos:=Vector2(size.x*.5,size.y*.95)
	for sign_ in [-1.,1.]:
		var axis:=Vector2(sign_,0.)
		var down:=Vector2.DOWN
		for i in 7:
			var p:=pos+axis*(38.+i*12.)-down*(i*i*.19)
			var q:=p+axis*16.-down*(13.-i)
			draw_polygon(PackedVector2Array([p,p+axis*8.,q,p-down*5.]),PackedColorArray([GOLD.darkened(.44),PALE,GOLD,GOLD.darkened(.42)]))
	draw_circle(pos,34.,Color("16132b"),true,-1.,true)
	draw_arc(pos,33.,0,TAU,54,GOLD,3.,true)
	draw_arc(pos,27.,0,TAU,54,Color(_accent,.8),1.25,true)
	if _closed:
		draw_arc(pos-Vector2(0,5),8.,PI,TAU,24,PALE,4.,true)
		draw_rect(Rect2(pos-Vector2(12,4),Vector2(24,18)),GOLD)
		draw_circle(pos+Vector2(0,3),3.,Color("331430"))
	else:
		RANK.engrave(self,pos,21.,_chapter,PALE,_accent)
