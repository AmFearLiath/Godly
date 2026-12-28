extends "res://modules/fx/chisel.gd"
## Ein Stamm mit drei Kronen. Nah mit Borkenleisten, Blüten, Halsband und geschnitzter Tatze,
## fern nur die Silhouette. Jede Stufe ist eine einzige Oberfläche.

const BARK := Color("75412e")
const SOOT := Color("362536")
const BRASS := Color("f5b04a")
var wood: Color
var charred := false
var near := false
var far := false
var _uv := PackedVector2Array()


func carve(mood: int, lod: int) -> Mesh:
	charred = mood < 0
	near = lod == 0
	far = lod == 2
	wood = SOOT if charred else BARK if mood > 0 else Color("664336")
	var n := 12 if near else 7
	var knee := Vector3(-.14, 1.66, -.03)
	var joint := Vector3(.105, 2.45, .05)
	var stem := [Vector3(0,-.21,0), Vector3(.059,.46,.017), Vector3(-.09,1.22,0), knee, joint, Vector3(.06,3.21,.16), Vector3(-.22,3.74,.11)]
	curve(stem, [.59,.43,.365,.325,.28,.192,.051], wood, n)
	if not far:
		for i in 9:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, i*2.399)
			var span := .91 + .21 * sin(i*8.14)
			curve([dir*span-Vector3.UP*.1, dir*.575+Vector3.UP*.19, dir*.297+Vector3.UP*.55, stem[2]+dir*.316],
				[.015,.145,.16,.016], wood.lightened(.053*(i%3)), 6)
			if not near: continue
			var ridge := []
			for j in 6:
				ridge.append(stem[j]+dir.rotated(Vector3.UP,j*.18+sin(j*3.4)*.1)*[.58,.432,.361,.324,.274,.18][j])
			if charred and i%2==1:
				var seam: Array = []
				var widths: Array = []
				for j in 5:
					for k in 6:
						var point: Vector3 = ridge[j].lerp(ridge[j+1],k/6.)
						seam.append(point+dir.cross(Vector3.UP)*sin(i*1.72+j*2.7+k*13.8)*.04)
						widths.append(.007+.011*absf(sin(i+j*3.6+k*2.97)))
				curve(seam,widths,Color("ff6931"),4)
			else:
				curve(ridge,[.01,.032,.024,.036,.027,.001],wood.darkened(.24),5)
	# Die Gabel über dem Halsband bleibt auch unter der Blütenkrone frei.
	var hook := Vector3(1.23,2.38,-.16)
	curve([knee,Vector3(.36,2.13,-.11),hook,Vector3(1.62,2.6,-.19),Vector3(1.8,2.94,-.09)],
		[.257,.205,.135,.071,.016], wood.lightened(.067), n)
	curve([hook,hook+Vector3(.16,.42,.12),hook+Vector3(.04,.64,.06)], [.105,.065,.016], wood, 6)
	if not far: _tribute(hook)
	for i in 7:
		var dir := Vector3.LEFT.rotated(Vector3.UP, i*2.398)
		var span := (2.12 if mood==0 else 1.87) - i*.15
		var climb := 2.67 + i*(.16 if mood==0 else .27) + .15*cos(i*4.3)
		var crotch: Vector3 = stem[3+mini(i/2,2)]
		var elbow := dir*span*.57+Vector3.UP*(climb-.59)
		var tip := dir*span+Vector3.UP*climb
		var side := dir.cross(Vector3.UP)
		var fork := tip + side*.38 + Vector3.UP*.48
		curve([crotch,elbow,tip,fork], [.211-.015*i,.123,.07,.009], wood.lightened(.026*(i%4)), n)
		if not far:
			curve([elbow,elbow+Vector3.UP*.53-side*.21,tip-side*.48+Vector3.UP*.58], [.104,.064,.005], wood, 6)
			if charred:
				curve([tip,tip+dir*.42,tip+dir*.56+Vector3.UP*.28],[.067,.046,.006], wood, 5)
		if not charred:
			_crown(i,tip+Vector3.UP*.46,mood)
	if charred:
		var bud := Vector3(1.8,2.94,-.09)
		curve([bud,bud+Vector3(.09,.26,.02)],[.034,.014],Color("73b357"),5)
		leaf(bud,Vector3(.42,.14,.12),Vector3(.01,.097,.097),Color("8dda62"))
		leaf(bud,Vector3(-.12,.29,-.29),Vector3(.094,.074,.0),Color("83ca55"))
		bead(bud+Vector3(.1,.294,.02),Vector3(.108,.177,.108),Color("ffbb47"),-.44,8)
	_uv.resize(_p.size())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _p
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh


