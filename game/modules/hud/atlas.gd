extends Control
## Kartenbild aus denselben globalen Texturen wie das Gelände. Die Symbole
## werden nur bei geöffneter Karte aktualisiert. Ein Klick fliegt zum Ziel.
const Gold = preload("res://modules/shell/regalia.gd")
var _extent := 0.
var _wait := 0.
var _send: Button
var _map: OmgModule


func _ready() -> void:
	_extent = Omg.mod("terrain").half
	var relief := ColorRect.new()
	relief.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	relief.show_behind_parent = true
	relief.mouse_filter = MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/atlas.gdshader")
	relief.material = mat
	add_child(relief)
	OmgLoc.bind(self,"tooltip_text","hud.map.fly")
	mouse_default_cursor_shape = CURSOR_CROSS
	clip_contents = true
	_map = Omg.mod("discovery")
	if _map:
		_send = Button.new()
		_send.toggle_mode = true
		_send.focus_mode = Control.FOCUS_NONE
		_send.add_theme_font_size_override("font_size",15)
		_send.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE,Control.PRESET_MODE_MINSIZE,6)
		_send.grow_vertical = Control.GROW_DIRECTION_BEGIN
		OmgLoc.bind(_send,"tooltip_text","discovery.send.tip")
		add_child(_send)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	if _send:
		_send.visible = not _map._open
		_send.disabled = _map.spare()<=0
		_send.text = Omg.loc.text("discovery.pick" if _send.button_pressed else "discovery.send",{"n":_map.spare()})
	_wait -= dt
	if _wait<=0.:
		queue_redraw()
		_wait = .1


func _at(p: Vector3) -> Vector2:
	return (Vector2(p.x,p.z)/_extent+Vector2.ONE)*size*.5


func _draw() -> void:
	var cam := Omg.mod("camera")
	if cam==null or cam.node==null:
		return
	var town := Omg.mod("settlement")
	if town:
		for t in town.towns:
			if _map and not _map.knows(t.center):
				continue
			var p := _at(t.center)
			draw_circle(p,8.,Gold.NIGHT)
			Gold._diamond(self,p,6.,7.,Gold.GOLD if t.god==0 else Color("f46547") if t.god==1 else Gold.IVORY)
	var life := Omg.mod("life")
	if life:
		for creature in life.list.values():
			var p := _at(creature.pos)
			draw_circle(p,4.,Gold.NIGHT)
			draw_circle(p,2.7,Gold.CYAN)
	var roads := Omg.mod("journeys")
	if roads:
		for trip in roads.trips:
			var here: Vector2 = roads.spot(trip,trip.at)
			draw_circle(_at(Vector3(here.x,0.,here.y)),2.2,Gold.IVORY)
	var finds := Omg.mod("finds")
	if finds:
		for f in finds.list.values():
			if f.found:
				var p := _at(f.at)
				draw_circle(p,6.,Gold.NIGHT)
				Gold._diamond(self,p,4.,5.,Color("f46547") if f.kind=="bandits" and f.used=="" else Color("8fe07a") if f.used=="" else Color("8d8672"))
	var news := Omg.mod("alerts")
	if news and news.on():
		for a in news.view():
			if a.level<1: continue
			var p := _at(a.pos)
			var tint := Color("ff8352") if a.tone=="bad" else Color("a6f295") if a.tone=="good" else Gold.GOLD
			var beat := .5 if Omg.config.get_value("access/reduced_motion") else .5-.5*cos(news.clock*2.7)
			draw_arc(p,7.+beat*4.5,0.,TAU,32,Color(Gold.NIGHT,.76),3.,true)
			draw_arc(p,7.+beat*4.5,0.,TAU,32,Color(tint,.96-beat*.45),1.6,true)
			Gold._diamond(self,p,5.,6.,Gold.NIGHT)
			Gold._diamond(self,p,3.,4.,tint)
	if _map:
		for scout in _map.scouts:
			var here: Vector2 = _map.spot(scout,scout.at)
			draw_circle(_at(Vector3(here.x,0.,here.y)),4.,Gold.NIGHT)
			draw_circle(_at(Vector3(here.x,0.,here.y)),2.6,Color("8fe07a"))
	var center := _at(cam.focus)
	var dir := Vector2(-sin(cam.yaw),-cos(cam.yaw))
	draw_arc(center,11.,0.,TAU,32,Color.WHITE,1.8,true)
	draw_colored_polygon(PackedVector2Array([center+dir*11.+dir.orthogonal()*4.,center+dir*17.,center+dir*11.-dir.orthogonal()*4.]),Color.WHITE)
	var rim := Omg.look.color("metal_edge")
	draw_rect(Rect2(Vector2.ZERO,size),rim,false,4.)
	draw_rect(Rect2(Vector2.ZERO,size).grow(-5.),Color(Omg.look.color("jewel"),.8),false,1.)
	for corner in [Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]:
		var point: Vector2 = corner+(size*.5-corner).sign()*Vector2.ONE*6.
		Gold._diamond(self,point,8.,9.,rim)
		Gold._diamond(self,point,5.,6.,Omg.look.color("jewel"))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		var cam := Omg.mod("camera")
		if cam and cam.enabled:
			var pos: Vector2 = (event.position/size*2.-Vector2.ONE)*_extent
			if _send and _send.visible and _send.button_pressed:
				_send.button_pressed = false
				Omg.actions.request("scout",{"at":Omg.mod("terrain").on(pos.x,pos.y)})
				return
			cam.fly(Omg.mod("terrain").on(pos.x,pos.y),clampf(cam.dist,55.,210.),1.05)
