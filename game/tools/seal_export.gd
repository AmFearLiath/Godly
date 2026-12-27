extends Node
## Transparente Markenfamilie aus denselben Netzen und Materialien wie im Spiel.
## Ein neuer Unterordner verhindert, dass ein Arbeitsstand Ã¼berschrieben wird.

func _ready() -> void:
	var dir := ProjectSettings.globalize_path("res://../ausgabe/seal-%d" % int(Time.get_unix_time_from_system()))
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		get_tree().quit(1)
		return
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(2048,1200)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.environment = Environment.new()
	lens.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	lens.environment.tonemap_white = 2.45
	view.add_child(lens)
	var logo := OmgLogo.new()
	logo.rotation.y = PI
	logo.position.z = -14.
	view.add_child(logo)
	logo.set_process(false)
	var edition := {"master":Vector2.ZERO,"divine":Vector2.RIGHT,"infernal":Vector2.DOWN,
		"mortal":Vector2.ZERO,"emblem":Vector2.ZERO,"wordmark":Vector2.ZERO,"mark":Vector2.ZERO}
	for key: String in edition:
		var words := key=="wordmark"
		var mark := key=="mark"
		var emblem := key=="emblem" or mark
		view.size = Vector2i(1024,1024) if mark else Vector2i(2048,920 if words else 1200)
		lens.size = 4.06 if words else (8.75 if mark else 7.3)
		lens.position.y = 1.04 if words else .99
		Omg.look.aim(edition[key].x,edition[key].y,true)
		for part: String in logo.parts:
			var type := part.begins_with("Text")
			logo.parts[part].visible = (type and not emblem) or (not type and not words and (not mark or part not in ["Pearl","Silk","Blood","Quill","Horn"]))
		logo.halo.visible = not words
		logo.swirl.visible = not emblem
		logo.parts.Portal.material_override.set_shader_parameter("plain",emblem)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := view.get_texture().get_image()
		img.fix_alpha_edges()
		for w in ([1024,512,256,128,64,32] if mark else [2048,1024,512]):
			img.resize(w,roundi(w*float(view.size.y)/view.size.x),Image.INTERPOLATE_LANCZOS)
			if img.save_png(dir.path_join("%s-%d.png" % [key,w]))!=OK:
				get_tree().quit(1)
				return
	if not _icons(dir):
		get_tree().quit(7)
		return
	print(dir)
	get_tree().quit()


## PNG-komprimierter Windows-Container, pro Größe ein eigener Eintrag.
func _icons(dir: String) -> bool:
	var texture: Texture2D = load("res://modules/shell/sigil.svg")
	var sizes := [256,128,64,48,32,24,16]
	var ico := FileAccess.open(dir.path_join("OhMyGods.ico"),FileAccess.WRITE)
	if not ico:
		return false
	ico.store_16(0)
	ico.store_16(1)
	ico.store_16(sizes.size())
	var data := PackedByteArray()
	for size: int in sizes:
		var img := texture.get_image()
		img.resize(size,size,Image.INTERPOLATE_LANCZOS)
		var png := img.save_png_to_buffer()
		if png.is_empty() or img.save_png(dir.path_join("icon-%d.png" % size))!=OK:
			return false
		ico.store_8(size%256)
		ico.store_8(size%256)
		ico.store_16(0)
		ico.store_16(1)
		ico.store_16(32)
		ico.store_32(png.size())
		ico.store_32(6+16*sizes.size()+data.size())
		data.append_array(png)
	ico.store_buffer(data)
	ico.close()
	return true
