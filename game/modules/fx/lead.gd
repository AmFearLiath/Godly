extends MeshInstance3D
## Nur die Schnur und das Zielzeichen werden neu gezeichnet. Das fertige
## Halsband hängt als starres Teil am Halsknochen.
## Die Leine endet im Griff zwischen den geschlossenen Fingern.
const GOLD := Color(.95,.47,.073)
const GEM := Color(.029,.55,.69)
const HIDE := Color(.105,.029,.008)
const EDGES := 6
var _lines := ImmediateMesh.new()
var _mat := StandardMaterial3D.new()
var _band: MeshInstance3D
var _drawing := false
var _ground: OmgModule
var _clock := .0
var _calm := false


func _ready() -> void:
	mesh = _lines
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.vertex_color_use_as_albedo = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.roughness = .51
	_mat.metallic = .21
	_ground = Omg.mod("terrain")
	hide()


func begin(t: float, calm: bool) -> void:
	_clock = t
	_calm = calm
	_lines.clear_surfaces()
	if _band: _band.hide()


func finish() -> void:
	if _drawing:
		_lines.surface_end()
		_drawing = false
	show()


func _corner(p: Vector3, n: Vector3, c: Color) -> void:
	_lines.surface_set_color(c)
	_lines.surface_set_normal(n)
	_lines.surface_add_vertex(p)


func _tube(path: PackedVector3Array, radius: float, dye: Color, braid := false) -> void:
	if not _drawing:
		_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_mat)
		_drawing = true
	var side := Vector3.RIGHT
	var last := PackedVector3Array()
	for i in path.size():
		var along := (path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		if absf(along.dot(side))>.96: side = Vector3.UP if absf(along.y)<.9 else Vector3.BACK
		var b := along.cross(side).normalized()
		side = b.cross(along)
		var ring := PackedVector3Array()
		for j in EDGES:
			var a := TAU*j/EDGES+(.61*i if braid else 0.)
			ring.append(side*cos(a)+b*sin(a))
		if i>0:
			for j in EDGES:
				var k := (j+1)%EDGES
				var color := GOLD if braid and j%3==0 else dye
				var p := path[i-1]+last[j]*radius
				var q := path[i-1]+last[k]*radius
				var r := path[i]+ring[j]*radius
				var s := path[i]+ring[k]*radius
				_corner(p,last[j],color)
				_corner(q,last[k],color)
				_corner(r,ring[j],color)
				_corner(q,last[k],color)
				_corner(s,ring[k],color)
				_corner(r,ring[j],color)
		last = ring


func _make_band() -> void:
	_band = MeshInstance3D.new()
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_band)
	var moving := _lines
	_lines = ImmediateMesh.new()
	_band.mesh = _lines
	var loop := PackedVector3Array()
	for i in 25:
		var a := i*TAU/24.
		loop.append(Vector3(.699*sin(a),.695*cos(a),.676*cos(a)))
	_tube(loop,.071,HIDE)
	for e in [-1.,1.]:
		var edge := PackedVector3Array()
		for p in loop: edge.append(p+Vector3(0,.045,-.045)*e)
		_tube(edge,.018,GOLD)
	var clasp := PackedVector3Array()
	for i in 17:
		var a := TAU*i/16.
		clasp.append(Vector3(0,.804+.117*cos(a),.666+.131*sin(a)))
	_tube(clasp,.039,GOLD)
	_lines.surface_end()
	_drawing = false
	_lines = moving


func collar(neck: Transform3D, palm: Vector3, size: float, open: float) -> void:
	if not _band: _make_band()
	_band.transform = neck
	_band.show()
	var start := neck*Vector3(0,.921,.666)
	var end := start.lerp(palm,open)
	var length_ := end.distance_to(start)
	if length_<size*.06: return
	var slack := minf(length_*.23,size*1.38)/(1.+length_/(size*9.))
	var cord := PackedVector3Array()
	var cross_ := (end-start).cross(Vector3.UP).normalized()
	var sections := clampi(ceili(length_/size*2.7),14,44)
	for i in sections+1:
		var u := float(i)/sections
		var v := 4.*u*(1.-u)
		var p := start.lerp(end,u)-Vector3.UP*slack*v
		if not _calm: p += cross_*sin(_clock*4.3-u*3.2)*slack*.19*v
		if i>0 and i<sections:
			p.y = maxf(p.y,_ground.height(p.x,p.z)+.1*size)
		cord.append(p)
	_tube(cord,clampf(length_*.004,.049*size,.099*size),Color(.069,.205,.211),true)


func point(at: Vector3, radius: float, age: float, dye: Color) -> void:
	var loop := PackedVector3Array()
	var beat := 1. if _calm else .62+.38*smoothstep(.02,.45,age)
	for i in 33:
		var a := TAU*i/32.
		var p := at+Vector3(sin(a),0,cos(a))*radius*beat
		p.y = maxf(at.y,_ground.height(p.x,p.z))+.135*radius
		loop.append(p)
	_tube(loop,.037*radius,dye)
	for i in 4:
		var p := loop[i*8]
		var d := (p-at).normalized()
		var s := d.cross(Vector3.UP)
		_tube(PackedVector3Array([p+(d*.18+s*.139)*radius,p-d*.138*radius,p+(d*.18-s*.139)*radius]),.044*radius,GOLD)
