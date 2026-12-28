extends Node3D
## Der Hof behält seine Bau- und Wegpunkte. Die Decksteine und die Umrandung
## folgen dem Gelände. Beschädigte Teile öffnen auch im Bogenpflaster eine Lücke.
const Carve = preload("res://modules/fx/chisel.gd")
var _build: OmgModule
var _land: OmgModule
var _lots := {}
var _mist := {}
var _stone: ShaderMaterial
var _mat: ShaderMaterial


func _ready() -> void:
	name = "Linden"
	_build = Omg.mod("structures")
	_land = Omg.mod("terrain")
	for t in Omg.mod("settlement").towns:
		if t.style=="mist": _mist[t.id]=true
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


func _change(id: int) -> void:
	if not _lots.has(id): return
	var b: Object = _build.list.get(id)
	if not b: return
	var floor_: Node3D = _lots[id]
	for child in floor_.get_children(): child.queue_free()
	var gaps := {}
	for p in b.pieces:
		if not p.type.ends_with("_found"): continue
		var point: Vector3 = b.at.affine_inverse()*p.xf.origin
		if not p.whole:
			gaps[Vector2i(floori(point.x*.5),floori(point.z*.5))] = true
		elif p.draw:
			_build.draw.set_xform(p.draw,p.xf.translated(Vector3.DOWN*4.))
	var mist := _mist.has(b.town)
	_pave(floor_,gaps,mist)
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
	if not gaps.has(Vector2i(-3,1)): _linden(floor_,_on(floor_,Vector3(-5.84,0,3.54)),mist)


func _on(place: Node3D, pt: Vector3) -> Vector3:
	var w := place.global_transform*pt
	return Vector3(pt.x,_land.height(w.x,w.z)-place.global_position.y+.037,pt.z)


func _pave(place: Node3D,gaps: Dictionary,mist: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_stone)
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
			if gaps.has(Vector2i(floori(v.x*r*.5),floori(v.z*r*.5))): continue
			var size := 1.-.53*smoothstep(-.37,.89,dr)
			var delta := Vector3(v.z,0,-v.x)*(.5*TAU*r/count-.001)*size
			var out := v*.172*size
			var tint := clay.lerp(sand,.63+.31*sin(i*31.12+row*79.34))
			if row in [3,11,12] or (row==10 and i%3==0): tint=gold
			var c := v*(r+.013*cos(a*22.+row))
			var pts := [_on(place,c-out-delta),_on(place,c+out-delta),_on(place,c+out+delta),_on(place,c-out+delta)]
			var center: Vector3 = (pts[0]+pts[1]+pts[2]+pts[3])*.25+Vector3.UP*.021
			for j in 4:
				for p: Vector3 in [pts[(j+1)%4],pts[j],center]:
					st.set_color(tint.srgb_to_linear() if p==center else tint.srgb_to_linear()*.63)
					st.set_normal(Vector3.UP)
					st.add_vertex(p)
	var paving := MeshInstance3D.new()
	paving.mesh = st.commit()
	paving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paving.visibility_range_end = 218.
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
			m.bead(p,Vector3(.844,.69,.796),leaf*(.61+.106*k+.12*cos(j*61.)),.24*j,9)
			for i in 5:
				m.bead(p+tangent*(i*.247-.56)+v*(.65-.05*absf(i-2))+Vector3.UP*(.33*sin(i*85.+j)),Vector3(.236,.167,.233),leaf*(.86+.057*k),i*.4,6)
	var lime := m.mount(place,_mat,at)
	lime.visibility_range_end = 126.
	lime.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
