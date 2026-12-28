extends Node3D
## Ferne Bauwerke sind reine Kulisse. Die Standorte ergeben sich aus dem
## vorhandenen Höhenfeld, ohne Eingriff in Wege, Karte oder Zufallsfolge.
## Wege und Gebäude gehen vor: Wo etwas ist oder später entsteht, steht keine Kulisse.
const LIMESTONE := Color(.438,.352,.252)
const DARK := Color(.196,.14,.104)
const CAP := Color(.663,.52,.345)
const TILE := Color(.387,.063,.029)
const GOLD := Color(.95,.56,.14)
const SLOT := Color(.035,.019,.012)
var _ground: OmgModule
var _face := Transform3D.IDENTITY
var _st: SurfaceTool
var _material := ShaderMaterial.new()
var _stands: Array = []                  # [Netz, [[Ort, Radius], …]]
var _look := false

func raise_at(home: Vector3) -> void:
	name = "Ridges"
	_ground = Omg.mod("terrain")
	_material.shader = preload("res://shaders/ridges.gdshader")
	var vista := Vector3.INF
	var hills: Array = []
	var hollow := -INF
	var bridge := Vector3.ZERO
	var span := Vector3.ZERO
	var ruins := Vector3.ZERO
	var lookout := -INF
	var sites: Array = Omg.mod("settlement").towns
	var picks := PackedVector3Array()
	for i in 48:
		var ray := Vector3(sin(TAU*i/48.),0.,cos(TAU*i/48.))
		for j in 6:
			var p := home+ray*(126.+31.*j)
			if absf(p.x)>_ground.half-48. or absf(p.z)>_ground.half-48.: continue
			p.y = _ground.height(p.x,p.z)
			if p.y<3. or _ground.is_wet(p.x,p.z): continue
			var clear := true
			for t in sites:
				if p.distance_squared_to(t.center)<99.*99.:
					clear = false
					break
			if not clear or _ground.ground_at("splat",p.x,p.z).g>.2: continue
			var above: float = p.y-_ground.height(p.x-ray.x*22.,p.z-ray.z*22.)
			var weight := p.y+clampf(above,-10.,7.)-j*3.1
			if _ground.normal(p.x,p.z).y>.86:
				hills.append([weight,p])
				picks.append(p)
			# Ein Bogen muss über dem Talgrund freistehen. Beide
			# Widerlager suchen sich einen gemeinsamen Höhenbereich.
			for k in 4:
				var across := ray.rotated(Vector3.UP,k*PI*.25)
				var a := p+across*32.
				var b := p-across*32.
				var left: float = _ground.height(a.x,a.z)
				var right: float = _ground.height(b.x,b.z)
				var depth := minf(left,right)-p.y
				if depth<3. or depth>23.: continue
				var score := minf(12.,depth)-.48*absf(left-right)-.37*j
				if score>hollow and _open(_piers(p,across)):
					hollow = score
					bridge = Vector3(p.x,minf(left,right)+.87,p.z)
					span = across
	# Der höchste freie Hügel trägt die Burg; ist keiner groß genug, bleiben die Mauerbögen weg.
	hills.sort_custom(func(a: Array,b: Array) -> bool: return a[0]>b[0])
	var wide := true
	for r: float in [37.,17.]:
		for h: Array in hills:
			if not vista.is_finite() and _open([[h[1],r]]):
				vista = h[1]
				wide = r>30.
	if hollow>-INF and (not vista.is_finite() or bridge.distance_to(vista)>62.):
		_begin(bridge,span.cross(Vector3.UP))
		_viaduct()
		_finish("Aqueduct")
		_stands.append([get_child(-1),_piers(bridge,span)])
	_ground.changed.connect(func(_area: Rect2) -> void: _again())
	Omg.mod("structures").raised.connect(func(_id: int) -> void: _again())
	if not vista.is_finite(): return
	for p in picks:
		if p.distance_to(vista)<142. or p.distance_to(bridge)<82.: continue
		var q := p.y-.157*home.distance_to(p)
		if q>lookout and _open([[p,17.]]):
			lookout = q
			ruins = p
	_begin(vista,home-vista)
	_fort(wide)
	_finish("Beacon")
	_stands.append([get_child(-1),[[vista,37. if wide else 17.]]])
	if lookout>-INF:
		_begin(ruins,home-ruins)
		_ruin()
		_finish("Remnant")
		_stands.append([get_child(-1),[[ruins,17.]]])


