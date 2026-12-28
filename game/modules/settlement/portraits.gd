extends RefCounted
## Schneiderwerkstatt. Die drei Schnitte teilen das gebackene Skelett der
## Arbeitsszenen. Alle Teile werden in einem einzigen indizierten Netz abgelegt.
const SKIN := Color(.66,.305,.155)
const ROSE := Color(.68,.207,.112)
const HAIR := Color(.82,.74,.62)
const SHADOW := Color(.036,.012,.007)
const LINEN := Color(.67,.52,.33)
const BRASS := Color(.58,.30,.076)
const HIDE := Color(.135,.046,.017)
const SHADE := Color(.052,.017,.007)
const WOOL := Color(.94,.89,.82)
const HEAD := 6
const FACE := Vector3(0,1.671,.005)
static var _cache := {}
var _v := PackedVector3Array()
var _uv := PackedVector2Array()
var _n := PackedVector3Array()
var _col := PackedColorArray()
var _ids := PackedByteArray()
var _weights := PackedFloat32Array()
var _tris := PackedInt32Array()
var _lod := 0
var _roots := false
var _bone := HEAD
var _prop := 0
var _man := false
var _child := false
var _origin := Vector3.ZERO
var _width := 1.
var _female := false


func build(path: String, who: int, lod: int, scout := false, outlaw := false, mist := false) -> ArrayMesh:
	var key := path+"#scout" if scout else path+"#outlaw" if outlaw else path
	if mist: key += "#mist"
	if _cache.has(key):
		return _cache[key]
	var source: ArrayMesh = load(path)
	var a := source.surface_get_arrays(0)
	_lod = lod
	_man = who==0
	_female = who==1
	_child = who==2
	_width = 1.06 if _man else .98 if _female else 1.02
	_origin = FACE
	_face()
	if outlaw: _hood()
	else: _locks()
	_origin = Vector3.ZERO
	_suit()
	_limbs()
	if scout:
		_scout()
	elif outlaw:
		_outlaw()
	else:
		_equipment()
		_fishing()
		if lod<2: _luggage()
		if mist and lod<2: _highland()
	a[Mesh.ARRAY_TANGENT] = null
	a[Mesh.ARRAY_INDEX] = _tris
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_COLOR] = _col
	a[Mesh.ARRAY_CUSTOM0] = _ids
	a[Mesh.ARRAY_CUSTOM1] = _weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},source.surface_get_format(0) & ~Mesh.ARRAY_FORMAT_TANGENT)
	_cache[key] = mesh
	return mesh


func _put(p: Vector3, n: Vector3, c: Color, region: int, bone := -1, second := 0, blend := 0.) -> void:
	_v.append(_origin+p)
	_n.append(n.normalized())
	_uv.append(Vector2(p.x+p.z*.49,p.y))
	_col.append(Color(c,(float(region)+.5)/16.))
	_ids.append_array(PackedByteArray([_bone if bone<0 else bone,second,_prop,int(_roots)]))
	_weights.append_array(PackedFloat32Array([1.-blend,blend,0.,0.]))


func _stitch(start: int, count: int, open := false) -> void:
	for i in range(count-int(open)):
		var a := start+i
		var b := start+(i+1)%count
		_tris.append_array(PackedInt32Array([a-count,b-count,a,b-count,b,a]))


func _oval(at: Vector3, r: Vector3, c: Color, reg: int, turn := 0., steps := 10) -> void:
	var sides := maxi(4,steps/3) if _lod==1 and steps<17 else maxi(4,steps >> _lod)
	var rows := maxi(2,sides/2)
	var rot := Basis(Vector3.BACK,turn)
	for j in range(rows+1):
		var lat := PI*(float(j)/rows-.5)
		var start := _v.size()
		for i in sides:
			var a := TAU*i/sides
			var u := Vector3(sin(a)*cos(lat),sin(lat),cos(a)*cos(lat))
			_put(at+rot*(u*r),rot*(u/r),c*(.82+.18*u.y),reg)
		if j>0:
			# An den Polen reicht je Sektor ein Dreieck.
			for i in sides:
				var a := start+i
				var b := start+(i+1)%sides
				if j>1:
					_tris.append_array(PackedInt32Array([a-sides,a,b-sides]))
				if j<rows:
					_tris.append_array(PackedInt32Array([b-sides,a,b]))


func _join(start: int, count: int, open := false) -> void:
	for i in range(count-int(open)):
		var a := start+i
		var b := start+(i+1)%count
		_tris.append_array(PackedInt32Array([a-count,a,b-count,b-count,a,b]))


## Geschwungener Strang aus vier Kontrollpunkten. Die Rippen folgen der
## Wuchsrichtung, der Ansatz liegt im Schatten, die Spitzen laufen einzeln aus.
func _curve(p: Vector3, q: Vector3, r: Vector3, end: Vector3, w: float, c: Color, reg: int, taper := true, flat := 1., steps := 6) -> void:
	var strand := reg in [1,2,3]
	var sides := 8 if strand and _lod==0 else 5 if _lod==0 else 4
	var cuts := maxi(2,steps >> _lod)
	var axis := Vector3.BACK if absf((end-p).normalized().z)<.85 else Vector3.UP
	var next := axis
	for j in range(cuts+1):
		var t := float(j)/cuts
		var at := p.bezier_interpolate(q,r,end,t)
		var along := p.bezier_derivative(q,r,end,t).normalized()
		var x := along.cross(next).normalized()
		var z := x.cross(along)
		next = z
		var scale_ := (.035+.97*pow(maxf(0.,sin(PI*t)),.61)*(1.22-.53*t)) if taper else 1.
		var start := _v.size()
		for i in sides:
			var angle := TAU*i/sides
			var side := x*cos(angle)
			var depth := z*sin(angle)
			var light := (.57+.46*sin(2.35*t)+.18*(i%2)) if strand else .88+.1*sin(t*PI)
			_put(at+(side+depth*flat)*scale_*w,side+depth/flat,c*light,reg)
			_uv[-1] = Vector2(.5+cos(angle)*.5,t)
		if j>0:
			_stitch(start,sides)


## Mantelfläche eines Schnittmusters. Die Tabelle gibt Höhe, Breite, Tiefe,
## Versatz, Knochen sowie optional den zweiten Knochen mit seinem Anteil an.
func _loft(rings: Array, color: Color, reg: int, folds := 0., arc := PI, sides := 24) -> void:
	var count := maxi(7,sides >> _lod)
	var open := arc<3.14
	for j in rings.size():
		var row: Array = rings[j]
		var prev: Array = rings[maxi(0,j-1)]
		var after: Array = rings[mini(rings.size()-1,j+1)]
		var slope: float = (prev[2]-after[2])/maxf(.001,after[0]-prev[0])
		var start := _v.size()
		for i in count:
			var a := (float(i)/(count-int(open))-.5)*arc*2.
			var ridge := sin(a*10.+row[0]*2.)*.65+sin(a*6.-row[0]*3.)*.35
			var drape := 1.+folds*ridge
			var point := Vector3(row[1]*sin(a)*drape,row[0],row[3]+row[2]*cos(a)*drape)
			if reg==13:
				var fold := smoothstep(.0,.71,-cos(a))
				point.y -= .53*fold*clampf((1.51-row[0])*4.8,0.,1.)
				point.z -= .082*fold*maxf(0.,1.31-point.y)
				point.y -= (.124*sin(a)*sin(a)+.045*(1.-cos(a)))*clampf((1.53-row[0])*4.8,0.,1.)
			var normal := Vector3(sin(a),slope,cos(a))
			normal = normal.rotated(Vector3.UP,-folds*cos(10.*a+row[0]*2.)*5.)
			var light := (.91+folds*ridge*3.)*(.65 if j==0 else 1.)
			_put(point,normal,color*light,reg,row[4],row[5] if row.size()>5 else 0,row[6] if row.size()>6 else 0.)
			_uv[-1] = Vector2(a*.24,row[0])
		if j>0:
			_join(start,count,open)


