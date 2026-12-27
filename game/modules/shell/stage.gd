class_name OmgStage
extends Node3D
## Logo, Hand und Berater bleiben beim Übergang im selben Bühnenraum.

const DEPTH := 10.0

var logo := OmgLogo.new()
var good: OmgAdvisor
var bad: OmgAdvisor
var _flowers: Array = [[],[],[],[],[]]
var flames: Array[MeshInstance3D] = []
var burn := 0.0                         ## Zustand der Blumen: 0 frisch, 1 verkohlt
var fire := 0.0
var punch := 0.0                        ## kurzer Schlag, wenn der Titel gerufen wird
var corner := 0.0                       ## 0 Bildmitte, 1 oben mittig im Menü

var _petals: Array[StandardMaterial3D] = []
var _warm := OmniLight3D.new()
var _red := OmniLight3D.new()
var reveal := 1.0
var close_up := 0.0
var _shine := MeshInstance3D.new()
var _match := MeshInstance3D.new()
var _idle := 0.0
var _t := 0.0


func _init() -> void:
	add_child(logo)
	good = OmgAdvisor.make("engel", 9)
	bad = OmgAdvisor.make("kobold", 9)
	good.position = Vector3(12, 5, -2)
	bad.position = Vector3(-12, 5, -2)
	for a in [good, bad]:
		a.scale = Vector3.ONE * 0.95
		add_child(a)
	_plant()
	_shine.mesh = QuadMesh.new()
	_shine.mesh.size = Vector2.ONE*.78
	var glint := ShaderMaterial.new()
	glint.shader = load("res://modules/shell/glint.gdshader")
	_shine.material_override = glint
	add_child(_shine)
	_match.mesh = flames.front().mesh
	_match.rotation.y = PI
	_match.scale = Vector3.ONE*.44
	_match.material_override = flames.front().material_override
	add_child(_match)
	for l in [[_warm, Color(1.0, 0.80, 0.50), Vector3(4.5, 4.0, -5.5)], [_red, Color(1.0, 0.28, 0.12), Vector3(-5.0, 0.5, -4.0)]]:
		l[0].light_color = l[1]
		l[0].position = l[2]
		add_child(l[0])


func _ready() -> void:
	for n in find_children("*", "GeometryInstance3D", true, false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Blumen und Efeu am linken Flügel, dazu Flammen, die später hineingreifen.
func _plant() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var petal := SphereMesh.new()
	petal.radius = 0.5
	petal.height = 1.0
	petal.radial_segments = 10
	petal.rings = 5
	for c in [Color(0.52, 0.30, 0.85), Color(0.96, 0.90, 0.98), Color(0.98, 0.62, 0.72), Color(0.95, 0.75, 0.25), Color(0.16, 0.36, 0.10)]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.65
		m.set_meta("fresh", c)
		_petals.append(m)
	for i in 34:
		var a := lerpf(2.55, 4.35, rng.randf())
		var at := Vector3(-cos(a) * 3.57 + rng.randf_range(-0.16, 0.16), 0.95 + sin(a) * 2.75 + rng.randf_range(-0.16, 0.16), -0.44)
		var size := rng.randf_range(0.11, 0.19)
		for l in 3:
			_part(at + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0.3) * size * 0.9, Vector3(0.9, 0.42, 0.14) * size * 1.6, rng.randf() * TAU, 4)
		var tone := rng.randi() % 3
		for l in 5:
			var w := TAU * l / 5.0
			_part(at + Vector3(cos(w), sin(w), -0.4) * size * 0.55, Vector3(0.85, 0.55, 0.22) * size, w, tone)
		_part(at + Vector3(0, 0, -0.45) * size, Vector3.ONE * size * 0.42, 0.0, 3)
	# Die Blüten bleiben über die fünf Materialien einzeln färbbar.
	for tone in _petals.size():
		var bed := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = petal
		mm.instance_count = _flowers[tone].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,_flowers[tone][i])
		bed.multimesh = mm
		bed.material_override = _petals[tone]
		add_child(bed)
	var flame := QuadMesh.new()
	flame.size = Vector2(0.93, 1.29)
	flame.center_offset = Vector3(0, 0.55, 0)
	for i in 9:
		var f := MeshInstance3D.new()
		f.mesh = flame
		var m := ShaderMaterial.new()
		m.shader = load("res://modules/shell/wick.gdshader")
		m.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
		m.set_shader_parameter("shift", i * 0.37)
		f.material_override = m
		var a := lerpf(4.1, 2.85, i / 8.0)
		f.position = Vector3(-cos(a) * 3.56, 0.85 + sin(a) * 2.71, -0.73)
		f.rotation.y = PI
		f.visible = false
		add_child(f)
		flames.append(f)


