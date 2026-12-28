extends Node
## Gleicher Kamerapfad für Vergleichsaufnahmen, nur mit Testdaten ausführen.
func _ready() -> void:
	if OS.get_environment("OMG_DATA").is_empty():
		get_tree().quit(2)
		return
	var menu := Omg.mod("shell")
	Omg.args.menu = "1"
	await menu.open()
	if Omg.args.has("skybook"):
		await _skybook(menu)
		await menu.quit()
		return
	await menu.play({"guide":false, "seed":7})
	var sky := Omg.mod("sky")
	var cam := Omg.mod("camera")
	var ground := Omg.mod("terrain")
	var hud := Omg.mod("hud")
	var magic := Omg.mod("miracles")
	sky.frozen = true
	await get_tree().create_timer(3.5).timeout
	var town: Vector3 = ground.place("village")
	if Omg.args.has("family11"):
		await preload("res://tools/kin_review.gd").new().run(self,town)
		await menu.quit()
		return
	if Omg.args.has("frieze"):
		await _gallery()
		await menu.quit()
		return
	if Omg.args.has("annals"):
		var book:=Omg.mod("book")
		for kind in ["rescue_cold","wedding","wonder","built","champion","saga","fest"]:
			Omg.tools.run("chronicle "+kind)
		print("Jahrestag ",is_instance_valid(Omg.mod("fx")._feasts.get(0)))
		var annals:=Omg.mod("chronicle")
		for kind in annals.rules:
			var ink: Texture2D=load("res://assets/ui/chronicle/%s.png"%kind)
			assert(ink and ink.get_size()==Vector2(560,220))
		print("Tusche ",annals.rules.size())
		book.open("chronicle")
		await _photo("annals",2.4)
		await _measure_station(book.page)
		for pair in [["hatched",1],["wrath",-1]]:
			Omg.tools.run("alignment %d"%pair[1])
			Omg.tools.run("chronicle "+pair[0])
			book._hall.page._pick=annals.list.back().n
			book._hall.page._refresh(true)
			await _photo(pair[0],2.35)
		assert(book._hall.gallery._carvings.size()==8)
		if Omg.args.has("allstations"):
			Omg.tools.run("alignment 0")
			for page in book.pages():
				if page=="chronicle": continue
				book.open(page)
				await get_tree().create_timer(1.25).timeout
				await _measure_station(page)
		book.close()
		await menu.quit()
		return
	if Omg.args.has("legibility"):
		await _legibility()
		await menu.quit()
		return
	if Omg.args.has("expansion"):
		await _expanded(cam,town)
		await menu.quit()
		return
	if Omg.args.has("courts"):
		await preload("res://tools/courts.gd").new().run(self,cam,ground,town)
		await menu.quit()
		return
	if Omg.args.has("family"):
		await _family9(ground,cam,town)
		await menu.quit()
		return
	if Omg.args.has("ranks"):
		Omg.speed=.0
		var ascent:=Omg.mod("ascent")
		Omg.world.awaken=true
		hud.open_air(true)
		await _photo("asleep",1.3)
		Omg.tools.run("rank 2")
		await _photo("waking",.32)
		await _photo("rank",1.5)
		hud.open_air(false)
		hud.triumph.hush()
		ascent.open()
		await _photo("path",1.42)
		ascent.close()
		await menu.quit()
		return
	if Omg.args.has("faces"):
		await _faces9(ground,cam,town)
		await menu.quit()
		return
	if Omg.args.has("verge"):
		await _trail9(ground,cam,town)
		await menu.quit()
		return
	if Omg.args.has("court"):
		await _court9(town)
		await menu.quit()
		return
	if Omg.args.has("meter"):
		await _meter9(sky,cam,town)
		await menu.quit()
		return
	if Omg.args.has("banks"):
		await _weather9(sky,cam,town)
		await menu.quit()
		return
	if Omg.args.has("lanterns"):
		hud.shown = false
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		cam.set_process(false)
		Omg.mod("discovery").reveal(town,630.)
		_close(cam,town,Vector3(10.,12.,19.),1.)
		sky.hour = 20.86
		await _photo("evening",2.32)
		sky.hour = 2.
		await _photo("sleep",1.17)
		var citizen := OmgCrowd.single(0,Color(1.,.08,.113,0.),1.)
		add_child(citizen)
		citizen.position = ground.on(town.x,town.z+5.25)
		citizen.rotation.y = -.681
		var ids: PackedByteArray = citizen.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
		print("Lampe ",ids.count(32)," Uhr ",sky.hour," Nacht ",sky.night)
		_close(cam,citizen.position,Vector3(1.16,1.4,3.54),1.)
		await _photo("lantern",1.23)
		if not ground.info.river.is_empty():
			var p = ground.info.river[ground.info.river.size()/2]
			var brook := Vector3(p[0],p[2],p[1])
			var dots: MultiMeshInstance3D = Omg.mod("fx")._root.find_child("Uferlichter",false,false)
			if dots and dots.multimesh:
				print("Ufer ",dots.visible," ",dots.multimesh.instance_count)
				brook=dots.multimesh.get_instance_transform(dots.multimesh.instance_count/2).origin
			Omg.mod("discovery").reveal(brook,180.)
			_close(cam,brook,Vector3(0,1.6,6),.21)
			await _photo("brook",2.)
		print(Omg.tools.run("season 3"))
		sky.hour=23.
		_close(cam,town,Vector3(-2,14.,8.),19.)
		await _photo("aurora",2.2)
		await menu.quit()
		return
	if Omg.args.has("tide"):
		hud.shown = false
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		var port := Omg.mod("settlement")
		var t: Dictionary = port.towns[0]
		var id := 0
		for r in range(40,420,6):
			for k in 24:
				var at: Vector3 = ground.on(t.center.x+cos(k*TAU/24.)*r,t.center.z+sin(k*TAU/24.)*r)
				if at.y<1. or at.y>4.: continue
				for i in 8:
					if Omg.mod("works").at_shore(at,i*TAU/8.):
						id = port._raise(at,i*TAU/8.,"harbour","wood",t.id)
						break
				if id: break
			if id: break
		assert(id)
		var b: Object = Omg.mod("structures").list[id]
		Omg.mod("discovery").reveal(b.at.origin,260.)
		cam.set_process(false)
		sky.hour = 6.
		var at: Vector3 = b.at*Vector3(0,0,13.)
		_close(cam,at,b.at.basis*Vector3(-8.,7.,12.),.51)
		await _photo("dock",3.3)
		var boat := get_tree().get_first_node_in_group("skiffs")
		if not boat:
			push_error("Kein Boot am neuen Hafen")
			await menu.quit()
			return
		print("Fahrt ",boat._base," Tiefe ",boat._dist)
		sky.hour = 10.
		await get_tree().process_frame
		await get_tree().process_frame
		_close(cam,boat._boat.global_position,b.at.basis*Vector3(5.,3.,7.),1.)
		await _photo("boat",1.3)
		sky.set_weather("storm",true)
		boat._time=fposmod(1.09-id*3.91,36.)
		_close(cam,boat._boat.global_position,b.at.basis*Vector3(8.,6.,15.),1.4)
		await _photo("gale",.866)
		sky.set_weather("clear",true)
		sky.hour = 19.8
		_close(cam,at,b.at.basis*Vector3(-9.,4.,10.),.31)
		await _photo("harbour",1.51)
		sky.hour = 13.
		print(Omg.tools.run("season 3"))
		_close(cam,at,b.at.basis*Vector3(4.,10.,11.),.21)
		await _photo("holes",1.39)
		await menu.quit()
		return
	if Omg.args.has("fair"):
		var build := Omg.mod("structures")
		var here: Object
		for b: Object in build.list.values():
			if b.kind=="plaza" and (not here or b.at.origin.distance_to(town)<here.at.origin.distance_to(town)): here=b
		if not here:
			var id: int = Omg.mod("settlement")._raise(town,0.,"plaza","stone",0)
			here = build.list[id]
		print("Markt ",here.at.origin)
		var center: Vector3 = here.at.origin
		Omg.mod("discovery").reveal(center,393.)
		hud.shown = false
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		cam.set_process(false)
		sky.hour = 14.
		_close(cam,center,Vector3(4.,15.,20.),.45)
		await _photo("market",3.3)
		_close(cam,center,Vector3(4.,3.8,7.6),1.25)
		await _photo("overflow",.62)
		_close(cam,center,Vector3(18.,26.,32.).normalized()*45.,.0)
		for tone in [1.,-1.]:
			Omg.mod("alignment").set_look(tone,true)
			await _photo("kind" if tone>0 else "evil",1.33)
		sky.season = 3.
		_close(cam,center,Vector3(-4.,11.,17.),.65)
		await _photo("winter",1.11)
		sky.season = 1.
		Omg.mod("alignment").set_look(.0,true)
		var base := MeshInstance3D.new()
		add_child(base)
		base.mesh = build.mesh("decor_manger")
		print("Krippe ",base.mesh.get_aabb())
		base.position = center+Vector3(0,.1,5.87)
		_close(cam,base.position,Vector3(2.42,2.1,3.54),.59)
		var filling := MeshInstance3D.new()
		base.add_child(filling)
		for k in ["empty","fruit","honey","meat"]:
			if k!="empty": filling.mesh = build.mesh("decor_manger_"+k)
			await _photo(k,.64)
		await menu.quit()
		return
	if Omg.args.has("mist"):
		await preload("res://tools/mist_review.gd").new().run(self)
		await menu.quit()
		return
	if Omg.args.has("rival8"):
		sky.hour = 12.1
		Omg.mod("hand").enabled = false
		cam.set_process(false)
		var faith := Omg.mod("faith")
		var house := Omg.mod("structures")
		var people := Omg.mod("settlement")
		var veil := Omg.mod("discovery")
		var fx := Omg.mod("fx")
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		Omg.speed = .0
		veil.reveal(town,1270.)
		for k in ["hello.2","hit.3","raid_lost.1","beaten.1"]:
			faith.spoke.emit("faith.say."+k)
			await _photo(k.get_slice(".",0),.82)
		hud.shown = false
		for t in people.towns:
			if t.god!=1 or not t.temple: continue
			var temple: Object = house.list[t.temple]
			_close(cam,temple.at.origin,temple.at.basis*Vector3(4.,8.,19.),3.)
			await _photo("temple")
			for b: Object in house.list.values():
				if b.kind!="bannerpole" or b.town!=t.id: continue
				_close(cam,b.at.origin,b.at.basis*Vector3(1.,4.5,6.),3.42)
				await _photo("enemy")
				Omg.events.send("converted",{"town":t.id,"god":0,"from":1})
				await _photo("turn",.68)
				await _photo("friend",1.)
				break
			break
		var point := town+Vector3.UP*18.
		faith.foe.pos = point
		faith.wake()
		_close(cam,point,Vector3(7.,9.,23.),-1.)
		await _photo("wait",.9)
		Omg.events.send("rival_hit",{"pos":point})
		await _photo("hurt",.39)
		Omg.events.send("rival_beaten",{})
		await _photo("fall",.81)
		await get_tree().create_timer(.96).timeout
		assert(not fx._root.get_node("Blackhand").visible)
		await menu.quit()
		return
	if Omg.args.has("spring"):
		sky.hour = 10.1
		hud.shown = false
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		Omg.mod("discovery").reveal(town,650.)
		cam.set_process(false)
		var farm: Vector3 = Omg.mod("settlement").fields[0].at
		while sin(farm.x*1.41+farm.z*.83)<.0: farm.x+=.6
		for side in [1,-1]:
			Omg.mod("alignment").set_look(float(side),true)
			var spot := town+Vector3(10.,0,10.)
			_close(cam,spot,Vector3(7.,10.,21.),2.)
			await _photo("before"+str(side))
			magic.cast("heal",spot,true)
			await _photo("heal"+str(side),.84)
			_close(cam,farm,Vector3(21.,32.,62.),14.)
			magic.cast("rain",farm,true)
			await _photo("rain"+str(side),2.16)
			_close(cam,farm,Vector3(6.,4.,14.),1.8)
			await _photo("shower"+str(side))
			for cloud in magic.clouds: cloud[2] = .01
			_close(cam,farm,Vector3(12.,17.,34.),7.)
			await _photo("warm"+str(side),1.74)
			await get_tree().create_timer(2.84).timeout
		await menu.quit()
		return
	if Omg.args.has("sigils"):
		hud.shown = false
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		cam.set_process(false)
		sky.hour = 16.3
		Omg.mod("discovery").reveal(town,650.)
		var spot: Vector3 = Omg.mod("settlement").fields[0].at
		_close(cam,spot,Vector3(9.,10.,19.),2.6)
		var fx := Omg.mod("fx")
		for i in 17:
			var parts := []
			for j in [i] if i<16 else [1,9,7,13]:
				var key: String = OmgSeals.BLOCKS[j]
				assert(fx._names.has("sigil_"+key) and magic.blocks.specs.has(key))
				parts.append({"do":key})
			var valid: bool = magic.make(1,{"name":"Echo","sign":"sun","tint":"#8fd0ff","radius":7.,"effects":parts})
			assert(valid and magic.info.own1.effects.size()==parts.size())
			fx._seals.illuminate({"kind":"own1","pos":spot})
			await _photo("sigil"+str(i),.68 if i<16 else .855)
			await get_tree().create_timer(.96).timeout
		await menu.quit()
		return
	if Omg.args.has("winterbank"):
		hud.shown = false
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		Omg.mod("discovery").reveal(town,1040.)
		cam.set_process(false)
		var hill: Node = Omg.mod("fx")._root.get_node("Hillside")
		for c in hill.get_children():
			if c.name!="Mill": continue
			for i in 5:
				sky.hour = [6.8,18.79,22.,11.,11.][i]
				print(Omg.tools.run("season "+str([1.,1.,1.,2.52,3.][i])))
				_close(cam,c.position,c.basis*Vector3(10.,8.,22.),1.84)
				await _photo("bank"+str(i),1.18)
		var shots := 0
		for way in Omg.mod("settlement").all_ways():
			var run := OmgStairs.plan(way[0],way[1],ground.height,Omg.mod("settlement").steppable)
			if run.steps.size()<18: continue
			var base: Transform3D = run.steps[4]
			_close(cam,base.origin,base.basis.z*5.+Vector3.UP*2.9+base.basis.x*2.47,.38)
			await _photo("frost"+str(shots),.92)
			shots+=1
		await menu.quit()
		return
	if Omg.args.has("kitten"):
		hud.shown = false
		Omg.mod("hand").enabled = false
		sky.hour = 10.
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		Omg.mod("discovery").reveal(town,1040.)
		cam.set_process(false)
		var flock: Node = Omg.mod("fx")._flocks[0]
		var bird: Vector3 = town+flock.multimesh.get_instance_transform(0).origin
		var kitty: Vector3 = flock._cat.global_position
		var p := bird.lerp(kitty,.347)
		var across := (bird-kitty).cross(Vector3.UP).normalized()
		_close(cam,ground.on(p.x,p.z),across*2.7+Vector3.UP*.917,.233)
		await _photo("cat",1.56)
		flock.startle(bird-across*2.)
		await _photo("fly",.31)
		_close(cam,ground.on(p.x,p.z),-across*2.83+Vector3.UP*1.04,.245)
		await _photo("pounce",1.65)
		await menu.quit()
		return
	if Omg.args.has("calls"):
		var build := Omg.mod("structures")
		cam.jump(town,85.,.4)
		Omg.speed = .0
		await get_tree().create_timer(1.).timeout
		var groups := {}
		for m in Omg.get_children():
			for item in m.find_children("*","GeometryInstance3D",true,false):
				if not item.is_visible_in_tree(): continue
				var category := str(m.name)
				if item.get_parent()==build.trim: category = "trim"
				elif item.get_parent()==build.draw:
					var tag: String = item.multimesh.mesh.get_meta("ornament","")
					category = "houses" if tag=="" else "props"
				groups.get_or_add(category,[]).append(item)
		for key in groups:
			var before := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			for item in groups[key]: item.hide()
			for i in 5: await get_tree().process_frame
			print(key," ",before-int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))," / ",before)
			for item in groups[key]: item.show()
			for i in 5: await get_tree().process_frame
		await menu.quit()
		return
	if Omg.args.has("hills"):
		hud.shown = false
		Omg.mod("hand").enabled = false
		sky.hour = 9.
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		Omg.mod("discovery").reveal(town,1130.)
		cam.set_process(false)
		var hill: Node = Omg.mod("fx")._root.get_node("Hillside")
		var seen := {}
		for child: MeshInstance3D in hill.get_children():
			var tag := str(child.name)
			print(tag," ",child.position)
			if tag.begins_with("@") or tag=="Millwheel" or seen.has(tag): continue
			seen[tag] = true
			_close(cam,child.position,child.basis*Vector3(10.,11.,22.),2.94 if tag!="Terrace" else .18)
			await _photo(tag,1.3)
		var bridge := MeshInstance3D.new()
		bridge.mesh = Omg.mod("structures").mesh("decor_bridge_stone")
		print("Steinbrücke ",bridge.mesh.get_aabb())
		bridge.position = town+Vector3(0.,13.,0.)
		add_child(bridge)
		_close(cam,bridge.position,Vector3(11.,5.,23.),-2.)
		await _photo("viaduct")
		# Nur die Ansicht versetzen, die Straßen und die Spielwelt bleiben unverändert.
		var ways: Array = Omg.mod("settlement").all_ways()
		if not ways.is_empty():
			var road: Vector2 = ways[0][0][0]
			for site: MeshInstance3D in hill._sites:
				assert(site.visible)
				site.position = ground.on(road.x,road.y)
			hill._changed(Rect2(road,Vector2.ONE))
			await get_tree().process_frame
			for c in hill.get_children(): assert(not c.visible)
			print("Gasse frei, ausgeblendet ",hill.get_child_count())
		await menu.quit()
		return
	if Omg.args.has("gables"):
		sky.hour = 11.
		hud.shown = false
		cam.set_process(false)
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		var build := Omg.mod("structures")
		var seen := {}
		for b in build.list.values():
			if not b.done or b.town<0 or b.at.origin.distance_to(town)>51.: continue
			for i in b.pieces.size():
				var p: Object = b.pieces[i]
				if not p.draw: continue
				for pair in OmgTrim.of(p.type,(b.at.affine_inverse()*p.xf.origin).y,p.corner,true,b.seed_*977+i):
					var tag: String = pair[0].get_slice("_",1)
					if not tag in ["annex","stack","bay","canopy","dormer","stoop"]: continue
					var bounds: AABB = pair[1]*OmgTrim.mesh(pair[0]).get_aabb()
					assert(bounds.end.z<=(1.8 if tag=="dormer" else .8),tag)
					if seen.has(tag): continue
					seen[tag] = true
					print(tag," ",p.type," Tiefe ",bounds.end.z)
					var roof: bool = tag in ["dormer","stack"]
					_close(cam,p.xf.origin,p.xf.basis.z*6.37+p.xf.basis.x*2.7+Vector3.UP*(5.8 if roof else 2.691),2.1 if roof else 1.65)
					await _photo(tag)
		_close(cam,town,Vector3(10.,10.,21.),1.8)
		await _photo("street")
		await menu.quit()
		return
	if Omg.args.has("dock"):
		sky.hour = 10.1
		hud.shown = false
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		Omg.mod("settlement").crowd.hide()
		cam.set_process(false)
		var spot: Vector3 = ground.on(town.x,town.z+4.)
		var group := Node3D.new()
		add_child(group)
		for i in 3:
			var actor := OmgCrowd.single(i%2,Color(32+i,.08+.18*i,.13+.21*i,10))
			group.add_child(actor)
			actor.position = spot+Vector3((i-1)*1.62,.08,.0)
			actor.rotation.y = .79-.82*i
			var prop := MeshInstance3D.new()
			prop.mesh = Omg.mod("structures").mesh("decor_"+["fishrack","fishbasket","fishnet"][i])
			group.add_child(prop)
			prop.position = spot+Vector3((i-1)*2.12,.08,-1.4)
		_close(cam,spot,Vector3(.34,2.1,5.88),1.25)
		await _photo("cast",1.14)
		await _photo("catch",.74)
		_close(cam,spot,Vector3(-3.1,2.17,-4.91),1.13)
		await _photo("net")
		var sea := town
		for i in range(0,600,3):
			sea = Vector3(town.x,0,town.z+i)
			if ground.height(sea.x,sea.z)<-3.: break
		Omg.mod("discovery").reveal(sea,150.)
		var fish := preload("res://modules/fx/shoal.gd").new()
		add_child(fish)
		fish._launch(-1,Transform3D(Basis.IDENTITY,sea-Vector3.BACK*12.))
		fish.set_process(false)
		_close(cam,sea,Vector3(0,7.2,5.9),.0)
		await _photo("shoal",1.3)
		group.queue_free()
		await menu.quit()
		return
	if Omg.args.has("crops"):
		sky.hour = 10.1
		hud.shown = false
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		Omg.mod("discovery").reveal(town,650.)
		cam.set_process(false)
		Omg.speed = .0
		var fields: Array = Omg.mod("settlement").fields
		assert(fields.size()>=3)
		var center := Vector3.ZERO
		for i in fields.size():
			var f: Dictionary = fields[i]
			f.kind = ["wheat","cabbage","pumpkin"][i%3]
			f.cut = .0
			f.ripe = 1. if i<3 else [.02,.38,.72][i%3]
			if i<3: center += f.at/3.
			print(f.kind," ",f.at," Reife ",f.ripe)
		_close(cam,center,Vector3(.0,59.,62.),.2)
		await _photo("acres",1.77)
		for i in 3: fields[i].cut = .48
		await _photo("reap",.95)
		for i in 3: fields[i].cut = .0
		for i in 3:
			var f: Dictionary = fields[i]
			_close(cam,f.at,Vector3(3.2,3.8,5.3),.2)
			await _photo(f.kind,1.26)
			f.ripe = .0
			await _photo(f.kind+"0",.84)
			f.ripe = .52
			await _photo(f.kind+"5",1.25)
		await menu.quit()
		return
	if Omg.args.has("steps"):
		sky.hour = 10.1
		hud.shown = false
		Omg.mod("hand").enabled = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		Omg.mod("discovery").reveal(town,650.)
		cam.set_process(false)
		var settlement := Omg.mod("settlement")
		var steps: Array = []
		var longest := Transform3D.IDENTITY
		for way in settlement.all_ways():
			var run := OmgStairs.plan(way[0],way[1],ground.height,settlement.steppable)
			if run.steps.size()>steps.size(): steps = run.steps
			for xf: Transform3D in run.steps:
				if xf.basis.z.length()>longest.basis.z.length(): longest = xf
		print("Streckung ",longest.basis.z.length())
		Omg.mod("discovery").reveal(longest.origin,122.)
		_close(cam,longest.origin,longest.basis.z.normalized()*2.9+Vector3.UP*2.7+longest.basis.x*1.1,.22)
		await _photo("tread",1.1)
		print("Stufen ",settlement.stairs.count()," Längster Weg ",steps.size()," Maße ",Omg.mod("structures").box("decor_step"))
		assert(steps.size()>5)
		var climb: Node = Omg.mod("fx")._root.get_node("Climb")
		assert(not climb._parts.is_empty())
		for kind in climb._parts:
			var group: Array = climb._parts[kind]
			print(kind," ",group.size())
			for t: Transform3D in group:
				assert(not settlement.way_under(t.origin,.25),kind)
			if kind=="decor_bench":
				var place: Transform3D = group[0]
				Omg.mod("discovery").reveal(place.origin,120.)
				_close(cam,place.origin,place.basis.z*4.+Vector3.UP*2.35+place.basis.x*2.8,.38)
				await _photo("bench",1.)
		for i in [1,steps.size()/2,steps.size()-4]:
			var base: Transform3D = steps[i]
			_close(cam,base.origin,base.basis.z*5.5+Vector3.UP*2.9+base.basis.x*2.47,.38)
			await _photo("stair"+str(i),.87)
			if i==1:
				_close(cam,base.origin,base.basis.z*9.5+Vector3.UP*3.1,.53)
				await _photo("trail")
				for distance: float in [7.,13.,23.]:
					var at := base.origin+base.basis.z*distance
					_close(cam,ground.on(at.x,at.z),base.basis.z*3.1+Vector3.UP*3.5+base.basis.x*1.1,.04)
					await _photo("edge"+str(int(distance)))
		await menu.quit()
		return
	if Omg.args.has("triumph"):
		cam.jump(town,48.,.45,.38)
		sky.hour = 10.
		var virtue := Omg.mod("alignment")
		for tone in [0.,1.,-1.]:
			virtue.set_look(tone,true)
			if tone==0.: print(Omg.tools.run("season 3"))
			else: print(Omg.tools.run("season 1"))
			magic.open_forge()
			await _photo("panel"+str(int(tone)),.64)
			magic.close_forge()
			if tone==0.: continue
			sky.hour = 10. if tone>0. else 21.
			print(Omg.tools.run("triumph "+("good" if tone>0. else "bad")))
			await _photo("crown"+str(int(tone)),1.44)
			await get_tree().create_timer(3.12).timeout
		virtue.set_look(.0,true)
		Omg.config.set_value("access/reduced_motion",true)
		sky.hour = 10.
		for label in ["defence","faith","tale"]:
			hud.triumph.proclaim(OmgLoc.t("hud.triumph."+label),OmgLoc.t("hud.triumph.wolves_over" if label=="defence" else "hud.triumph.sample"),OmgLoc.t("hud.triumph."+label+".good",{"town":"Morgenthal"}))
		for label in ["defence","faith","tale"]:
			await _photo(label,1.2)
			await get_tree().create_timer(3.).timeout
		await menu.quit()
		return
	if Omg.args.has("view"):
		hud.shown = false
		sky.hour = 15.7
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		var map := Omg.mod("discovery")
		map.reveal(town,490.)
		cam.set_process(false)
		var ridge: Node3D = Omg.mod("fx")._root.get_node("Ridges")
		await get_tree().create_timer(3.2).timeout
		for n in ridge.get_children():
			print(n.name," ",n.position)
			var off: Vector3 = n.basis.z*96.+Vector3.UP*18.+n.basis.x*26.
			if n.name=="Aqueduct": off.y = 16.
			_close(cam,n.position,off,8. if n.name!="Aqueduct" else -2.)
			await _photo(n.name,1.62)
		_close(cam,town,Vector3(10.,10.,39.),6.)
		await _photo("street")
		var stage := Node3D.new()
		add_child(stage)
		var base: Vector3 = ground.on(town.x+3.6,town.z+10.9)
		for i in 3:
			var wild := preload("res://modules/fx/fauna.gd").new()
			stage.add_child(wild)
			wild.setup(["deer","doe","wolf"][i],1)
			var pos: Vector3 = ground.on(base.x+2.16*(i-1),base.z)
			wild.pose(0,Transform3D(Basis(Vector3.UP,[-2.25,-2.,2.11][i]),pos),[0,3,5][i],.44,.0)
			wild.multimesh.visible_instance_count = 1
		_close(cam,base,Vector3(0,1.87,6.08),1.02)
		await _photo("group",1.14)
		stage.queue_free()
		print(Omg.tools.run("season 2"))
		await _photo("straw",1.12)
		print(Omg.tools.run("season 1"))
		sky.set_weather("rain",true)
		await _photo("rain",1.06)
		sky.set_weather("clear",true)
		var water := Vector3.ZERO
		for i in 36:
			var dir := Vector3(sin(i*TAU/36.),0,cos(i*TAU/36.))
			for j in 120:
				var p := town+dir*(50.+j*2.)
				if ground.height(p.x,p.z)<0 and (water==Vector3.ZERO or water.distance_to(town)>p.distance_to(town)):
					water = p
					water.y = 0.
					break
		var shore := Vector3(town.x,0,town.z).direction_to(water)
		_close(cam,water,shore*11.+Vector3.UP*5.2+Vector3.UP.cross(shore)*12.,.35)
		await _photo("surf",1.26)
		print(Omg.tools.run("season 3"))
		await _photo("ice",1.26)
		_close(cam,town+Vector3(8.,0,-8.),Vector3(1.,2.4,3.8),1.15)
		await _photo("boxes")
		var river: Array = ground.info.river
		var steep := .0
		var foot := Vector3.ZERO
		for i in range(1,river.size()):
			var r: Array = river[i]
			if river[i-1][2]-r[2]>steep:
				steep = river[i-1][2]-r[2]
				foot = Vector3(r[0],r[2],r[1])
		print("Fall ",foot," Wasser ",water," Dorf ",town)
		print(Omg.tools.run("season 1"))
		map.reveal(foot,150.)
		_close(cam,foot,Vector3(57.,26.,76.),16.)
		await _photo("foam",1.3)
		await menu.quit()
		return
	if Omg.args.has("turn"):
		cam.jump(town,55.,.5,.4)
		for y in 4:
			print(Omg.tools.run("season "+str(y)))
			if y==2: Omg.config.set_value("access/reduced_motion",true)
			print(Omg.tools.run("alignment "+("1" if y%2==0 else "-1")))
			for i in 55:
				if hud.root.has_node("Portent"): break
				await get_tree().create_timer(.09).timeout
			await _photo("turn"+str(y),.74)
			if not hud.root.has_node("Portent") or hud._calendar._season!=y: push_error("Zeichen fehlt")
			print("Siegel ",hud.root.has_node("Portent")," Jahr ",sky.quarter())
			await get_tree().create_timer(1.6).timeout
		await menu.quit()
		return
	if Omg.args.has("roof"):
		var build := Omg.mod("structures")
		hud.shown = false
		cam.set_process(false)
		sky.hour = 14.
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		for b in build.list.values():
			if not b.done or b.at.origin.distance_to(town)>44.: continue
			var count := 0
			for p in b.pieces:
				if p.type=="timber_slope" and p.draw:
					count+=1
					_close(cam,p.xf.origin,p.xf.basis.z*6.3+Vector3.UP*7.,1.)
			if count<2: continue
			await _photo("sound")
			for i in b.pieces.size():
				var p: Object = b.pieces[i]
				if p.type!="timber_slope" or not p.draw: continue
				var ink: Color = build._state(p,i)
				ink.a = .83
				build.draw.set_data(p.draw,ink)
			await _photo("broken")
			sky.set_weather("rain",true)
			await _photo("drops",1.3)
			print("Dachflächen ",count)
			await menu.quit()
			return
		push_error("Kein Ziegeldach")
		await menu.quit()
		return
	if Omg.args.has("band"):
		hud.shown = false
		var finds := Omg.mod("finds")
		var t: Dictionary = Omg.mod("settlement").towns[0]
		var alarm: Node3D = Omg.mod("fx")._root.get_node("Watch")
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		for pet in Omg.mod("life").list.values():
			pet.pos = ground.on(town.x+95.,town.z+50.)
			pet.was = pet.pos
			pet.phase = "think"
			pet.pause = 70.
			pet.act = ""
			pet.speed = .0
		var chosen := false
		for f in finds.list.values():
			if f.kind!="bandits" or not finds.gang.set_out(f,t): continue
			chosen = true
			var g: Dictionary = f.gang
			g.at = maxf(0.,finds.gang.length(f)-24.)
			var spot: Vector2 = finds.gang.here(f)
			Omg.mod("discovery").reveal(ground.on(spot.x,spot.y),95.)
			Omg.speed = 3.
			cam.jump(ground.on(spot.x,spot.y),27.,.35,.72)
			var met := false
			for i in 145:
				await get_tree().create_timer(.12).timeout
				if g.get("stand",{}).get("on",false) and not met:
					met = true
					print("Kampf ",alarm._mode," Ort ",alarm._aim)
					cam.jump(alarm._aim,14.,.2,.51)
					await _photo("brawl",.42)
					if g.has("stand"): g.stand.left = 1
				if g.back:
					await get_tree().create_timer(.48).timeout
					var men: Array = finds.gang._men.get(f.id,[])
					var limp := 0
					for m in men:
						if m.get_instance_shader_parameter("injured"): limp+=1
					print("Rückweg, Jubel ",alarm._mode," verletzt ",limp," Kampf ",g.get("met",0)," Niederlagen ",f.get("lost",0)," Beute ",g.loot)
					if not met or alarm._mode!=2 or limp!=1: push_error("Sieg oder Humpeln fehlt")
					spot = finds.gang.here(f)
					cam.jump(ground.on(spot.x,spot.y),15.,.41,.63)
					await _photo("home",.34)
					break
			if not g.back: push_error("Kein Rückweg")
			break
		if not chosen: push_error("Kein Weg")
		Omg.speed = 1.
		await menu.quit()
		return
	if Omg.args.has("alarm"):
		hud.shown = false
		sky.hour = 16.8
		sky.set_weather("clear",true)
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		var village: Dictionary = Omg.mod("settlement").towns[0]
		Omg.speed = .0
		cam.set_process(false)
		var alarm: Node3D = Omg.mod("fx")._root.get_node("Watch")
		var at: Vector3 = ground.on(town.x+3.6,town.z+10.9)
		var cast := Node3D.new()
		add_child(cast)
		for i in 3:
			var man := OmgCrowd.single(i%2,Color(25,.12+i*.26,.16+i*.33,8))
			cast.add_child(man)
			man.position = ground.on(at.x+(i-1)*2.21,at.z)
		_close(cam,at,Vector3(0.,1.89,6.37),1.11)
		await _photo("defend",1.3)
		var target := at+Vector3(24.,0,16.)
		Omg.events.send("gang_near",{"town":village.id,"id":888,"pos":target})
		await get_tree().create_timer(.38).timeout
		print("Alarm ",alarm._mode," Fackeln ",alarm._torches.size())
		if alarm._mode!=1 or not alarm._post.visible or alarm._torches.is_empty(): push_error("Keine Glocke")
		else:
			print("Glocke ",alarm._post.global_position," Dorf ",town)
			_close(cam,alarm._post.global_position,Vector3(2.2,2.4,6.4),1.61)
			await _photo("bell")
		for i in 3: cast.get_child(i).multimesh.set_instance_custom_data(0,Color(0,.1,.38+i*.19,2))
		_close(cam,at,Vector3(0.,1.89,6.37),1.11)
		await _photo("pointing")
		for b in Omg.mod("structures").list.values():
			if b.town!=village.id or not b.done or b.at.origin.distance_to(town)>45.: continue
			for p in b.pieces:
				if not p.type.ends_with("_door"): continue
				_close(cam,p.xf.origin,p.xf.basis.z*5.+Vector3.UP*2.35,1.56)
				break
			if cam.focus.distance_to(at)>1.: break
		await _photo("closed")
		_close(cam,at,Vector3(0.,1.89,6.37),1.11)
		alarm._win(village.id,at)
		await _photo("won",.76)
		alarm._calls.clear()
		print(Omg.tools.run("season 3"))
		Omg.mod("year").frost[village.id]=32.
		await _photo("shiver",1.45)
		print("Not ",alarm._mode)
		if alarm._mode!=3: push_error("Keine Kälte")
		Omg.mod("year").frost.clear()
		Omg.mod("year").famine[village.id]=34.
		await _photo("hungry")
		if alarm._mode!=4: push_error("Kein Hunger")
		Omg.speed = 1.
		cast.queue_free()
		await menu.quit()
		return
	if Omg.args.has("yard"):
		hud.shown = false
		sky.hour = 10.1
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		var field: Node3D = Omg.mod("fx")._root.get_node("Meadow")
		print("Hof ",field._lots.size()," Vögel ",field._birds.size())
		for n in 4:
			var which: Array = field._lots.filter(func(q: Dictionary) -> bool: return q.kind==n)
			if which.is_empty():
				push_error("Tier fehlt "+str(n))
				continue
			var lot: Dictionary = which[0]
			Omg.mod("discovery").reveal(lot.at,96.)
			cam.jump(lot.at,9. if n<2 else 6.,lot.yaw+2.35 if n<2 else .75,.27 if n<2 else .67)
			await _photo("yard"+str(n),1.2)
		cam.jump(town+Vector3.UP*7.,25.,.61,.12)
		field.startle(town)
		await _photo("swallow",.34)
		cam.jump(town+Vector3.UP*19.,41.,.61,.31)
		await _photo("flight",1.33)
		hud.shown = true
		var tales := Omg.mod("tales")
		tales.begin("goat",{"who":tales._grown()})
		tales.open("goat")
		await _photo("altar")
		await menu.quit()
		return
	if Omg.args.has("marks"):
		var news := Omg.mod("alerts")
		news.set_process(false)
		news.list = {}
		var site: Vector3 = ground.on(town.x+7.,town.z+7.)
		for m in [["fire","fireball",site,2],["gang","sword",town+Vector3(310,0,-10),3]]:
			news.list[m[0]] = {"id":m[0],"sign":m[1],"text":"alerts."+m[0],"args":{"town":Omg.mod("settlement").towns[0].name},"level":m[3],"born":news.clock,"tone":"bad","pos":m[2]}
		sky.hour = 9.5
		sky.set_weather("clear",true)
		cam.jump(town,85.,.46,.63)
		await _photo("marks",1.3)
		Omg.mod("book").toggle("map")
		sky.hour = 22.
		print(Omg.tools.run("alignment -1"))
		sky.set_weather("rain",true)
		cam.jump(town,172.,.46,.63)
		await _photo("dark",5.2)
		print(Omg.tools.run("season 3"))
		print(Omg.tools.run("alignment 1"))
		sky.hour = 12.
		Omg.config.set_value("access/reduced_motion",true)
		cam.jump(town,44.,.35,.4)
		await _photo("frost",4.9)
		await menu.quit()
		return
	if Omg.args.has("seasons"):
		hud.shown = false
		var guide := Omg.mod("advisors")
		guide.set_process(false)
		for actor in guide.figures.values(): actor.hide()
		sky.hour = 9.5
		sky.set_weather("clear",true)
		cam.jump(town,55.,.6,.68)
		for q in [1.,0.,2.,2.5,3.,4.]:
			print(Omg.tools.run("season "+str(q)))
			await _photo("year%d"%int(q*10.),1.13)
		var walk: Vector3 = ground.on(town.x+2.,town.z+7.)
		cam.jump(walk,14.,.52,.31)
		for q in [0.,2.,3.]:
			print(Omg.tools.run("season "+str(q)))
			await _photo("close%d"%int(q),1.05)
		sky.set_weather("rain",true)
		await _photo("flakes",1.3)
		sky.set_weather("clear",true)
		var flora := Omg.mod("flora")
		var trees: PackedInt32Array = flora.around(town,225.,"wood")
		var wood := town
		var score := 0
		for i in mini(130,trees.size()):
			var at: Vector3 = flora.pos[trees[i]]
			var count := 0
			var ever := 0
			for id in flora.around(at,20.,"wood"):
				if flora.kinds[flora.kind[id]] in ["pine","snowpine"]: ever += 1
				else: count += 1
			count += mini(count,ever)*4
			if count>score:
				score = count
				wood = at
		Omg.mod("discovery").reveal(wood,144.)
		cam.jump(wood,51.,.68,.78)
		await get_tree().create_timer(2.4).timeout
		for q in [0.,1.,2.,3.]:
			print(Omg.tools.run("season "+str(q)))
			await _photo("wood%d"%int(q),.91)
		cam.jump(walk,14.,.52,.31)
		sky.set_weather("clear",true)
		sky.hour = 22.
		print(Omg.tools.run("season 1"))
		await _photo("midsummer",1.3)
		await menu.quit()
		return
	if Omg.args.has("tones"):
		cam.jump(town,40.,.4,.7)
		await _photo("neutral")
		print(Omg.tools.run("alignment -1"))
		await _photo("evil",6.)
		await menu.quit()
		return
	if Omg.args.has("village"):
		await _village(town,cam,sky)
		await menu.quit()
		return
	if Omg.args.has("omens"):
		var at: Vector3 = ground.on(town.x+22.,town.z+14.)
		cam.jump(at,37.,.48,.46)
		await get_tree().create_timer(.72).timeout
		var fx := Omg.mod("fx")
		for kind in OmgSeals.PAIRS:
			var payload := {"kind":kind,"pos":at,"radius":14.}
			if not Omg.events.schemas.has("combo"):
				Omg.events.define("combo",{"kind":TYPE_STRING,"pos":TYPE_VECTOR3,"radius":TYPE_FLOAT},"test")
			Omg.events.send("combo",payload)
			await _photo(kind,.64)
			await get_tree().create_timer(2.13).timeout
		fx._shaped({"pos":at,"tool":"raise"})
		await _photo("soil",.17)
		fx._used({"pos":at,"use":"offer"})
		await _photo("offer",.49)
		fx._town_wave({"town":Omg.mod("settlement").towns[0].id,"god":1},"converted")
		await _photo("wave",.31)
		await get_tree().create_timer(3.35).timeout
		cam.jump(at+Vector3.UP*5.,20.,.22,.31)
		await get_tree().create_timer(.35).timeout
		var fire: OmgThing = Omg.mod("things").make("fireball",{"radius":7.},Transform3D(Basis.IDENTITY,at+Vector3(-6,6,0)),Vector3(10,4,0))
		fx._thrown(0,fire,11.)
		await _photo("trail",.62)
		Omg.config.set_value("access/reduced_motion",true)
		magic.cast("lightning",at,true)
		await _photo("still",.12)
		await menu.quit()
		return
	if Omg.args.has("weather"):
		var center: Vector3 = ground.on(town.x+22.,town.z+14.)
		cam.jump(center,32.,.5,.57)
		await get_tree().create_timer(.6).timeout
		magic.cast("lightning",center,true)
		await _photo("bolt",.12)
		cam.jump(center,72.,.5,.29)
		await get_tree().create_timer(.9).timeout
		magic.cast("rain",center,true)
		await _photo("shower",.6)
		cam.jump(center,38.,.5,.42)
		await _photo("drops",.72)
		await menu.quit()
		return
	if Omg.args.has("cast") and not _check_ranges(town):
		push_error("Lücke oder Doppelung bei der Detailumschaltung")
		get_tree().quit(1)
		return
	cam.jump(town,85.,.35)
	await _photo("town")
	cam.jump(town,36.,.78,.26)
	await _photo("low")
	cam.jump(town,23.,-2.2,.27)
	hud.open_plans(true)
	await _photo("build")
	if Omg.args.has("align"):
		const Palette = preload("res://modules/hud/patina.gd")
		var worst := 21.
		for i in range(-50,51):
			var tilt := i/50.
			Omg.look.aim(maxf(tilt,0.),maxf(-tilt,0.),true)
			for k in ["normal","pressed","hover","disabled","field"]:
				worst = minf(worst,Palette.contrast(Palette.ink(),Palette._styles[k].bg_color))
			for k in ["page","panel","goal","goal_on"]:
				worst = minf(worst,Palette.contrast(Palette.ink(),Color(Palette._bands[k].fill,1.)))
		print("Kontrast über 101 Mischungen ",worst)
		if worst<5.3:
			get_tree().quit(4)
			return
		var alignment := Omg.mod("alignment")
		Omg.config.set_value("access/text",1.4)
		for a in [1.,.5,0.,-.5,-1.]:
			alignment.set_look(a,true)
			await _photo("tone"+str(int(a*10)),.47)
			print("Bauleiste ",hud._plan_row.get_global_rect()," Bildschirm ",hud.root.size)
		sky.hour = 22.
		await _photo("dark",.29)
		hud.open_plans(false)
		var bar: OmgLandBar = Omg.mod("land").bar
		bar.open(true)
		await _photo("earth",.3)
		bar.open(false)
		var orders: OmgOrderMenu = Omg.mod("life").menu
		orders.open({"type":"ground","id":0,"at":town},hud.root.size*.5)
		await _photo("orders",.31)
		orders.close()
		menu.pause()
		await _photo("pause",.32)
		menu._open_page("settings")
		await _photo("settings",.32)
		menu._close_page()
		menu.resume()
		sky.hour = 9.
		alignment.set_look(0.,true)
		Omg.config.set_value("access/text",1.)
	hud.open_plans(false)
	cam.jump(town,50.,.48,.47)
	magic.arm("heal")
	magic.cast("heal",town,true)
	await _photo("cast",.38)
	magic.disarm()
	if Omg.args.has("more"):
		Omg.config.set_value("access/text",1.4)
		hud.open_plans(true)
		var key := InputEventKey.new()
		key.keycode = KEY_M
		key.pressed = true
		get_viewport().push_input(key,true)
		await get_tree().process_frame
		print("Karte per M ",Omg.mod("book").is_shown())
		await _photo("large")
		var here: Vector3 = cam.focus
		var click := InputEventMouseButton.new()
		click.pressed = true
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = get_viewport().get_visible_rect().size*.42
		get_viewport().push_input(click,true)
		var release := click.duplicate() as InputEventMouseButton
		release.pressed = false
		get_viewport().push_input(release,true)
		await get_tree().create_timer(1.25).timeout
		print("Kartenflug ",cam.focus.distance_to(here))
		if Omg.mod("book").is_shown():
			Omg.mod("book").toggle("map")
		cam.jump(town,50.,.48,.47)
		hud.open_plans(false)
		Omg.config.set_value("access/text",1.)
		Omg.look.aim(1.,0.,true)
		sky.hour = 18.8
		await _photo("dusk")
		Omg.look.aim(0.,1.,true)
		sky.hour = 22.
		await _photo("night")
		sky.hour = 12.
		sky.set_weather("storm",true)
		await _photo("storm")
	if Omg.args.has("cast"):
		sky.hour = 9.
		sky.set_weather("clear",true)
		Omg.look.aim(0.,0.,true)
		hud.shown = false
		var guides := Omg.mod("advisors")
		if guides:
			guides.set_process(false)
			for guide in guides.figures.values():
				guide.visible = false
		cam.set_process(false)
		var flocks: Array = Omg.mod("fx")._flocks.filter(func(f): return f is MultiMeshInstance3D)
		var play: Node3D = Omg.mod("fx")._root.get_node_or_null("MeadowPlay")
		if play and Omg.args.has("games"):
			for q in [1,2,3]:
				print(Omg.tools.run("season "+str(q)))
				_close(cam,play.position,Vector3(1.,3.,10.),2.1 if q==2 else 1.)
				await _photo("chase"+str(q),1.07)
			print(Omg.tools.run("season 1"))
			cam.jump(town,8.,.1,.35)
		if not flocks.is_empty():
			var first: MultiMeshInstance3D = flocks[0]
			var chicken := first.global_position+first.multimesh.get_instance_transform(0).origin
			chicken.y = ground.height(chicken.x,chicken.z)
			cam.node.global_position = chicken+Vector3(.1,.72,2.38)
			cam.node.look_at(chicken+Vector3.UP*.32)
			await _photo("peck",.45)
			first.startle(chicken)
			await _photo("chicken",.41)
		cam.node.global_position = ground.on(town.x,town.z+15.,1.97)
		cam.node.look_at(town+Vector3.UP*2.)
		await _photo("street")
		if Omg.args.has("houses"):
			var houses := Omg.mod("structures")
			for kind in ["well","stall"]:
				for b in houses.list.values():
					if b.town==0 and b.kind==kind:
						cam.node.global_position = b.at*Vector3(1.896,1.84,4.758)
						cam.node.look_at(b.at*Vector3(0,1.56 if kind=="well" else 1.15,0))
						await _photo(kind,.26)
						break
			var seen := 0
			for b in houses.list.values():
				if b.town!=0 or b.style!="timber" or not b.kind in ["manor","house","hut","workshop"]:
					continue
				for p in b.pieces:
					if p.type=="timber_door":
						var h: float = minf(4.5,b.top*.41)
						cam.node.global_position = p.xf*Vector3(3.2,2.4,8.35)
						cam.node.look_at(p.xf*Vector3(0,h,-2.))
						await _photo("facade"+str(seen),.19)
						seen += 1
						break
				if seen>=4:
					break
		var spot := town+Vector3(0,0,4)
		spot.y = ground.height(spot.x,spot.z)
		cam.node.global_position = spot+Vector3(0,1.33,4.15)
		cam.node.look_at(spot+Vector3.UP)
		for i in 6:
			var who: int = [0,1,2,0,1,0][i]
			var actor := OmgCrowd.single(who,Color(0.,i*.27,.128+i*.147,[1.,4.,7.,5.5,6.,2.][i]),.73 if who==2 else 1.)
			add_child(actor)
			actor.position = spot+Vector3((i-2.5)*1.06,0.,0.)
			actor.position.y = ground.height(actor.position.x,actor.position.z)
		await _photo("actors")
		if not flocks.is_empty():
			var test := MultiMeshInstance3D.new()
			var mm: MultiMesh = flocks[0].multimesh
			test.multimesh = mm.duplicate()
			test.multimesh.visible_instance_count = mini(3,mm.instance_count)
			test.set_instance_shader_parameter("scare",1.)
			add_child(test)
			for k in test.multimesh.visible_instance_count:
				var xf := mm.get_instance_transform(k)
				xf.origin = spot+Vector3((k-1)*.753,0,.694)
				xf.origin.y = ground.height(xf.origin.x,xf.origin.z)
				xf.basis = Basis(Vector3.UP,(k-1)*.8).scaled(xf.basis.get_scale())
				test.multimesh.set_instance_transform(k,xf)
			cam.node.global_position = spot+Vector3(.34,.95,3.717)
			cam.node.look_at(spot+Vector3.UP*.8)
			await _photo("size_check",.17)
			cam.node.global_position = spot+Vector3(.19,.35,1.976)
			cam.node.look_at(spot+Vector3(0,.224,.68))
			await _photo("flock",.27)
			test.queue_free()
		for i in [1,3,4]:
			var focus := spot+Vector3((i-2.5)*1.06,0,0)
			focus.y = ground.height(focus.x,focus.z)+1.29
			cam.node.global_position = focus+Vector3(.21,.024,1.15)
			cam.node.look_at(focus)
			await _photo("face"+str(i),.085)
			cam.node.global_position = focus+Vector3(-.74,.116,.724)
			cam.node.look_at(focus)
			await _photo("side"+str(i),.085)
	await menu.quit()

