class_name OmgSigns
extends Node3D
## Zeigt in der Welt, worum es gerade geht: eine Lichtsäule über dem Ziel und goldene Zeiger über den
## Dingen, die man dorthin bringen soll. Nur Bild, die Simulation weiß davon nichts.

const GOLD := Color(1.0, 0.82, 0.4)
const BLUE := Color(0.55, 0.8, 1.0)
const BERRY := Color(1.0, 0.45, 0.55)

var quests: OmgModule
var food := 0.0                         ## so lange zeigen Zeiger noch auf Beeren
var _beam: MeshInstance3D
var _pins: MultiMeshInstance3D
var _at: Array = []
var _due := 0.0


func _ready() -> void:
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.9
	c.bottom_radius = 0.9
	c.height = 70.0
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 16
	_beam.mesh = c
	_beam.material_override = ShaderMaterial.new()
	_beam.material_override.shader = preload("res://modules/quests/beam.gdshader")
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	add_child(_beam)
	_pins = MultiMeshInstance3D.new()
	_pins.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _pin()
	mm.instance_count = 8
	mm.visible_instance_count = 0
	_pins.multimesh = mm
	_pins.material_override = ShaderMaterial.new()
	_pins.material_override.shader = preload("res://modules/quests/pin.gdshader")
	_pins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pins.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	add_child(_pins)


## Geschliffener Zeiger, Spitze unten, dazu ein Ring am Boden. UV.x trennt beide im Shader.
func _pin() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a := i * TAU / 4.0
		var b := a + TAU / 4.0
		var p := Vector3(cos(a), 0, sin(a)) * 0.42
		var q := Vector3(cos(b), 0, sin(b)) * 0.42
		var n := Vector3(cos(a + TAU / 8.0), 0.35, sin(a + TAU / 8.0)).normalized()
		for t: Array in [[p, q, Vector3(0, 0.42, 0), n], [q, p, Vector3(0, -1.15, 0), Vector3(n.x, -0.3, n.z)]]:
			for k in 3:
				st.set_normal(t[3])
				st.set_uv(Vector2(0, t[k].y))
				st.add_vertex(t[k])
	for i in 24:
		var a := i * TAU / 24.0
		var b := a + TAU / 24.0
		for t: Array in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(1, t[1]))
			st.add_vertex(Vector3(cos(t[0]), 0, sin(t[0])) * lerpf(0.72, 1.0, t[1]))
	return st.commit()


func _process(delta: float) -> void:
	food = maxf(food - delta, 0.0)
	var id: String = quests.open.keys()[0] if quests.go and not quests.open.is_empty() else ""
	var goal: Vector3 = quests.mark(id) if id != "" else Vector3.INF
	_beam.visible = goal.is_finite()
	if _beam.visible:
		_beam.global_position = goal + Vector3.UP * 35.0
		_beam.material_override.set_shader_parameter("tint", BLUE if quests.data[id].get("side", false) else GOLD)
	_due -= delta
	if _due <= 0.0:
		_due = 0.35
		var what: String = quests.fetch(id) if id != "" else ""
		_at = quests.sources(what if what != "" else "berry" if food > 0.0 else "")
		_pins.material_override.set_shader_parameter("tint", BERRY if what in ["", "berry"] else GOLD)
	var cam := get_viewport().get_camera_3d()
	_pins.multimesh.visible_instance_count = mini(_at.size(), 8) if cam != null else 0
	var still: bool=Omg.config.get_value("access/reduced_motion")
	_pins.material_override.set_shader_parameter("calm",still)
	_beam.material_override.set_shader_parameter("calm",still)
	for i in _pins.multimesh.visible_instance_count:
		var p: Vector3 = _at[i]
		# Aus der Ferne wachsen die Zeiger mit, sonst gingen sie zwischen den Bäumen unter.
		var big := clampf(cam.global_position.distance_to(p) * 0.028, 1.0, 5.0)
		_pins.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * big), p))
