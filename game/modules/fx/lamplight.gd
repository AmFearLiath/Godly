extends Node3D
## Wenige warme Lichtinseln vor Laternen und Fenstern ohne weitere Schattenkarten.
var _due := .0
var _pool: Array[OmniLight3D] = []
var _build: OmgModule
var _sky: OmgModule


func _ready() -> void:
	_sky=Omg.mod("sky")
	_build=Omg.mod("structures")


func _process(dt: float) -> void:
	_due-=dt
	if _due>.0 or not _sky or not _build: return
	_due=.63
	var camera := get_viewport().get_camera_3d()
	var weight := smoothstep(-.052,.13,-_sky.sun_dir.y)
	if not camera or weight<.01:
		hide()
		return
	var eye := camera.global_position
	var candidates := []
	for b in _build.list.values():
		if not b.done or b.at.origin.distance_squared_to(eye)>74.*74.: continue
		var point := Vector3.INF
		for p in b.pieces:
			if not p.whole: continue
			if p.type=="decor_streetlamp":
				point=p.xf.origin+Vector3.UP*2.7
				break
			if p.type.ends_with("_window") and p.xf.origin.y<b.at.origin.y+.54:
				var dir: Vector3 = (p.xf.origin-b.at.origin).normalized()
				var at: Vector3 = p.xf.origin+Vector3.UP*1.72+dir*1.27
				if eye.distance_squared_to(at)<eye.distance_squared_to(point): point=at
		if point.is_finite(): candidates.append([point.distance_squared_to(eye),point])
	candidates.sort_custom(func(a,b): return a[0]<b[0])
	var n := mini(8 if int(Omg.config.get_value("graphics/grass",2))>=2 else 3,candidates.size())
	while _pool.size()<n:
		var lamp := OmniLight3D.new()
		lamp.light_color=Color("ffb054")
		lamp.omni_range=5.81
		lamp.omni_attenuation=1.27
		lamp.shadow_enabled=false
		_pool.append(lamp)
		add_child(lamp)
	for i in _pool.size():
		var lamp := _pool[i]
		lamp.visible=i<n
		if i<n:
			lamp.global_position=candidates[i][1]
			lamp.light_energy=2.27*weight*(1.-smoothstep(52.,74.,sqrt(candidates[i][0])))
	show()