func _close(cam: OmgModule, center: Vector3, offset: Vector3, lift: float) -> void:
	cam.jump(center,offset.length(),.1,.35)
	cam.node.global_position = center+offset
	cam.node.look_at(center+Vector3.UP*lift)


func _photo(id: String, delay := .65) -> void:
	await get_tree().create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print(id," ",img.get_size())
	img.save_png(Omg.data_dir().path_join(id+".png"))


## Eine einzige Abfrage ohne LOD gegen die sichtbaren Puffer aller Stufen
## prüfen. Auch identische Posen werden mit ihrer jeweiligen Anzahl verglichen.
func _check_ranges(town: Vector3) -> bool:
	var settlement := Omg.mod("settlement")
	var people: Object = settlement.people
	var crowd: OmgCrowd = settlement.crowd
	var heights := [0.,1.5,12.,18.99,19.,19.01,28.,53.99,54.,54.01,85.,200.]
	var count := 0
	for who in 3:
		var whole: PackedFloat32Array = people.render(town.x,town.z,0.,OmgCrowd.RINGS[-1],who)
		var expected := {}
		for i in range(0,whole.size(),16):
			var pose := whole.slice(i,i+16)
			expected[pose] = expected.get(pose,0)+1
			count += 1
		for h in heights:
			crowd.show_(people,town+Vector3.UP*h,h)
			var remaining := expected.duplicate()
			for lod in 3:
				var mm: MultiMesh = crowd._groups[lod*3+who].multimesh
				if mm.visible_instance_count==0:
					continue
				var data := mm.buffer
				for i in range(0,mm.visible_instance_count*16,16):
					var pose := data.slice(i,i+16)
					if not remaining.has(pose):
						return false
					remaining[pose] -= 1
					if remaining[pose]==0:
						remaining.erase(pose)
			if not remaining.is_empty():
				return false
	print("Detailstufen geprüft, ",count," sichtbare Bewohner an ",heights.size()," Kamerahöhen")
	return count>0