## Porträt in einer Fläche mit Kinn, Jochbein, Augenhöhlen und Schläfen.
func _face() -> void:
	var rings := [[-.171,.021,.036,.053],[-.16,.063,.071,.047],[-.146,.092,.098,.032],
		[-.124,.116,.122,.021],[-.097,.13,.142,.009],[-.073,.143,.151,.002],
		[-.046,.151,.154,0.],[-.022,.15,.155,0.],[.001,.145,.151,0.],
		[.024,.144,.151,0.],[.042,.146,.155,0.],[.067,.151,.154,-.002],
		[.106,.151,.15,-.008],[.15,.128,.123,-.01],[.184,.086,.093,-.012],[.205,.01,.01,0.]]
	if _lod==2:
		rings = [rings[1],rings[4],rings[6],rings[10],rings[13],rings[15]]
	var sides: int = [36,14,8][_lod]
	var rows := rings.size()
	var base := _v.size()
	for j in rows:
		var row: Array = rings[j]
		var y: float = row[0]
		for i in sides:
			var a := TAU*i/sides
			var x: float = row[1]*sin(a)*_width
			var z: float = row[2]*cos(a)+row[3]
			var color := SKIN
			if z>0.:
				var socket := exp(-pow((absf(x)-.06)/.042,2.)-pow((y-.01)/.025,2.))
				var cheek := exp(-pow((absf(x)-.084)/.047,2.)-pow((y+.039)/.035,2.))
				var chin := exp(-pow(x/.075,2.)-pow((y+.14)/.028,2.))
				z += .025*cheek-.012*socket+.014*chin+.021*exp(-pow(x/.021,2.)-pow((y-.015)/.051,2.))
				color = color.lerp(ROSE,.72*cheek).darkened(.45*socket)
				color *= 1.-.33*exp(-pow((y+.054)/.02,2.)-pow(x/.052,2.))
				color *= 1.-.34*smoothstep(.058,.148,y)
			var jaw := 1.-smoothstep(-.156,-.032,y)
			if _female:
				x *= 1.-.112*jaw
			elif _man:
				x *= 1.+.081*jaw
			var pos := Vector3(x,y+(.014*jaw if _female else 0.),z)
			_put(pos,pos,color*(.76+.24*clampf((y+.16)*10.,0.,1.)),0)
		if j:
			_join(base+j*sides,sides)
	# Die Normalen folgen auch den Vertiefungen zwischen Lid, Wange und Braue.
	for j in rows:
		for i in sides:
			var k := base+j*sides
			var tangent := _v[k+(i+1)%sides]-_v[k+(i+sides-1)%sides]
			var up := _v[k+i+(sides if j<rows-1 else 0)]-_v[k+i-(sides if j else 0)]
			_n[k+i] = tangent.cross(up).normalized()
	if _lod==2:
		return
	var nose := 1.14 if _man else .76 if _female else .68
	_loft([[-.064,.004,.006,.162,6],[-.055,.031*nose,.021,.169,6],
		[-.042,.035*nose,.036*nose,.178,6],[-.027,.028*nose,.031*nose,.174,6],
		[.007,.019,.021,.154,6],[.069,.023,.013,.134,6]],Color(.696,.283,.133),0,0.,PI,14)
	for s in [-1.,1.]:
		_oval(Vector3(s*.147,-.028,.002),Vector3(.031,.055,.028),SKIN,0,-s*.28)
		if _lod==0:
			_oval(Vector3(s*.15,-.029,.023),Vector3(.017,.035,.01),ROSE.darkened(.16),0,-s*.28)
			_oval(Vector3(s*.023*nose,-.052,.171),Vector3(.019*nose,.011,.018),ROSE,0)
			_oval(Vector3(s*.021*nose,-.057,.188),Vector3(.007,.0035,.004),SHADE,8)
		_eye(s)
	_smile()


func _eye(s: float) -> void:
	var x := .054*s
	var h := .018 if _man else .020 if _female else .022
	var iris := h*.94
	var eye := Vector3(x,.009,.128)
	_oval(eye,Vector3(.034,h,.023),Color(.79,.65,.52),9,0.,14)
	_oval(eye+Vector3(-s*.003,.001,.021),Vector3(iris,iris,.005),Color(.118,.054,.021),9,0.,12)
	if _lod==0:
		_oval(eye+Vector3(-s*.003,.003,.024),Vector3(iris*.68,iris*.76,.003),Color(.012,.006,.003),9)
		_oval(eye+Vector3(-s*.003-.005,.009,.027),Vector3.ONE*.0046,Color.WHITE,9,0.,8)
		_curve(Vector3(.023*s,.007,.155),Vector3(.035*s,.012+h*1.52,.157),Vector3(.074*s,.008+h*1.22,.146),Vector3(.092*s,.007,.12),.004,SHADOW,9)
		_curve(Vector3(.022*s,.007,.153),Vector3(.038*s,-h,.146),Vector3(.074*s,-h*.8,.15),Vector3(.09*s,.01,.126),.005,ROSE,0)
		_curve(Vector3(.026*s,.019,.152),Vector3(.042*s,h+.026,.156),Vector3(.071*s,h+.019,.145),Vector3(.096*s,.008,.121),.008,SKIN*.83,0)
		for j in 4:
			_oval(Vector3(s*(.069+.008*j),-.032+(j%2)*.007,.156-.003*j),Vector3.ONE*.0018,Color(.29,.074,.029),8,0.,6)
	var brow := .058 if s>0 else .049
	_curve(Vector3(s*.019,.041,.158),Vector3(s*.043,brow+.018,.158),Vector3(s*.075,brow-.003,.148),Vector3(s*.11,brow-.019,.107),.014 if _man else .008,HAIR*.44,1,true,.58)


func _smile() -> void:
	# Bogenförmige Mundöffnung mit zusammenhängender Zahnreihe und Unterlippe.
	var steps := 18 if _lod==0 else 8
	for j in 7:
		var start := _v.size()
		for i in range(steps+1):
			var u := -1.+2.*i/steps
			var edge := u*u
			var t := 1.-edge
			var x := u*(.081 if _man else .066)
			var y := (-.078 if _female else -.084)+.019*edge+.004*u
			var z := .157-.016*edge
			var gape := .042 if not _female else .009
			var height: float = [-gape-.009,-gape,-gape+.002,-.004,.001,.006,.012][j]
			var tone: Color = [ROSE,ROSE,Color(.12,.019,.014),SHADOW,Color(.82,.64,.41) if not _female else SHADE,LINEN if not _female else ROSE,Color(.357,.074,.042)][j]
			_put(Vector3(x,y+height*t,z+.005*sin(j*.55)),Vector3(x*4.,(j-3)*.07,1.),tone,8)
		if j:
			_join(start,steps+1,true)


