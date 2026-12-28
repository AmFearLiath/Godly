extends RefCounted
## Eine gemeinsame Palette für alle Spieltafeln und Untermenüs. Größen und
## Trefferflächen sind bei jeder Gesinnung gleich.
static var _skin: Theme
static var _styles := {}
static var _badges := {}


static func contrast(a: Color, b: Color) -> float:
	return OmgStyle.contrast(a,b)


static func paper() -> Color:
	return Omg.look.color("panel")


static func ink() -> Color:
	return OmgStyle.ink()


static func readable(base: Color, text: Color) -> Color:
	return OmgStyle.readable(base,text)


static func skin() -> Theme:
	if _skin:
		return _skin
	_skin = OmgStyle.get_theme().duplicate(true) as Theme
	for slot in ["panel","page","normal","pressed","hover","disabled","focus","field","bar","fill"]:
		var box := StyleBoxFlat.new()
		var page: bool = slot=="page"
		box.content_margin_left = 32 if page else 14
		box.content_margin_right = box.content_margin_left
		box.content_margin_top = 23 if page else 11 if slot=="panel" else 8
		box.content_margin_bottom = box.content_margin_top
		if slot in ["fill","bar"]:
			box.set_content_margin_all(0)
			box.content_margin_top = 4
			box.content_margin_bottom = 4
		if slot in ["page","panel"]:
			box.shadow_size = 16 if page else 7
			box.shadow_offset = Vector2(0,3)
		_styles[slot] = box
	for kind in ["Card","Bubble","PanelContainer","PopupMenu"]:
		_skin.set_stylebox("panel",kind,_styles.panel)
	_skin.set_type_variation("Sheet","PanelContainer")
	_skin.set_stylebox("panel","Sheet",_styles.page)
	for kind in ["Button","Goal","Tile","CheckButton","OptionButton"]:
		for key in ["normal","hover","hover_pressed","pressed","disabled","focus"]:
			var slot: String = "pressed" if key=="hover_pressed" else key
			if kind=="Goal" and slot=="normal":
				slot = "panel"
			_skin.set_stylebox(key,kind,_styles[slot])
	# Alle Rubriken und Aufträge teilen fünf Rahmen. Lokale StyleBox-Overrides
	# würden beim Umfärben für jede Eigenschaft den Button neu vermessen.
	_skin.set_type_variation("Badge","Button")
	for state in ["normal","hover","pressed","focus","disabled"]:
		var slot := StyleBoxFlat.new()
		slot.content_margin_left = 38
		slot.content_margin_right = 13
		slot.content_margin_top = 8
		slot.content_margin_bottom = 8
		_badges[state] = slot
		_skin.set_stylebox(state,"Badge",slot)
	_skin.set_stylebox("hover_pressed","Badge",_badges.pressed)
	_skin.set_type_variation("Tile","Button")
	_skin.set_stylebox("hover","PopupMenu",_styles.hover)
	for kind in ["ItemList","LineEdit"]:
		_skin.set_stylebox("normal" if kind=="LineEdit" else "panel",kind,_styles.field)
		_skin.set_stylebox("focus",kind,_styles.focus)
	for key in ["selected","selected_focus","hovered"]:
		_skin.set_stylebox(key,"ItemList",_styles.hover)
	for kind in ["TabBar","TabContainer"]:
		for key in ["selected","hovered","unselected"]:
			_skin.set_stylebox("tab_"+key,kind,_styles.normal if key=="unselected" else _styles.hover)
	# Ruhige Flächen innerhalb einer Tafel: ohne Zierrahmen, nur eine Stufe heller oder dunkler.
	for slot in ["plate","plaque","tab","tab_on"]:
		var box := StyleBoxFlat.new()
		box.content_margin_left = 20
		box.content_margin_right = 20
		box.content_margin_top = 8 if "tab" in slot else 16
		box.content_margin_bottom = box.content_margin_top
		_styles[slot] = box
	_skin.set_type_variation("Plate","PanelContainer")
	_skin.set_stylebox("panel","Plate",_styles.plate)
	_skin.set_type_variation("Plaque","PanelContainer")
	_skin.set_stylebox("panel","Plaque",_styles.plaque)
	for kind in ["Row","Tab"]:
		_skin.set_type_variation(kind,"Button")
		for state in ["normal","hover","hover_pressed","pressed","disabled","focus"]:
			_skin.set_stylebox(state,kind,_styles.tab_on if "pressed" in state else _styles.hover if state=="hover" else _styles.focus if state=="focus" else _styles.plate if kind=="Row" else _styles.tab)
	for entry: Array in [["Huge","schwer",52],["Big","schwer",30],["Heading","fett",22]]:
		_skin.set_type_variation(entry[0],"Label")
		_skin.set_font("font",entry[0],load("res://assets/fonts/Inter-%s.ttf" % entry[1]))
		_skin.set_font_size("font_size",entry[0],entry[2])
	_skin.set_stylebox("background","ProgressBar",_styles.bar)
	_skin.set_stylebox("fill","ProgressBar",_styles.fill)
	_skin.set_stylebox("slider","HSlider",_styles.bar)
	for slot in ["grabber_area","grabber_area_highlight"]:
		_skin.set_stylebox(slot,"HSlider",_styles.fill)
	Omg.look.changed.connect(refresh)
	Omg.config.changed.connect(_option)
	Omg.get_tree().node_added.connect(_panel_added)
	refresh()
	return _skin