## Gleicher Spielstart und dieselben Blickachsen für Licht- und Handwerksproben.
func _village(town: Vector3, cam: OmgModule, sky: OmgModule) -> void:
	var ground := Omg.mod("terrain")
	var crowd := Omg.mod("settlement")
	var hud := Omg.mod("hud")
	var guide := Omg.mod("advisors")
	cam.jump(town,31.,.4,.53)
	if not Omg.args.has("work") and not Omg.args.has("trip"):
		for h in [9.,19.,21.]:
			sky.hour = h
			await _photo("square"+str(int(h)),.53)
	guide.set_process(false)
	for actor in guide.figures.values():
		actor.hide()
	hud.shown = false
	cam.set_process(false)
	sky.hour = 9.
	if Omg.args.has("trip"):
		if Omg.args.has("crew"):
			await _crew(town,cam,crowd)
			return
		if Omg.args.has("farm"):
			await _farm(cam,sky,crowd)
			return
		if Omg.args.has("island"):
			var finds := Omg.mod("finds")
			for f in finds.list.values():
				Omg.mod("discovery").reveal(f.at,90.)
			await get_tree().create_timer(2.5).timeout
			for f in finds.list.values():
				if finds._views.has(f.id):
					var dist: float = finds.info[f.kind].size*2.35
					await _follow(finds._views[f.id][0],cam,Vector3(.34,.59,1.)*dist,Vector3.UP*dist*.173,"find"+str(f.id))
			return
		await _trip(cam,sky,crowd)
		return
	if not Omg.args.has("work") and not Omg.args.has("trip"):
		for kind in ["plaza","campfire","brazier"]:
			var variant := 0
			for b in Omg.mod("structures").list.values():
				if b.kind!=kind or b.town!=0 and kind=="plaza":
					continue
				var close: bool = kind!="plaza"
				sky.hour = 19.2 if close else 9.5
				cam.node.global_position = b.at*(Vector3(.48,2.15,1.25) if close else Vector3(2.7,3.8,7.88))
				cam.node.look_at(b.at*Vector3(0,.92 if kind=="brazier" else .45 if close else 1.53,0))
				if kind=="brazier":
					var bowl: Vector3 = Omg.mod("fx")._bowl(Omg.mod("structures"),b)
					cam.node.global_position = bowl+Vector3(1.16,2.1,2.42)
					cam.node.look_at(bowl+Vector3.UP*.84)
					print("Schalenhöhe über dem Gelände ",bowl.y-b.at.origin.y)
					await _photo(kind+str(variant),.53)
					variant += 1
					if variant<2: continue
				else:
					await _photo(kind,.64)
				break
		return
	sky.hour = 9.5
	crowd.crowd.hide()
	var spot: Vector3 = ground.on(town.x,town.z+4.)
	cam.node.global_position = spot+Vector3(.21,1.52,4.67)
	cam.node.look_at(spot+Vector3.UP*1.14)
	var moves := OmgCrowd.moves()
	for id in OmgCrowd.WISHES:
		assert(moves[1][id]==id)
		assert((moves[0][id]>.5)==(id in [21,22,23,26]))
	for row in [[16,17,18],[19,20,24],[21,22,23],[25,26,13],[3,5,1]]:
		var group := Node3D.new()
		add_child(group)
		for j in row.size():
			var clip: int = row[j]
			var job: float = {16:1,17:3,18:6,19:5,20:8,21:1,22:2,23:3,24:1,25:8,26:7,13:4,3:2,5:4,1:5.5}[clip]
			var who := 2 if clip==26 else 1 if clip in [16,18,21,24,5] else 0
			var cargo := clip-20 if clip in [21,22,23] else 0
			var a := OmgCrowd.single(who,Color(clip,.16+j*.3,cargo+[.161,.347,.727][j],job),.72 if who==2 else 1.)
			group.add_child(a)
			a.position = ground.on(spot.x+(j-1)*1.654,spot.z)
			a.rotation.y = [-.21,.23,-.4][j]
		if Omg.args.has("movie"):
			print("Einstellung ",row[0]," ab ",Engine.get_frames_drawn())
			for i in (178 if row[0]==16 else 103):
				var t := float(i)/25.
				var stride := 1.192 if row[0]==21 else 2.779
				for j in row.size():
					if row[j] in [1,21,22,23,26]:
						var actor: MultiMeshInstance3D = group.get_child(j)
						var data := actor.multimesh.get_instance_custom_data(0)
						data.g = fposmod(t*1.31/stride+j*.3,1.)
						actor.multimesh.set_instance_custom_data(0,data)
				cam.node.global_position = spot+Vector3(.52*sin(.82*t),1.52,4.8-.35*sin(t*.71))
				cam.node.look_at(spot+Vector3.UP*1.14)
				await get_tree().process_frame
			group.queue_free()
			continue
		for k in 3:
			await _photo("work%d_%d" % [row[0],k],.31)
		group.queue_free()


