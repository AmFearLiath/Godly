extends Node3D
## Der Hof behält seine Bau- und Wegpunkte. Die Decksteine und die Umrandung
## folgen dem Gelände. Beschädigte Teile öffnen auch im Bogenpflaster eine Lücke.
const Carve = preload("res://modules/fx/chisel.gd")
var _build: OmgModule
var _land: OmgModule
var _lots := {}
var _tiles := {}                        ## Platz -> Feld -> [Ecken, Farben], einmal gerechnet
var _gaps := {}                         ## Platz -> fehlende Felder beim letzten Aufbau
var _mist := {}
var _stone: ShaderMaterial
var _mat: ShaderMaterial


func _ready() -> void:
	name = "Linden"
	_build = Omg.mod("structures")
	_land = Omg.mod("terrain")
	for t in Omg.mod("settlement").towns:
		if t.style in ["mist","thorn","pearl"]: _mist[t.id]=true
	_stone = ShaderMaterial.new()
	_stone.shader = preload("res://shaders/market.gdshader")
	_stone.set_shader_parameter("stone",OmgMaterials.tex("stone_a"))
	_mat = _stone.duplicate()
	_mat.set_shader_parameter("garden",true)
	for id in _build.list: _add(id)
	_build.finished.connect(_add)
	_build.raised.connect(_add)
	_build.lost.connect(_gone)
	_build.changed.connect(_change)


func _add(id: int) -> void:
	var b: Object = _build.list.get(id)
	if not b or b.kind!="plaza" or not b.done or _lots.has(id): return
	_lots[id] = Node3D.new()
	add_child(_lots[id])
	_lots[id].global_transform = b.at
	_change(id)


func _gone(id: int) -> void:
	if not _lots.has(id): return
	_lots[id].queue_free()
	_lots.erase(id)
	_tiles.erase(id)
	_gaps.erase(id)


func _change(id: int) -> void:
	if not _lots.has(id): return
	var b: Object = _build.list.get(id)
	if not b: return
	var floor_: Node3D = _lots[id]
	var gaps := {}
	for p in b.pieces:
		if not p.type.ends_with("_found"): continue
		var point: Vector3 = b.at.affine_inverse()*p.xf.origin
		if not p.whole:
			gaps[Vector2i(floori(point.x*.5),floori(point.z*.5))] = true
		elif p.draw:
			_build.draw.set_xform(p.draw,p.xf.translated(Vector3.DOWN*4.))
	# Treffer und Reparaturen melden sich oft; neu gelegt wird nur, wenn sich eine Lücke ändert.
	if _gaps.has(id) and _gaps[id]==gaps: return
	_gaps[id] = gaps
	var mist := _mist.has(b.town)
	var tree := floor_.get_node_or_null("Linden")
	for child in floor_.get_children():
		if child!=tree: child.queue_free()
	if not _tiles.has(id): _tiles[id] = _lay(floor_,mist)
	_pave(floor_,_tiles[id],gaps,mist)
	for k in [-1,1]:
		var place := Vector3(4.41*k,0,-5.27)
		if gaps.has(Vector2i(floori(place.x*.5),floori(place.z*.5))): continue
		var pos := _on(floor_,place)
		var stall := MeshInstance3D.new()
		stall.mesh = _build.mesh("decor_stall")
		floor_.add_child(stall)
		stall.position = pos
		stall.rotation.y = -.593*k
		stall.visibility_range_end = 145.
		var fair := MeshInstance3D.new()
		fair.mesh = OmgTrim.mesh("trim_fair")
		stall.add_child(fair)
		fair.visibility_range_end = 72.
	if not tree:
		tree = Node3D.new()
		tree.name = "Linden"
		floor_.add_child(tree)
		_linden(tree,_on(floor_,Vector3(-5.84,0,3.54)),mist)
	tree.visible = not gaps.has(Vector2i(-3,1))


func _on(place: Node3D, pt: Vector3) -> Vector3:
	var w := place.global_transform*pt
	return Vector3(pt.x,_land.height(w.x,w.z)-place.global_position.y+.037,pt.z)


