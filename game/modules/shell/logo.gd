class_name OmgLogo
extends Node3D
## Das Siegel bleibt auch im Logo-Studio eine eigenständige 3D-Szene.
const PARTS := ["TextType", "Ink", "Copper", "Portal", "Blood", "Crystal", "Pearl", "Silk", "Gold", "TextInk", "TextCopper", "Quill", "Horn"]
var hand: OmgBody
var pose: OmgHandPose
var halo := MeshInstance3D.new()
var parts := {}
var swirl := MeshInstance3D.new()
var pulse := 0.0
var _time := 0.0

func _init() -> void:
	var model: Node3D = load("res://modules/shell/seal.glb").instantiate()
	add_child(model)
	for key in PARTS:
		var item: MeshInstance3D = model.find_child("Seal" + key, true, false)
		var m := ShaderMaterial.new()
		m.shader = load("res://modules/shell/seal.gdshader")
		m.set_shader_parameter("grain", OmgMaterials.tex("noise"))
		m.set_shader_parameter("vista", load("res://modules/shell/valley.png"))
		m.set_shader_parameter("part", PARTS.find(key))
		item.material_override = m
		parts[key] = item
	swirl.mesh = QuadMesh.new()
	swirl.mesh.size = Vector2(1.03, 1.15)
	var magic := ShaderMaterial.new()
	magic.shader = load("res://shaders/swirl.gdshader")
	magic.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	swirl.material_override = magic
	swirl.position = Vector3(0.96, 0.481, -0.5)
	add_child(swirl)
	hand = OmgBody.make("res://assets/bodies/hand.res")
	var skin := ShaderMaterial.new()
	skin.shader = load("res://shaders/skin.gdshader")
	skin.set_shader_parameter("skin_n", OmgMaterials.tex("skin_n"))
	skin.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	hand.view.material_override = skin
	add_child(hand)
	pose = OmgHandPose.new(hand)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.10
	ring.outer_radius = 1.18
	ring.rings = 80
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = Color(4.5, 2.4, 0.52)
	ring.material = light
	halo.mesh = ring
	halo.position = Vector3(0, 3.94, -0.38)
	halo.rotation.x = 0.22
	add_child(halo)
	rest_hand()

func rest_hand() -> void:
	hand.position = Vector3(0, 10, 0)
	hand.scale = Vector3.ONE * 1.9
	hand.rotation = Vector3.ZERO
	pose.toward("drape", 1.0)
	hand.visible = false

func _process(delta: float) -> void:
	if not Omg.config.get_value("access/reduced_motion", false):
		_time += delta
	for item: MeshInstance3D in parts.values():
		item.material_override.set_shader_parameter("clock", _time)
	parts.TextType.material_override.set_shader_parameter("pulse", pulse)
	halo.position.y = 3.88 + sin(_time*1.9)*0.065
	parts.Crystal.material_override.set_shader_parameter("pulse",pulse)
	parts.Pearl.rotation.z = sin(_time*1.2)*0.019
	parts.Quill.rotation.z = parts.Pearl.rotation.z
	parts.Silk.rotation.z = -parts.Pearl.rotation.z*.42
	parts.Blood.rotation.z = parts.Silk.rotation.z