func _part(at: Vector3, size: Vector3, turn: float, tone: int) -> void:
	_flowers[tone].append(Transform3D(Basis(Vector3.BACK, turn).scaled_local(size), at))


func _process(delta: float) -> void:
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	if not calm:
		_t += delta
	var cam: Camera3D = get_parent()
	var view := get_viewport().get_visible_rect().size
	var high := DEPTH * tan(deg_to_rad(cam.fov * 0.5))
	var wide := high * view.x / view.y
	var s := smoothstep(0.0, 1.0, corner)
	var full := minf(high / 4.65, wide / 8.15)
	var small := minf(high / 9.84, wide / 14.0)
	var k := lerpf(full, small, s)
	punch = maxf(punch - delta * 1.6, 0.0)
	k *= (1.0 if calm else lerpf(.56,1.,reveal))
	k *= 1.0 + 0.06 * punch * punch
	scale = Vector3.ONE * k
	logo.pulse = punch
	position = Vector3(2.61*close_up, high * 0.53*s - (.95-.32*close_up)*k + sin(_t*.83)*.047*k, -DEPTH+1.34*close_up)
	rotation = Vector3(.018*sin(_t*.72), PI + (0. if calm else (1.-reveal)*.65) + (.038-.018*s)*sin(_t*.57), 0)
	if corner>=.98:
		_idle += delta if not calm else 0.
		var entrance := smoothstep(0.,1.15,_idle) if not calm else 1.
		for a in [good,bad]:
			var sign_ := 1. if a==good else -1.
			a.visible = true
			a.flying = not calm
			a.look_at_ = Vector3.INF
			var z := -1.65
			var factor := (DEPTH+z*k)/DEPTH/k
			a.position = Vector3(sign_*wide*factor*lerpf(1.38,.715,entrance),-high*factor*.72-position.y/k+sin(_t*1.6+sign_)*.14,z)
			a.scale = Vector3.ONE*high*factor*.295
			a.rotation = Vector3(0,sign_*.86,.04*sin(_t*1.3))
	else:
		_idle = 0.
	_shine.visible = good.visible and good.halo_in_hand>.75 and not calm
	if _shine.visible:
		_shine.global_position = good.halo.global_position + Vector3(.055,.016,.085)
		_shine.rotation.z = _t*3.
		_shine.scale = Vector3.ONE*(.64+.29*sin(_t*11.))
	_match.visible = bad.visible and bad.gesture=="torch" and fire<.5
	if _match.visible:
		_match.global_position = bad.hand_at()
		_match.material_override.set_shader_parameter("clock",_t)
	_red.position.x = lerpf(-5.,3.55,fire)
	for l in [[_warm, 1.5], [_red, 1.1 + 6.*fire]]:
		l[0].omni_range = 13.0 * k
		l[0].light_energy = l[1] * k * k
	for m in _petals:
		m.albedo_color = (m.get_meta("fresh") as Color).lerp(Color(0.05, 0.04, 0.035), burn)
	for i in flames.size():
		var f := clampf(fire * 9.0 - i, 0.0, 1.0)
		flames[i].visible = f > 0.01
		if flames[i].visible:
			flames[i].material_override.set_shader_parameter("clock",_t)
		flames[i].scale = Vector3(1, maxf(f, 0.01), 1) * (0.8 + 0.25 * sin(i * 2.3))
