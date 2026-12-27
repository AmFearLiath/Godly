extends RefCounted
## Neue Köpfe im selben Netz und im selben Zeichenaufruf wie die Arbeitskleidung.
## Alle Maße sind Meter in der Ruhepose. Knochen 6 ist der Kopf in bones.res.
const SKIN := Color(.80,.405,.225)
const PINK := Color(.84,.24,.135)
const HAIR := Color(.92,.84,.74)
const INK := Color(.026,.012,.014)
const CREAM := Color(1.,.945,.81)
const BRASS := Color(.91,.48,.055)
const HEAD := 6
static var _cache := {}
var _v: PackedVector3Array
var _n: PackedVector3Array
var _col: PackedColorArray
var _ids: PackedByteArray
var _weights: PackedFloat32Array
var _tris := PackedInt32Array()
var _lod := 0
var _bone := HEAD


func build(path: String, who: int, lod: int) -> ArrayMesh:
	if _cache.has(path):
		return _cache[path]
	var source: ArrayMesh = load(path)
	var a := source.surface_get_arrays(0)
	_v = a[Mesh.ARRAY_VERTEX]
	_n = a[Mesh.ARRAY_NORMAL]
	_col = a[Mesh.ARRAY_COLOR]
	_ids = a[Mesh.ARRAY_CUSTOM0]
	_weights = a[Mesh.ARRAY_CUSTOM1]
	_lod = lod
	# Nur Gesicht und Haare ersetzen. Hals und Hemd bleiben am Originalrigg.
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0,indices.size(),3):
		var keep := true
		for j in 3:
			var k := indices[i+j]
			var reg := int(_col[k].a*16.)
			if reg in [1,2,3,9] or (_ids[k*4]==HEAD and _v[k].y>1.515):
				keep = false
				break
		if keep:
			_tris.append(indices[i])
			_tris.append(indices[i+1])
			_tris.append(indices[i+2])
	_face(who)
	if lod<2:
		_tailor(who)
		# Gürtel und Medaillon am Rumpf, nicht am beweglichen Kopf.
		_bone = 2
		_form(Vector3(0,1.047,.015),Vector3(.204,.071,.168),Color(.115,.046,.017),6,0.,16)
		_form(Vector3(0,1.05,.188),Vector3(.057,.053,.021),BRASS,7)
		_form(Vector3(0,1.05,.207),Vector3(.034,.031,.011),INK)
		_bone = 4
		_form(Vector3(0,1.429,.006),Vector3(.169,.067,.145),Color(.37,.063,.029),6,.10,14)
		_form(Vector3(.053,1.406,.136),Vector3(.04,.04,.021),BRASS,7)
		_form(Vector3(.053,1.406,.152),Vector3(.027,.027,.014),Color(.032,.4,.49),7)
		for arm in [8,16]:
			_bone = arm
			_form(Vector3(.341 if arm==8 else -.341,1.43,-.067),Vector3(.174,.132,.134),CREAM,5)
		for arm in [9,17]:
			_bone = arm
			var x := 1. if arm==9 else -1.
			_form(Vector3(x*.59,1.424,-.072),Vector3(.159,.069,.076),SKIN,0)
			_form(Vector3(x*.697,1.424,-.067),Vector3(.046,.068,.071),Color(.20,.091,.032),6)
		for foot in [13,21]:
			_bone = foot
			var x := .094 if foot==13 else -.094
			_form(Vector3(x,.074,.08),Vector3(.085,.075,.16),Color(.109,.041,.016),6)
			_bone -= 1
			_form(Vector3(x,.185,.002),Vector3(.087,.15,.091),Color(.115,.046,.017),6)
		for hand in [10,18]:
			_bone = hand
			_form(Vector3(.872 if hand==10 else -.872,1.403,-.03),Vector3(.113,.066,.081),SKIN,0)
		_bone = HEAD
	a[Mesh.ARRAY_TANGENT] = null
	a[Mesh.ARRAY_INDEX] = _tris
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _col
	a[Mesh.ARRAY_CUSTOM0] = _ids
	a[Mesh.ARRAY_CUSTOM1] = _weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},source.surface_get_format(0) & ~Mesh.ARRAY_FORMAT_TANGENT)
	_cache[path] = mesh
	return mesh


## Geschlossene, geneigte Formen. Für mittlere und große Entfernung weniger Ringe.
func _form(at: Vector3, radii: Vector3, tone: Color, region := 8, tilt := 0., steps := 10) -> void:
	var start := _v.size()
	var sides := maxi(5,steps >> _lod)
	var rows := maxi(3,sides/2)
	var rot := Basis(Vector3.BACK,tilt)
	for y in range(rows+1):
		var lat := PI*(float(y)/rows-.5)
		for x in sides:
			var phi := x*TAU/sides
			var u := Vector3(cos(phi)*cos(lat),sin(lat),sin(phi)*cos(lat))
			_v.append(at+rot*(u*radii))
			_n.append(rot*(u/radii).normalized())
			_col.append(Color(tone*(.87+.13*u.y),(region+.5)/16.))
			_ids.append_array(PackedByteArray([_bone,0,0,0]))
			_weights.append_array(PackedFloat32Array([1.,0.,0.,0.]))
			if y==rows:
				continue
			var a := start+y*sides+x
			var b := start+y*sides+(x+1)%sides
			if y>0:
				_tris.append_array(PackedInt32Array([a,b,a+sides]))
			if y<rows-1:
				_tris.append_array(PackedInt32Array([b,b+sides,a+sides]))