## Auch externe Karten (Werkstatt, Erbgut, Entwicklerfenster) nutzen die
## gemeinsame Fassung. Eigene Materialien und vorhandene Maße bleiben erhalten.
static func _panel_added(node: Node) -> void:
	if node is PanelContainer and (node.theme==_skin or node.theme==OmgStyle.theme or node.theme_type_variation==&"Card"):
		if not node.material:
			frame(node)


static func _option(key: String, on: Variant) -> void:
	if key!="access/reduced_motion": return
	for frame_ in Omg.get_tree().get_nodes_in_group("omg_frames"):
		frame_.material.set_shader_parameter("calm",bool(on))
		if on and frame_.has_meta("deed"):
			frame_.get_meta("deed").kill()
			frame_.material.set_shader_parameter("deed",.0)
	Omg.get_tree().call_group("omg_sockets","queue_redraw")


static func refresh() -> void:
	var l := Omg.look
	var text := ink()
	var base := readable(paper(),text)
	var mount := l.color("mount")
	var rim := l.color("metal_edge")
	var light := l.color("jewel")
	_skin.set_block_signals(true)
	for slot in _styles:
		var b: StyleBoxFlat = _styles[slot]
		b.set_block_signals(true)
		var bar: bool = slot in ["bar","fill"]
		var frame: bool = slot in ["page","panel"]
		var radius := roundi(l.value("curve"))
		b.set_corner_radius_all(4 if bar else radius if frame else mini(14,radius))
		b.set_border_width_all(0 if bar else 2 if frame or slot=="focus" else 1)
		b.border_color = light if slot in ["focus","pressed","hover","plaque","tab_on"] else rim
		if slot=="plate":
			b.border_color = Color(rim,.34)
		elif slot=="plaque":
			b.set_border_width_all(2)
			b.border_color = rim
		elif slot=="tab":
			b.border_color = Color(rim,.45)
		b.shadow_color = Color(l.color("rim_shadow").lerp(light,.18*l.weights.x),.53)
		b.corner_detail = 9
		var tint := base
		match slot:
			"normal","disabled","field": tint = base.lerp(mount,.167)
			"pressed","hover": tint = base.lerp(light,.36)
			"focus": tint = Color.TRANSPARENT
			"bar": tint = l.color("seal")
			"fill": tint = light
			"plate": tint = base.lerp(mount,.09)
		# Dunkle Flächen tragen immer helle Schrift (siehe OmgKit.night) und bleiben in jeder Gesinnung dunkel.
		if slot in ["plaque","tab","tab_on"]:
			tint = Color("141c38").lerp(l.color("seal"),.35)
			tint = tint if slot=="plaque" else tint.lerp(rim,.1 if slot=="tab" else .34)
			tint = tint.darkened(clampf((tint.get_luminance()-.17)*3.,0.,.6))
		b.bg_color = tint if bar or slot in ["focus","plaque","tab","tab_on"] else readable(tint,text)
		if _badges.has(slot):
			var badge: StyleBoxFlat = _badges[slot]
			badge.set_block_signals(true)
			badge.bg_color = b.bg_color
			badge.border_color = b.border_color
			badge.set_border_width_all(b.border_width_top)
			badge.set_corner_radius_all(b.corner_radius_top_left)
			badge.set_block_signals(false)
		b.set_block_signals(false)
	# Die Maße bleiben gleich. Solange dieselbe Tinte lesbar ist, genügt
	# Neuzeichnen. Ein Theme-Wechsel berechnet auch alle verdeckten Listen neu.
	if _skin.get_color("font_color","Label").is_equal_approx(text):
		_skin.set_block_signals(false)
		for view in Omg.get_tree().get_nodes_in_group("omg_skin"):
			if view.is_visible_in_tree():
				view.propagate_call("queue_redraw")
		return
	for kind in ["Label","Small","Title","Strong","Huge","Big","Heading","Row","Tab","Button","LineEdit","CheckButton","OptionButton","PopupMenu","ItemList","TabBar","TabContainer","SpinBox","Goal"]:
		for key in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_hover_pressed_color","font_hovered_color","font_disabled_color","font_unselected_color","font_selected_color","font_hovered_selected_color","font_placeholder_color","caret_color"]:
			_skin.set_color(key,kind,text)
	_skin.set_color("default_color","RichTextLabel",text)
	_skin.set_block_signals(false)
	_skin.emit_changed()