## Von der Stirn bis zur Schulter ein offener, nach hinten gezogener
## Kapuzenschnitt mit gefasster Kante. Die Stirn bleibt unter der Krempe.
func _hood() -> void:
	var rings := [
		[-.21,.218,.2,-.019,.41],[-.124,.197,.193,-.014,.66],
		[-.021,.199,.206,-.015,.71],[.064,.197,.202,-.003,.629],
		[.094,.202,.216,.005,.339],[.126,.196,.202,.001,0.],
		[.18,.168,.17,-.015,0.],[.236,.118,.139,-.047,0.],
		[.267,.067,.117,-.101,0.],[.249,.017,.024,-.239,0.],
		[.217,.001,.002,-.279,0.]]
	var lip := PackedVector3Array()
	for j in rings.size():
		var r: Array = rings[j]
		var start := _v.size()
		for i in 29:
			var a := lerpf(r[4],TAU-r[4],i/28.)
			var fold := 1.+.034*sin(a*7.+j*.86)
			var pos := Vector3(sin(a)*r[1]*fold,r[0],r[3]+cos(a)*r[2]*fold)
			pos.z += .028*maxf(0.,cos(a))
			var n := Vector3(sin(a),smoothstep(.064,.243,pos.y)*1.48,cos(a))
			_put(pos,n,WOOL*(.62+.25*sin(.4*j)+.12*sin(a*7.+j*.86)),4)
			if (i==0 or i==28) and j<=5:
				if i==0: lip.append(pos)
				elif j<5: lip.insert(0,pos)
		if j>0: _join(start,29,true)
	for j in range(1,lip.size()):
		_shaft(lip[j-1],lip[j],.014,.015,HIDE,6)
		_oval(lip[j],Vector3.ONE*.014,HIDE,6,0.,6)
	for s in [-1.,1.]:
		_curve(Vector3(.047*s,.13,.099),Vector3(.147*s,.112,.156),Vector3(.101*s,.007,.123),Vector3(.141*s,-.072,.081),.036,HAIR,1)
	# Das Tuch lässt die Nase und beide Augen frei.
	_loft([[-.206,.089,.092,.047,HEAD],[-.166,.164,.164,.022,HEAD],
		[-.111,.176,.177,.022,HEAD],[-.076,.164,.174,.017,HEAD],
		[-.06,.165,.161,.015,HEAD]],Color(.022,.038,.045),10,.028)
	for side in [-1.,1.]:
		_curve(Vector3(.164*side,-.052,.049),Vector3(.099*side,-.075,.169),Vector3(.027*side,-.099,.203),Vector3(-.023*side,-.154,.192),.013,Color(.071,.087,.084),10)
	# Knotentuch mit zwei losen Enden vor dem linken Ohr.
	var knot := Vector3(-.188,-.096,.103)
	_oval(knot,Vector3(.05,.042,.044),Color(.071,.077,.064),10,-.42)
	for side in [-1.,1.]:
		_curve(knot,knot+Vector3(-.043,side*.038,.02),knot+Vector3(-.102,side*.05,.03),knot+Vector3(-.127,-.065+side*.048,.008),.032,Color(.039,.057,.073),10,true,.45)
	for j in 5:
		var mid := Vector3(.039*(j-2),-.116+.015*absf(j-2),.205-.008*absf(j-2))
		_shaft(mid-Vector3(.008,.009,0.),mid+Vector3(.008,.009,0.),.004,.003,LINEN)


func _outlaw() -> void:
	# Flicken mit Kreuzstichen auf Ärmel und Rücken.
	_bone = 4
	var patch := Vector3(.227,1.31,.17)
	_oval(patch,Vector3(.087,.077,.034),Color(.224,.082,.031),6,-.38)
	for i in 4:
		var end := patch+Vector3(-.049+.029*i,.057-.011*i,.034)
		_shaft(end-Vector3(.007,.017,0.),end,.004,.004,LINEN)
	_bone = 8
	_oval(Vector3(.293,1.457,.049 if _man else .025),Vector3(.085,.069,.021),HIDE,6,.29)
	for i in 3:
		var mid := Vector3(.244+.041*i,1.473-.011*i,.07 if _man else .046)
		for s in [-1.,1.]:
			var end := Vector3(.012*s,.016,0)
			_shaft(mid-end,mid+end,.004,.004,LINEN)
	_bone = 4
	_oval(Vector3(.109,1.336,-.282),Vector3(.109,.092,.029),Color(.28,.136,.047),10,-.3)
	for i in 5:
		var at := Vector3(.048+.025*i,1.394-.011*i,-.308)
		_shaft(at,at+Vector3(.003,.019,0.),.004,.004,LINEN)
	# Der Knüppel folgt der rechten Faust. Für den vollen Korb sind beide Hände nötig.
	_bone = 10
	_prop = 21
	var p := Vector3(.873,1.366,-.048)
	var d := Vector3(-.18,-.24,.926).normalized()
	_shaft(p-d*.135,p+d*.341,.029,.03,SHADE,6,1.52)
	_shaft(p+d*.19,p+d*.527,.047,.05,OAK*.56,8,2.1,10)
	_shaft(p+d*.527,p+d*.686,.1,.104,OAK*.62,8,.67,10)
	_shaft(p+d*.686,p+d*.692,.061,.061,OAK)
	for off in [.233,.41,.602]:
		var radius := .062 if off<.3 else .099
		_shaft(p+d*off,p+d*(off+.043),radius,radius,SHADE if off<.3 else IRON*.81,6,.96,10)
	for i in 5:
		_oval(p+d*.521+Vector3(cos(i*TAU/5.),sin(i*TAU/5.),0.)*.1,Vector3.ONE*.033,BRASS,7,0.,7)
	_prop = 5
	_bone = 23
	_container(true)
	_prop = 0