## Kamera an den Reisenden ausrichten, auch während er sich weiterbewegt.
func _follow(actor: Node3D, cam: OmgModule, offset: Vector3, focus: Vector3, id: String) -> void:
	for frame in 26:
		await get_tree().process_frame
		cam.node.global_position = actor.global_transform*offset
		cam.node.look_at(actor.global_transform*focus)
	await _photo(id,.001)


func _trip(cam: OmgModule, sky: OmgModule, crowd: OmgModule) -> void:
	var map := Omg.mod("discovery")
	if map.send(crowd.town(1).center):
		var s: Dictionary = map.scouts[0]
		for i in 6:
			s.at = i*20.
			var xy: Vector2 = map.spot(s,s.at)
			map.reveal(Vector3(xy.x,0,xy.y),map.SIGHT.scout)
		await get_tree().create_timer(.7).timeout
		var scout: Node3D = map._views[s.id]
		await _follow(scout,cam,Vector3(-2.41,1.53,-1.91),Vector3.UP,"pack")
		await _follow(scout,cam,Vector3(-1.32,1.23,2.7),Vector3.UP,"staff")
		sky.hour = 22.
		await _follow(scout,cam,Vector3(-1.32,1.43,2.7),Vector3.UP,"lantern")
		sky.hour = 9.5
	var trips := Omg.mod("journeys")
	if trips.send(crowd.town(0),crowd.town(1),0,1):
		var trip: Dictionary = trips.trips[0]
		trip.at = 58.
		await get_tree().create_timer(.35).timeout
		var cart: Node3D = trips._carts[trip.id][0]
		for k in 3:
			trip.cargo[0] = k
			await _follow(cart,cam,[Vector3(-4.95,2.08,4.52),Vector3(-4.84,2.74,-2.16),Vector3(4.79,3.38,1.05)][k],Vector3(0,.94,1.02),"cart"+str(k))


