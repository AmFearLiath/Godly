class_name OmgBody
extends Node3D
## Körper aus einem Netz mit Knochenangaben (siehe tools/mesh_import.gd).
##
## Posen werden als Drehungen gegenüber der Ruhelage gesetzt (`turn`), damit
## Animation, Genetik und Mimik unabhängig von der Knochenlänge arbeiten.

var mesh: ArrayMesh
var skeleton := Skeleton3D.new()
var view := MeshInstance3D.new()
var fell: MeshInstance3D                ## lange Strähnen, falls der Körper welche hat
var shade: MeshInstance3D               ## Schattenwurf anstelle der vielen Fellschalen
var bone: Dictionary = {}


static func make(path: String) -> OmgBody:
	var b := OmgBody.new()
	b.setup(load(path))
	return b


func setup(m: ArrayMesh) -> void:
	mesh = m
	add_child(skeleton)
	var pos: PackedVector3Array = m.get_meta("joint_pos")
	var par: PackedInt32Array = m.get_meta("joint_parent")
	var names: PackedStringArray = m.get_meta("joints")
	for i in names.size():
		skeleton.add_bone(names[i])
		bone[names[i]] = i
	for i in names.size():
		if par[i] >= 0:
			skeleton.set_bone_parent(i, par[i])
		skeleton.set_bone_rest(i, Transform3D(Basis(), pos[i] - (pos[par[i]] if par[i] >= 0 else Vector3.ZERO)))
	skeleton.reset_bone_poses()
	view.mesh = m
	skeleton.add_child(view)
	view.skin = skeleton.create_skin_from_rest_transforms()
	view.skeleton = NodePath("..")


## Hängt lange Fellsträhnen an dasselbe Skelett. Schatten wirft nur ein einfaches Abbild des
## Körpers, denn jede Schale und jede Strähne einzeln wäre in vier Schattenstufen viel zu teuer.
func add_fell(path: String) -> void:
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.lod_bias = 0.5
	shade = MeshInstance3D.new()
	shade.mesh = mesh
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.lod_bias = 0.35
	shade.material_override = OmgFur.shade()
	skeleton.add_child(shade)
	shade.skin = view.skin
	shade.skeleton = NodePath("..")
	fell = MeshInstance3D.new()
	fell.mesh = load(path)
	fell.material_override = OmgFur.strands()
	fell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skeleton.add_child(fell)
	fell.skin = view.skin
	fell.skeleton = NodePath("..")


## Mimik- oder Genform an Körper und Strähnen zugleich.
func shape(index: int, value: float) -> void:
	view.set_blend_shape_value(index, value)
	if fell != null:
		fell.set_blend_shape_value(index, value)
		shade.set_blend_shape_value(index, value)


## Shaderwert dieses einen Körpers, ebenfalls an beiden Netzen.
func paint(name: String, value: Variant) -> void:
	view.set_instance_shader_parameter(name, value)
	if fell != null:
		fell.set_instance_shader_parameter(name, value)


## Drehung eines Knochens gegenüber der Ruhelage.
func turn(name: String, q: Quaternion) -> void:
	if bone.has(name):
		skeleton.set_bone_pose_rotation(bone[name], q)


func rest(name: String) -> Vector3:
	return skeleton.get_bone_global_rest(bone[name]).origin