static func frame(p: Control) -> void:
	if p.is_in_group("omg_frames"): return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/patina.gdshader")
	mat.set_shader_parameter("mineral",OmgMaterials.tex("noise"))
	p.material = mat
	p.draw.connect(_edge.bind(p,mat))
	Omg.look.changed.connect(p.queue_redraw)
	p.add_to_group("omg_frames")
	if p.theme==_skin: p.add_to_group("omg_skin")


static func _edge(p: Control, mat: ShaderMaterial) -> void:
	var l := Omg.look
	mat.set_shader_parameter("extent",p.size)
	mat.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
	mat.set_shader_parameter("bright_ink",ink().get_luminance()>.5)
	var rim := l.color("metal_edge")
	var light := l.color("jewel")
	var shadow := l.color("rim_shadow")
	var arc := l.value("curve")
	if minf(p.size.x,p.size.y)<28.: return
	var moon := l.weights.y
	var holy := l.weights.x
	var ash := l.weights.z
	var gold := l.color("metal").lightened(.28)
	var accent := light.lerp(Color("fffadc"),.37)
	# Die Linien enden vor den Buchstaben. Der Rahmen liegt außerhalb des
	# Inhaltsrechtecks, kein dekoratives Control nimmt Zeigerereignisse an.
	if p.size.x>122.:
		var hand := Vector2(p.size.x*.5,0.)
		var crest := 4.+2.*holy
		_facet(p,hand,Vector2(32.,0),Vector2(0,crest),shadow,rim,gold)
		_facet(p,hand,Vector2(8.,0),Vector2(0,crest+2.),rim,light,accent)
		for sign_ in [-1.,1.]:
			var sweep := Vector2(sign_,0.)
			for j in 2:
				var stem := PackedVector2Array()
				for i in 17:
					var v := i/16.
					stem.append(hand+sweep*(12.+v*43.)+Vector2.UP*sin(PI*v)*(4.+holy*4.)*(1. if j==0 else -.42))
				p.draw_polyline(stem,rim if j==0 else gold,1.3,true)
			if holy>.02:
				for i in 3:
					var star := hand+sweep*(22.+13.*i)-Vector2(0.,8.+8.*sin(i*1.52))
					var h := (2. if i!=1 else 4.)*holy
					_facet(p,star,sweep*h,Vector2.UP*h*1.54,rim,gold,accent)
	for x in [-1.,1.]:
		var pin := Vector2(0. if x>0. else p.size.x,p.size.y*.5)
		var half := minf(21.,p.size.y*.26)
		var rim_axis := Vector2(x,0.)
		var rise := Vector2.UP
		_facet(p,pin,rim_axis*7.,rise*half,shadow,rim,gold)
		_facet(p,pin,rim_axis*4.4,rise*half*.72,rim,light,accent)
		for y in [-1.,1.]:
			var axis := Vector2(0,y)
			var corner := Vector2(pin.x,0. if y>0. else p.size.y)
			var r := minf(arc+1.,half)
			var root: Vector2 = corner+(rim_axis+axis)*r
			var start: Vector2 = root-rim_axis*r
			var end: Vector2 = root-axis*r
			var arc_points := PackedVector2Array()
			for i in 13:
				var t := PI*.5*i/12.
				arc_points.append(root-(rim_axis*cos(t)+axis*sin(t))*r)
			p.draw_polyline(arc_points,gold,1.35,true)
			var tip: Vector2 = end+rim_axis*minf(43.,p.size.x*.19)
			_facet(p,end.lerp(tip,.5),.5*(tip-end),axis*1.95,rim,gold,accent)
			if moon+holy>.01:
				var at: Vector2 = corner+(axis+rim_axis)*(r*.26)
				_facet(p,at,rim_axis*4.,axis*6.,rim,gold,accent)
			if holy>.01:
				for i in 3:
					var src: Vector2 = start+axis*i*4.
					var feather: Vector2 = (-rim_axis*(i+1.)*4.-axis*(28.-i*3.))*holy
					_facet(p,src+feather*.5,feather*.5,rim_axis*2.4*holy,rim,gold,accent)
			if ash>.01:
				var spire: Vector2 = (-rim_axis*11.-axis*16.)*ash
				_facet(p,start+spire*.5,spire*.5,rim_axis*4.*ash,shadow,rim,light)