func _locks() -> void:
	# Haaransatz unter gestaffelten, geschwungenen Strähnen.
	_roots = true
	_oval(Vector3(0,.053,-.065),Vector3(.171,.184,.146),HAIR*.44,1,0.,20)
	_oval(Vector3(0,.133,-.012),Vector3(.176,.105,.174),HAIR*.44,1,0.,20)
	_oval(Vector3(0,.132,-.003),Vector3(.161,.096,.167),HAIR*.63,1,0.,18)
	_roots = false
	if _female:
		# Gefaltetes Tuch, im Nacken zu einem Doppelknoten gebunden.
		_loft([[.065,.199,.182,-.034,6],[.103,.218,.204,-.026,6],
			[.184,.203,.205,-.031,6],[.248,.154,.153,-.041,6],[.278,.012,.014,-.04,6]],WOOL,12,.047,PI,22)
		if _lod<2:
			for side in [-1.,1.]:
				_curve(Vector3(0,.071,-.182),Vector3(.087*side,.143,-.297),Vector3(.118*side,.021,-.305),Vector3(.131*side,-.11,-.224),.053,WOOL,12,true,.57,7)
			_oval(Vector3(0,.056,-.214),Vector3(.065,.046,.054),WOOL,12)
	if _lod==2:
		if _man:
			_oval(Vector3(0,.162,0),Vector3(.289,.042,.257),Color(.52,.275,.073),11,0.,26)
			_oval(Vector3(0,.213,0),Vector3(.196,.101,.194),Color(.52,.275,.073),11,0.,24)
			_oval(Vector3(0,-.139,.093),Vector3(.139,.102,.094),HAIR,3)
		if _child:
			_oval(Vector3(0,.184,-.014),Vector3(.219,.114,.217),WOOL,4,0.,24)
		return
	for s in [-1.,1.]:
		# Schläfe und Nacken
		for i in (6 if _lod==0 else 3):
			var t := i*.2 if _lod==0 else i*.4
			var z := .082-t*.23
			var reach := -.084 if _man else -.182
			_curve(Vector3(s*.078,.176,z*.44),Vector3(s*.19,.103,z),Vector3(s*(.139+.048*t),-.055,z-.032),Vector3(s*(.163-.082*t),reach*t-.038,z-.073),.036,HAIR*(.62+.23*sin(i*2.)),1,true,.73,8)
		if _female:
			_braid(s)
		if _man:
			_beard(s)
	# Seitenscheitel. Die Spitzen lösen sich in schmaleren, gedrehten Bögen auf.
	for i in (13 if _lod==0 else 6):
		var t := (i%6)/5.
		var side := 1. if i<6 else -1.
		var root := Vector3(-.059+.06*t,.176,-.081+.128*t)
		var a := Vector3(-.066+side*.057,.291-.081*t,.021+.189*t)
		var b := Vector3(side*(.21-.133*t),.194-.129*t,.145+.038*t)
		var tip := Vector3(side*(.176-.066*t),.084-.014*t+.041*sin(i*2.3),.038+.104*t)
		if i==12:
			tip = Vector3(.075,.054,.152)
		var tone := HAIR*(.62+.28*sin(2.31*i))
		_curve(root,a,b,tip,.032 if _man else .03,tone,1,true,.67,9)
		if _lod==0:
			_curve(root,a+Vector3.UP*.037,b+Vector3.BACK*.05,tip+Vector3.DOWN*.026,.009,tone*1.28,1,true,.6,9)
			_curve(root,a+Vector3.UP*.023,b+Vector3.BACK*.056,tip+Vector3(.006,.021,.003),.003,HAIR*.49,1,true,.62,9)
			_curve(root,a+Vector3.UP*.047,b+Vector3.BACK*.058,tip+Vector3(.002,.003,.008),.003,HAIR*1.08,1,true,.5,10)
	if _lod==0:
		# Lose Strähnen entlang der Schläfen und über dem Scheitel.
		for s: float in [-1.,1.]:
			for j in 4:
				var p := Vector3(.082*s,.165,-.026)
				var q := Vector3(.20*s,.213,.043+.018*j)
				var r := Vector3(.205*s,.069-.022*j,.081+.011*j)
				var end := Vector3(.172*s,-.013-.029*j,.03+.026*j)
				_curve(p,q,r,end,.006+.002*(j%3),HAIR*(.55+.18*j),1,true,.62,8)
	if _man and _lod==0:
		# Runder Messingrahmen für einen Teil der Älteren und Handwerker.
		for side in [-1.,1.]:
			var center := Vector3(side*.06,.003,.173)
			for k in 4:
				var a := Vector3(cos(k*PI*.5),sin(k*PI*.5),0.)*.043
				var b := a.rotated(Vector3.BACK,PI*.5)
				_curve(center+a,center+a+b*.552,center+b+a*.552,center+b,.0039,BRASS,15,false,1.,6)
			_curve(center+Vector3(.043*side,0,0),Vector3(side*.144,.006,.162),Vector3(side*.158,.009,.054),Vector3(side*.156,0,0),.0035,HIDE,15,false)
		_curve(Vector3(-.017,.003,.173),Vector3(-.015,.043,.194),Vector3(.015,.043,.194),Vector3(.017,.003,.173),.0038,BRASS,15,false)
	if not _child:
		# Filzhut der Bauern, abgenutzte Krempe und ledernes Hutband.
		_loft([[.147,.18,.17,0.,6],[.164,.286,.259,0.,6],[.176,.287,.257,0.,6],
			[.184,.19,.19,0.,6],[.254,.166,.163,-.017,6],[.277,.136,.132,-.022,6],
			[.273,.004,.004,-.024,6]],Color(.52,.275,.073),11,.019)
		_loft([[.185,.198,.196,0.,6],[.21,.19,.185,-.004,6]],HIDE,11)
	if _child:
		_loft([[.129,.193,.18,0.,6],[.151,.201,.217,0.,6],[.176,.227,.232,-.014,6],
			[.228,.209,.204,-.035,6],[.277,.112,.123,-.058,6],[.296,.002,.003,-.06,6]],WOOL,4,.034)
		_loft([[.139,.203,.212,0.,6],[.156,.217,.227,-.004,6]],HIDE,6)
	if _female:
		_curve(Vector3(-.155,.035,-.028),Vector3(-.225,.351,-.007),Vector3(.212,.352,-.007),Vector3(.159,.033,-.022),.035,WOOL,4,false,.94,16)
		for s in [-1.,1.]:
			_oval(Vector3(s*.162,-.081,.023),Vector3(.011,.02,.012),BRASS,7)


func _beard(s: float) -> void:
	_oval(Vector3(s*.052,-.141,.088),Vector3(.094,.085,.084),HAIR*.47,3)
	for j in (9 if _lod==0 else 4):
		var t := j/8. if _lod==0 else j/3.
		var x := s*(.012+.126*t)
		var z := .165-.098*t*t
		var chin := -.249+.127*t*t+.016*sin(j*4.)
		_curve(Vector3(x,-.108+.067*t*t,z-.036),Vector3(x*1.22,-.144+.058*t*t,z+.02),Vector3(x,-.192+.065*t*t,z+.06),Vector3(x*.68,chin,z-.021),.036,HAIR*(.67+.26*sin(j*2.)),3,true,.92,8)
		if _lod==0:
			_curve(Vector3(x,-.131+.061*t*t,z),Vector3(x*1.27,-.134+.045*t*t,z+.066),Vector3(x,-.194+.055*t*t,z+.08),Vector3(x*.78,chin,z-.018),.008,HAIR,3,true,.65)
	# Der Schnurrbart teilt sich unter der Nase und steigt an den Mundwinkeln.
	for i in (4 if _lod==0 else 2):
		var y := -.068-.004*i
		_curve(Vector3(0,y+.006,.181),Vector3(.032*s,y+.025,.22),Vector3(.074*s,y-.047,.166),Vector3(s*(.123+.008*i),y+.03-.008*i,.139),.018,HAIR*(.88-i*.12),3,true,.93,10)


func _braid(s: float) -> void:
	_curve(Vector3(.151*s,.076,.056),Vector3(.21*s,-.067,.153),Vector3(.116*s,-.101,.065),Vector3(.195*s,-.154,.093),.028,HAIR,1)
	if s<0.:
		return
	if _lod==0:
		for i in 3:
			var start := Vector3(.165,-.115,.012)
			for k in 6:
				var t := (k+1)/6.
				var a := i*TAU/3.+t*PI*3.
				var tip := Vector3(.166-.045*t+.027*sin(a),-.104-.298*t,.029+.144*t+.031*cos(a))
				var mid := start.lerp(tip,.5)+Vector3(.028*cos(a),0,.031)
				_curve(start,mid,mid,tip,.019*(1.-t*.32),HAIR*(.8+.15*i),1,false,.93,4)
				start = tip
	for j in (7 if _lod==0 else 4):
		var t := j/6. if _lod==0 else j/3.
		var shift := Vector3(.163-.044*t,-.105-.291*t,.002+.166*t)
		var angle := .57 if j%2==0 else -.57
		_oval(shift,Vector3(.047,.079,.047)*(1.-.44*t),HAIR*(.71+.21*sin(j*2.)),1,angle)
	_oval(Vector3(.12,-.412,.172),Vector3(.039,.021,.048),WOOL,4)
	_curve(Vector3(.12,-.4,.17),Vector3(.124,-.464,.196),Vector3(.168,-.465,.182),Vector3(.132,-.522,.188),.037,HAIR,1)


