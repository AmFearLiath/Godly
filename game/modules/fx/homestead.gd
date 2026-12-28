extends Node3D
## Reine Darstellung. Wachstumsstand, Rauch, Gerüst und Wäsche lassen sich
## jederzeit wieder aus der sichtbaren Welt aufbauen, ohne eigenen Spielstand.
const NEAR := 65.
const LIMIT := 8
var _plants := preload("res://modules/fx/crops.gd").new()
var _fields := {}
var _frames := {}
var _smoke: Array[GPUParticles3D] = []
var _puff: Material
var _calm := false
var _crop_mat := ShaderMaterial.new()
var _linen := ShaderMaterial.new()
var _sheets: ArrayMesh
var _scaffold: ArrayMesh
var _stack: ArrayMesh
var _homes := {}
var _last := .0
var _struck := {}


func _ready() -> void:
	Omg.events.on("building_hit",_hit)
	Omg.events.on("miracle",_water)


func _exit_tree() -> void:
	Omg.events.off("building_hit",_hit)
	Omg.events.off("miracle",_water)


var _snow_details: Array[MultiMeshInstance3D] = []
var _shower: Tween

func _water(e: Dictionary) -> void:
	var spell: Dictionary = Omg.mod("miracles").info.get(e.kind,{})
	for part in spell.get("effects",[]):
		if part["do"]!="rain": continue
		if _shower: _shower.kill()
		_shower = create_tween()
		_shower.tween_method(_refresh.bind(e.pos,spell.radius),0.,1.,8.)
		break


func _refresh(t: float, at: Vector3, radius: float) -> void:
	_crop_mat.set_shader_parameter("water",Vector4(at.x,at.z,radius if t<1. else .0,t))


func _hit(e: Dictionary) -> void:
	_struck[e.id] = true


## Der vierte Kanal beschreibt nur die Oberfläche. Keine Änderung an
## Haltbarkeit, Bauteilen oder dem Inhalt des Spielstandes.
func _wear(build: OmgModule, b: Object) -> void:
	for i in b.pieces.size():
		var p: Object = b.pieces[i]
		if not p.whole or not p.draw or p.style=="decor": continue
		var strength: float = build._hold(p)
		if p.hp>=strength*.97: continue
		var ink: Color = build._state(p,i)
		ink.a = clampf(1.-p.hp/strength,0.,1.)
		build.draw.set_data(p.draw,ink)
	_struck.erase(b.id)


