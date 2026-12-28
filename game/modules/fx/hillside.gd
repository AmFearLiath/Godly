extends "res://modules/fx/horizon.gd"
## Mittlere Entfernung. Z zeigt von der Mühle über das Wasser.
var _sites: Dictionary[MeshInstance3D, float] = {}
var _pending := {}
var _wheel: MeshInstance3D
var _calm := false
var _town: OmgModule
var _build: OmgModule


func populate() -> void:
	name = "Hillside"
	_ground = Omg.mod("terrain")
	_town = Omg.mod("settlement")
	_build = Omg.mod("structures")
	_material.shader = preload("res://shaders/hillside.gdshader")
	_option("access/reduced_motion",Omg.config.get_value("access/reduced_motion"))
	Omg.config.changed.connect(_option)
	_ground.changed.connect(_changed)
	_build.raised.connect(_raised)
	_mill_site(_town.towns[0].center)
	for t in _town.towns:
		_hills(t.center)
		await get_tree().process_frame


func _option(key: String,v: Variant) -> void:
	if key=="access/reduced_motion":
		_calm = v
		set_process(not _calm)


func _process(dt: float) -> void:
	if not _wheel or not _wheel.is_visible_in_tree(): return
	var eye := get_viewport().get_camera_3d()
	if eye and eye.global_position.distance_squared_to(_wheel.position)<265.*265.:
		var cover: float = Omg.mod("sky").snow_cover
		_wheel.rotate_object_local(Vector3.BACK,.56*dt*(1.-smoothstep(.41,.83,cover)))


func _free(p: Vector3,r: float) -> bool:
	if maxf(absf(p.x),absf(p.z))>_ground.half-r-4.: return false
	for site in _sites:
		var offset: Vector3 = site.position-p
		if Vector2(offset.x,offset.z).length()<r+_sites[site]+5.: return false
	if _ground.is_wet(p.x,p.z) or _town.way_under(p,r): return false
	if _ground.ground_at("cover",p.x,p.z).b>.17: return false
	return _build.near(p,r).is_empty()


# Wenn eine Gasse verlängert wird, haben der neue Weg und die Bauplätze Vorrang.
func _raised(id: int) -> void:
	var b: Object = _build.list.get(id)
	if b: _changed(Rect2(Vector2(b.at.origin.x,b.at.origin.z),Vector2.ZERO).grow(b.radius))


func _changed(area: Rect2) -> void:
	for site in _sites:
		if not site.visible or _pending.has(site): continue
		var p := Vector2(site.position.x,site.position.z)
		if not area.grow(_sites[site]).has_point(p): continue
		if _pending.is_empty(): _check_sites.call_deferred()
		_pending[site] = true


func _check_sites() -> void:
	if not is_inside_tree(): return
	for site: MeshInstance3D in _pending:
		var p := site.position
		var r := _sites[site]
		if _town.way_under(p,r) or not _build.near(p,r).is_empty() or absf(_ground.height(p.x,p.z)-p.y)>1.2:
			site.hide()
			if site.name=="Mill": _wheel.hide()
	_pending.clear()


func _place(key: String,reach: float,radius := .0) -> MeshInstance3D:
	_finish(key)
	var instance := get_child(-1) as MeshInstance3D
	if radius>0.: _sites[instance] = radius
	instance.visibility_range_begin = .0
	instance.visibility_range_end = reach
	instance.visibility_range_end_margin = 16.
	return instance


func _hills(home: Vector3) -> void:
	var summit := Vector3.ZERO
	var score := 4.
	var built := false
	for i in 65:
		var dir := Vector3.BACK.rotated(Vector3.UP,i*2.39996)
		var p := home+dir*(58.+float(i%5)*12.)
		p.y = _ground.height(p.x,p.z)
		if p.y<2.: continue
		var up: Vector3 = _ground.normal(p.x,p.z)
		if up.y>.951 and p.y-home.y>score and _free(p,5.4):
			summit = p
			score = p.y-home.y
		if not built and up.y>.77 and up.y<.969 and _free(p,10.6):
			_begin(p,Vector3(up.x,0,up.z))
			_terrace()
			_place("Terrace",237.,10.6)
			built = true
	if score>4. and _free(summit,5.4):
		_begin(summit,home-summit)
		_tower(Vector3.ZERO,.636,true)
		for j in 8:
			var q := Vector3.BACK.rotated(Vector3.UP,j*2.4)*3.94
			q.y = _height(q)
			_drum(q-Vector3.UP*.43,.56,.395,.67+.26*sin(float(j)),CAP,5)
		_place("Lookout",394.,5.4)


func _terrace() -> void:
	for row in 3:
		var len_ := 7-row
		var z := 4.4-row*3.65
		for j in range(-len_,len_):
			var a := Vector3(j,0,z-.056*j*j)
			var b := Vector3(j+1,0,z-.056*(j+1)*(j+1))
			var c := a-Vector3.BACK*2.86
			var d := b-Vector3.BACK*2.86
			var foot := minf(_height(a),_height(b))-.64
			c.y = _height(c)+.074
			d.y = _height(d)+.074
			a.y = maxf(c.y-.194,_height(a)+.357)
			b.y = maxf(d.y-.194,_height(b)+.357)
			_wall(a,b,foot,.54,LIMESTONE if j%3 else DARK)
			_wall(a+Vector3.UP*.132,b+Vector3.UP*.132,minf(a.y,b.y)-.036,.63,CAP)
			_quad(a,b,d,c,Color(.18,.29,.037))
			if j==-len_: _wall(a,c,foot,.5,LIMESTONE)
			if j==len_-1: _wall(b,d,foot,.5,LIMESTONE)
			var bush := a.lerp(c,.47)
			_drum(bush,.36,.19,.56+.27*sin(j*4.),Color(.19,.331,.056),6)


