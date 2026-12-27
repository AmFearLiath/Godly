extends RefCounted
## Eine gemeinsame Palette für alle Spieltafeln und Untermenüs. Größen und
## Trefferflächen sind bei jeder Gesinnung gleich.
static var _skin: Theme
static var _styles := {}
static var _badges := {}


static func contrast(a: Color, b: Color) -> float:
	var x := a.srgb_to_linear().get_luminance()
	var y := b.srgb_to_linear().get_luminance()
	return (maxf(x,y)+.05)/(minf(x,y)+.05)


static func paper() -> Color:
	return Omg.look.color("vellum")


static func ink() -> Color:
	var ground := paper()
	var dark := Omg.look.color("dark_text")
	var bright := Omg.look.color("light_text")
	return dark if contrast(ground,dark)>contrast(ground,bright) else bright


## Auch im Übergang darf die Schrift auf den Schaltflächen nicht absaufen.
static func readable(base: Color, text: Color) -> Color:
	var target := Omg.look.color("light_text") if text.get_luminance()<.5 else Omg.look.color("dark_text")
	for i in 12:
		if contrast(base,text)>=5.3:
			break
		base = base.lerp(target,.09)
	return base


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
	_skin.set_stylebox("background","ProgressBar",_styles.bar)
	_skin.set_stylebox("fill","ProgressBar",_styles.fill)
	_skin.set_stylebox("slider","HSlider",_styles.bar)
	for slot in ["grabber_area","grabber_area_highlight"]:
		_skin.set_stylebox(slot,"HSlider",_styles.fill)
	Omg.look.changed.connect(refresh)
	refresh()
	return _skin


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
		b.border_color = light if slot in ["focus","pressed","hover"] else rim
		b.shadow_color = Color(l.color("rim_shadow"),.61)
		var tint := base
		match slot:
			"normal","disabled","field": tint = base.lerp(mount,.115)
			"pressed","hover": tint = base.lerp(light,.45)
			"focus": tint = Color.TRANSPARENT
			"bar": tint = l.color("seal")
			"fill": tint = light
		b.bg_color = tint if bar or slot=="focus" else readable(tint,text)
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
	for kind in ["Label","Small","Title","Strong","Button","LineEdit","CheckButton","OptionButton","PopupMenu","ItemList","TabBar","TabContainer","SpinBox","Goal"]:
		for key in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_hover_pressed_color","font_hovered_color","font_disabled_color","font_unselected_color","font_selected_color","font_placeholder_color","caret_color"]:
			_skin.set_color(key,kind,text)
	_skin.set_color("default_color","RichTextLabel",text)
	_skin.set_block_signals(false)
	_skin.emit_changed()


static func frame(p: Control) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/patina.gdshader")
	mat.set_shader_parameter("grain",OmgMaterials.tex("noise"))
	p.material = mat
	p.draw.connect(_edge.bind(p,mat))
	Omg.look.changed.connect(p.queue_redraw)
	p.add_to_group("omg_frames")


static func _edge(p: Control, mat: ShaderMaterial) -> void:
	var l := Omg.look
	mat.set_shader_parameter("extent",p.size)
	mat.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
	var rim := l.color("metal_edge")
	var light := l.color("jewel")
	var shadow := l.color("rim_shadow")
	var arc := l.value("curve")
	var mid := p.size.y*.5
	var cuts := l.value("carving")
	var h := minf(26.,mid*.76)
	for y in [4.,p.size.y-4.]:
		p.draw_line(Vector2(arc+6.,y),Vector2(p.size.x-arc-6.,y),Color(rim,.64),1.,true)
	for side: float in [-1.,1.]:
		var pin := Vector2(1. if side<0. else p.size.x-1.,mid)
		var out := Vector2(side,0)
		for s: float in [-1.,1.]:
			var up := Vector2(0,s)
			var points := PackedVector2Array()
			for i in 12:
				var u := i/11.
				var stem := sin(u*PI)*cuts*4.5
				points.append(pin+up*u*h+out*stem)
			p.draw_polyline(points,rim,2.,true)
			if cuts>.02:
				for i in 3:
					var root := points[2+i*3]
					var tip := root+(up*12.+out*(12.-i*2.))*cuts
					p.draw_polygon(PackedVector2Array([root-up*3.,root+out*5.*cuts,tip,root+up*2.]),PackedColorArray([rim,light,light.lightened(.47),rim]))
			elif cuts<-.02:
				var claw := PackedVector2Array([pin-up*2.,pin+out*9.*(-cuts),pin+(out*12.+up*h)*(-cuts),pin+(out*6.+up*9.)*(-cuts),pin+up*6.])
				p.draw_polygon(claw,PackedColorArray([shadow,rim,light,rim,shadow]))
		p.draw_circle(pin,5.,shadow,true,-1,true)
		p.draw_circle(pin,4.,rim,true,-1,true)
		p.draw_circle(pin-Vector2(.66,.84),2.,light,true,-1,true)


## Die Rückmeldung hängt ausschließlich an den Tafeln des laufenden Spiels.
static func respond(root: Control, good: bool, threshold: bool) -> void:
	if not is_instance_valid(root) or not root.is_visible_in_tree():
		return
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	for frame in root.get_tree().get_nodes_in_group("omg_frames"):
		if not frame.is_visible_in_tree():
			continue
		var m: ShaderMaterial = frame.material
		if frame.has_meta("deed"):
			frame.get_meta("deed").kill()
		var t: Tween = frame.create_tween()
		frame.set_meta("deed",t)
		var amount := (.24 if calm else 1. if threshold else .66)*(1. if good else -1.)
		t.tween_method(func(level: float) -> void: m.set_shader_parameter("deed",level),amount,0.,.42 if calm else 1.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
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
