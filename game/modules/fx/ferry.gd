extends MeshInstance3D
## Im Ortsraum des Seglers ist +Z der Bug. Die beiden Erwachsenen gehen am
## Hafen von Bord, am Heck bleibt der Schiffer. Keine Simulationspersonen.
var _family := Node3D.new()
var _foam := MeshInstance3D.new()


func _ready() -> void:
	add_child(_family)
	_on_deck(self,0,Vector3(-.14,.46,-2.31),.35,.61,0,6)
	_on_deck(_family,1,Vector3(.51,.21,1.975),.46,.12,15,0)
	_on_deck(_family,0,Vector3(-.53,.21,1.956),-.81,.39,7,0)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(13.,23.)
	sheet.subdivide_depth = 46
	sheet.subdivide_width = 32
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/bow_wave.gdshader")
	mat.render_priority = 2
	sheet.material = mat
	_foam.mesh = sheet
	_foam.extra_cull_margin = 1.
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foam)


func _on_deck(parent: Node3D, who: int, at: Vector3, yaw: float, phase: float, pose: int, job: int) -> void:
	var sailor := OmgCrowd.single(who,Color(pose,phase,phase,job),.716)
	sailor.position = at
	sailor.rotation.y = yaw
	parent.add_child(sailor)


func crossing(heading: Basis, returning: bool, progress: float, underway: bool, time: float) -> void:
	_family.visible = not returning
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	var swell := .0 if calm else 1.
	position.y = sin(time*1.1)*.12*swell+.05
	basis = (heading * Basis.from_euler(Vector3(sin(time*.9)*.035,0,sin(time*1.3)*.05)*swell)).scaled(Vector3.ONE*1.4)
	# Die Bugwelle folgt dem Wasser, auch wenn sich der Rumpf neigt.
	var strength := smoothstep(.001,.12,progress if returning else 1.-progress)
	_foam.visible = underway and strength>.01
	if _foam.visible:
		_foam.global_transform = Transform3D(heading,Vector3(position.x,0,position.z)-heading.z*5.9)
		_foam.set_instance_shader_parameter("strength",strength)
		_foam.set_instance_shader_parameter("calm",calm)
