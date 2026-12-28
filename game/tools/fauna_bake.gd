extends SceneTree
## Liest die GLB-Animationen aus art/fauna.py. Je Tierart ein Netz mit einer
## eingebetteten Bewegungstextur. Alle 32 Schritte haben eine gemeinsame Endzeile.
const DIR := "res://assets/models/fauna/"
const CLIPS := ["idle","walk","run","eat","lie","howl","snap","dead","alert","held"]
const STEPS := 32

func _init() -> void:
	_bake.call_deferred()

func _bake() -> void:
	for species in ["deer","doe","fawn","wolf","sheep","cow","cat","dog"]:
		if not OS.get_cmdline_user_args().is_empty() and not species in OS.get_cmdline_user_args(): continue
		if not _one(species):
			push_error("Tier fehlt oder ungültig: "+species)
			quit(2)
			return
	quit()

func _one(species: String) -> bool:
	var asset: PackedScene = load(DIR+species+".glb")
	if not asset: return false
	var actor := asset.instantiate()
	root.add_child(actor)
	var skeleton: Skeleton3D = actor.find_children("*","Skeleton3D",true,false)[0]
	var model: MeshInstance3D = actor.find_children("*","MeshInstance3D",true,false)[0]
	var player: AnimationPlayer = actor.find_children("*","AnimationPlayer",true,false)[0]
	var skin := model.skin
	var count := skin.get_bind_count()
	var binds := PackedInt32Array()
	for i in count:
		var b := skeleton.find_bone(skin.get_bind_name(i)) if skin.get_bind_name(i)!=&"" else skin.get_bind_bone(i)
		if b<0: return false
		binds.append(b)
	var clips := 10 if species in ["deer","doe","fawn","wolf"] else 5
	var pixels := Image.create(count*3,clips*(STEPS+1),false,Image.FORMAT_RGBAH)
	var lengths := PackedFloat32Array()
	for k in clips:
		var clip: String = "idle" if species!="wolf" and k in [5,6] else CLIPS[k]
		if not player.has_animation(clip):
			print(player.get_animation_list())
			return false
		var duration := player.get_animation(clip).length
		lengths.append(duration)
		player.play(clip)
		for j in STEPS+1:
			player.seek(float(j%STEPS)*duration/STEPS,true)
			for i in count:
				var p := skeleton.get_bone_global_pose(binds[i])*skin.get_bind_pose(i)
				if not p.is_finite(): return false
				for z in 3:
					pixels.set_pixel(i*3+z,k*(STEPS+1)+j,Color(p.basis.x[z],p.basis.y[z],p.basis.z[z],p.origin[z]))
	var src := model.mesh.surface_get_arrays(0)
	var joint := PackedByteArray()
	for i in src[Mesh.ARRAY_VERTEX].size():
		var color: Color = src[Mesh.ARRAY_COLOR][i]
		var skin_point := color.g>.62 and color.r<.01 and color.b<.01
		joint.append_array(PackedByteArray([src[Mesh.ARRAY_BONES][4*i],src[Mesh.ARRAY_BONES][4*i+1],
			roundi(src[Mesh.ARRAY_WEIGHTS][4*i+1]*255.),255 if skin_point else 0]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:
		arrays[k] = src[k]
	arrays[Mesh.ARRAY_CUSTOM0] = joint
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/fauna.gdshader")
	mat.set_shader_parameter("breed",["cow","sheep","dog","cat"].find(species)+1)
	mat.set_shader_parameter("span",{"cow":1.45,"sheep":.83,"dog":.55,"cat":.325}.get(species,1.))
	mat.set_shader_parameter("motion",ImageTexture.create_from_image(pixels))
	mesh.surface_set_material(0,mat)
	mesh.custom_aabb = mesh.get_aabb().grow(.88)
	mesh.set_meta("lengths",lengths)
	actor.queue_free()
	print(species," ",count," Gelenke ",lengths," ",mesh.get_aabb())
	return ResourceSaver.save(mesh,DIR+species+".res",ResourceSaver.FLAG_COMPRESS)==OK
