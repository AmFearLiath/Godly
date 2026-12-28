extends Node3D
## Das neue Treppennetz meldet auch Geländeänderungen durch den Austausch seiner
## sichtbaren Stufen. Die Randstücke lesen nur diese Lagen, ohne zweiten Wegeplan.
var _stairs: Node3D
var _pending := false
var _again := false
var _slice := 0
var _near: Array[Vector3] = []
var _parts := {}
var _blocks := {}
var _town: OmgModule
var _ground: OmgModule
var _houses: OmgModule
var _taken: Array[Vector3] = []


func _ready() -> void:
	_town = Omg.mod("settlement")
	_ground = Omg.mod("terrain")
	_houses = Omg.mod("structures")
	if not _town or not _town.stairs: return
	_stairs = _town.stairs
	_stairs.child_entered_tree.connect(_change)
	_stairs.child_exiting_tree.connect(_change)
	_change(null)


func _change(_node: Node) -> void:
	if not is_inside_tree(): return
	if _pending:
		_again = true
		return
	_pending = true
	# Beim Weltstart wird je Bild ein anderer Weg bestuft.
	get_tree().create_timer(.47).timeout.connect(_lay)


func _clear(at: Vector3, r: float) -> bool:
	for center in _near:
		var dx := center.x-at.x
		var dz := center.z-at.z
		if dx*dx+dz*dz < (r+center.y)*(r+center.y): return false
	return not _town.way_under(at,r) and not _ground.is_wet(at.x,at.z)


func _put(key: String, frame: Transform3D) -> void:
	_parts.get_or_add(key,[]).append(frame)


func _lay() -> void:
	if not is_inside_tree() or not is_instance_valid(_stairs): return
	_again = false
	_slice = Time.get_ticks_usec()
	_parts.clear()
	_taken.clear()
	var base: Mesh = _houses.mesh("decor_step")
	for node in _stairs.get_children():
		if not is_instance_valid(node) or not node is MultiMeshInstance3D or node.multimesh.mesh!=base: continue
		var steps: Array[Transform3D] = []
		for i in node.multimesh.instance_count:
			steps.append(node.global_transform*node.multimesh.get_instance_transform(i))
		await _walk(steps)
		if _again: break
	_pending = false
	if _again:
		_change(null)
		return
	for child in get_children(): child.queue_free()
	for key in _parts:
		var list: Array = _parts[key]
		var mesh: Mesh = _houses.mesh(key) if key.begins_with("decor_") else _model(key)
		if not mesh: continue
		# Kurze Abschnitte halten die Fernabschaltung lokal, auch auf langen Wegen.
		var groups := {}
		for t: Transform3D in list:
			var cell := Vector2i(floori(t.origin.x/24.),floori(t.origin.z/24.))
			groups.get_or_add(cell,[]).append(t)
		for batch in groups.values():
			var n := MultiMeshInstance3D.new()
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = mesh
			many.instance_count = batch.size()
			n.position = batch[0].origin
			for i in batch.size():
				var t: Transform3D = batch[i]
				t.origin -= n.position
				many.set_instance_transform(i,t)
			n.multimesh = many
			n.visibility_range_end = 63.
			n.visibility_range_end_margin = 6.
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)


func _walk(steps: Array[Transform3D]) -> void:
	if steps.size()<5: return
	var first := 0
	for j in range(1,steps.size()+1):
		if j<steps.size() and steps[j-1].origin.distance_to(steps[j].origin)<1.53: continue
		if j-first>=5: await _flight(steps,first,j)
		first = j


func _span(a: Vector3,b: Vector3) -> bool:
	# Halbbreite der Mauer zzgl. Fugen, Schräglage und Überstand am Holm.
	for i in 7:
		if not _clear(a.lerp(b,i/6.),.34): return false
	return true