## Am Brunnen lassen sich Beute und Kleidung ohne Bäume vor der Kamera
## vergleichen. Das Schiff nutzt das Fahrtmodell und die normale Wasserfläche.
func _crew(town: Vector3, cam: OmgModule, crowd: OmgModule) -> void:
	var ground := Omg.mod("terrain")
	var spot: Vector3 = ground.on(town.x,town.z+4.)
	crowd.crowd.hide()
	var group := Node3D.new()
	add_child(group)
	for i in 3:
		var actor := OmgCrowd.single(1 if i==1 else 0,Color(1,.08+.18*i,.13+.21*i,8))
		OmgCrowd.outfit_outlaw(actor)
		group.add_child(actor)
		actor.position = ground.on(spot.x+(i-1)*1.41,spot.z)
		actor.rotation.y = .32-.49*i
	cam.node.global_position = spot+Vector3(.34,1.66,4.23)
	cam.node.look_at(spot+Vector3.UP*1.04)
	await _photo("outlaws")
	for i in 3:
		var actor: MultiMeshInstance3D = group.get_child(i)
		actor.multimesh.set_instance_custom_data(0,Color(2,.16+.19*i,.13+.21*i+int(i!=1),8))
	await _photo("loot")
	group.queue_free()
	var miracles := Omg.mod("miracles")
	spot = ground.on(spot.x,spot.z+2.6)
	cam.node.global_position = spot+Vector3(0,18,8)
	cam.node.look_at(spot)
	for sign_ in ["sun","paw"]:
		var dye := "#ff9ad0" if sign_=="sun" else "#8fd0ff"
		var made: bool = miracles.make(1,{"name":"Probe","sign":sign_,"tint":dye,"radius":7.,"effects":[{"do":"cheer","power":.2}]})
		assert(made)
		miracles.cast("own1",spot,true)
		await _photo("custom_"+sign_,.55)
		await get_tree().create_timer(1.3).timeout
	var trips := Omg.mod("journeys")
	for dist in range(60,1300,10):
		var sea := Vector3(town.x,0,town.z+dist)
		if not ground.inside(sea.x,sea.z) or ground.height(sea.x,sea.z)>-6.:
			continue
		Omg.mod("discovery").reveal(sea,150.)
		trips.voyage = {"town":0,"out":sea-Vector3.BACK*130.,"in_":sea+Vector3.BACK*130.,"at":76.,"back":false,"wait":0}
		await get_tree().create_timer(.7).timeout
		await _follow(trips._ship,cam,Vector3(8,4.5,9),Vector3.UP*1.18,"sail")
		await _follow(trips._ship,cam,Vector3(-2.87,2.1,5.8),Vector3(0,.95,1.99),"deck")
		await _follow(trips._ship,cam,Vector3(9,7,-10),Vector3.UP,"foam")
		trips.voyage.back = true
		trips.voyage.wait = 120
		await get_tree().process_frame
		await get_tree().process_frame
		assert(not trips._ship._family.visible and not trips._ship._foam.visible)
		return
	push_error("Kein tiefes Wasser für die Bootsprobe gefunden.")