## Rechnet alle Steine einmal aus, geordnet nach den Feldern der Bodenteile.
func _lay(place: Node3D,mist: bool) -> Dictionary:
	var tiles := {}
	var sand := Color("958b76") if mist else Color("cda97f")
	var clay := Color("615952") if mist else Color("946247")
	var gold := Color("be913c") if mist else Color("eabd74")
	for row in 21:
		var r := 2.45+.346*row
		var count := roundi(TAU*r/(.515 if row%4 else .376))
		for i in count:
			var a := (i+.5*(row%2))*TAU/count
			var edge := 8.29+.31*sin(a*7.)+.279*cos(13.*a)
			var dr := r-edge
			if dr>-.57 and sin(87.139*i+row*18.31)<dr*1.52: continue
			var v := Vector3(sin(a),0,cos(a))
			var cell := Vector2i(floori(v.x*r*.5),floori(v.z*r*.5))
			if not tiles.has(cell): tiles[cell] = [PackedVector3Array(),PackedColorArray()]
			var points: PackedVector3Array = tiles[cell][0]
			var paint: PackedColorArray = tiles[cell][1]
			var size := 1.-.53*smoothstep(-.37,.89,dr)
			var delta := Vector3(v.z,0,-v.x)*(.5*TAU*r/count-.001)*size
			var out := v*.172*size
			var tint := clay.lerp(sand,.63+.31*sin(i*31.12+row*79.34))
			if row in [3,11,12] or (row==10 and i%3==0): tint=gold
			var c := v*(r+.013*cos(a*22.+row))
			var pts := [_on(place,c-out-delta),_on(place,c+out-delta),_on(place,c+out+delta),_on(place,c-out+delta)]
			var center: Vector3 = (pts[0]+pts[1]+pts[2]+pts[3])*.25+Vector3.UP*.021
			var bright := tint.srgb_to_linear()
			var dim := bright*.63
			for j in 4:
				points.append_array([pts[(j+1)%4],pts[j],center])
				paint.append_array([dim,dim,bright])
			tiles[cell] = [points,paint]
	return tiles


func _pave(place: Node3D,tiles: Dictionary,gaps: Dictionary,mist := false) -> void:
	var points := PackedVector3Array()
	var paint := PackedColorArray()
	for cell in tiles:
		if gaps.has(cell): continue
		points.append_array(tiles[cell][0])
		paint.append_array(tiles[cell][1])
	if points.is_empty(): return
	var up := PackedVector3Array()
	up.resize(points.size())
	up.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = up
	arrays[Mesh.ARRAY_COLOR] = paint
	var paving := MeshInstance3D.new()
	paving.mesh = ArrayMesh.new()
	paving.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	paving.mesh.surface_set_material(0,_stone)
	paving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paving.visibility_range_end = 218.
	paving.set_instance_shader_parameter("eagle",mist)
	place.add_child(paving)


func _linden(place: Node3D, at: Vector3, mist: bool) -> void:
	var m := Carve.new()
	var oak := Color("71432b")
	var leaf := Color("40944c") if mist else Color("92b934")
	m.curve([Vector3.ZERO,Vector3.UP*.59,Vector3(-.07,1.53,.1),Vector3(.16,2.38,.05),Vector3.UP*4.8],[.389,.232,.203,.152,.04],oak)
	for j in 14:
		var a := j*TAU/14.
		var v := Vector3(sin(a),0,cos(a))
		var tangent := Vector3(v.z,0,-v.x)
		if j%2==0:
			m.curve([v*.844,v*.844+Vector3.UP*.471],[.077,.06],oak)
		for n in 3:
			var q := v*(.63+.178*n)+Vector3.UP*.49
			m.curve([q-tangent*.21,q+tangent*.21],[.089,.089],Color("aa6839"),6)
		var tip := v*(1.17+.46*sin(j*4.))+Vector3.UP*(3.52+.354*cos(4.7*j))
		m.curve([Vector3.UP*1.82,tip*.67+Vector3.UP*.258,tip],[.116,.069,.032],oak,7)
		for k in 5:
			var p := tip*(1.-k*.126)+Vector3.UP*(k*.762)+tangent*(.45*cos(k*8.+j))
			if k>0:
				m.curve([tip,tip.lerp(p,.67)+v*.29,p],[.078,.044,.023],oak,5)
			# Rosetten an den Triebspitzen, mit Lücken für den Blick in die Krone.
			for i in 12:
				var yaw := 2.4*i+1.01*k+j*.73
				var fan := Vector3(cos(yaw),0,sin(yaw))
				var axis := fan.cross(Vector3.UP)
				var root := p+fan*(.24+.36*sin(i*1.72))+Vector3.UP*(.33*cos(i*7.31+j))
				var color := leaf*(.57+.087*k+.154*sin(i*32.+j))
				for side in [-1.,1.]:
					m.leaf(root,fan*.49+axis*side*.235+Vector3.UP*(.241*sin(yaw)-.106),axis*.181,color)
				m.leaf(root-fan*.2,fan*.54+Vector3.UP*.22,axis*.203,color*1.18)
	var lime := m.mount(place,_mat,at)
	lime.set_instance_shader_parameter("eagle",mist)
	lime.visibility_range_end = 126.
	lime.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
