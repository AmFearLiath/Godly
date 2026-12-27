extends MultiMeshInstance3D
## Ein gemeinsamer Schwarm für die Luft vor der Kamera. Die Orte im Shader
## bleiben beim Verschieben der Kamera in der Welt verankert.
var _mat := ShaderMaterial.new()


func _ready() -> void:
	var plane := QuadMesh.new()
	_mat.shader = preload("res://shaders/drift.gdshader")
	plane.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = plane
	mm.instance_count = 1600
	for i in mm.instance_count: mm.set_instance_transform(i,Transform3D.IDENTITY)
	multimesh = mm
	custom_aabb = AABB(Vector3(-48,-142,-48),Vector3(96,210,96))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hide()
	_mark_trees.call_deferred()


## Ein Material für alle Immergrünen, auch auf den vereinfachten Fernmodellen.
func _mark_trees() -> void:
	var flora := Omg.mod("flora")
	if flora==null or not is_inside_tree() or Omg.world.is_empty(): return
	var green: ShaderMaterial
	for species in ["pine","snowpine","palm"]:
		var id: int = flora.kinds.find(species)
		if id<0: continue
		for lod in 3:
			var model: Mesh = flora.mesh(id,lod)
			if not model: continue
			for i in model.get_surface_count():
				var m := model.surface_get_material(i)
				if not m is ShaderMaterial or m.resource_name!="leaf": continue
				if green==null:
					green = m.duplicate()
					green.set_shader_parameter("evergreen",true)
				model.surface_set_material(i,green)


func update_air(cam: Camera3D, weights: Vector4, height: float, calm: bool) -> void:
	var snow := weights.w
	if calm: weights = Vector4(.0,.0,.0,.35*snow)
	visible = cam!=null and height<92. and weights.length_squared()>.001
	if not visible: return
	var size := int(Omg.config.get_value("graphics/quality"))
	var density: float = [.24,.46,.78,1.][size]
	multimesh.visible_instance_count = int((320.+1278.*snow)*density*(.27 if calm else 1.))
	global_position = cam.global_position-cam.global_basis.z*clampf(height*1.35,7.,64.)
	_mat.set_shader_parameter("air",weights)
	_mat.set_shader_parameter("slow",.41 if calm else 1.)
