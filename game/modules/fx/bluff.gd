extends Node3D
## Felsvorsprünge an Steilhängen und einzelne bewachsene Äste am Waldrand.
## Keine Kollision. Nur ein gemeinsames Netz für alle sichtbaren Ranken.
var _terrain: OmgModule
var _branches: MultiMeshInstance3D
var _last := .0
var ledges: Array[Vector3] = []
const LIMIT := 8

func _ready() -> void:
	name = "Bluff"
	_terrain = Omg.mod("terrain")
	var town := Omg.mod("settlement")
	if not town or town.towns.is_empty(): return
	var home: Vector3 = town.towns[0].center
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := OmgRng.new(68145)
	for i in 960:
		var at := home+Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)*(62.+sqrt(float(i))*11.9)
		if not _terrain.inside(at.x,at.z): continue
		var n: Vector3 = _terrain.normal(at.x,at.z)
		if n.y>.59: continue
		at = _terrain.on(at.x,at.z)
		if at.y<8. or _terrain.is_wet(at.x,at.z): continue
		if _terrain.ground_at("splat",at.x,at.z).g>.08: continue
		if ledges.any(func(p: Vector3): return p.distance_squared_to(at)<196.): continue
		n.y = 0.
		n = n.normalized()
		if _terrain.height(at.x+n.x*3.,at.z+n.z*3.)>at.y-2.6: continue
		ledges.append(at)
		var side := n.cross(Vector3.UP)
		for j in 4:
			var width := rng.between(2.1,4.9)
			var start := at+side*(j-1.5)*2.34-n*rng.between(.67,1.54)+Vector3.UP*rng.between(-1.3,1.)
			var depth := rng.between(2.3,4.7)
			var slab := Transform3D(Basis(-side,Vector3.UP,n).rotated(side,rng.between(-.24,.23)).rotated(Vector3.UP,rng.between(-.31,.31)),start)
			_shelf(st,rng,slab,width,depth)
		if ledges.size()>=26: break
	if ledges.is_empty(): return
	st.index()
	st.generate_tangents()
	var mesh := st.commit()
	var wall := MeshInstance3D.new()
	wall.mesh = mesh
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall.material_override = OmgMaterials.named("rock")
	add_child(wall)


func _shelf(st: SurfaceTool, rng: OmgRng, slab: Transform3D, width: float, depth: float) -> void:
	var rim := PackedVector3Array()
	var sides := 7+rng.below(3)
	var height := rng.between(.75,1.57)
	for i in sides:
		var a := (i+rng.between(-.22,.22))*TAU/sides
		rim.append(Vector3(sin(a)*width,rng.between(-.33,.33),cos(a)*depth)*rng.between(.81,1.13))
	var last := PackedVector3Array()
	var ink := Color(.79,.76,.72)*rng.between(.77,1.04)
	# Eis und Regen haben die weichere Schicht unter dem Sims ausgewaschen.
	for layer in [Vector3(.0,-2.62,-1.47),Vector3(.32,-2.36,-.94),Vector3(.79,-1.13,-.39),Vector3(.85,-.56,-.27),Vector3(1.,-.37,.0),Vector3(.96,.51,.0),Vector3(.81,.87,-.09),Vector3(.0,1.01,-.21)]:
		var ring := PackedVector3Array()
		for p in rim:
			var d: Vector3 = p*layer.x
			ring.append(slab*(d+Vector3(.0,height*layer.y,layer.z)))
		if not last.is_empty():
			for j in sides:
				var k := (j+1)%sides
				if last[j]!=last[k]: _facet(st,last[j],ring[j],last[k],ink)
				if layer.x>0.: _facet(st,last[k],ring[j],ring[k],ink)
		last = ring


func _facet(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var along := Vector3.RIGHT if absf(normal.y)>.8 else normal.cross(Vector3.UP).normalized()
	var across := normal.cross(along)
	for p: Vector3 in [a,b,c]:
		st.set_color(color)
		st.set_normal(normal)
		st.set_uv(Vector2(p.dot(along),p.dot(across))*.184)
		st.add_vertex(p)


func _make() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := Vector3.ZERO
	for i in 9:
		var tip := Vector3(.13*sin(i*1.72),.13*sin(i*.82),.25*(i+1))
		var w := .058-.0054*i
		OmgTrim._beam(st,p,tip,w,w,Color(.27,.12,.044))
		p = tip
		if i not in [3,5,8]: continue
		var root := tip
		for j in 7:
			var end := root+Vector3(.059*sin(j+i),-.159,.043)
			OmgTrim._beam(st,root,end,.009,.009,Color(.37,.32,.053))
			var sign_ := 1. if j%2==0 else -1.
			var mid := end+Vector3(.112*sign_,-.087,.041)
			var side := Vector3(sign_*.033,.011,.085)
			var point := mid+Vector3(.079*sign_,-.112,.013)
			for v in [end,mid+side,point,point,mid-side,end]:
				st.set_color(Color(.194,.493,.026) if j%3==0 else Color(.45,.616,.038))
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2.ZERO)
				st.add_vertex(v)
			root = end
	st.index()
	_branches = MultiMeshInstance3D.new()
	_branches.multimesh = MultiMesh.new()
	_branches.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_branches.multimesh.mesh = st.commit()
	_branches.multimesh.instance_count = LIMIT
	_branches.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/creeper.gdshader")
	_branches.material_override = mat
	add_child(_branches)

func _process(delta: float) -> void:
	_last -= delta
	if _last>.0: return
	_last = .29
	var camera := get_viewport().get_camera_3d()
	var flora := Omg.mod("flora")
	if not camera or not flora: return
	var eye := camera.global_position
	if eye.y-_terrain.height(eye.x,eye.z)>12. or Omg.config.get_value("access/reduced_motion"):
		if _branches: _branches.hide()
		return
	var count := 0
	for id in flora.around(eye,11.,"wood"):
		var h: float = flora.props(id).get("tall",0.)*flora.size[id]
		if h<3.6 or flora.burn[id]>.1: continue
		var pos: Vector3 = flora.pos[id]+Vector3.UP*h*.61
		if not _branches: _make()
		var t := Transform3D(Basis(Vector3.UP,float(id)*2.39996),pos)
		_branches.multimesh.set_instance_transform(count,t)
		count+=1
		if count>=LIMIT: break
	if _branches:
		_branches.multimesh.visible_instance_count = count
		_branches.visible = count>0
