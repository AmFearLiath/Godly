extends RefCounted
## Aufbau mit den echten Planern und Netzen. Keine Einträge im Dorf oder in der Physik.
func run(scene: Node) -> void:
	var build := Omg.mod("structures")
	var terrain := Omg.mod("terrain")
	var cam := Omg.mod("camera")
	Omg.mod("hud").shown = false
	Omg.mod("hand").enabled = false
	var guide := Omg.mod("advisors")
	guide.set_process(false)
	for actor in guide.figures.values(): actor.hide()
	var count := 0
	for file in ResourceLoader.list_directory("res://assets/models/build"):
		if not file.begins_with("timber_") or not file.ends_with(".glb"): continue
		var part := file.trim_prefix("timber_").get_basename()
		var base: AABB = build.box("timber_"+part)
		var curr: AABB = build.box("mist_"+part)
		assert(curr.position.distance_to(base.position)<.001 and curr.end.distance_to(base.end)<.001,part)
		count += 1
	print("Maßprobe ",count," Teile")
	assert(count==31)
	cam.set_process(false)
	var sky := Omg.mod("sky")
	sky.hour = 15.
	var town: Vector3 = terrain.place("village")
	var pos := town
	var best := INF
	for i in 240:
		var r := 62.+i*.24
		var point: Vector3 = terrain.on(town.x+sin(i*2.4)*r,town.z+cos(i*2.4)*r)
		if terrain.is_wet(point.x,point.z) or not build.near(point,24.).is_empty(): continue
		var slope := .0
		for x in [-10.,0.,12.]:
			for z in [-15.,-4.,7.]:
				var y: float = terrain.height(point.x+x,point.z+z)
				slope = maxf(slope,absf(y-point.y))
		if slope<best:
			best = slope
			pos = point
	print("Wiese ",pos," Höhenunterschied ",best)
	Omg.mod("discovery").reveal(pos,590.)
	var draw := OmgInstances.new(func(k: String) -> Mesh: return OmgTrim.mesh(k) if k.begins_with("trim_") else build.mesh(k))
	scene.add_child(draw)
	var crest := preload("res://modules/fx/eyrie.gd").new()
	scene.add_child(crest)
	var at_ := func(x: float,z: float) -> Vector3: return terrain.on(pos.x+x,pos.z+z)
	var bases := {}
	for item in [["hut",-6.,-1.,1.29],["temple",5.,-8.,-.37],["well",-.18,1.,.04],["bannerpole",-2.,-.3,.0]]:
		var origin: Vector3 = at_.call(item[1],item[2])
		var b := Transform3D(Basis(Vector3.UP,item[3]),origin)
		bases[item[0]]=b
		var plan: Array = build.plan(item[0],"mist",17)
		var k := 0
		for p in plan:
			var xf: Transform3D = b*Transform3D(Basis(Vector3.UP,deg_to_rad(p.y)),p.p)
			draw.add(p.k,xf,Color(0,0,.4,0))
			for trim in OmgTrim.of(p.k,p.p.y,false,true,1303+k):
				draw.add(trim[0],xf*trim[1],Color(0,0,.47,0))
			k += 1
		if item[0]!="hut": crest.crest(item[0],b)
	var center: Vector3 = at_.call(0.,6.)
	for i in 3:
		var actor := OmgCrowd.single(i,Color(.0,.13*i,.017+i*.291,0.),.69 if i==2 else 1.08)
		OmgCrowd.outfit_mist(actor)
		scene.add_child(actor)
		actor.position = at_.call([-1.31,1.38,.0][i],6.1)
		actor.rotation.y = [.356,-.378,.0][i]
	scene._close(cam,pos,Vector3(2.,6.,19.),2.46)
	await scene._photo("plaza",3.17)
	scene._close(cam,center,Vector3(0.,1.39,4.27),1.11)
	await scene._photo("wool")
	for k in ["hut","temple","well"]:
		var x: Transform3D = bases[k]
		var offset: Vector3 = {"hut":Vector3(-6,4,7),"temple":Vector3(1,7,18),"well":Vector3(1,3.8,6)}[k]
		scene._close(cam,x.origin,x.basis*offset,3.6 if k=="temple" else 2.)
		await scene._photo(k)
	sky.hour = 21.
	scene._close(cam,pos,Vector3(2.,6.,19.),2.46)
	await scene._photo("amber",1.23)