func _piers(at: Vector3,along: Vector3) -> Array:
	return range(5).map(func(i: int) -> Array: return [at+along*(i*16.-32.),4.6])


func _open(spots: Array) -> bool:
	var town := Omg.mod("settlement")
	var build := Omg.mod("structures")
	return spots.all(func(s: Array) -> bool: return build.near(s[0],s[1]).is_empty() and not town.way_under(s[0],s[1]))


# Häuser und Gassen kommen oft im Pulk, geprüft wird höchstens alle zwei Sekunden.
func _again() -> void:
	if _look or not is_inside_tree(): return
	_look = true
	get_tree().create_timer(2.).timeout.connect(func() -> void:
		_look = false
		for s: Array in _stands:
			if s[0].visible and not _open(s[1]): s[0].hide())


func _begin(at: Vector3, facing: Vector3) -> void:
	_face = Transform3D(Basis(Vector3.UP,atan2(facing.x,facing.z)),at)
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_smooth_group(-1)

func _finish(label: String) -> void:
	_st.generate_normals()
	_st.index()
	var n := MeshInstance3D.new()
	n.name = label
	n.mesh = _st.commit()
	n.material_override = _material
	n.transform = _face
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_begin = 54.
	n.visibility_range_end = 704.
	add_child(n)
	_st = null

func _height(at: Vector3) -> float:
	var p := _face*at
	return _ground.height(p.x,p.z)-_face.origin.y

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,ink: Color) -> void:
	_st.set_color(ink)
	for p in [a,b,c,a,c,d]: _st.add_vertex(p)

func _wall(a: Vector3,b: Vector3,foot: float,wide: float,tint: Color) -> void:
	var d := Vector3.UP.cross(b-a).normalized()*wide*.5
	var p := Vector3(a.x,foot,a.z)
	var q := Vector3(b.x,foot,b.z)
	_quad(a+d,b+d,q+d,p+d,tint)
	_quad(b-d,a-d,p-d,q-d,tint)
	_quad(a-d,a+d,p+d,p-d,tint)
	_quad(b+d,b-d,q-d,q+d,tint)
	_quad(a-d,b-d,b+d,a+d,tint)

func _drum(p: Vector3,r: float,s: float,h: float,tint: Color,n := 12) -> void:
	var top := p+Vector3.UP*h
	for i in n:
		var a := Vector3.BACK.rotated(Vector3.UP,i*TAU/n)
		var b := Vector3.BACK.rotated(Vector3.UP,(i+1)*TAU/n)
		_quad(p+a*r,p+b*r,top+b*s,top+a*s,tint)
		if s>.1:
			_st.set_color(tint)
			for v in [top,top+b*s,top+a*s]: _st.add_vertex(v)

func _tower(root: Vector3,scale_: float,broken := false) -> void:
	var seat := _height(root)
	var p := Vector3(root.x,seat,root.z)
	var u := Vector3.UP*scale_
	var r := 4.*scale_
	_drum(p-u*7.,r*1.54,r,10.,DARK)
	_drum(p+u*2.7,r*1.02,r*.91,scale_*12.,LIMESTONE)
	for level in [3.,9.,14.]:
		_drum(p+u*level,r*1.098,r*1.15,scale_*.71,CAP)
	for j in 10:
		var ray := Vector3.BACK.rotated(Vector3.UP,j*TAU/10.)
		var side := Vector3.UP.cross(ray)
		var jamb := p+ray*r*.952
		_wall(jamb+u*8.+side*.38,jamb+u*8.-side*.38,seat+5.*scale_,.66,SLOT)
		var top := jamb+u*(14.7+(float(j*7%5) if broken else 1.53))
		_wall(top-side*.89*scale_,top+side*.89*scale_,seat+14.4*scale_,.85*scale_,LIMESTONE)
	if broken: return
	_drum(p+u*14.3,r*.93,r*.83,scale_*4.,DARK)
	for k in 6:
		var turn := Vector3.BACK.rotated(Vector3.UP,k*TAU/6.)
		var sill := p+turn*r*.921
		_drum(sill+u*10.,scale_*.48,scale_*.48,2.4*scale_,SLOT,7)
		_drum(sill+u*12.3,scale_*.62,.02,scale_*.9,TILE,7)
	for j in 8:
		var dir := Vector3.BACK.rotated(Vector3.UP,j*TAU/8.)
		_drum(p+u*14.7+dir*r*.85,scale_*.35,scale_*.26,scale_*3.8,CAP,6)
	_drum(p+u*18.,r*1.43,r*.93,scale_*1.88,TILE)
	_drum(p+u*19.87,r*.93,.07,scale_*8.7,TILE)
	_drum(p+u*19.8,r*.94,r*.94,scale_*.21,GOLD)
	_drum(p+u*17.78,r*1.41,r*1.42,scale_*.3,CAP)
	_drum(p+u*27.,.41,.054,scale_*4.1,GOLD,6)
	var tip := p+u*30.7
	_quad(tip,tip+Vector3(3.1,.2,.04)*scale_,tip+Vector3(4.,-1.6,.65)*scale_,tip-u*1.84,TILE)