func _suit() -> void:
	_bone = 4
	_loft([[1.33,.115,.104,0.,4],[1.468,.104,.096,0.,5],[1.592,.086,.092,.008,5],[1.623,.077,.075,0.,6]],SKIN,0,0.,PI,14)
	var w := .182 if _female else .227 if _man else .163
	var depth := .172 if _man else .139
	var chest := .259 if _man else .225 if _female else .183
	var tone := HIDE if _man else WOOL
	var mat := 14 if _man else 4
	var low := .246 if _female else .632
	var hem := .358 if _female else w+.041
	# Rock und Wams werden von einer gemeinsamen Taille zusammengehalten.
	_loft([[low-.008,hem*.86,hem*.71,0.,1],[low,hem,hem*.84,0.,1],
		[low+.067,hem*.984,hem*.825,0.,1],[(low+1.)*.5,hem*.91,hem*.716,0.,1],
		[.925,w+.029,depth+.019,0.,1],[1.04,w,depth,.006,2,1,.25],
		[1.16,w*1.03,depth*1.116,.01,3,2,.34],[1.277,chest*.98,.176,.004,4,3,.37],
		[1.362,chest,.157,-.012,4],[1.422,chest*.91,.124,-.031,4],
		[1.463,.133,.105,-.027,4],[1.467,.075,.069,-.01,4]],tone,mat,.035,PI,32)
	if _lod==2:
		if not _child:
			_loft([[1.288,.426,.25,-.03,4],[1.44,.365,.238,-.04,4],[1.532,.184,.146,-.04,4]],WOOL,13)
		return
	if _female:
		_loft([[.423,.347,.309,.007,1],[.51,.333,.282,.008,1],[.82,.261,.219,.02,1],[1.038,w+.012,depth+.017,.01,2]],LINEN,10,.041,.83,19)
		_loft([[.27,.366,.314,0.,1],[.36,.355,.306,0.,1]],WOOL,12,.036,PI,32)
	elif _man:
		_loft([[.596,.298,.25,0.,1],[.628,.297,.243,0.,1],[.87,.271,.204,.014,1],[1.04,.235,depth+.012,.01,2]],HIDE,14,.019,1.08)
	else:
		_loft([[.694,hem+.004,hem*.86,0.,1],[.759,hem,hem*.85,0.,1]],WOOL,12,.038)
	# Rollkragen aus Leinen und gefasste Lederriemen.
	_loft([[1.245,.052,.04,.141,4],[1.326,.083,.101,.082,4],[1.412,.119,.122,.016,4],[1.466,.124,.128,-.012,4]],LINEN,5,.029,.97,19)
	for s in [-1.,1.]:
		var shoulder := Vector3(s*.138,1.447,-.068)
		var upper := Vector3(s*.188,1.505,.222)
		var mid := Vector3(s*.084,1.251,.175)
		var waist := Vector3(s*.089,1.041,depth+.006)
		_curve(shoulder,upper,mid,waist,.039 if _man else .026,HIDE*.81,6,false,.42,12)
		if _lod==0:
			_curve(Vector3(s*.006,1.238,.182),Vector3(s*.052,1.332,.218),Vector3(s*.13,1.435,.141),Vector3(s*.078,1.481,.04),.019,HIDE,6,false,.78)
			_curve(shoulder,upper+Vector3.BACK*.024,mid+Vector3.BACK*.016,waist+Vector3.BACK*.008,.003,BRASS,7,false,1.,11)
			_oval(Vector3(s*.123,1.352,.158),Vector3(.013,.014,.009),BRASS,7)
	_bone = 2
	_loft([[.979,w+.019,depth+.021,.009,2],[.992,w+.026,depth+.026,.009,2],[1.054,w+.021,depth+.025,.009,2],[1.071,w+.013,depth+.016,.009,2]],SHADE,6)
	var buckle := Vector3(0,1.027,depth+.04)
	for s in [-1.,1.]:
		_oval(buckle+Vector3(.061*s,0.,0.),Vector3(.011,.051,.011),BRASS,7)
		_oval(buckle+Vector3(0.,.042*s,0.),Vector3(.067,.009,.011),BRASS,7)
	_oval(buckle+Vector3(.023,0,.006),Vector3(.045,.006,.008),BRASS,7)
	# Seitlich getragene Ledertasche mit umgeschlagenem Deckel.
	_bone = 1
	var bag := Vector3(-w-.008,.859,.105)
	_oval(bag,Vector3(.091,.157,.089),HIDE,6,.16)
	_oval(bag+Vector3(0,.045,.045),Vector3(.103,.081,.081),Color(.218,.087,.028),6,.22)
	_oval(bag+Vector3(-.017,.014,.11),Vector3(.015,.016,.009),BRASS,7)
	if _child:
		# Kleiner Wollkragen im selben Material wie der Winterumhang.
		_loft([[1.303,.275,.173,-.021,4],[1.365,.298,.202,-.022,4],
			[1.46,.205,.168,-.015,4],[1.497,.111,.152,-.013,4]],WOOL,13,.025,PI,15)
	else:
		# Kurzer Schulterumhang mit abgesetzter Borte und Sonnenfibel.
		_loft([[1.289,.418,.248,-.031,4],[1.365,.427,.261,-.041,4],
			[1.47,.403,.226,-.038,4],[1.55,.237,.166,-.044,4],[1.527,.119,.133,-.025,4]],WOOL,13,.084,PI,32)
		_bone = 4
		var clasp := Vector3(0.,1.377,.234)
		_oval(clasp,Vector3(.067,.069,.023),BRASS,2,0.,14)
		_oval(clasp+Vector3.BACK*.015,Vector3(.053,.054,.019),SHADE,2)
		_oval(clasp+Vector3.BACK*.029,Vector3(.024,.024,.017),BRASS,2)
		if _lod==0:
			for i in 8:
				var a := TAU*i/8.
				_oval(clasp+Vector3(.041*cos(a),.041*sin(a),.03),Vector3(.006,.011,.008),BRASS,2,a-PI*.5,6)
	if _lod==0:
		for i in 4:
			_bone = 3 if i<2 else 4
			_oval(Vector3(0,1.1+.055*i,.2-.005*i),Vector3(.011,.011,.009),BRASS,7)


