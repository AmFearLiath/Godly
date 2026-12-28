extends Node3D
## Dieselben Pflanzen und Steine wie im Dorf. Nur das Netz kommt in die Nische.
func exhibit(c: OmgCreature) -> void:
	var bag: Array=[]
	if "soul" in c:
		var things:=Omg.mod("things")
		if things:
			for id in c.get("soul").get("hoard",[]):
				var t: OmgThing=things.by_id(id)
				if t and t.kind=="plant":
					bag.append(t.data.kind)
	arrange(bag)


func arrange(kinds: Array) -> void:
	for child in get_children():
		child.hide()
		child.queue_free()
	var flora:=Omg.mod("flora")
	if not flora: return
	for j in mini(kinds.size(),5):
		var k: int=flora.kinds.find(kinds[j])
		if k<0: continue
		var m:=MeshInstance3D.new()
		m.mesh=flora.mesh(k,0)
		if not m.mesh:
			m.free()
			continue
		var box:=m.mesh.get_aabb()
		var s:=.433/maxf(box.get_longest_axis_size(),.001)
		var a:=-1.24+j*.62
		m.scale=Vector3.ONE*s
		m.position=Vector3(2.46*sin(a),.68,2.46*cos(a)+.082)-box.get_center()*s
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