func _farm(cam: OmgModule, sky: OmgModule, crowd: OmgModule) -> void:
	var f: Dictionary = crowd.fields[0]
	var ground := Omg.mod("terrain")
	var build := Omg.mod("structures")
	var field: Vector3 = f.at
	Omg.mod("discovery").reveal(field,112.)
	await get_tree().create_timer(2.38).timeout
	cam.node.global_position = field+Vector3(5.,3.85,10.)
	cam.node.look_at(field+Vector3.UP*.46)
	var yards: Node3D
	for child in Omg.mod("fx")._root.get_children():
		if child.get_script()==preload("res://modules/fx/homestead.gd"):
			yards = child
	await get_tree().create_timer(.7).timeout
	for step in 4:
		yards._fields[f.site].set_instance_shader_parameter("ripe",[.2,.5,.8,1.][step])
		yards._last = 1.
		await _photo("farm"+str(step),.33)
	var pos: Vector3 = ground.on(field.x-7.,field.z-2.)
	var id: int = crowd._raise(pos,0.,"house","timber",0,false)
	var b: Object = build.list[id]
	cam.node.global_position = b.at*Vector3(7.,6.5,12.)
	cam.node.look_at(b.at*Vector3(0,2.4,0))
	for progress in [.2,.72,1.]:
		build.build_to(id,progress)
		await _photo("site"+str(int(progress*100)),1.71)
		print("Baufortschritt ",progress," fertig ",b.done," Gerüste ",yards._frames.size())
	build.strike(b.at*Vector3(0,3.8,1.8),1.88,5.9)
	await _photo("cracks",1.3)
	for kit in yards._homes.values():
		if kit.has("sheets") and kit.sheets.visible:
			cam.node.global_position = kit.rail.xf*Vector3(1.,1.723,4.939)
			cam.node.look_at(kit.rail.xf*Vector3(0,1.55,0))
			await _photo("linen",.42)
			break

	Omg.config.set_value("access/reduced_motion",true)
	await get_tree().create_timer(.81).timeout
	assert(yards._calm and yards._smoke.all(func(n: GPUParticles3D)->bool: return not n.emitting))
	assert(OmgCrowd.material(2).get_shader_parameter("calm"))
	Omg.config.set_value("access/reduced_motion",false)
	print("Bewegungsoption geprüft")