func _tribute(hook: Vector3) -> void:
	var p := hook + Vector3(-.12,-.33,0)
	hoop(p,Vector2(.205,.456),.061,Color("278eb4"),-.13)
	hoop(p,Vector2(.167,.425),.014,BRASS,-.13)
	if near:
		for j in 17:
			var a := j*TAU/17.
			bead(p+Vector3(cos(a)*.207,.456*sin(a),-.061*sin(a)),Vector3(.028,.03,.075),BRASS,a,6)
	hoop(p,Vector2(.241,.487),.019,BRASS,-.13)
	var tag := p-Vector3.UP*.607+Vector3.BACK*.06
	bead(tag,Vector3(.135,.164,.063),BRASS,.2,10)
	for side in [-1,1]:
		var place := Vector3(-.03,1.01,side*.371)
		bead(place,Vector3(.296,.35,.052),wood.darkened(.31),-.095,18)
		if near:
			hoop(place+Vector3.BACK*side*.021,Vector2(.274,.325),.017,wood.lightened(.19))
		var tint := Color("ff9349") if charred else Color("ffca79")
		var pad := place+Vector3(-.003,-.069,side*.051)
		bead(pad,Vector3(.144,.108,.036),tint,-.11,14)
		for j in 4:
			var u := j-1.5
			bead(pad+Vector3(.115*u,.211-.04*u*u,.0),Vector3(.048,.069,.033),tint,-.27*u,12)
		bead(tag+Vector3(.0,.0,side*.057),Vector3(.096,.126,.041),Color("34dfcc"),.2,8)


## Gefächerte Laubkarten aus demselben Atlas wie der Wald. Die Blüten
## sitzen an den lichten Rändern, unter dem Dach bleiben dunkle Zweige.
func _crown(i: int, p: Vector3, mood: int) -> void:
	var blossom := mood > 0
	var count := (104 if near else 41 if not far else 12)
	var size := Vector3(1.11,.84,1.08) if blossom else Vector3(1.31,.71,1.23)
	size *= 1.-.034*i
	for j in count:
		var az := j*2.39996 + i*1.684
		var y := 2.*(j+.5)/count-1.
		var dir := Vector3(cos(az)*sqrt(1.-y*y), y, sin(az)*sqrt(1.-y*y))
		var flank := Vector3(-sin(az),0,cos(az))
		var depth := .811+.175*sin(j*6.96+i)
		var center := p+dir*size*depth
		var bloom := blossom and ((j+i)%3!=0 or y>.42) and depth>.715
		var tint := Color("ffac99").lerp(Color("fffbd3"),.51+.43*y) if bloom else Color("598443").lerp(Color("e5c656"),.49+.43*y)
		if blossom and not bloom: tint = Color("694f36").lerp(Color("c3ab58"),.56+.4*y)
		var lean := dir.lerp(Vector3.UP,.46).normalized()
		var reach := (.467 if near else .623 if not far else .923)*(.98+.23*sin(j*3.746))
		var face := dir.rotated(flank,.71*sin(i+3.173*j))
		var across := flank.rotated(face,2.77*j)
		_card(center,across*reach,face.cross(across)*reach,lean,tint,bloom)
	if not blossom and not far:
		for j in (7 if near else 3):
			var dir := Vector3.RIGHT.rotated(Vector3.UP,(i+j)*2.399)
			var q := p+dir*size*.85
			for k in 4:
				var at := q+Vector3.UP*(-.11-k*.235)+dir*.108*sin(k*1.4+j)
				_card(at,dir.cross(Vector3.UP)*(.29-.03*k),Vector3.UP*.326+dir*.116,dir,Color("d4b649"),false)


func _card(p: Vector3, x: Vector3, y: Vector3, n: Vector3, tint: Color, blossom: bool) -> void:
	var first := _p.size()
	_uv.resize(first)
	for v in [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
		_p.append(p+x*v.x+y*v.y)
		_n.append((n+Vector3.UP*.39+.57*(x*v.x+y*v.y)).normalized())
		_colors.append(tint.srgb_to_linear())
		_uv.append(Vector2(.375,.75 if blossom else .25)+Vector2(.119,-.237)*v)
	for j in [0,1,2,2,3,0]: _idx.append(first+j)
