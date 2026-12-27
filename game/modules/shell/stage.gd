class_name OmgStage
extends Node3D
## Kleine Bühne vor der Kamera: Logo, Hand und Berater. Dieselbe Welt liegt dahinter,
## deshalb gehen Intro, Hauptmenü und Spiel ohne Schnitt ineinander über.

const DEPTH := 6.0

var logo := OmgLogo.new()
var good: OmgAdvisor
var bad: OmgAdvisor
var flowers: Array[MeshInstance3D] = []
var flames: Array[MeshInstance3D] = []
var burn := 0.0                         ## Zustand der Blumen: 0 frisch, 1 verkohlt
var fire := 0.0
var punch := 0.0                        ## kurzer Schlag, wenn der Titel gerufen wird
var corner := 0.0                       ## 0 Bildmitte, 1 oben links im Menü

var _petals: Array[StandardMaterial3D] = []
var _warm := OmniLight3D.new()
var _red := OmniLight3D.new()
var _t := 0.0


func _init() -> void:
	add_child(logo)
	good = OmgAdvisor.make("engel", 14)
	bad = OmgAdvisor.make("kobold", 14)
	good.position = Vector3(12, 5, -2)
	bad.position = Vector3(-12, 5, -2)
	for a in [good, bad]:
		a.scale = Vector3.ONE * 0.95
		add_child(a)
	_plant()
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
		var at := Vector3(-cos(a) * 3.80 + rng.randf_range(-0.16, 0.16), 0.95 + sin(a) * 2.12 + rng.randf_range(-0.16, 0.16), rng.randf_range(-0.12, 0.10))
		var size := rng.randf_range(0.11, 0.19)
		for l in 3:
			_part(petal, at + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0.3) * size * 0.9, Vector3(0.9, 0.42, 0.14) * size * 1.6, rng.randf() * TAU, 4)
		var tone := rng.randi() % 3
		for l in 5:
			var w := TAU * l / 5.0
			_part(petal, at + Vector3(cos(w), sin(w), -0.4) * size * 0.55, Vector3(0.85, 0.55, 0.22) * size, w, tone)
		_part(petal, at + Vector3(0, 0, -0.45) * size, Vector3.ONE * size * 0.42, 0.0, 3)
	var flame := QuadMesh.new()
	flame.size = Vector2(0.9, 1.4)
	flame.center_offset = Vector3(0, 0.55, 0)
	for i in 9:
		var f := MeshInstance3D.new()
		f.mesh = flame
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/stage_fire.gdshader")
		m.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
		m.set_shader_parameter("shift", i * 0.37)
		f.material_override = m
		var a := lerpf(2.7, 4.2, i / 8.0)
		f.position = Vector3(-cos(a) * 3.75, 0.85 + sin(a) * 2.1, -0.32)
		f.rotation.y = PI
		f.visible = false
		add_child(f)
		flames.append(f)


func _part(mesh: Mesh, at: Vector3, size: Vector3, turn: float, tone: int) -> void:
	var p := MeshInstance3D.new()
	p.mesh = mesh
	p.material_override = _petals[tone]
	p.transform = Transform3D(Basis(Vector3.BACK, turn).scaled_local(size), at)
	add_child(p)
	flowers.append(p)


func _process(delta: float) -> void:
	_t += delta
	var cam: Camera3D = get_parent()
	var view := get_viewport().get_visible_rect().size
	var high := DEPTH * tan(deg_to_rad(cam.fov * 0.5))
	var wide := high * view.x / view.y
	var s := smoothstep(0.0, 1.0, corner)
	# Beide Grenzen beachten, damit das Logo auch auf schmalen Bildschirmen ganz zu sehen ist.
	var full := minf(high * 2.0 / 8.4, wide * 2.0 / 12.6)
	var small := minf(high * 2.0 / 21.0, wide * 2.0 / 35.0)
	var k := lerpf(full, small, s)
	punch = maxf(punch - delta * 1.6, 0.0)
	k *= 1.0 + 0.16 * punch * punch
	scale = Vector3.ONE * k
	logo.stone.set_shader_parameter("glow", 1.0 + 5.0 * punch)
	var centre := Vector3(0, -1.35 * k + sin(_t * 0.7) * 0.05 * k, -DEPTH)
	var at_side := Vector3(-wide * 0.665, high * 0.40, -DEPTH)
	position = centre.lerp(at_side, s)
	rotation = Vector3(0, PI + lerpf(0.0, -0.16, s) + sin(_t * 0.4) * 0.02, 0)
	for l in [[_warm, 1.5], [_red, 1.1]]:
		l[0].omni_range = 13.0 * k
		l[0].light_energy = l[1] * k * k
	for m in _petals:
		m.albedo_color = (m.get_meta("fresh") as Color).lerp(Color(0.05, 0.04, 0.035), burn)
	for i in flames.size():
		var f := clampf(fire * 9.0 - i, 0.0, 1.0)
		flames[i].visible = f > 0.01
		flames[i].scale = Vector3(1, maxf(f, 0.01), 1) * (0.8 + 0.25 * sin(i * 2.3))