func _weather9(sky: OmgModule, cam: OmgModule, town: Vector3) -> void:
	var m := Omg.mod("miracles")
	var hud := Omg.mod("hud")
	cam.set_process(false)
	hud.shown = false
	Omg.mod("hand").enabled = false
	Omg.mod("discovery").reveal(town,650.)
	sky.hour = 10.5
	sky.set_weather("fog",true)
	_close(cam,town,Vector3(14.,26.,34.),1.)
	await _photo("fog45",2.84)
	_close(cam,town,Vector3(24.,10.,21.),2.46)
	await _photo("fog")
	hud.shown = true
	hud.open_air(true)
	m.power = 10000.
	print("Ruf ",m.call_weather("clear")," Dorf ",town," Strahl ",sky._banks._center, " Gitter ",sky.env.volumetric_fog_enabled)
	await _photo("call",2.04)
	hud.open_air(false)
	hud.shown = false
	await _photo("sun")
	print("Sturm ",m.call_weather("storm"))
	await _photo("front",2.15)


## Abwechselnd dieselbe Szene mit und ohne Bodenvolumen, inkl. Flussnebel.
func _meter9(sky: OmgModule,cam: OmgModule,town: Vector3) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Omg.config.set_value("graphics/quality",2)
	cam.jump(town,28.,.4)
	sky.hour = 12.
	sky.set_weather("fog",true)
	await get_tree().create_timer(1.75).timeout
	Omg.speed = .0
	sky.set_process(false)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var series := [[],[]]
	for i in 12:
		var active := 1 if i%4 in [0,3] else 0
		sky._banks.visible = active==1
		sky._mist.visible = active==1 and sky._mist.multimesh!=null
		for j in 17: await get_tree().process_frame
		var samples := PackedFloat32Array()
		for j in 58:
			await get_tree().process_frame
			samples.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		samples.sort()
		series[active].append(samples[29])
	sky.set_process(true)
	print("28m GPU ohne/mit ",series)
	for a in series: a.sort()
	print("Mehrkosten ms ",(series[1][2]+series[1][3]-series[0][2]-series[0][3])*.5)


func _court9(town: Vector3) -> void:
	var faith := Omg.mod("faith")
	var p: OmgParley = faith.parley
	faith.wake()
	for t in Omg.mod("settlement").towns: Omg.mod("discovery").reveal(t.center,180.)
	Omg.speed = .0
	Omg.mod("camera").jump(town,38.,.4)
	await get_tree().create_timer(.6).timeout
	p.open()
	await _photo("calm",1.3)
	p._ask("help",60)
	faith._say("ask_help")
	await _photo("help")
	p.say("yes")
	await _photo("helped")
	p.deal().respect = .68
	faith.foe.anger = .0
	p.say("mock")
	await _photo("mock")
	p._make_peace()
	faith._say("truce_yes")
	await _photo("peace",.84)
	await _photo("pact",2.)
	p.broke()
	await _photo("broken",.87)
	Omg.mod("miracles").power = 300.
	faith.foe.power = 300.
	print("Wette ",p.say("bet"))
	await _photo("bet",1.01)
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	faith._unhandled_input(escape)
	await get_tree().process_frame
	assert(not p.is_shown())
	Omg.mod("hud").shown = false
	if not p.deal().bet.is_empty():
		var prize: Dictionary = Omg.mod("settlement").town(p.deal().bet.town)
		Omg.mod("camera").jump(prize.center,59.,.4)
		await _photo("stakes",1.61)
	p._make_peace()
	var cam := Omg.mod("camera")
	cam.set_process(false)
	var b: Object = Omg.mod("structures").list[Omg.mod("settlement").town(0).temple]
	_close(cam,b.at.origin,b.at.basis*Vector3(3.,7.,19.),3.)
	await _photo("sash",1.5)


func _trail9(land: OmgModule, cam: OmgModule, town: Vector3) -> void:
	var people := Omg.mod("settlement")
	var fx := Omg.mod("fx")
	var sky := Omg.mod("sky")
	Omg.mod("hud").shown = false
	Omg.mod("hand").enabled = false
	Omg.speed = .0
	cam.set_process(false)
	var best := INF
	var at := town
	for i in 190:
		var r := 62.+i*.65
		var candidate: Vector3 = land.on(town.x+r*sin(i*2.4),town.z+r*cos(i*2.4))
		if candidate.y<3. or not Omg.mod("structures").near(candidate,18.).is_empty(): continue
		var cost := .0
		for j in range(-10,11):
			var x: float = candidate.x+j*land.cell
			cost += absf(candidate.y-land.height(x,candidate.z))+land.ground_at("cover",x,candidate.z).b*25.
		if cost<best:
			at = candidate
			best = cost
	Omg.mod("discovery").reveal(at,360.)
	var g: Vector2i = land._index(at.x,at.z)
	var center: int = g.y*land.n+g.x
	_close(cam,at,Vector3(8.,4.7,6.),.27)
	var verge: Node = fx._root.find_child("Wegsaum",true,false)
	for level in [1,2,3,0]:
		for i in range(-17,18): people.trails._step(center+i,level)
		verge._count = -1
		await _photo("trail"+str(level),1.51)
		print("Stufe ",level," Steine ",verge._at," Büschel ",verge._grass," Zelle ",land.cell)
		if level==2:
			sky.set_weather("rain",true)
			await get_tree().create_timer(.72).timeout
			sky.set_weather("clear",true)
			await _photo("pools",1.14)


func _faces9(land: OmgModule, cam: OmgModule, town: Vector3) -> void:
	Omg.speed = .0
	Omg.mod("hud").shown = false
	Omg.mod("hand").enabled = false
	Omg.mod("sky").hour = 12.
	cam.set_process(false)
	Omg.mod("discovery").reveal(town,360.)
	_close(cam,town,Vector3(6.,17.,sqrt(351.)),1.)
	await _photo("market",1.56)
	if Omg.args.has("landscape"):
		var sky := Omg.mod("sky")
		var at: Vector3 = town
		for b in Omg.mod("structures").list.values():
			if b.kind=="plaza" and b.at.origin.distance_to(town)<80.:
				at=b.at.origin
				break
		_close(cam,at,Vector3(2.,3.5,9.),1.56)
		await _photo("fount",1.2)
		_close(cam,town,Vector3(-21.,6.4,6.1),3.7)
		await _photo("horizon")
		_close(cam,town,Vector3(32.,63.,49.),.5)
		await _photo("meadow")
		_close(cam,town,Vector3(11.,31.,30.6),.5)
		sky.set_weather("rain",true)
		await _photo("shower",2.3)
		sky.set_weather("clear",true)
		sky.hour=23.
		_close(cam,town,Vector3(12.,15.,23.),1.)
		await _photo("moon",1.5)
		sky.hour=12.

	var best := INF
	var at := town
	for i in 156:
		var r := 79.+i*.65
		var candidate: Vector3 = land.on(town.x+r*sin(i*2.4),town.z+r*cos(i*2.4))
		if candidate.y<3. or not Omg.mod("structures").near(candidate,10.).is_empty(): continue
		var cost := .0
		for j in range(-5,6):
			cost += absf(candidate.y-land.height(candidate.x+j,candidate.z))+land.ground_at("cover",candidate.x+j,candidate.z).b*25.
		if cost<best:
			at = candidate
			best = cost
	Omg.mod("discovery").reveal(at,210.)
	for i in 8:
		var who: int = [0,1,2,0,1,0,1,2][i]
		var phase_: float = [.082,.178,.296,.425,.536,.699,.805,.929][i]
		var age := .5 if i==3 or i==6 else .0
		var face := (1+i%4)/32.
		var actor := OmgCrowd.single(who,Color(0,i*.068,phase_,age+face),.71 if who==2 else 1.)
		add_child(actor)
		actor.global_position = land.on(at.x+(i-3.5)*.906,at.z+.09*cos(i))
		actor.rotation.y = .178*cos(i)
	cam.node.fov = 52.
	_close(cam,at,Vector3(0.,1.24,5.),1.13)
	await _photo("eight",1.8)
	for i in 2:
		_close(cam,at+Vector3.RIGHT*(i-.5)*3.63,Vector3(.0,1.51,2.38),1.31)
		await _photo("faces"+str(i))