func _init(puff: Material) -> void:
	_puff = puff
	_crop_mat.shader = preload("res://shaders/grain.gdshader")
	_linen.shader = preload("res://shaders/laundry.gdshader")
	_option("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))
	Omg.config.changed.connect(_option)


func _option(key: String, on: Variant) -> void:
	if key=="graphics/quality":
		_reach.call_deferred()
	if key=="access/reduced_motion":
		_calm = bool(on)
		_crop_mat.set_shader_parameter("calm",_calm)
		_linen.set_shader_parameter("calm",_calm)


func _process(delta: float) -> void:
	_last -= delta
	if _last>0.: return
	_last = .58
	var cam := get_viewport().get_camera_3d()
	if cam==null: return
	var eye := cam.global_position
	var settlement := Omg.mod("settlement")
	var sky := Omg.mod("sky")
	if settlement and sky:
		_plant(settlement.fields,sky,eye)
	var build := Omg.mod("structures")
	if build and build.draw:
		if not build.draw.child_entered_tree.is_connected(_prop):
			build.draw.child_entered_tree.connect(_prop)
			for n in build.draw.get_children(): _prop(n)
		if build.trim and sky:
			if not build.trim.child_entered_tree.is_connected(_detail):
				build.trim.child_entered_tree.connect(_detail)
				for n in build.trim.get_children(): _detail(n)
			for i in range(_snow_details.size()-1,-1,-1):
				if not is_instance_valid(_snow_details[i]): _snow_details.remove_at(i)
				else: _snow_details[i].visible = sky.snow_cover>.26
		_houses(build,eye)


func _reach() -> void:
	var build := Omg.mod("structures")
	if build and build.trim:
		for n in build.trim.get_children(): _detail(n)


func _detail(n: Node) -> void:
	if not n is MultiMeshInstance3D or not n.multimesh or not n.multimesh.mesh: return
	var shape: Mesh = n.multimesh.mesh
	if shape.has_meta("winter") and n not in _snow_details: _snow_details.append(n)
	if shape.has_meta("detail_m"):
		n.visibility_range_end = minf(n.visibility_range_end,shape.get_meta("detail_m"))
		n.visibility_range_end_margin = 8.


## Die Häuser behalten ihre Silhouetten und Schatten. Kleine Ausstattung
## braucht keinen eigenen Schatten in jeder Kaskade für die ganze Insel.
func _prop(n: Node) -> void:
	if not n is MultiMeshInstance3D or not n.multimesh: return
	var shape: Mesh = n.multimesh.mesh
	if not shape: return
	if shape.has_meta("interior"):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	if not shape.has_meta("ornament"): return
	var kind: String = shape.get_meta("ornament")
	if kind.begins_with("sign_") or kind in ["fishbasket","fishnet","fishrack","bones","antlers","signpost","barrel","bench","workbench","wardrobe","table","sawbench","loom","dummy","crate","hiderack","smoker","bell","telescope","sack","trunk","chest","anvil","herbs","toys","haybale","block","garland","lantern","walltorch","veggies","planter","gardenbed","gravestone","rubble","nest","woodpile","blockpile","lectern","bed","trough"]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 93.
		n.visibility_range_end_margin = 8.
	elif kind in ["oven","booth","cart","rowboat","forge","bath","fence","streetlamp","bannerpole","stall","brazier","campfire"]:
		if kind in ["streetlamp","campfire","brazier","bannerpole"]:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 121.
		n.visibility_range_end_margin = 10.


func _prune(group: Dictionary, keep: Dictionary) -> void:
	for id in group.keys():
		if not keep.has(id):
			group[id].queue_free()
			group.erase(id)


func _plant(fields: Array, sky: OmgModule, eye: Vector3) -> void:
	var keep := {}
	for f in fields:
		var distance := eye.distance_squared_to(f.at)
		if distance>136.*136.: continue
		keep[f.site] = true
		var field: MultiMeshInstance3D = _fields.get(f.site)
		if not field:
			field = MultiMeshInstance3D.new()
			field.extra_cull_margin = 8.
			field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(field)
			field.position = f.at
			_fields[f.site] = field
		var bed := _plants.bed(f.get("kind","wheat"),distance>47.*47.,_crop_mat)
		if field.multimesh!=bed: field.multimesh = bed
		# Bei alten Feldern ohne Reifewert bleibt der Kalender die Rückfallebene.
		var mature := clampf(float(f.get("ripe",.0)),.0,1.)
		if not f.has("ripe"):
			var season: float = sky.season+.04*(int(f.site)%4)
			mature = smoothstep(.1,1.56,season)*(1.-smoothstep(2.31,2.54,season)) if sky.calendar_visible() else .29+.21*((floori(sky.hour/6.)+int(f.site))%4)
		var cut := clampf(float(f.get("cut",.0)),.0,1.)
		if cut!=float(field.get_meta("cut",-1.)):
			field.set_meta("cut",cut)
			field.set_instance_shader_parameter("cut",cut)
		var last := float(field.get_meta("last",-1.))
		if absf(mature-last)<.0001: continue
		field.set_meta("last",mature)
		if last<.0 or _calm or mature<last-.28:
			field.set_instance_shader_parameter("ripe",mature)
		else:
			field.create_tween().tween_method(_grow.bind(field),last,mature,.49)
	_prune(_fields,keep)


func _grow(t: float, field: MultiMeshInstance3D) -> void:
	field.set_instance_shader_parameter("ripe",t)


func _chimney() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.lifetime = 3.64
	p.amount = 11
	p.visibility_aabb = AABB(Vector3(-2,-2,-2),Vector3(10,11,8))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 8.
	m.gravity = Vector3(.479,.04,.16)
	m.initial_velocity_min = .961
	m.initial_velocity_max = 1.34
	m.scale_min = .47
	m.scale_max = .98
	m.angle_min = -147.
	m.angle_max = 180.
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.,.09,.49,1.])
	g.colors = PackedColorArray([Color(.28,.257,.231,0.),Color(.46,.416,.401,.56),Color(.66,.648,.62,.34),Color(.68,.683,.69,0.)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	m.color_ramp = ramp
	p.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*1.643
	quad.material = _puff
	p.draw_pass_1 = quad
	add_child(p)
	_smoke.append(p)
	return p


func _houses(build: OmgModule, eye: Vector3) -> void:
	var keep := {}
	var active := {}
	var flues: Array[Vector3] = []
	var year := Omg.mod("year")
	var settlement := Omg.mod("settlement")
	for id in _struck.keys():
		if not build.list.has(id): _struck.erase(id)
	for b in build.list.values():
		if b.at.origin.distance_squared_to(eye)>NEAR*NEAR: continue
		if b.pieces.size()<=6 or b.fire>.0: continue
		if _struck.has(b.id) or (b.done and not _homes.has(b.id)) or (not b.done and not _frames.has(b.id) and settlement and settlement._projects.has(b.id)):
			_wear(build,b)
		if not b.done:
			if settlement and settlement._projects.has(b.id):
				keep[b.id] = true
				_site(b)
			continue
		if not _homes.has(b.id):
			var kit := {}
			for i in b.pieces.size():
				var piece: Object = b.pieces[i]
				var flue: bool = piece.type.ends_with("_chimney")
				var wash: bool = piece.type.ends_with("_window") and not kit.has("rail") and b.id%3==0 and piece.xf.origin.y<=b.at.origin.y+.15
				if not flue and not wash: continue
				if flue: kit.flue = piece
				# Dieselbe Auswahl wie beim Zusammenbau, nur einmal pro Haus.
				for bit in OmgTrim.of(piece.type,.0,piece.corner,b.town>=0,b.seed_*977+i):
					if bit[0]=="trim_stack": kit.cap = bit[1]*Vector3(.22,3.54,0.)
					if bit[0]=="trim_bay": wash = false
				if wash: kit.rail = piece
			_homes[b.id] = kit
		var kit: Dictionary = _homes[b.id]
		if kit.has("flue") and kit.flue.whole and not _calm and (not year or not year.frost.has(b.town)):
			var top: float = build.box(kit.flue.type).end.y
			var muzzle := Vector3(0,top-.12,0)
			if kit.has("cap") and b.at.origin.distance_squared_to(eye)<54.*54.: muzzle = kit.cap
			flues.append(kit.flue.xf*muzzle)
		if kit.has("rail") and kit.rail.whole and b.at.origin.distance_squared_to(eye)<46.*46.:
			active[b.id] = true
			if not kit.has("sheets"):
				if _sheets==null: _sheets = _line()
				kit.sheets = _piece(self,_sheets)
			kit.sheets.transform = kit.rail.xf
	_prune(_frames,keep)
	for id in _homes.keys():
		var kit: Dictionary = _homes[id]
		if kit.has("sheets"): kit.sheets.visible = active.has(id)
		if not build.list.has(id):
			if kit.has("sheets"): kit.sheets.queue_free()
			_homes.erase(id)
	flues.sort_custom(func(a: Vector3,b: Vector3)->bool: return eye.distance_squared_to(a)<eye.distance_squared_to(b))
	for i in maxi(_smoke.size(),mini(LIMIT,flues.size())):
		var smoke := _smoke[i] if i<_smoke.size() else _chimney()
		smoke.visible = i<flues.size()
		smoke.emitting = smoke.visible
		if smoke.visible:
			if smoke.position.distance_squared_to(flues[i])>4.: smoke.restart()
			smoke.position = flues[i]


func _piece(parent: Node3D, model: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = model
	parent.add_child(part)
	return part


func _site(b: Object) -> void:
	if not _frames.has(b.id):
		var base := Node3D.new()
		add_child(base)
		_frames[b.id] = base
		var front := -100.
		var wall: Transform3D = b.at
		var inv: Transform3D = b.at.affine_inverse()
		for p in b.pieces:
			if not p.type.get_slice("_",1) in ["wall","window","door"]: continue
			var offset: Vector3 = inv*p.xf.origin
			if offset.z>front and offset.y<.2 and p.xf.basis.z.dot(b.at.basis.z)>.94:
				front = offset.z
				wall = p.xf
		base.transform = wall
		base.position.y -= .117
		if _stack==null:
			_stack = _timber()
			_scaffold = _frame()
		_piece(base,_stack).position = Vector3(-2.191,0,1.3)
		for j in 3:
			_piece(base,_scaffold).position.y = j*1.894
	var count := 0
	for p in b.pieces:
		if p.whole: count+=1
	var progress: float = float(count)/b.pieces.size()
	var site: Node3D = _frames[b.id]
	site.get_child(0).scale.y = maxf(.22,1.-progress)
	for j in 3:
		site.get_child(j+1).visible = j==0 or progress>j*.302 and b.top>j*1.9


func _frame() -> ArrayMesh:
	var st := OmgTrim._tool()
	var oak := Color(.426,.236,.092)
	for d in [-1,1]:
		for z in [.282,1.119]:
			OmgTrim._beam(st,Vector3(d*1.451,-.02,z),Vector3(d*1.451,1.961,z),.072,.075,oak)
		OmgTrim._beam(st,Vector3(d*1.451,.075,1.154),Vector3(-d*1.451,1.722,1.154),.044,.053,oak)
	for i in 4:
		var z := .346+i*.241
		OmgTrim._beam(st,Vector3(-1.631,1.761,z),Vector3(1.631,1.761,z),.048,.116,oak.lightened(.09))
	return OmgTrim._done([[st,"beam"]])


func _timber() -> ArrayMesh:
	var st := OmgTrim._tool()
	for i in 4:
		for j in 4-i:
			var p := Vector3((j-.5*(3-i))*.309,.151+.281*i,-1.)
			OmgTrim._beam(st,p,p+Vector3.BACK*2.,.145,.141,Color(.52,.263,.093))
	return OmgTrim._done([[st,"beam"]])


func _line() -> ArrayMesh:
	var st := OmgTrim._tool()
	var pegs := OmgTrim._tool()
	var oak := Color(.346,.192,.094)
	for d in [-1,1]:
		OmgTrim._beam(pegs,Vector3(d*.807,2.184,0),Vector3(d*.807,2.184,.91),.034,.03,oak)
	OmgTrim._beam(pegs,Vector3(-.84,2.184,.862),Vector3(.84,2.184,.862),.015,.014,oak)
	for i in 3:
		var left := -.738+i*.516
		st.set_color([Color(.534,.079,.031),Color(.819,.729,.473),Color(.041,.248,.373)][i])
		st.set_normal(Vector3.BACK)
		for j in 5:
			for k in [0,2,1,2,3,1]:
				var u := float(k%2)
				var v := (j+float(k/2))*.2
				st.set_uv(Vector2(u,v))
				st.add_vertex(Vector3(left+u*.44,2.193-v*(.641+.116*i),.865+v*.046))
		for x in [left+.053,left+.391]:
			OmgTrim._beam(pegs,Vector3(x,2.142,.88),Vector3(x,2.254,.88),.017,.021,oak)
	return OmgTrim._done([[pegs,"beam"],[st,_linen]])
