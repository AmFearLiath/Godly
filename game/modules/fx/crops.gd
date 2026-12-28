extends RefCounted
## Ein gemeinsames MultiMesh pro Frucht und Entfernung. Nur der Reifegrad
## unterscheidet zwei Beete derselben Sorte, auch direkt nach einer Ernte.
const KINDS := ["wheat","cabbage","pumpkin"]
var _cache := {}
var _st: SurfaceTool


func bed(kind: String, far: bool, material: ShaderMaterial) -> MultiMesh:
	var code := maxi(0,KINDS.find(kind))
	var key := code*2+int(far)
	if _cache.has(key): return _cache[key]
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_material(material)
	_st.set_normal(Vector3.UP)
	if code==0: _wheat(far)
	else: _patch(code==2,far)
	_st.index()
	var bed_ := MultiMesh.new()
	bed_.transform_format = MultiMesh.TRANSFORM_3D
	bed_.use_custom_data = true
	bed_.mesh = _st.commit()
	_st = null
	var count: Vector2i = [Vector2i(41,52),Vector2i(19,16),Vector2i(13,11)][code]
	bed_.instance_count = count.x*count.y
	for i in count.x:
		for j in count.y:
			var r := fposmod((i*71+j*23)*.618034,1.)
			var u := (Vector2(i,j)+Vector2(.5,.5))/Vector2(count)-Vector2(.5,.5)
			var pos := Vector3(u.x*19.68+r*.114,.0,u.y*15.61+.083*cos(i*21+j*8))
			var idx := i*count.y+j
			bed_.set_instance_transform(idx,Transform3D(Basis(Vector3.UP,r*TAU),pos))
			bed_.set_instance_custom_data(idx,Color(r,float(code),u.x+.5,.0))
	_cache[key] = bed_
	return bed_


func _tri(a: Vector3,b: Vector3,c: Vector3,part: float,shade := 1.) -> void:
	var normal := (b-a).cross(c-a).normalized()
	var facing := (a+b+c)/3.-Vector3.UP*.32 if part>.9 else Vector3.UP
	if normal.dot(facing)<.0: normal = -normal
	_st.set_normal(normal)
	_st.set_color(Color(shade,part,.0))
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)


func _wheat(far: bool) -> void:
	var ear := Vector3(.076,1.,.0)
	var w := Vector3.BACK*(.042 if far else .021)
	_tri(-w,w,ear,.0)
	for i in (1 if far else 2):
		var side := w*1.72
		var bottom := ear-Vector3.UP*.204
		var tip := ear+Vector3.UP*.124
		_tri(bottom,ear-side,ear+side,1.)
		_tri(tip,ear+side,ear-side,1.)
		if not far:
			_tri(w*2.35,-w*2.35,Vector3.UP*(.62+.19*i)+w.cross(Vector3.UP)*11.,.0,.81)
		w = w.rotated(Vector3.UP,PI*.5)


func _patch(pumpkin: bool,far: bool) -> void:
	# Gedrehte Blattrosette mit Mittelrippe. Der Kürbis hat längere Ranken.
	var radius := .81 if pumpkin else .54
	var leaves := 5 if far else 9
	for i in leaves:
		var d := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/leaves)
		var a := d*radius
		var side := d.cross(Vector3.UP)*.186
		var mid := a*.59+Vector3.UP*(.088 if pumpkin else .132)
		var tip := a*(.78+.22*cos(i*4.))+Vector3.UP*(.127 if pumpkin else .346)+Vector3.UP*.109*sin(i*3.51)
		var left := mid-side+Vector3.UP*.069*cos(i*5.13)
		var right := mid+side-Vector3.UP*.05*sin(i*1.94)
		if far:
			_tri(Vector3.ZERO,tip-side,tip+side,.0,.87)
		else:
			var rib := mid+Vector3.UP*.064
			_tri(Vector3.ZERO,left,rib,.0,.66)
			_tri(Vector3.ZERO,rib,right,.0,.81)
			_tri(rib,left,tip,.0,.89)
			_tri(rib,tip,right,.0)
			if pumpkin:
				var end := Vector3(tip.x,.047,tip.z)+d*.18+side*.52
				_tri(mid,tip+d*.028,end,.0,.61)
				_tri(mid+side*.08,mid,end,.0,.54)
	# Die Rippen des Kürbis und die inneren Blätter am Kohl fangen Licht.
	var segments := 6 if far else (16 if pumpkin else 11)
	var rows := 2 if far else 4
	var width := .43 if pumpkin else .339
	for i in segments:
		var line := PackedVector3Array()
		for j in rows+1:
			var h := PI*j/rows
			for k: int in [i,i+1]:
				var angle := TAU*k/segments
				var crease := .86 if pumpkin and k%2==0 and not far else 1.
				var side := Vector3(cos(angle),.0,sin(angle))*width*crease
				line.append(side*sin(h)+Vector3.UP*(.289-.284*cos(h)))
			if j==0: continue
			var idx := j*2
			var light := (.79+.18*float(i%2))*(.62+.38*j/rows)
			if j>1: _tri(line[idx-2],line[idx-1],line[idx],1.,light)
			if j<rows: _tri(line[idx],line[idx-1],line[idx+1],1.,light)
	if pumpkin and not far:
		for i in 4:
			var d := Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)
			var p := Vector3.UP*.533
			_tri(p+d*.055,p+d.cross(Vector3.UP)*.055,p+Vector3(.052,.15,.0),.5,.71)
