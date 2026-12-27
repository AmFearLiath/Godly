extends Node3D
## Lichtsäule über einem Ort des Geschehens: aus der Ferne sichtbar, aus der Nähe kaum.

const HIGH := 70.0

var alerts: OmgAlerts
var _lights: Dictionary = {}
var _mesh: CylinderMesh
var _mat: ShaderMaterial


func _ready() -> void:
	_mesh = CylinderMesh.new()
	_mesh.top_radius = 1.0
	_mesh.bottom_radius = 1.0
	_mesh.height = HIGH
	_mesh.radial_segments = 12
	_mesh.rings = 0
	_mesh.cap_top = false
	_mesh.cap_bottom = false
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/beacon.gdshader")
	_mesh.material = _mat


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if alerts.list.is_empty() and _lights.is_empty(): return
	_mat.set_shader_parameter("still", 1.0 if Omg.config.get_value("access/reduced_motion") else 0.0)
	for id in _lights.keys():
		if not alerts.on() or not alerts.list.has(id) or alerts.list[id].level < 1:
			_lights[id].queue_free()
			_lights.erase(id)
	for id in alerts.list if alerts.on() else {}:
		var a: Dictionary = alerts.list[id]
		if a.level < 1:
			continue
		if not _lights.has(id):
			var n := MeshInstance3D.new()
			n.mesh = _mesh
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			add_child(n)
			n.position = a.pos + Vector3.UP * HIGH * 0.5
			_lights[id] = n
		var n: MeshInstance3D = _lights[id]
		n.position = n.position.lerp(a.pos + Vector3.UP * HIGH * 0.5, 0.2)
		var far := cam.global_position.distance_to(a.pos)
		var wide := clampf(far * 0.018, 1.4, 8.0)
		n.scale = Vector3(wide, 1.0, wide)
		n.visible = far > 45.0
		var tint: Color = {"bad": Color("ff5a35"), "good": Color("8fe07a")}.get(a.tone, Color("ffc85a"))
		n.set_instance_shader_parameter("tint", Color(tint, smoothstep(45.0, 130.0, far) * (0.34 if a.level > 1 else 0.22)))