func _limbs() -> void:
	for s in [-1.,1.]:
		var arm := 8 if s>0 else 16
		var thigh := 11 if s>0 else 19
		var wrist := Vector3(s*.746,1.409,-.064)
		var elbow := Vector3(s*.469,1.431,-.079)
		var palm := Vector3(s*.843,1.409,-.051)
		var upper := .136 if _man else .111
		_bone = arm
		_oval(Vector3(s*.291,1.428,-.059),Vector3(.186,upper,upper),LINEN,5,.035*s,14)
		_bone = arm+1
		_curve(elbow,elbow+Vector3(s*.035,0,0),wrist,palm,.066 if _man else .054,SKIN,0,false,1.,5)
		_oval(elbow,Vector3(.092,.08,.08),SKIN,0)
		if _lod<2:
			_bone = arm
			for i in 3:
				_oval(Vector3(s*(.381+.027*i),1.436,-.079),Vector3(.043,upper*.88,upper*.88),LINEN*(.76+.11*i),5,s*(i-1)*.13)
			_bone = arm+1
			_oval(Vector3(s*.562,1.43,-.071),Vector3(.132,.093 if _man else .068,.082),SKIN,0)
			if _man or _child:
				_oval(Vector3(.689*s,1.416,-.062),Vector3(.092,.077,.073),HIDE,6)
				_oval(Vector3(.728*s,1.416,-.062),Vector3(.021,.078,.074),SHADE,6)
		_bone = arm+2
		if _lod!=0:
			_oval(palm,Vector3(.113,.053,.064),SKIN,0)
			if _lod==1:
				_oval(palm+Vector3(s*.039,-.029,.073),Vector3(.055,.029,.028),SKIN,0,.26*s,6)
				for k in 3:
					_oval(palm+Vector3(s*.093,-.025,(k-1)*.039),Vector3(.051,.026,.021),SKIN,0,-.52*s,6)
		else:
			# Locker gekrümmte Finger, die bei der Arbeit dem Handgelenk folgen.
			_oval(palm,Vector3(.089,.053,.072),SKIN,0,0.,12)
			for i in 4:
				var root := palm+Vector3(s*.039,.004,(i-1.5)*.034)
				var reach := .104-absf(i-1.)*.013
				var tip := root+Vector3(s*reach,-.055,0.)
				_curve(root,root+Vector3(s*.068,.007,0.),tip+Vector3(s*.023,.029,0.),tip,.016,SKIN,0,false,1.,6)
				_oval(tip,Vector3(.018,.021,.018),SKIN,0,0.,6)
			var thumb := palm+Vector3(s*.062,-.037,.076)
			_curve(wrist,palm+Vector3(0,0,.098),palm+Vector3(s*.042,0,.099),thumb,.028,SKIN,0,false)
			_oval(thumb,Vector3(.028,.03,.027),SKIN,0,0.,8)
		_origin = Vector3(s*.101,0.,0.)
		_bone = thigh
		_oval(Vector3(0,.728,.006),Vector3(.123,.306,.138),WOOL*.52,4,0.,12)
		_bone += 1
		_loft([[.084,.071,.074,0.,_bone],[.237,.084,.093,-.012,_bone],[.363,.11,.105,-.016,_bone],
			[.389,.106,.102,-.017,_bone]],HIDE,6,.047,PI,14)
		_oval(Vector3(0,.47,.008),Vector3(.103,.158,.119),WOOL*.48,4)
		if _lod!=2:
			for i in 2:
				_oval(Vector3(0,.322+.043*i,-.013),Vector3(.113,.041,.109),HIDE*.55,6,.06*s)
		_bone += 1
		_oval(Vector3(0,.081,.052),Vector3(.104,.089,.192),HIDE,6,0.,14)
		_oval(Vector3(0,.031,.053),Vector3(.109,.033,.2),SHADE,6,0.,12)
		if _lod==0:
			_oval(Vector3(0,.124,.076),Vector3(.104,.053,.041),HIDE*.58,6)
			_oval(Vector3(s*.081,.128,.081),Vector3(.021,.018,.024),BRASS,7)
		_origin = Vector3.ZERO

## Griffkoordinaten relativ zum 24. Gelenk. Der dritte Bytekanal in CUSTOM0
## wählt das Gerät. Alle Varianten teilen Indexpuffer, Material und Instanz.
const OAK := Color(.237,.093,.028)
const HONEY := Color(.516,.239,.052)
const IRON := Color(.057,.049,.043)
const EDGE := Color(.225,.216,.188)


func _shaft(a: Vector3, b: Vector3, width: float, depth: float, tint: Color, region := 8, tip := 1., sides := 7) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(Vector3.BACK if absf(axis.z)<.88 else Vector3.UP).normalized()
	var z := x.cross(axis)
	var n := maxi(4,sides>>_lod)
	var start := _v.size()
	for j in 2:
		for i in n:
			var angle := TAU*(i+.5)/n
			var dx := cos(angle)
			var dz := sin(angle)
			var normal := x*dx+z*dz
			var r := (x*dx*width+z*dz*depth)*(1. if j==0 else tip)
			_put((a if j==0 else b)+r,normal,tint*(.94+.08*dx+.046*dz),region)
	_join(start+n,n)
	if _lod==2 and maxf(width,depth)<.06: return
	for k in range(1,n-1):
		_tris.append_array(PackedInt32Array([start,start+k,start+k+1,start+n,start+n+k+1,start+n+k]))


## An der zweiten Sichtgrenze ist ein Stiel weniger als ein Pixel breit.
## Vier Seiten genügen für die Silhouette. Wicklungen und Früchte entfallen.
func _far_gear() -> void:
	for id in [1,2,3,4,9,10]:
		_prop = id
		var h: float = {1:.94,2:.823,3:.402,4:1.203,9:.824,10:.71}[id]
		var y := Vector3.UP*h
		var head := .135 if id==3 else .29 if id==2 else .197
		_shaft(Vector3.DOWN*(.98 if id==4 else .18 if id in [3,9] else .34),y,.045,.045,EDGE if id==9 else OAK)
		if id==9:
			_shaft(Vector3(0,.098,-.144),Vector3(0,.098,.144),.045,.045,BRASS,7)
		elif id==4:
			_shaft(y,y+Vector3.UP*.363,.098,.065,EDGE,7,.01)
		else:
			_shaft(y-Vector3.BACK*head*(.24 if id in [1,10] else 1.),y+Vector3.BACK*head,.108,.107,IRON,7)
	_prop = 5
	_shaft(Vector3.DOWN*.195,Vector3.UP*.049,.239,.181,HONEY,8,1.26)
	_shaft(Vector3.UP*.048,Vector3.UP*.151,.212,.164,Color(.661,.134,.023),8,.579)
	_prop = 6
	_shaft(Vector3.FORWARD*1.14,Vector3.BACK*1.02,.148,.148,OAK)
	_prop = 7
	_shaft(Vector3.DOWN*.136,Vector3.UP*.145,.29,.221,Color(.237,.203,.162),8,.914)
	_prop = 8
	_shaft(Vector3.DOWN*.434,Vector3.DOWN*.169,.161,.161,OAK,8,1.21)
	_shaft(Vector3.DOWN*.166,Vector3.ZERO,.097,.026,IRON,7,.141)
	_prop = 0


## Der rechte Griff ist Gelenk 23 der Schlagbewegung. Der Topfdeckel folgt
## der linken Hand in der Ausgangslage des Skeletts.
func _defence() -> void:
	var y := Vector3.UP
	var cross := Vector3.BACK
	_prop = 22
	_shaft(-y*.42,y*.73,.034,.034,OAK,8,1.,5)
	_shaft(y*.688-cross*.163,y*.688+cross*.163,.029,.03,IRON,7,1.,5)
	for k in [-1,0,1]:
		var root: Vector3 = y*.68+cross*.15*k
		_shaft(root,root+y*(.337-.044*abs(k)),.029,.025,EDGE,7,.069,5)
	_prop = 23
	_shaft(-y*.29,y*.74,.043,.043,OAK,8,.79,6)
	_shaft(y*.711,y*.842,.039,.037,IRON,7,1.,5)
	_shaft(y*.818,y*1.241,.065,.065,HONEY,8,1.08,6)
	_shaft(y*1.159,y*1.222,.077,.077,IRON,7,1.,6)
	_prop = 24
	_shaft(-y*.278,y*.533,.035,.035,OAK,8,1.,6)
	_shaft(y*.444,y*.612,.063,.063,HIDE,8,1.27,6)
	_shaft(y*.57,y*.696,.062,.062,Color(1.,.207,.016),8,1.22,6)
	_shaft(y*.692,y*.913+cross*.053,.081,.081,Color(1.,.65,.095),8,.012,6)
	_prop = 25
	_bone = 10
	var hand := Vector3(.834,1.41,-.047)
	_shaft(hand,hand+cross*.099,.043,.041,BRASS,7)
	_shaft(hand+cross*.098,hand+cross*.142,.276,.276,EDGE,7,.981,13)
	_shaft(hand+cross*.138,hand+cross*.21,.201,.201,BRASS,7,.46,12)
	_shaft(hand+cross*.21,hand+cross*.26,.069,.069,IRON,7,.82,8)
	_bone = 23
	_prop = 0