func _flight(steps: Array[Transform3D], first: int, end: int) -> void:
	var mid := steps[(first+end)/2]
	# Die teure Gebäudesuche nur einmal pro Lauf. Im Radius liegen beide Ränder
	# und der seitliche Abstand des Rastplatzes, auch an einer Wegbiegung.
	var reach := .0
	for k in range(first,end):
		reach = maxf(reach,steps[k].origin.distance_to(mid.origin)+1.5*steps[k].basis.x.length()+4.1)
	_near.clear()
	for id in _houses.near(mid.origin,reach):
		var b: Object = _houses.list[id]
		_near.append(Vector3(b.at.origin.x,b.radius,b.at.origin.z))
	var east := mid.origin+mid.basis.x*2.7
	var west := mid.origin-mid.basis.x*2.7
	var valley := 1. if _ground.height(east.x,east.z)<_ground.height(west.x,west.z) else -1.
	for sign_: float in [valley,-valley]:
		var last := Vector3.INF
		for i in range(first,end):
			# Große Geländeeingriffe über mehrere Bilder verteilen.
			if Time.get_ticks_usec()-_slice>1250:
				await get_tree().process_frame
				if _again: return
				_slice = Time.get_ticks_usec()
			var t := steps[i]
			var side := t.basis.x.normalized()*sign_
			var p := t.origin+side*(1.5*t.basis.x.length()+.65)
			p.y = _ground.height(p.x,p.z)
			if not _clear(p,.255):
				last = Vector3.INF
				continue
			if sign_==valley and end-first>=12 and (i-first)%15==3:
				var lamp := p+side*.49
				lamp.y = _ground.height(lamp.x,lamp.z)
				if _clear(lamp,.401) and _space(lamp,3.8):
					_put("decor_streetlamp",Transform3D(Basis(Vector3.UP,t.basis.get_euler().y),lamp))
			if not last.is_finite():
				last = p
				continue
			var distance := last.distance_to(p)
			if distance<1.17 and i<end-1: continue
			var center := (last+p)*.5
			if distance<2.17 and distance>.29 and _span(last,p):
				var z := p-last
				var x := Vector3.UP.cross(z).normalized()
				var frame := Basis(x,Vector3.UP,z)
				_put("rail" if sign_==valley else "stone",Transform3D(frame,center))
			last = p
	if end-first<12: return
	# Ein ebenes Plätzchen mit Blick talwärts, auch wenn am Kopf ein Gebäude steht.
	for j in range(end-1,maxi(first,end-10),-1):
		var top := steps[j]
		for s: float in [valley,-valley]:
			var right := top.basis.x.normalized()*s
			var p := top.origin+right*(1.5*top.basis.x.length()+2.47)
			p.y = _ground.height(p.x,p.z)
			if not _clear(p,1.56): continue
			if absf(_ground.height(p.x+right.x,p.z+right.z)-p.y)>.41: continue
			if not _space(p,4.7): continue
			_put("decor_bench",Transform3D(top.basis.orthonormalized(),p))
			return


func _space(at: Vector3,r: float) -> bool:
	for other in _taken:
		if other.distance_squared_to(at)<r*r: return false
	_taken.append(at)
	return true


func _model(key: String) -> ArrayMesh:
	if _blocks.has(key): return _blocks[key]
	var st := OmgTrim._tool()
	var rng := OmgRng.new(396)
	if key=="rail":
		var wood := Color(.63,.393,.181)
		OmgTrim._beam(st,Vector3(0,-.31,-.48),Vector3(0,1.06,-.48),.068,.068,wood)
		for y: float in [.49,.946]:
			OmgTrim._beam(st,Vector3(0,y,-.55),Vector3(0,y,.55),.055,.052,wood)
	else:
		for row in 4:
			var count := 2+row%2
			for i in count:
				var z := float(i)/count-.5
				var h := -.342+row*.263
				OmgTrim._stone(st,rng,Vector3(-.204,h,z),Vector3(.204,h+.272,z+1./count),OmgTrim._tone(rng),"-y")
	var m := OmgTrim._done([[st,"wood" if key=="rail" else "stone"]])
	_blocks[key] = m
	return m