static func _facet(p: Control, at: Vector2, x: Vector2, y: Vector2, a: Color, b: Color, c: Color) -> void:
	p.draw_polygon(PackedVector2Array([at+x,at+y,at-x,at-y]),PackedColorArray([b,c,b,a]))


## Die Rückmeldung hängt ausschließlich an den Tafeln des laufenden Spiels.
static func respond(root: Control, good: bool, threshold: bool) -> void:
	if not is_instance_valid(root) or not root.is_visible_in_tree():
		return
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	for frame in root.get_tree().get_nodes_in_group("omg_frames"):
		if not frame.is_visible_in_tree():
			continue
		var m: ShaderMaterial = frame.material
		if calm: continue
		if frame.has_meta("deed"):
			frame.get_meta("deed").kill()
		var t: Tween = frame.create_tween()
		frame.set_meta("deed",t)
		var amount := (1. if threshold else .66)*(1. if good else -1.)
		t.tween_method(func(level: float) -> void: m.set_shader_parameter("deed",level),amount,0.,1.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if threshold:
		if Omg.mod("fx"): Omg.mod("fx").ui("lichtruf" if good else "glutruf",-9.)
		var old := root.get_node_or_null("Portent")
		if old:
			old.name = "Fading"
			old.queue_free()
		var seal := preload("res://modules/hud/portent.gd").new()
		seal.name = "Portent"
		root.add_child(seal)
		seal.herald(good,calm)