func _equipment() -> void:
	_bone = 23
	if _lod==2:
		_far_gear()
		return
	if not _child:
		_prop = 32
		_shaft(Vector3.DOWN*.125,Vector3.UP*.036,.013,.013,BRASS,7)
		_shaft(Vector3.DOWN*.334,Vector3.DOWN*.144,.099,.098,Color(1.,.53,.031),8,1.,6)
		for y in [-.351,-.134]:
			_shaft(Vector3.UP*(y-.025),Vector3.UP*(y+.027),.125,.123,HIDE,8,.89,6)
		_prop = 0
		_defence()
	for job in [1,2,3,4,9,10]:
		_prop = job
		var length_: float = {1:.94,2:.823,3:.402,4:1.203,9:.824,10:.71}[job]
		var y := Vector3.UP*length_
		if job==9:
			_shaft(Vector3.DOWN*.17,Vector3.UP*.13,.038,.038,HIDE)
			_shaft(Vector3(0,.098,-.144),Vector3(0,.098,.144),.039,.039,BRASS,7)
			_shaft(Vector3.UP*.123,y,.036,.087,EDGE,7,.035,5)
			continue
		_shaft(Vector3.DOWN*(.98 if job==4 else .18 if job==3 else .34),y,.032,.032,OAK,8,.95,9)
		if _lod<2:
			_shaft(Vector3.DOWN*.15,Vector3.UP*.071,.036,.036,HIDE)
			_shaft(y-Vector3.UP*.114,y,.042,.042,BRASS,7)
		match job:
			1: # breite Feldhacke
				_shaft(y-Vector3.BACK*.06,y+Vector3.BACK*.218,.062,.047,IRON,7,1.83)
				if _lod==0:
					_shaft(y+Vector3.BACK*.21,y+Vector3.BACK*.248,.118,.074,EDGE,7,.93)
			2: # geschmiedete, beidseitig gebogene Spitzhacke
				for sign_ in [-1,1]:
					_shaft(y,y+Vector3(0,-.116,sign_*.361),.086,.072,IRON,7,.035)
				if _lod<2:
					_oval(y,Vector3(.09,.072,.077),IRON,7,0.,8)
					for side in [-1.,1.]:
						_shaft(y+Vector3(0,-.091,side*.285),y+Vector3(0,-.12,side*.372),.022,.025,EDGE,7,.065)
			3:
				_shaft(y+Vector3.FORWARD*.133,y+Vector3.BACK*.146,.121,.11,IRON,7,1.,4)
				if _lod<2:
					_shaft(y+Vector3.BACK*.14,y+Vector3.BACK*.169,.119,.108,EDGE,7,1.,4)
					_shaft(y+Vector3.FORWARD*.083,y+Vector3.FORWARD*.062,.126,.118,BRASS,7,1.,4)
			4:
				_shaft(y,y+Vector3.UP*.363,.096,.043,EDGE,7,.01)
				if _lod<2:
					_shaft(y-Vector3.UP*.08,y,.055,.055,BRASS,7)
					_shaft(y-Vector3.UP*.203,y-Vector3.UP*.088,.045,.045,Color(.42,.039,.013))
			10:
				_shaft(y+Vector3.FORWARD*.088,y+Vector3.BACK*.193,.078,.091,IRON,7,1.28)
				_shaft(y+Vector3.BACK*.183,y+Vector3.BACK*.253,.079,.119,EDGE,7,1.31)
	_prop = 5
	_container(true)
	_prop = 6
	# Vierkantbalken mit hellen Stirnseiten und geschnürtem Ende.
	_shaft(Vector3.FORWARD*1.14,Vector3.BACK*1.02,.148,.148,OAK,8,1.,4)
	if _lod<2:
		for j in [-1.137,1.02]:
			_shaft(Vector3.BACK*j,Vector3.BACK*(j+.008),.143,.143,HONEY,8,1.,4)
		for j in [-.84,-.795,.82,.862]:
			_shaft(Vector3.BACK*j,Vector3.BACK*(j+.028),.161,.161,LINEN,8,1.,4)
	_prop = 7
	# Unregelmäßiger Bruchstein mit heller Bruchkante.
	var start := _v.size()
	_oval(Vector3.ZERO,Vector3(.279,.186,.194),Color(.218,.194,.17),8,.13,11)
	for j in range(start,_v.size()):
		var p := _v[j]
		var fault := p.y+.42*p.x+.18*p.z
		_v[j] *= clampf(1.11+.088*sin(17.*p.x+8.*p.z),.96,1.18)
		_v[j].y = clampf(_v[j].y,-.138,.158+p.x*.15)
		_col[j] = Color(_col[j]*(1.68 if absf(fault-.05)<.029 else 1.18 if fault>.0 else .86),_col[j].a)
	_prop = 8
	_container(false)
	if _lod==0:
		# Die Körner fliegen in derselben Instanz wie die Feldhacke.
		for i in 8:
			_prop = 11+i
			_oval(Vector3.ZERO,Vector3(.013,.016,.012),Color(.96,.54,.083),8,.12,5)
	_prop = 0


func _container(food: bool) -> void:
	var width := .255 if food else .167
	var top := .044 if food else -.189
	var body := HONEY if food else OAK
	_shaft(Vector3.UP*(top-.265),Vector3.UP*top,width*.83,.143,body,8,1.19,13)
	if _lod!=2:
		for i in (6 if food and _lod==0 else 2):
			var depth := i*.047 if food and _lod==0 else i*.203
			_shaft(Vector3.UP*(top-depth-.012),Vector3.UP*(top-depth+.015),width*(1.04-.62*depth),.175-.092*depth,BRASS if food else IRON,8 if food else 7,1.,14)
		if _lod==0:
			for i in 12:
				var a := i*TAU/12.
				var p := Vector3(width*cos(a),0,.171*sin(a))
				_shaft(p*.846+Vector3.UP*(top-.257),p+Vector3.UP*top,.012,.014,OAK if food else SHADE)
	if food:
		for j in (6 if _lod==0 else 3):
			var a := TAU*j/5.
			var at := Vector3(.149*cos(a),.066,.093*sin(a)) if j<5 else Vector3(0,.131,0)
			_oval(at,Vector3(.08,.071,.074),[Color(.56,.036,.009),Color(.326,.42,.033),Color(.896,.263,.014)][j%3],8,.21,9)
			if _lod==0:
				_shaft(at+Vector3.UP*.058,at+Vector3(.013,.109,.008),.009,.008,HIDE)
	else:
		for side in [-1,1]:
			_shaft(Vector3(side*width,top,0),Vector3.ZERO,.018,.018,IRON,7)
		if _lod<2:
			_oval(Vector3.UP*top,Vector3(.143,.012,.143),Color(.048,.293,.386),7,0.,14)


