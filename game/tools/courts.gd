extends RefCounted
## Dieselben Netze und Transformationen wie im Tragwerk, ohne Aufträge oder Speicherzugriffe.
const LANDS := {"den":12.,"training":16.,"feeder":10.,"playground":17.,"arena":17.}
var stages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/works/stages.json"))
var build := Omg.mod("structures")

func _check() -> void:
	var checked := {}
	for name in stages:
		var w: float = LANDS.get(name,12.)
		var d: float = 12. if name=="training" else 8. if name=="feeder" else w
		var radius := 6. if name=="arena" else 3.2
		for group in stages[name].values():
			assert(group.size()>=4 and group.size()<=9)
			for e in group:
				var k := "decor_"+str(e[0])
				var a: AABB = build.box(k)
				assert(a.size.x<=6. and a.size.z<=6. and absf(a.position.y)<.001 and Vector2(a.get_center().x,a.get_center().z).length()<.001,k)
				for tail in ["","_light","_dark"]:
					assert(build.mesh(k+tail)!=null,k+tail)
					var bounds: AABB = build.box(k+tail)
					assert(bounds.position.distance_to(a.position)<.001 and bounds.end.distance_to(a.end)<.001,k+tail)
					checked[k+tail]=true
				var xf:=_local(e)
				var world_box: AABB = xf*a
				assert(world_box.position.x>=-w*.5-.001 and world_box.end.x<=w*.5+.001 and world_box.position.z>=-d*.5-.001 and world_box.end.z<=d*.5+.001,k)
				# Begehbare Einlagen sind höchstens neun Zentimeter dick.
				if a.size.y<.1: continue
				var p: Vector3 = xf.inverse()*Vector3.ZERO
				var close := Vector2(maxf(0.,absf(p.x)-a.size.x*.5),maxf(0.,absf(p.z)-a.size.z*.5))
				assert(close.length()>=radius-.001,k)
				if world_box.end.z>.0 and world_box.position.z>0.: assert(world_box.position.x>=1.999 or world_box.end.x<=-1.999,k)
	print("Maßprobe bestanden für ",checked.size()," Bauteile")

func _local(e: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,deg_to_rad(e[4])),Vector3(e[1],e[2],e[3]))

func _house(scene: Node,key: String,level: int,tail: String,pos: Vector3) -> Node3D:
	var draw := OmgInstances.new(func(k: String) -> Mesh: return build.mesh(k))
	scene.add_child(draw)
	for n in level:
		for e in stages[key][str(n+1)]:
			draw.add("decor_"+str(e[0])+tail,Transform3D(Basis.IDENTITY,pos)*_local(e),Color(.0,.0,.43,.0))
	return draw

func run(scene: Node,cam: OmgModule,ground: OmgModule,town: Vector3) -> void:
	_check()
	if Omg.args.has("cost"):
		await _measure(scene,cam,ground,town)
		return
	Omg.mod("hud").shown=false
	Omg.mod("hand").enabled=false
	var guide := Omg.mod("advisors")
	guide.set_process(false)
	for actor in guide.figures.values(): actor.hide()
	Omg.speed=0.
	Omg.mod("sky").hour=14.5
	cam.set_process(false)
	var pos:=town
	var best:=INF
	for i in 560:
		var pt: Vector3 = ground.on(town.x+sin(2.4*i)*(39+i%76),town.z+cos(2.4*i)*(39+i%76))
		if ground.is_wet(pt.x,pt.z) or not build.near(pt,17.).is_empty(): continue
		var slope:=.0
		for x in [-9.,0.,9.]:
			for z in [-9.,0.,9.]: slope=maxf(slope,absf(ground.height(pt.x+x,pt.z+z)-pt.y))
		if slope<best:
			best=slope
			pos=pt
	Omg.mod("discovery").reveal(pos,590.)
	pos.y+=best+.12
	var pad:=MeshInstance3D.new()
	var platform:=CylinderMesh.new()
	platform.height=1.36
	platform.top_radius=13.
	platform.bottom_radius=13.7
	platform.material=OmgMaterials.named("moss")
	pad.mesh=platform
	scene.add_child(pad)
	pad.position=pos-Vector3.UP*.68
	for key in stages:
		if Omg.args.has("house") and Omg.args.house!=key: continue
		var size: float = LANDS.get(key,12.)
		var mul: float = maxf(.9,size/12.)
		scene._close(cam,pos,Vector3(3.9,11.8,14.4)*mul,1.3)
		for index in 5:
			var draw:=_house(scene,key,mini(3,index+1),["","","","_light","_dark"][index],pos)
			await scene._photo(key+str(index+1),1.2 if index==0 else .32)
			draw.queue_free()
			await scene.get_tree().process_frame
	pad.queue_free()

func _measure(scene: Node,cam: OmgModule,ground: OmgModule,town: Vector3) -> void:
	Omg.config.set_value("graphics/quality",2)
	Omg.config.set_value("graphics/grass",2)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	cam.jump(town,85.,.4)
	await scene.get_tree().create_timer(1.).timeout
	Omg.speed=0.
	var lots:=Node3D.new()
	scene.add_child(lots)
	var j:=0
	var forward: Vector3 = -cam.node.global_basis.z
	for k in stages:
		var p := town+Vector3((j%4-1.5)*18.,0,(j/4-.5)*19.)-Vector3(forward.x,0,forward.z)*6.
		var at: Vector3 = ground.on(p.x,p.z)
		_house(lots,k,3,"",at+Vector3.UP)
		j+=1
	var rid:=scene.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var costs: Array[float]=[]
	var values: Array[float]=[]
	for i in 16:
		lots.visible=i%4 in [0,3]
		for f in 20: await scene.get_tree().process_frame
		var block:=PackedFloat32Array()
		for f in 58:
			await scene.get_tree().process_frame
			block.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		block.sort()
		values.append(block[29])
		if i%2==1: costs.append((values[i]-values[i-1])*(1. if lots.visible else -1.))
		if i==0: await scene._photo("lots",.1)
	costs.sort()
	print("8 Höfe 85m GPU ",values," Differenz ",(costs[3]+costs[4])*.5)
	lots.queue_free()