func _family9(land: OmgModule, cam: OmgModule, town: Vector3) -> void:
	var people:=Omg.mod("settlement")
	var fx:=Omg.mod("fx")
	var home: Dictionary = people.towns[0]
	var edge: Vector3 = people._flat(town,62.,96.,5.)
	cam.set_process(false)
	Omg.mod("hud").shown=false
	Omg.mod("discovery").reveal(edge,210.)
	Omg.mod("hand").enabled=false
	var new_: Array = Omg.mod("journeys")._family(home,edge)
	fx._town_wave({"pos":edge,"town":home.id,"count":new_[1],"ids":new_[2]},"family_walk")
	assert(fx._walkers.members.size()==new_[1])
	print("Familie ",fx._walkers.members)
	var d:=edge.direction_to(town)
	var off:=d.cross(Vector3.UP)*4.-d*3.1+Vector3.UP*2.47
	await get_tree().create_timer(1.7).timeout
	for i in 2:
		if i==1: Omg.tools.run("alignment -1")
		await get_tree().create_timer(.92).timeout
		var p: Dictionary = people.person(new_[0])
		_close(cam,p.pos,off,.93)
		await _photo("walk"+str(i),.19)
		off+=d*6.
	Omg.speed=3.
	for j in 180:
		await get_tree().create_timer(.125).timeout
		if fx._walkers._welcome:
			var p: Dictionary = people.person(new_[0])
			_close(cam,land.on(p.pos.x,p.pos.z),Vector3(2.,6.,11.),1.)
			await _photo("greet",.17)
			break
	print("Willkommen ",fx._walkers._welcome)


## Eigener Testordner. Die drei abgeschlossenen Inseln werden nur im Speicher vorgespielt.
func _skybook(menu: OmgModule) -> void:
	var camp:=Omg.mod("campaign")
	var actual: Dictionary=camp.progress
	camp.progress={"at":"","done":{}}
	for i in 3:
		camp.progress.done[camp.order[i]]={"days":12,"folk":184,"end":["good","even","bad"][i]}
	menu.star_path("call")
	await get_tree().create_timer(1.35).timeout
	for id in camp.order:
		menu._path.go(camp.order.find(id),true)
		await _photo(id,.67)
	camp.progress=actual
	menu._path.close()
	await get_tree().create_timer(.6).timeout
	await menu.play({"guide":false,"seed":7})
	await get_tree().create_timer(3.2).timeout
	menu.pause()
	await _photo("pause")
	menu.resume()
	var site:=Omg.mod("terrain")
	var cam:=Omg.mod("camera")
	cam.jump(site.place("village"),120.,.41,.63)
	await _photo("pin120",1.3)
	var book:=Omg.mod("book")
	var disc:=Omg.mod("discovery")
	disc.reveal(site.place("village"),site.half*2.)
	book.open("map")
	await _photo("basin",1.4)
	book.open("creature")
	await get_tree().create_timer(.4).timeout
	var items:=["rock_s","bush","mushroom","log","herb"]
	var pet: OmgCreature=Omg.mod("life").list[book._hall.pet_id]
	var cache: Array=pet.soul.hoard
	pet.soul.hoard=[]
	for kind in items:
		var t: OmgThing=Omg.mod("things").make("plant",{"kind":kind,"size":1.,"burn":.0},Transform3D(Basis.IDENTITY,pet.pos))
		pet.soul.hoard.append(t.id)
	book._hall.model(pet)
	assert(book._hall.gallery.collection.get_child_count()==5)
	pet.soul.hoard=cache
	await _photo("hoard")
	book.close()
	Omg.mod("hud").shown=false
	for ending in ["good","bad","even"]:
		var seal:=OmgEpilogue.new()
		menu.add_child(seal)
		seal.open("call",{"end":ending,"days":14,"how":"","folk":93,"good":4,"bad":2})
		await _photo("end_"+ending,3.8)
		seal.queue_free()


func _gallery() -> void:
	var book:=Omg.mod("book")
	var align:=Omg.mod("alignment")
	align.recent=[["gift",.2],["raid",-.3],["miracle_rain",.15],["plunder",-.17],["growth",.34]]
	book.open("being")
	await _photo("deeds",1.82)
	var hall: OmgHall=book._hall
	hall.set_process(false)
	var board:=Node3D.new()
	hall.view.add_child(board)
	board.position=Vector3(112,1.,0.)
	var list: Array=hall.gallery.FRIEZE+["legend","next"]
	for i in list.size():
		var p:=Vector3((i%4-1.5)*1.32,(1.5-floori(i/4.))*.872-.4,0.)
		var panel:=hall._part("fries_"+list[i],board,p)
		var b:=panel.mesh.get_aabb().size
		assert(absf(b.x-1.2)<.002 and absf(b.y-.8)<.002 and b.z<=.12)
		hall._part("fries_frame",board,p+Vector3.BACK*.005)
	hall.camera.look_at_from_position(board.position+Vector3(.0,.0,5.08),board.position)
	await get_tree().create_timer(.44).timeout
	await RenderingServer.frame_post_draw
	var img:=hall.view.get_texture().get_image()
	img.save_png(Omg.data_dir().path_join("frieze.png"))
	print("Fries mit 14 Reliefs, Legende und Ausblick vermessen")
	hall.set_process(true)
	board.queue_free()
	book.close()


## Echte Baupläne im Dorf und ein Pflegebesuch. Nur im separaten Testspielstand.
func _expanded(cam: OmgModule, town: Vector3) -> void:
	Omg.speed=0.
	Omg.mod("hud").shown=false
	Omg.mod("hand").enabled=false
	var guide:=Omg.mod("advisors")
	guide.set_process(false)
	for actor in guide.figures.values(): actor.hide()
	Omg.mod("discovery").reveal(town,630.)
	print("Ausbau ",Omg.tools.run("stage 3"))
	cam.set_process(false)
	var build:=Omg.mod("structures")
	var bounds:=AABB(town,Vector3.ZERO)
	for id in build.list:
		var b: Object=build.list[id]
		if b.town==0 and build.grade(id)==3:
			bounds=bounds.expand(b.at.origin)
	_close(cam,bounds.get_center(),Vector3(0,1,.28)*(maxf(bounds.size.z+23.,(bounds.size.x+25.)*.62)*1.33),.1)
	await _photo("expanded",2.)
	var life:=Omg.mod("life")
	var c: OmgCreature=life.list.values()[0]
	for id in build.list:
		var b: Object=build.list[id]
		if b.town!=0 or b.kind!="beastbath" or build.grade(id)!=3: continue
		c.pos=b.at*Vector3(0,0,.15)
		c.was=c.pos
		c.yaw=b.yaw
		c.yaw_was=c.yaw
		c.speed=0.
		c.act="cure"
		c.phase="do"
		c.goal={"act":"cure","kind":"bath","ref":id,"pos":c.pos}
		c.left=5.
		life.refit(c)
		life._show_at(c,1.)
		_close(cam,c.pos,b.at.basis*Vector3(9,5.4,-3.3),1.2)
		await get_tree().process_frame
		await get_tree().process_frame
		var attendant: Node3D=c.node.acting._care
		if is_instance_valid(attendant): attendant.pose(.82)
		print("Pflege ",is_instance_valid(attendant)," Größe ",c.size())
		await _photo("pflegehof",1.)
		return
	push_error("Lebensheiligtum fehlt")


## Die Schrift hat ihre eigene dunkle Kontur. Auch gegen reines Weiß hinter
## dieser Kontur müssen die Farben 5,3 erreichen. Erst nach der Überblendung messen.
func _legibility() -> void:
	var book:=Omg.mod("book")
	var worst:=100.
	for pair in [[0,0],[-1,3],[1,5]]:
		Omg.tools.run("alignment %d"%pair[0])
		Omg.tools.run("rank %d"%pair[1])
		for page in ["map","tasks","power","being","creature"]:
			book.open(page)
			assert(book.page==page)
			await get_tree().create_timer(.9).timeout
			var root: Control=book._hall.page
			var least:=100.
			var count:=0
			for c: Control in root.find_children("*","Control",true,false):
				if not (c is Label or c is Button) or not c.is_visible_in_tree() or c.text.is_empty(): continue
				var opacity:=c.self_modulate.a
				var node: CanvasItem=c
				while node:
					opacity*=node.modulate.a
					node=node.get_parent() as CanvasItem
				var edge:=c.get_theme_color("font_outline_color")
				if not c.get_theme_constant("outline_size"): edge.a=0.
				var tint:=c.get_theme_color("font_color")
				var paper:=Color.WHITE.blend(Color(edge,edge.a*opacity))
				var ratio:=OmgStyle.contrast(paper,paper.blend(Color(tint,tint.a*opacity)))
				if ratio<5.3: print("Kontrast ",ratio," ",c.text.left(25)," ",edge," ",opacity)
				least=minf(least,ratio)
				count+=1
			assert(count>0)
			print("Lesbarkeit ",pair," ",page," ",count," Texte ",least)
			worst=minf(worst,least)
	book.close()
	print("Minimum ",worst)
	if worst<5.3: push_error("Saaltext zu blass")


func _measure_station(page: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(1.).timeout
	var frames:=Engine.get_frames_drawn()
	var start:=Time.get_ticks_msec()
	await get_tree().create_timer(3.).timeout
	print(page," Bilder/s ",1000.*(Engine.get_frames_drawn()-frames)/(Time.get_ticks_msec()-start))