func _face(who: int) -> void:
	var man := who==0
	var child := who==2
	var zero := Vector3(0,1.67,.024)
	_form(zero,Vector3(.176,.209,.18),SKIN,0,0.,20)
	_form(zero+Vector3(0,.068,-.069),Vector3(.191,.196,.185),HAIR,10,0.,16)
	_form(zero+Vector3(0,.197,-.03),Vector3(.204,.097,.192),Color(.86,.82,.72),4,.15,16)
	if _lod==2:
		return
	if not child:
		# Baumeister mit genieteter Lederkappe und Messingkamm.
		_form(zero+Vector3(0,.198,-.003),Vector3(.229,.134,.218),Color(.42,.14,.036),14,0.,16)
		_form(zero+Vector3(0,.155,.052),Vector3(.246,.031,.244),BRASS,14,0.,16)
		_form(zero+Vector3(0,.262,.011),Vector3(.029,.103,.184),BRASS,14)
	_form(zero+Vector3(0,.155,-.008),Vector3(.32,.026,.29),BRASS,11,.05,16)
	_form(zero+Vector3(0,.205,-.03),Vector3(.19,.109,.176),Color(.85,.51,.13),11,.05,14)
	_form(zero+Vector3(0,.171,-.026),Vector3(.198,.029,.185),Color(.22,.04,.018),11,.05,14)
	_form(zero+Vector3(0,.275,-.016),Vector3(.055,.058,.053),BRASS,12)
	_form(zero+Vector3(0,-.084,.169),Vector3(.064,.037,.019),Color(.139,.021,.015),8,.08)
	_form(zero+Vector3(0,-.076,.183),Vector3(.054,.014,.009),CREAM,8,.08)
	_form(zero+Vector3(0,-.027,.192),Vector3(.055 if man else .036,.043 if man else .029,.051),PINK,0,0.,14)
	for side in [-1,1]:
		var s := float(side)
		_form(zero+Vector3(s*.163,-.02,0),Vector3(.045,.064,.035),PINK,0,s*.14)
		_form(zero+Vector3(s*.082,-.055,.118),Vector3(.073,.064,.057),Color(.88,.325,.19),0)
		_form(zero+Vector3(s*.054,.027,.154),Vector3(.042,.046,.035),CREAM,13,0.,14)
		_form(zero+Vector3(s*.049,.026,.185),Vector3(.024,.033,.014),Color(.052,.031,.019),13,0.,12)
		_form(zero+Vector3(s*.058,.088,.153),Vector3(.056,.013 if not man else .019,.016),INK,8,-.25*s+.11)
		_form(zero+Vector3(s*.126,.117,.074),Vector3(.074,.076,.083),HAIR,10)
		if man:
			_form(zero+Vector3(s*.057,-.056,.177),Vector3(.080,.03,.041),HAIR,10,.23*s)
			_form(zero+Vector3(s*.045,-.146,.089),Vector3(.091,.109,.085),HAIR,3,-.24*s)
		elif not child:
			for i in 4:
				_form(zero+Vector3(s*(.161-.006*i),-.072*i,.025*i),Vector3(.05,.074,.068),HAIR,10)
		if _lod==0:
			_form(zero+Vector3(s*.049-.008,.04,.198),Vector3.ONE*.008,Color.WHITE,13,0.,8)
			_form(zero+Vector3(s*.184,-.067,.029),Vector3(.013,.023,.015),BRASS,7)
			for i in 3:
				_form(zero+Vector3(s*(.08+i*.015),-.04+.008*(i%2),.173-i*.002),Vector3.ONE*.004,Color(.31,.074,.022),8,0.,6)
			if not man:
				_form(zero+Vector3(s*.155,.133,.123),Vector3.ONE*.037,Color(.96,.155,.066))
				_form(zero+Vector3(s*.155,.133,.154),Vector3.ONE*.018,BRASS,7)
		if _lod==0 and man:
			for i in 3:
				_form(zero+Vector3(s*(.012+.033*i),-.171+i*.017,.121),Vector3(.035,.081,.063),HAIR,3,-.24*s)
	if _lod==0:
		for i in 5:
			_form(zero+Vector3((i-2)*.048,.144-.019*sin(float(i)),.12),Vector3(.057,.048,.052),HAIR,10,-.27)
		_form(zero+Vector3(0,-.098,.186),Vector3(.03,.012,.008),PINK)
		_form(zero+Vector3(.113,.24,.110),Vector3(.034,.04,.026),BRASS,12)


## Geschlossene Weste, weiter Saum und Schürze. Breiten und Stützpunkte
## entsprechen den Gelenken der ursprünglichen Arbeitsanimationen.
func _tailor(who: int) -> void:
	var rings := [[.694,.249,.23,1],[.81,.232,.21,1],[.96,.204,.174,1],
		[1.04,.189,.16,2],[1.17,.223,.201,3],[1.315,.229,.199,4],
		[1.413,.198,.155,4],[1.467,.121,.109,4]]
	if who==1:
		rings[0] = [.66,.302,.276,1]
		rings[1] = [.81,.256,.23,1]
	var sides := 20 if _lod==0 else 10
	for row in rings.size():
		var ring: Array = rings[row]
		var start := _v.size()
		for i in sides:
			var a := i*TAU/sides
			var dir := Vector3(cos(a),0,sin(a))
			_v.append(Vector3(0,ring[0],.003)+dir*Vector3(ring[1],1.,ring[2]))
			_n.append((dir+Vector3.UP*(.62 if row>5 else -.12)).normalized())
			_col.append(Color(.8,.8,.8,4.5/16.))
			_ids.append_array(PackedByteArray([ring[3],0,0,0]))
			_weights.append_array(PackedFloat32Array([1.,0.,0.,0.]))
			if row>0:
				var p := start+i
				var q := start+(i+1)%sides
				_tris.append_array(PackedInt32Array([p-sides,q-sides,p,q-sides,q,p]))
