extends FogVolume
## Ein örtlicher Lichtkegel am gerufenen Dorf. Der Ruf kann für mehrere
## Dörfer desselben Gottes im selben Takt eintreffen.
var _mat := ShaderMaterial.new()
var _tick := -1
var _center := Vector3.ZERO
var _elapsed := 12.
var _kind := ""
var _phase := .0
var _nearest := INF
var _gain := .0


func _ready() -> void:
	name = "Schwaden"
	shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	_mat.shader = preload("res://shaders/banks.gdshader")
	material = _mat
	hide()
	if Omg.mod("settlement"): Omg.events.on("deed",_call_weather)


func _exit_tree() -> void:
	if Omg.mod("settlement"): Omg.events.off("deed",_call_weather)


func _call_weather(e: Dictionary) -> void:
	if not e.kind.begins_with("weather_") or e.god!=0: return
	var eye := get_viewport().get_camera_3d()
	if not eye: return
	var kind: String = e.kind.trim_prefix("weather_")
	if _tick!=Omg.tick or kind!=_kind:
		_kind = kind
		_tick = Omg.tick
		_nearest = INF
		_elapsed = .0
		if kind=="storm" and Omg.mod("fx"):
			Omg.mod("fx").play("thunder",eye.global_position-eye.global_basis.z*36.,.58,-4.)
	var d := eye.global_position.distance_squared_to(e.pos)
	if d<_nearest:
		_center = e.pos
		_nearest = d


func drift(dt: float, sky: OmgModule, daylight: float, up: float) -> float:
	var calm := bool(Omg.config.get_value("access/reduced_motion"))
	_elapsed = minf(12.,_elapsed+dt)
	if not calm: _phase += dt*(.57+sky.wind*.56)
	_gain = smoothstep(.0,1.86,_elapsed)*(1.-smoothstep(3.,10.,_elapsed))
	var ray := _gain*daylight if _kind=="clear" else .0
	var amount: float = sky.fog*(1.-smoothstep(128.,305.,up))
	visible = sky.env.volumetric_fog_enabled and (amount>.008 or ray>.002)
	if visible:
		_mat.set_shader_parameter("strength",amount)
		_mat.set_shader_parameter("phase",_phase)
		_mat.set_shader_parameter("village",_center)
		_mat.set_shader_parameter("light_dir",sky.sun_dir)
		_mat.set_shader_parameter("flare",ray)
		_mat.set_shader_parameter("sunlight",daylight)
	var front := -1. if _kind=="clear" else 1.
	return _gain*front