func _mill_site(home: Vector3) -> void:
	var river: Array = _ground.info.river
	var best := INF
	var at := Vector3.INF
	var front := Vector3.ZERO
	var water := .0
	for i in range(1,river.size()-1):
		var q: Array = river[i]
		var n: Array = river[i+1]
		var mid := Vector3(q[0],q[2],q[1])
		var flow := Vector3(n[0],n[2],n[1])-mid
		if absf(flow.y)>flow.length()*.13 or mid.y<.8: continue
		var axis := flow.cross(Vector3.UP).normalized()
		for sign_: float in [-1.,1.]:
			var p: Vector3 = mid+axis*sign_*(q[3]+3.45)
			p.y = _ground.height(p.x,p.z)
			if p.y<mid.y or p.y-mid.y>4.3: continue
			var cost := home.distance_to(p)+9.*(p.y-mid.y)
			if cost>=best or not _free(p,6.6): continue
			at = p
			front = -axis*sign_
			water = mid.y
			best = cost
	if not at.is_finite(): return
	_begin(at,front)
	_mill(water-at.y)


func _mill(level: float) -> void:
	var wood := Color(.257,.097,.027)
	var tile := Color(.491,.107,.041)
	for side: float in [-1.,1.]:
		var z := 2.92*side
		_wall(Vector3(-3.65,5.,z),Vector3(3.65,5.,z),level-3.,.52,LIMESTONE)
		_wall(Vector3(3.46*side,5.,-3.),Vector3(3.46*side,5.,3.),level-3.,.51,LIMESTONE)
		for h: float in [.23,2.5,4.87]:
			_wall(Vector3(-3.87,h,z),Vector3(3.87,h,z),h-.23,.79,wood)
		for x: float in [-3.45,-1.69,1.69,3.45]:
			_wall(Vector3(x-.103,5.,z),Vector3(x+.103,5.,z),.0,.76,wood)
		for x: float in [-2.57,.0,2.57]:
			_wall(Vector3(x-.46,4.21,z),Vector3(x+.46,4.21,z),3.11,.63,SLOT)
			_wall(Vector3(x-.63,3.16,z),Vector3(x+.63,3.16,z),2.99,.91,CAP)
		for j in 10:
			var w := .4*(10-j)
			_wall(Vector3(-w,5.1+j*.29,z),Vector3(w,5.1+j*.29,z),4.77+j*.29,.54,wood)
		for height: float in [1.73,3.98]:
			for pos: float in [-1.57,1.57]:
				_wall(Vector3(3.46*side,height,pos-.47),Vector3(3.46*side,height,pos+.47),height-1.11,.63,SLOT)
				_wall(Vector3(3.46*side,height,pos-.036),Vector3(3.46*side,height,pos+.036),height-1.11,.71,wood)
				_wall(Vector3(3.46*side,height-1.01,pos-.61),Vector3(3.46*side,height-1.01,pos+.61),height-1.18,.87,CAP)
		for y: float in [.21,2.52,4.91]:
			_wall(Vector3(3.46*side,y,-3.22),Vector3(3.46*side,y,3.22),y-.235,.75,wood)
		for p: float in [-2.9,.0,2.9]:
			_wall(Vector3(3.46*side,5.,p-.112),Vector3(3.46*side,5.,p+.112),.0,.786,wood)
		for x: float in [-2.57,.0,2.57]:
			_wall(Vector3(x-.045,4.21,z),Vector3(x+.045,4.21,z),3.11,.726,wood)
			_wall(Vector3(x-.47,3.78,z),Vector3(x+.47,3.78,z),3.68,.74,wood)
			_wall(Vector3(x-.48,4.43,z),Vector3(x+.48,4.43,z),4.24,.864,wood)
		for row in 7:
			var x := row*.61*side
			var y := 8.04-.478*row
			var a := Vector3(x,y,-3.78)
			var b := Vector3(x,y,3.78)
			var d := Vector3(.69*side,-.539,0)
			for j in 17:
				var p := a.lerp(b,j/17.)
				var end := a.lerp(b,(j+1.)/17.)
				_quad(p,end,end+d,p+d,tile.lightened(.018*((j*7+row)%6)))
			_wall(a+d,b+d,y-.704,.146,tile.darkened(.23))
	_drum(Vector3(2.,6.,-1.),.547,.431,2.74,DARK,6)
	_drum(Vector3(2.,8.59,-1.),.57,.57,.29,CAP,6)
	_wall(Vector3(-.51,2.25,-2.94),Vector3(.51,2.25,-2.94),-.21,.79,wood)
	_wall(Vector3(-.23,level+2.35,3.16),Vector3(.23,level+2.35,4.98),level+1.93,.36,DARK)
	_place("Mill",278.,6.6)
	_begin(_face*Vector3(0,level+2.14,4.36),_face.basis.z)
	var u := Vector3.BACK
	for i in 24:
		var a := Vector3.RIGHT.rotated(u,i*TAU/24.)
		var b := Vector3.RIGHT.rotated(u,(i+1)*TAU/24.)
		for z in [-.58,.58]:
			var off: Vector3 = u*z
			_quad(off+a*2.39,off+b*2.39,off+b*2.13,off+a*2.13,wood)
			if i%2==0:
				_quad(off,off+a*2.3,off+a*2.3+(b-a)*.53,off+(b-a)*.53,wood)
			_quad(off+a*2.173,off+b*2.173,off+b*2.084,off+a*2.084,DARK)
		_quad(a*2.51-u*.673,a*2.51+u*.673,a*1.954+u*.673,a*1.954-u*.673,CAP)
	_wheel = _place("Millwheel",278.)
