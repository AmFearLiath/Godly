extends Node

func _ready() -> void:
	var stage := preload("res://modules/shell/choice.gd").new()
	add_child(stage)
	stage.open()
	if not Omg.args.has("probe"):
		stage.chosen.connect(func(_kind: String) -> void: stage.close(); get_tree().quit())
		stage.cancelled.connect(get_tree().quit)
		return
	assert(not OS.get_environment("OMG_DATA").is_empty())
	var log_: Array[String] = []
	stage.chosen.connect(func(kind: String) -> void: log_.append(kind))
	for tick in [[.474,"nest"],[.427,"trip"],[.815,"paw"],[.94,"apple"],[.81,"bite"]]:
		await _snap(tick[0],tick[1])
		if tick[1]=="paw": _key(KEY_RIGHT)
	assert(stage._focus==1)
	_key(KEY_ENTER)
	await _snap(.54,"jump")
	await _snap(.65,"hello")
	var then := stage._time
	await _snap(.51,"fade")
	assert(stage._time>then+.36)
	assert(log_==["ringel"])
	stage.close()
	Omg.config.set_value("access/reduced_motion",true)
	stage.open()
	await _snap(.42,"still")
	_key(KEY_ENTER)
	await get_tree().create_timer(1.09).timeout
	assert(log_==["ringel","brumm"])
	stage.close()
	print(log_)
	stage.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()


func _key(k: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)


func _snap(dt: float,id: String) -> void:
	await get_tree().create_timer(dt).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Omg.data_dir().path_join(id+".png"))
	print(id)
