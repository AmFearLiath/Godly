extends Node3D
## Kleine Welt am Himmel. Nur am ausgewählten Kapitel, in der 3D-Welt der Sternenkarte.
const W:=4.2
const GROVES:=["407738","2a8368","92cbd5","56272a","16463e","7bb99a"]


func plant(island: Node3D,chapter: int,id: String,closed: bool,hue: Color) -> void:
	island.add_child(self)
	var ring:=MeshInstance3D.new()
	var disc:=PlaneMesh.new()
	disc.size=Vector2.ONE*5.53
	ring.mesh=disc
	ring.position.y=-.59
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var line:=ShaderMaterial.new()
	line.shader=preload("res://modules/hud/orbit.gdshader")
	line.set_shader_parameter("tint",Color("a084d0") if closed else hue)
	line.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
	ring.material_override=line
	add_child(ring)
	if closed: return
	var shape: Image=load("res://modules/campaign/islands/%s_form.res"%id)
	var size:=shape.get_size()
	var trees: Array[Transform3D]=[]
	var spot:=Vector3.INF
	var best:=INF
	for i in 632:
		var theta:=i*2.39996323
		var point:=Vector2(cos(theta),sin(theta))*.491*sqrt(float(i)/632.)+Vector2.ONE*.5
		var uv:=Vector2i(point*Vector2(size))
		var sample:=shape.get_pixelv(uv)
		if sample.g<.026 or sample.r<.003: continue
		var p:=Vector3(point.x-.5,sample.r*1.75,point.y-.5)*W
		var score:=absf(p.y-.17)+absf(p.x-.15)*.086+absf(p.z-.68)*.136
		if score<best:
			best=score
			spot=p
		if p.y>.034 and p.y<.53 and i%3!=1:
			var unit:=.034+.058*absf(sin(i*8.21))
			trees.append(Transform3D(Basis(Vector3.UP,theta).scaled(Vector3.ONE*unit),p-Vector3.UP*.021))
	if not trees.is_empty():
		var forest:=MultiMeshInstance3D.new()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=OmgMaterials.meshes("res://assets/models/hall/pine.glb").values()[0]
		mm.instance_count=trees.size()
		for i in trees.size(): mm.set_instance_transform(i,trees[i])
		forest.multimesh=mm
		var leaf:=StandardMaterial3D.new()
		leaf.albedo_color=Color(GROVES[chapter])
		leaf.roughness=.91
		forest.material_override=leaf
		add_child(forest)
	if not spot.is_finite(): return
	var build:=Omg.mod("structures")
	if chapter==5 and build:
		var throne:=MeshInstance3D.new()
		throne.mesh=build.mesh("decor_godsthrone")
		throne.scale=Vector3.ONE*.064
		throne.position=spot-Vector3.UP*.032
		add_child(throne)
	else:
		var name_:="mist_village" if chapter in [2,4] else "valley"
		var cottage: Mesh=OmgMaterials.meshes("res://assets/models/hall/%s.glb"%name_).values()[0]
		for i in 4:
			var m:=MeshInstance3D.new()
			m.mesh=cottage
			m.rotation.y=-.34+i*.52
			m.scale=Vector3.ONE*(.18 if i==0 else .109)
			var p:=spot if i==0 else spot+Vector3(.228*sin(i*1.93),0,.227*cos(i*1.93))
			var uv:=Vector2i((Vector2(p.x,p.z)/W+Vector2.ONE*.5)*Vector2(size))
			if not Rect2i(Vector2i.ZERO,size).has_point(uv):
				m.free()
				continue
			var sample:=shape.get_pixelv(uv)
			if sample.g<.027:
				m.free()
				continue
			p.y=sample.r*1.75*W-.027
			m.position=p
			for surface in cottage.get_surface_count():
				var mat:=StandardMaterial3D.new()
				var key:=cottage.surface_get_material(surface).resource_name
				mat.albedo_color=Color("f7dfb4") if key=="marble" else Color("226490" if chapter in [2,4] else "bb4429")
				if key=="glowing":
					mat.emission_enabled=true
					mat.emission=Color("ffb237")
				m.set_surface_override_material(surface,mat)
			add_child(m)
