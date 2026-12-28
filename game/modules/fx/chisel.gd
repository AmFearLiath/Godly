extends RefCounted
## Gemeinsame Formen für Grollmars Krone, Brustrüstung und Panzerhand.
const INK := Color("180f35")
const DEEP := Color("38215f")
const VIOLET := Color("7943b5")
const GOLD := Color("ffbe51")
const PALE := Color("fff0ad")
const JADE := Color("48f8ea")
const SKIN := Color("b072b7")
const COPPER := Color("a9562b")
var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _colors := PackedColorArray()
var _idx := PackedInt32Array()


func _row(i: int, n: int) -> void:
	for j in n:
		var a := i+j
		var b := i+(j+1)%n
		_idx.append_array(PackedInt32Array([a,b,a+n,b,b+n,a+n]))


func bead(center: Vector3, r: Vector3, c: Color, tilt := .0, n := 16) -> void:
	var turn := Basis(Vector3.BACK,tilt)
	for j in range(n/2+1):
		var a := PI*(float(j)/float(n/2)-.5)
		if j>0: _row(_p.size()-n,n)
		for k in n:
			var u := TAU*k/n
			var v := Vector3(cos(u)*cos(a),sin(a),sin(u)*cos(a))
			_p.append(center+turn*(v*r))
			_n.append(turn*(v/r).normalized())
			_colors.append(c.srgb_to_linear())


## Gebogene, verjüngte Spitzen, Zöpfe, Augenbrauen und Ringe.
func curve(points: Array, widths: Array, c: Color, n := 10, flat := 1.) -> void:
	var side := Vector3.ZERO
	for i in points.size():
		var prev := maxi(0,i-1)
		var next := mini(points.size()-1,i+1)
		var axis: Vector3 = (points[next]-points[prev]).normalized()
		if i==0: side = Vector3.BACK if absf(axis.z)<.92 else Vector3.RIGHT
		side = (side-axis*side.dot(axis)).normalized()
		var up := axis.cross(side)
		var slope: float = (widths[prev]-widths[next])/maxf(.001,points[prev].distance_to(points[next]))
		if i>0: _row(_p.size()-n,n)
		for j in n:
			var a := TAU*j/n
			var v := side*cos(a)
			var w := up*sin(a)
			_p.append(points[i]+(v*flat+w)*maxf(.0001,widths[i]))
			_n.append((v/flat+w+axis*slope).normalized())
			_colors.append(c.srgb_to_linear())


func hoop(at: Vector3,r: Vector2,width: float,c: Color,tilt := .0) -> void:
	var ring := []
	var radii := []
	for i in 33:
		var a := TAU*i/32.
		ring.append(at+Vector3(r.x*cos(a),r.y*sin(a),0).rotated(Vector3.RIGHT,tilt))
		radii.append(width)
	curve(ring,radii,c,7)


func jewel(at: Vector3,s: float) -> void:
	bead(at,Vector3(.32,.43,.12)*s,GOLD,0,10)
	bead(at+Vector3.BACK*.06*s,Vector3(.263,.37,.143)*s,INK,0,10)
	bead(at+Vector3.BACK*.14*s,Vector3(.197,.284,.121)*s,JADE,0,10)
	bead(at+Vector3.BACK*.24*s,Vector3(.049,.22,.03)*s,INK,0,10)
	bead(at+Vector3(-.072,.125,.25)*s,Vector3.ONE*.044*s,Color.WHITE,0,8)


func mount(parent: Node, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _p
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _idx
	var obj := MeshInstance3D.new()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	obj.mesh = m
	obj.material_override = mat
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	obj.position = at
	_p = PackedVector3Array()
	_n = PackedVector3Array()
	_colors = PackedColorArray()
	_idx = PackedInt32Array()
	return obj


## Zwei geknickte Blatthälften mit gemeinsamer Mittelrippe.
func leaf(root: Vector3, along: Vector3, side: Vector3, paint: Color) -> void:
	var start := _p.size()
	var n := along.cross(side).normalized()
	if n.y<.0: n = -n
	var crown := root+along*.46+Vector3.UP*.052
	_p.append_array(PackedVector3Array([root,crown-side,crown+side,root+along,crown+Vector3.UP*.046]))
	for j in 5:
		_n.append((n+Vector3.UP*.41+side*(j-2.)).normalized())
		_colors.append((paint*(.71+.102*j)).srgb_to_linear())
	for i in [0,1,4,0,4,2,4,1,3,4,3,2]: _idx.append(start+i)