func _fort(wide := true) -> void:
	_tower(Vector3.ZERO,1.08)
	_tower(Vector3(-10.,0.,3.),.67)
	_tower(Vector3(8.,0.,6.),.54)
	if not wide: return
	# Terrassen schmiegen sich dem Hang in Stufen an.
	for tier in 3:
		for i in range(-5,5):
			var a := Vector3((5.1+tier*.67)*i,0.,10.+tier*6.-i*i*.53)
			var b := Vector3((5.1+tier*.67)*(i+1),0.,10.+tier*6.-(i+1)*(i+1)*.53)
			a.y = snappedf(_height(a),1.2)+2.64
			b.y = snappedf(_height(b),1.2)+2.64
			_wall(a,b,minf(a.y,b.y)-8.,1.56,LIMESTONE)
			_wall(a+Vector3.UP*.38,b+Vector3.UP*.38,minf(a.y,b.y)-.09,1.82,CAP)
			if i%2==0:
				_drum(a-Vector3.UP*5.,1.45,1.08,6.45,DARK,8)
				_drum(a+Vector3.UP*1.4,1.21,.08,1.9,TILE,8)

func _arch(x: float, y: float, r: float, width: float, stop := 12) -> void:
	for j in stop:
		var a := Vector3(x+r*cos(PI*j/12.),y+r*sin(PI*j/12.),0.)
		var b := Vector3(x+r*cos(PI*(j+1)/12.),y+r*sin(PI*(j+1)/12.),0.)
		var cap := y+r+1.
		var z := Vector3.BACK*width*.5
		_quad(a+z,b+z,b-z,a-z,DARK)
		for edge in [z,-z]:
			var p: Vector3 = a+edge
			var q: Vector3 = b+edge
			var crown := Vector3(p.x,cap,p.z)
			var shelf := Vector3(q.x,cap,q.z)
			_quad(p,q,shelf,crown,LIMESTONE)
			var inset: Vector3 = edge*.046
			_quad(p+inset,q+inset,q+inset+Vector3.UP*.68,p+inset+Vector3.UP*.68,CAP if j%2==0 else LIMESTONE)

func _viaduct() -> void:
	for i in 5:
		var x := i*16.-32.
		var pillar := Vector3(x,-7.5,0.)
		_wall(pillar-Vector3.RIGHT*1.49,pillar+Vector3.RIGHT*1.49,minf(_height(pillar)-3.,-10.),4.34,DARK)
		_drum(pillar-Vector3.UP*.38,2.88,2.96,1.,CAP,8)
		if i<4: _arch(x+8.,-7.5,6.52,3.8)
		_wall(pillar-Vector3.RIGHT*1.49+Vector3.UP*7.5,pillar+Vector3.RIGHT*1.49+Vector3.UP*7.5,-7.5,3.8,LIMESTONE)
	for side: float in [-1.,1.]:
		_wall(Vector3(-34.,.79,side*1.74),Vector3(34.,.79,side*1.74),-.2,.52,CAP)
		_tower(Vector3(32.*side,0.,0.),.43,side<0.)

func _ruin() -> void:
	_tower(Vector3(-9.,0.,-4.),.88,true)
	var y := 6.
	for i in 4:
		var x := i*7.-7.
		var p := Vector3(x,0.,0.)
		_wall(p+Vector3(-.84,y,0.),p+Vector3(.84,y,0.),minf(_height(p)-1.,.0),2.1,DARK)
		_drum(p+Vector3.UP*y,1.68,1.41,.63,CAP,8)
		_arch(x-3.5,y,2.69,1.86,5 if i==0 else 12)
	for i in 7:
		var p := Vector3(3.21*i-10.,0.,6.+2.*sin(i))
		p.y = _height(p)
		_drum(p-Vector3.UP*2.,1.2,.98,2.8+float(i*17%5),LIMESTONE,7)
