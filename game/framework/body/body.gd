class_name OmgBody
extends Node3D
## Körper aus einem Netz mit Knochenangaben (siehe tools/mesh_import.gd).
##
## Posen werden als Drehungen gegenüber der Ruhelage gesetzt (`turn`), damit
## Animation, Genetik und Mimik unabhängig von der Knochenlänge arbeiten.

var mesh: ArrayMesh
var skeleton := Skeleton3D.new()
var view := MeshInstance3D.new()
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


## Drehung eines Knochens gegenüber der Ruhelage.
func turn(name: String, q: Quaternion) -> void:
	if bone.has(name):
		skeleton.set_bone_pose_rotation(bone[name], q)


func rest(name: String) -> Vector3:
	return skeleton.get_bone_global_rest(bone[name]).origin