func _scout() -> void:
	_prop = 19
	_bone = 4
	var pack := Vector3(0,1.235,-.269)
	_oval(pack,Vector3(.229,.305,.126),HIDE,8,.0,14)
	_oval(pack+Vector3(0,.068,-.089),Vector3(.213,.123,.064),OAK,8,.0,12)
	_shaft(Vector3(-.287,1.475,-.292),Vector3(.287,1.475,-.292),.093,.092,Color(.044,.183,.141),8,1.,14)
	for sign_ in [-1,1]:
		var x: float = .135*sign_
		_shaft(Vector3(x,1.461,-.369),Vector3(x,.995,-.377),.029,.026,SHADE)
		_shaft(Vector3(x-.023,1.475,-.292),Vector3(x+.023,1.475,-.292),.101,.101,OAK)
		_shaft(Vector3(x,1.46,-.22),Vector3(x,1.46,.082),.033,.033,HIDE)
		_shaft(Vector3(x,1.46,.082),Vector3(x,1.08,.219),.032,.021,HIDE)
		_oval(Vector3(x,1.222,-.42),Vector3(.036,.043,.027),BRASS,7)
	_bone = 23
	_shaft(Vector3.DOWN*1.164,Vector3.UP*.62,.029,.035,OAK,8,1.32)
	_shaft(Vector3.UP*.574,Vector3.UP*.67,.049,.049,BRASS,7)
	_shaft(Vector3.UP*.643,Vector3(-.192,.604,0),.034,.034,OAK)
	_oval(Vector3(0,.675,0),Vector3(.055,.058,.056),BRASS,7)
	_prop = 20
	var light := Vector3(-.181,.374,0)
	_shaft(light+Vector3.UP*.102,Vector3(-.181,.599,0),.012,.012,IRON,7)
	_shaft(light-Vector3.UP*.086,light+Vector3.UP*.086,.073,.073,Color(1.,.51,.118),8)
	for i in 4:
		var at := light+Vector3(.071*cos(i*PI*.5),0,.071*sin(i*PI*.5))
		_shaft(at-Vector3.UP*.094,at+Vector3.UP*.094,.011,.011,HIDE)
	_shaft(light+Vector3.UP*.083,light+Vector3.UP*.14,.111,.111,BRASS,7,.21)
	_shaft(light-Vector3.UP*.116,light-Vector3.UP*.082,.074,.074,BRASS,7,1.22)
	_prop = 0


## Nur in der Nähe. Der Griffpunkt im Clip hält die Rute und die Netzstange.
func _fishing() -> void:
	if _child or _lod==2: return
	_prop = 26
	_bone = 4
	var leather := Color(.267,.091,.028)
	var hem := .33 if _female else .268
	_loft([[.661,hem,.88*hem,.032,1],[.716,hem,.86*hem,.032,1],
		[1.04,.218,.204,.014,2],[1.271,.201,.19,.012,4],
		[1.376,.123,.149,.019,4]],leather,6,.037,1.08,11)
	# Weidenkorb mit breiter Lippe und zwei Flechtbändern auf dem Rücken.
	_shaft(Vector3(0,.914,-.279),Vector3(0,1.389,-.334),.143,.136,HONEY,8,1.33,10)
	for h: float in [1.01,1.29,1.372]:
		var a := Vector3(0,h,-.296-.106*(h-1.))
		_shaft(a,a+Vector3.UP*.031,.164+(h-1.)*.095,.158+(h-1.)*.095,HIDE,8,1.,10)
	_prop = 27
	_bone = 23
	_shaft(Vector3.DOWN*.319,Vector3.UP*2.35,.037,.036,OAK,8,.27)
	_shaft(Vector3.UP*.273,Vector3.UP*.321,.039,.037,BRASS,7)
	_shaft(Vector3(-.052,.126,.026),Vector3(.048,.126,.026),.089,.091,HIDE,8)
	_prop = 29
	_shaft(Vector3.UP*2.35,Vector3.UP*2.35+Vector3.BACK*1.78,.005,.005,LINEN,5)
	_prop = 28
	_shaft(Vector3.LEFT*.51,Vector3.RIGHT*.51,.029,.028,OAK)
	for i in 7:
		var x := (i-3)*.153
		_shaft(Vector3(x,0,0),Vector3(x*.41,-.64,.27),.015,.015,LINEN,5)
	for i in 4:
		var p := Vector3(.433-.054*i,-.133*(i+1),.057*(i+1))
		_shaft(p,Vector3(-p.x,p.y,p.z),.012,.013,LINEN,5)
	_shaft(Vector3(-.17,-.573,.26),Vector3(.147,-.574,.26),.072,.087,Color(.16,.42,.49),7,.31)
	_prop = 0

## Der Eulenbund trägt einen breiten Wollkragen, eine Augenschließe und eine Zipfelmütze.
func _highland() -> void:
	var fleece := WOOL*Color(.81,.683,.46)
	var w := .333 if _man else .282 if _female else .254
	_bone = 5
	_prop = 30
	_loft([[1.286,w*.88,.197,.0,4],[1.38,w,.225,.0,5],[1.461,w*.81,.162,.0,5],[1.49,.117,.11,.0,5]],fleece,5,.046,PI,17)
	if _lod==0:
		for i in 12:
			var a := i*TAU/12.
			_oval(Vector3(w*.89*sin(a),1.389-.044*cos(a),.203*cos(a)),Vector3(.069,.075,.069),fleece,5,0.,7)
		_oval(Vector3(0,1.304,.244),Vector3(.075,.081,.017),HIDE,8)
		for j in [-1,1]:
			_oval(Vector3(j*.033,1.32,.259),Vector3(.029,.032,.009),BRASS*1.6,7)
			_oval(Vector3(j*.033,1.321,.267),Vector3(.012,.017,.007),SHADE,8)
		_oval(Vector3(0,1.281,.264),Vector3(.014,.019,.012),BRASS,7)
	_bone = HEAD
	_prop = 31
	var cap := Color(.253,.016,.028) if _man else Color(.015,.108,.072) if _female else Color(.42,.125,.014)
	_loft([[1.758,.224,.202,.014,6],[1.845,.237,.235,.0,6],[1.993,.194,.181,-.039,6],[2.116,.085,.081,-.156,6],[2.13,.032,.025,-.286,6]],cap,8,.029,PI,15)
	_loft([[1.765,.224,.221,.008,6],[1.801,.246,.235,.008,6],[1.857,.239,.237,.0,6]],fleece,5,0.,PI,15)
	_oval(Vector3(0,2.117,-.285),Vector3.ONE*.067,BRASS,7)
	if _lod==0:
		for j in range(-4,5):
			_oval(Vector3(.245*sin(j*.285),1.812,.243*cos(j*.285)+.009),Vector3(.016,.03,.016),cap,8,.52,6)
	_prop = 0


## Nur für die kurze Wanderung von der Inselkante ins Dorf.
func _luggage() -> void:
	_origin = Vector3.ZERO
	_prop=33
	_bone=4
	var color := Color("227674").srgb_to_linear() if _female else Color("ab4b34").srgb_to_linear()
	var p := Vector3(0,1.235,-.298)
	_oval(p,Vector3(.229,.25,.174),color,8,.07,10)
	for side in [-1.,1.]:
		var y:=p+Vector3(.119*side,0,0)
		_shaft(y+Vector3(0,-.153,-.121),y+Vector3(0,.224,-.163),.03,.024,HIDE,8)
		_shaft(y+Vector3(0,.166,.12),Vector3(side*.174,1.531,.056),.033,.026,HIDE,8)
	_shaft(p+Vector3(-.292,.234,-.048),p+Vector3(.292,.234,-.048),.103,.103,LINEN,5,1.,10)
	for side in [-1.,1.]:
		_shaft(p+Vector3(.155*side,.234,-.048),p+Vector3(.196*side,.234,-.048),.113,.113,HIDE,8,1.,10)
	_oval(p+Vector3(0,.008,-.178),Vector3(.052,.049,.023),BRASS,7,.0,7)
	if not _child:
		_prop=34
		_bone=10
		_shaft(Vector3(0,-.876,.05),Vector3(.021,.778,.024),.023,.031,OAK,8,1.15)
		_oval(Vector3(.021,.781,.024),Vector3(.048,.073,.047),HONEY,8)
		_oval(Vector3(.02,.647,.026),Vector3(.034,.051,.035),BRASS,7)
	_prop=0
