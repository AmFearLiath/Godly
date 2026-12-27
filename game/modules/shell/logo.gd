class_name OmgLogo
extends Node3D
## Das Logo als Szene: Schriftzug, Rahmen, Flügel, Heiligenschein und ruhende Hand.

var mesh := MeshInstance3D.new()
var hand: OmgBody
var pose: OmgHandPose
var halo: MeshInstance3D
var skin := ShaderMaterial.new()
var stone := ShaderMaterial.new()


func _init() -> void:
	mesh.mesh = load("res://assets/bodies/logo.res")
	stone.shader = load("res://shaders/logo.gdshader")
	stone.set_shader_parameter("stone_a", OmgMaterials.tex("stone_a"))
	stone.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	mesh.set_surface_override_material(0, stone)
	var gold := ShaderMaterial.new()
	gold.shader = load("res://shaders/logo_gold.gdshader")
	gold.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	mesh.set_surface_override_material(1, gold)
	var swirl := MeshInstance3D.new()
	swirl.mesh = QuadMesh.new()
	swirl.mesh.size = Vector2(1.15, 1.25)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/swirl.gdshader")
	sm.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	swirl.material_override = sm
	swirl.position = Vector3(0.92, 0.58, -0.05)
	add_child(swirl)
	for i in 2:
		var w := ShaderMaterial.new()
		w.shader = load("res://shaders/wing.gdshader")
		w.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
		w.set_shader_parameter("kind", i)
		w.set_shader_parameter("tint", Color(0.96, 0.94, 0.9) if i == 0 else Color(0.42, 0.07, 0.05))
		mesh.set_surface_override_material(2 + i, w)
	add_child(mesh)
	hand = OmgBody.make("res://assets/bodies/hand.res")
	skin.shader = load("res://shaders/skin.gdshader")
	skin.set_shader_parameter("skin_n", OmgMaterials.tex("skin_n"))
	skin.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	hand.view.material_override = skin
	add_child(hand)
	pose = OmgHandPose.new(hand)
	halo = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.86
	ring.outer_radius = 0.95
	ring.rings = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(2.6, 1.7, 0.6)
	ring.material = m
	halo.mesh = ring
	halo.position = Vector3(0, 4.75, 0.9)
	halo.rotation.x = 0.28
	add_child(halo)
	rest_hand()


## Hand liegt wie im Vorbild von hinten auf dem Schriftzug, die Finger greifen über die Kante.
func rest_hand() -> void:
	hand.transform = Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0.05, 3.62, 1.35)).scaled_local(Vector3.ONE * 2.1)
	pose.toward("drape", 1.0)
