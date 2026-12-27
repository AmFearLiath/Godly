extends MeshInstance3D
## Der verzweigte Kanal liegt einmal als Gitter vor. Je Einschlag ändern sich
## Ausrichtung, Licht und zeitlicher Verlauf. Kein Zugriff auf den Weltzufall.
static var _channel: ImmediateMesh
var _lamp := OmniLight3D.new()
var _calm := false


static func prepare() -> void:
	if _channel:
		return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/discharge.gdshader")
	_channel = ImmediateMesh.new()
	_channel.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7358
	var trunk := PackedVector3Array([Vector3.ZERO])
	var p := Vector3.ZERO
	for i in range(1,75):
		var next := p+Vector3(rng.randf_range(-2.2,2.2),2.34,rng.randf_range(-2.2,2.2))
		trunk.append(p.lerp(next,.56)+Vector3(rng.randf_range(-.71,.71),.0,rng.randf_range(-.71,.71)))
		trunk.append(next)
		p = next
	_ribbon(trunk,1.02,1.)
	for k in 15:
		p = trunk[4+4*k]
		var fork := PackedVector3Array([p])
		var direction := Vector3(cos(2.4*k),-.48,sin(2.4*k))
		for i in range(8+k%6):
			p += direction*rng.randf_range(.42,1.22)+Vector3(rng.randf_range(-.43,.43),rng.randf_range(-.64,.52),rng.randf_range(-.56,.56))
			fork.append(p)
		_ribbon(fork,.64,.71)
	_channel.surface_end()


static func _ribbon(path: PackedVector3Array, width: float, power: float) -> void:
	for i in path.size()-1:
		for n: int in [0,1,2,2,1,3]:
			var j := i+(n>>1)
			var u := float(j)/(path.size()-1)
			var edge := float(n%2)
			var size := width*(1. if power==1. else 1.-u*.91)
			_channel.surface_set_uv(Vector2(edge,power))
			_channel.surface_set_uv2(Vector2(size,u))
			_channel.surface_add_vertex(path[j])


func _init() -> void:
	prepare()
	mesh = _channel
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lamp)
	_lamp.light_energy = 0.
	_lamp.position.y = 5.
	_lamp.light_color = Color(.63,.78,1.)
	_lamp.omni_range = 56.


func strike(at: Vector3) -> void:
	global_position = at
	rotation.y = fmod(absf(at.x+3.1*at.z+Time.get_ticks_msec()*.002),TAU)
	_calm = Omg.config.get_value("access/reduced_motion")
	_light(0.)
	var t := create_tween()
	t.tween_method(_light,0.,1.,.54)
	t.tween_callback(queue_free)


func _light(age: float) -> void:
	var flash := .42*(1.-age) if _calm else (1.-age)*(.78+.22*cos(age*21.))
	set_instance_shader_parameter("pulse",flash)
	_lamp.light_energy = (5. if _calm else 26.)*flash*flash
