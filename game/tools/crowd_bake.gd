extends SceneTree
## Backt Bewohnerfiguren: Netze mit Knochendaten in CUSTOM und eine Bewegungstextur.
## Aufruf: sh tools/bewohner.sh   (liest art/out/crowd_*.glb und eine AnimationLibrary)

const CLIPS := ["idle-subtle", "walk-relaxed", "jog", "chop-tree", "farm-harvest", "hammering", "pray", "idle-talking", "consume", "cheer-two-arms", "sit-ground-crying", "walk", "sleeping", "jump-air", "dance-simple", "greeting",
	"work-farmer","work-mason","work-crafter","work-priest","work-guard",
	"carry-food","carry-wood","carry-stone","draw-water","strike","panic-run",
	"held-wriggle","axe-swing","build-hammer","scout-jog","scout-rest","fish-cast","fish-wait","net-haul"]
const FPS := 20.0


func _init() -> void:
	# Erst wenn der Baum läuft, rechnet das Skelett Haltungen neu.
	_bake.call_deferred()


func _bake() -> void:
	var a := OS.get_cmdline_user_args()
	# Die ersten 16 Bewegungen liegen im Projekt. Für Änderungen an den
	# Handgriffen genügt daher -- extend, ohne externe Animationsbibliothek.
	if a.size()==1 and a[0]=="extend":
		var pic: Texture2D = load("res://assets/crowd/bones.res")
		_export(pic.get_image(),JSON.parse_string(FileAccess.get_file_as_string("res://assets/crowd/clips.json")))
		return
	var lib: AnimationLibrary = ResourceLoader.load(a[1])
	var rows: Array[PackedVector4Array] = []
	var info: Array = []
	for who in ["man", "woman", "child"]:
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		doc.append_from_file("%s/crowd_%s.glb" % [a[0], who], st)
		var scene := doc.generate_scene(st)
		root.add_child(scene)
		var skel: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
		var used := PackedStringArray()
		for lod in 3:
			var mi: MeshInstance3D = scene.find_child("%s_%d" % [who, lod], true, false)
			_mesh(mi, skel, used, "res://assets/crowd/%s_%d.res" % [who, lod])
		if who == "man":
			for c in CLIPS.slice(0,16):
				var an := lib.get_animation(c)
				var n := maxi(2, roundi(an.length * FPS))
				info.append([rows.size(), n, an.length, c, _stride(skel, an)])
				for f in n:
					rows.append(_frame(skel, an, an.length * f / n))
		scene.queue_free()
	var img := Image.create(NAMES.size() * 3, rows.size(), false, Image.FORMAT_RGBAH)
	for y in rows.size():
		for x in rows[y].size():
			var v := rows[y][x]
			img.set_pixel(x, y, Color(v.x, v.y, v.z, v.w))
	_export(img,info)


func _export(img: Image, info: Array) -> void:
	var out := preload("res://tools/work_pose.gd").bake(img,info,CLIPS,FPS)
	for y in out.get_height():
		for x in out.get_width():
			var v := out.get_pixel(x,y)
			if not Vector4(v.r,v.g,v.b,v.a).is_finite():
				push_error("Ungültiges Gelenk in Zeile "+str(y))
				quit(2)
				return
	var err := ResourceSaver.save(ImageTexture.create_from_image(out),"res://assets/crowd/bones.res",ResourceSaver.FLAG_COMPRESS)
	if err!=OK:
		quit(err)
		return
	var file := FileAccess.open("res://assets/crowd/clips.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(info))
	print("%d Bewegungen, %d Zeilen, %d Gelenke" % [info.size(),out.get_height(),out.get_width()/3])
	quit()


const NAMES := ["root", "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "thigh_l", "calf_l", "foot_l", "ball_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r", "thigh_r", "calf_r", "foot_r", "ball_r"]


func _mesh(mi: MeshInstance3D, skel: Skeleton3D, _used: PackedStringArray, path: String) -> void:
	var a := mi.mesh.surface_get_arrays(0)
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	var per: int = a[Mesh.ARRAY_BONES].size() / n
	var bi := PackedByteArray()
	var bw := PackedFloat32Array()
	for i in n:
		var sum := 0.0
		var pairs: Array = []
		for k in per:
			var w: float = a[Mesh.ARRAY_WEIGHTS][i * per + k]
			if w > 0.0:
				var b: int = a[Mesh.ARRAY_BONES][i * per + k]
				pairs.append([w, maxi(0, NAMES.find(mi.skin.get_bind_name(b) if mi.skin.get_bind_name(b) != &"" else skel.get_bone_name(mi.skin.get_bind_bone(b))))])
		pairs.sort_custom(func(x, y): return x[0] > y[0])
		pairs = pairs.slice(0, 4)
		for q in pairs:
			sum += q[0]
		for k in 4:
			bi.append(pairs[k][1] if k < pairs.size() else 0)
			bw.append(pairs[k][0] / sum if k < pairs.size() else 0.0)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	# Punkte in Ruhelage des Skeletts; die Bindung hebt sich in der Textur auf.
	out[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
	out[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
	out[Mesh.ARRAY_COLOR] = a[Mesh.ARRAY_COLOR]
	out[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	out[Mesh.ARRAY_CUSTOM0] = bi
	out[Mesh.ARRAY_CUSTOM1] = bw
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.custom_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 2.4, 2))
	DirAccess.make_dir_recursive_absolute("res://assets/crowd")
	ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d Punkte, %d Dreiecke, Höhe %.2f" % [path.get_file(), n, a[Mesh.ARRAY_INDEX].size() / 3, mi.mesh.get_aabb().size.y])


## Strecke je Umlauf in Metern: so weit schiebt der stehende Fuß den Körper voran.
func _stride(skel: Skeleton3D, an: Animation) -> float:
	var way := 0.0
	var old: Array = []
	for f in 61:
		_pose(skel, an, an.length * f / 60.0)
		var now: Array = []
		for k in ["ball_l", "ball_r"]:
			now.append(_global(skel, skel.find_bone(k)).origin)
		if old.size() > 0:
			var low := 0 if now[0].y < now[1].y else 1
			way += maxf(old[low].z - now[low].z, 0.0)
		old = now
	return snappedf(way, 0.001)


## Lage eines Knochens aus der ganzen Kette, unabhängig vom Zwischenspeicher des Skeletts.
func _global(skel: Skeleton3D, b: int) -> Transform3D:
	var x := skel.get_bone_pose(b)
	var p := skel.get_bone_parent(b)
	while p >= 0:
		x = skel.get_bone_pose(p) * x
		p = skel.get_bone_parent(p)
	return x


func _pose(skel: Skeleton3D, an: Animation, t: float) -> void:
	skel.reset_bone_poses()
	for i in an.get_track_count():
		var b := skel.find_bone(an.track_get_path(i).get_concatenated_subnames())
		if b < 0:
			continue
		match an.track_get_type(i):
			Animation.TYPE_POSITION_3D: skel.set_bone_pose_position(b, an.position_track_interpolate(i, t))
			Animation.TYPE_ROTATION_3D: skel.set_bone_pose_rotation(b, an.rotation_track_interpolate(i, t))


func _frame(skel: Skeleton3D, an: Animation, t: float) -> PackedVector4Array:
	_pose(skel, an, t)
	var out := PackedVector4Array()
	for k in NAMES:
		var b := skel.find_bone(k)
		var m := _global(skel, b) * skel.get_bone_global_rest(b).affine_inverse()
		for r in 3:
			out.append(Vector4(m.basis.x[r], m.basis.y[r], m.basis.z[r], m.origin[r]))
	return out
