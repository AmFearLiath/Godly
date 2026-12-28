extends Node3D
## Vergleicht die gleichen Ansichten abwechselnd mit und ohne 50 Tiere.
const Batch := preload("res://modules/fx/fauna.gd")
const KIND := ["deer","doe","wolf","cow","sheep","dog","cat","fawn"]
var _camera := Camera3D.new()
var _groups := []
func _ready() -> void:
	if OS.get_environment("OMG_DATA").is_empty():
		get_tree().quit(2)
		return
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-48.,-32.,0.)
	light.light_energy = 1.24
	light.light_color = Color("fff3dc")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("b1d6db")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dde8ff")
	env.ambient_light_energy = .66
	_camera.environment = env
	add_child(_camera)
	_camera.fov = 34.
	var floor_ := MeshInstance3D.new()
	var surf := PlaneMesh.new()
	surf.size = Vector2(70,50)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("97ac6c")
	surf.material = mat
	floor_.mesh = surf
	add_child(floor_)
	for kind in KIND:
		var b := Batch.new()
		add_child(b)
		b.setup(kind,20)
		_groups.append(b)
	_camera.position = Vector3(-1.,2.5,-9.6)
	_camera.look_at(Vector3(0,1.3,0))
	for clip in [0,1,2,3,4,7,8,9]:
		if clip>=7:
			_groups[7].pose(0,Transform3D(Basis(Vector3.UP,1.15).scaled(Vector3.ONE*.66),Vector3(-1.32,0,-.97)),clip,.19,.0)
			_groups[7].multimesh.visible_instance_count = 1
		for i in 3:
			var b: Batch = _groups[i]
			b.pose(0,Transform3D(Basis(Vector3.UP,-.91),Vector3(3.2-i*3.1,0.,0)),clip,.28 if i==0 else .19,.0)
			b.multimesh.visible_instance_count = 1
		await _photo("wild"+str(clip))
	for b in _groups: b.multimesh.visible_instance_count = 0
	_camera.position = Vector3(1.,1.35,-5.)
	_camera.look_at(Vector3(0,.84,0))
	for i in 2:
		_groups[2].pose(i,Transform3D(Basis(Vector3.UP,1.17 if i==0 else -1.02),Vector3(1.48-i*2.88,0,0)),5+i,.26,.0)
	_groups[2].multimesh.visible_instance_count = 2
	await _photo("howl")
	_groups[2].multimesh.visible_instance_count = 0
	_camera.position = Vector3(.3,1.66,-6.8)
	_camera.look_at(Vector3(0,.875,0))
	for i in 4:
		var b: Batch = _groups[3+i]
		b.pose(0,Transform3D(Basis(Vector3.UP,-.72),Vector3([1.98,-.45,-1.69,-2.62][i],0,-.37*i)),0,.12,.0)
		b.multimesh.visible_instance_count = 1
	await _photo("farm")
	if Omg.args.has("bench"): await _bench()
	get_tree().quit()

func _photo(title: String) -> void:
	for i in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.save_png(Omg.data_dir().path_join(title+".png"))!=OK: push_error(title)

func _bench() -> void:
	for b in _groups: b.multimesh.visible_instance_count = 0
	_camera.position = Vector3(0.,11.,-27.)
	_camera.look_at(Vector3.ZERO)
	for i in 50:
		var b: Batch = _groups[i%3]
		b.pose(i/3,Transform3D(Basis(Vector3.UP,i*2.4),Vector3((i%10-4.5)*2.6,0.,(floorf(i/10.)-2.)*3.)),i%5,i*.11)
		b.multimesh.visible_instance_count = 1+i/3
	await _photo("herd")
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var costs := [[],[]]
	for mode in [0,1,1,0,1,0,0,1]:
		for b in _groups: b.visible = mode==1
		for i in 125:
			await get_tree().process_frame
			if i>24: costs[mode].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		print("Tiere ",50*mode," Aufrufe ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	for s in costs: s.sort()
	print("GPU-Median ohne/mit 50 Tieren in ms: ",costs[0][200]," / ",costs[1][200]," Differenz ",costs[1][200]-costs[0][200])
