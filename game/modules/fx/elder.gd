extends Node3D
## Zwei gemeinsame Netze pro Art. Die Strähnen wachsen aus Brauen und Unterkiefer.
static var _meshes: Dictionary = {}
var _brows := MeshInstance3D.new()
var _beard := MeshInstance3D.new()
var _ape := false


func fit(ape: bool) -> void:
	_ape = ape
	if not _meshes.has(ape):
		_meshes[ape] = [_locks(ape,true),_locks(ape,false)]
	for i in 2:
		var n := _brows if i == 0 else _beard
		n.mesh = _meshes[ape][i]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


func follow(v: OmgBody, age: float, swing: float) -> void:
	var sk := v.skeleton
	var face := sk.get_bone_global_pose(v.bone.head)
	var jaw := sk.get_bone_global_pose(v.bone.jaw)
	var grow := smoothstep(.015,.98,age)
	_brows.transform = face.translated_local(Vector3(0,.153,-.365) if _ape else Vector3(0,.249,-.452))
	_brows.scale *= Vector3(1.,.32+.68*grow,.47+.53*grow)
	_beard.transform = jaw.translated_local(Vector3(0,-.073,-.217) if _ape else Vector3(0,-.142,-.464))
	_beard.rotate_object_local(Vector3.RIGHT, swing*.25)
	_beard.scale *= Vector3(.66+.34*grow,.07+1.01*grow,.5+.5*grow)


static func _locks(ape: bool, brow: bool) -> ArrayMesh:
	var brush := SurfaceTool.new()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 34 if brow else 62
	for j in count:
		var side := 1. if j%2==0 else -1.
		var t := float(j/2)/float(count/2)
		var seed_ := sin(j*26.57)
		var start: Vector3
		var curl: Vector3
		var tip: Vector3
		if brow:
			start = Vector3((.08+.156*t if ape else .097+.221*t)*side, .044*sin(t*PI), .087*t*t-.014*seed_)
			curl = start+Vector3(.073*side,.049-.083*t,-.115+.014*seed_)
			tip = start+Vector3(.124*side,.051-.188*t-.043*seed_,-.093-.023*seed_)
		else:
			start = Vector3((.127 if ape else .154)*t*side, .042, .036*t-.043*seed_)
			curl = start+Vector3(.058*side,-.239+.107*t,-.138+.089*seed_)
			tip = start+Vector3((.046+.089*seed_)*side,-(.526-.218*t+.095*seed_)*(.88 if ape else 1.),-.028+.157*seed_)
		var base := Color("c4c6bc").darkened(.101*(j%5))
		var edge := Color("e2d9c6").darkened(.076*(j%5))
		var width := Vector3(.24*side,1,0)*.032 if brow else Vector3(.016,.0,.013*side)
		for p in 4:
			var a := p*.25
			var b := a+.25
			var aa := start.bezier_interpolate(curl,curl,tip,a)
			var bb := start.bezier_interpolate(curl,curl,tip,b)
			var u := width*(1.-a*.9-a*a*.1)
			var w := width*(1.-b*.9-b*b*.1)
			for vertex: Vector3 in [aa-u,aa+u,bb-w,aa+u,bb+w,bb-w]:
				brush.set_color(base.lerp(edge,clampf(b*.86+.11*seed_,0.,1.)).srgb_to_linear())
				brush.set_normal(Vector3((.46+.34*seed_)*side,.11+.37*seed_,-.82).normalized())
				brush.add_vertex(vertex)
	var material := StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.roughness = .9
	material.emission_enabled = true
	material.emission = Color("514736")
	material.emission_energy_multiplier = .48
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	brush.set_material(material)
	return brush.commit()
