extends OmgModule
## Tageslauf und Wetter: Sonne, Mond, Wolken, Regen, Nebel. Nächte bleiben lesbar.

signal weather_changed(kind: String)

## Sekunden Spielzeit je Tag; muss zur Uhr der Bevölkerung passen.
const DAY := 480.0
const YEAR := 8.0                       ## Tage je Jahr, sofern die Welt nichts anderes sagt
const SEASONS := ["spring", "summer", "autumn", "winter"]
## Folgen im Jahreslauf, je acht Stützstellen ab Frühlingsmitte. Bei 1 (Sommer) sind alle neutral:
## So verhält sich auch eine Welt ohne Jahreszeiten.
const HARVEST := [0.3, 0.8, 1.0, 1.5, 2.3, 1.1, 0.1, 0.05]      ## Ertrag der Felder
const COLD := [0.35, 0.0, 0.0, 0.0, 0.1, 0.55, 1.0, 0.8]         ## Kälte: Heizen und Frieren
const FUEL := [0.3, 0.0, 0.0, 1.6, 2.2, 2.1, 1.4, 0.6]           ## Holz je Kopf, das noch bis zum Frühling reichen muss
const GROWTH := [1.4, 1.3, 1.0, 0.9, 0.6, 0.3, 0.1, 0.4]         ## Wachstum der Pflanzen
## Wohin das Wetter umschlagen kann, je Jahreszeit.
const TURNS := [
	{"clear": ["clear", "cloudy", "cloudy"], "cloudy": ["clear", "rain", "rain"], "rain": ["cloudy", "cloudy", "clear"], "storm": ["rain", "cloudy"], "fog": ["clear", "cloudy"]},
	{"clear": ["clear", "cloudy", "cloudy"], "cloudy": ["clear", "clear", "rain"], "rain": ["cloudy", "cloudy", "storm"], "storm": ["rain", "cloudy"], "fog": ["clear"]},
	{"clear": ["clear", "cloudy", "cloudy"], "cloudy": ["clear", "rain", "cloudy", "fog"], "rain": ["cloudy", "rain", "storm"], "storm": ["rain", "cloudy"], "fog": ["cloudy", "clear"]},
	{"clear": ["clear", "cloudy", "cloudy"], "cloudy": ["clear", "rain", "rain"], "rain": ["cloudy", "clear", "cloudy"], "storm": ["cloudy"], "fog": ["clear", "cloudy"]},
]
const KINDS := {
	"clear": {"cloud": 0.30, "rain": 0.0, "storm": 0.0, "wind": 0.8, "fog": 0.0},
	"cloudy": {"cloud": 0.62, "rain": 0.0, "storm": 0.15, "wind": 1.1, "fog": 0.0},
	"rain": {"cloud": 0.86, "rain": 0.75, "storm": 0.62, "wind": 1.4, "fog": 0.0},
	"storm": {"cloud": 1.0, "rain": 1.0, "storm": 1.0, "wind": 2.3, "fog": 0.0},
	"fog": {"cloud": 0.55, "rain": 0.0, "storm": 0.1, "wind": 0.35, "fog": 1.0},
}

var hour := 8.0
var day := 1
var weather := "clear"
var cloud := 0.3
var rain := 0.0
var storm := 0.0
var wind := 0.8
var fog := 0.0
var called := ""                        ## vom Gott gerufenes Wetter; leer, wenn die Natur entscheidet
var night := 0.0
## Jahreszeit als Zahl: 0 Frühling, 1 Sommer, 2 Herbst, 3 Winter, dazwischen fließend. Ohne die Regel `seasons` bleibt es Sommer.
var season := 1.0
var snow_cover := 0.
## Bis zu dieser Jahreszeit darf das Jahr laufen, solange eine Geschichte es anhält; unter 0 läuft es frei.
var brake := -1.0
var lag := 0.0                          ## Tage, die das Jahr dadurch hinter dem Kalender liegt
var _fixed := -1.0                      ## vom Werkzeug festgehalten
## Richtung zur Sonne.
var sun_dir := Vector3.UP
## Bild einfrieren (Fotos, Menü): die Uhr steht dann still.
var frozen := false

var env: Environment
var sun: DirectionalLight3D
var _root: Node3D
var _sky: ShaderMaterial
var _drops: GPUParticles3D
var _drift: MultiMeshInstance3D
var _mist: MultiMeshInstance3D
var _banks: FogVolume
var _rng := OmgRng.new()
var _left := 120.0
var _flash := 0.0


func setup() -> void:
	Omg.shader_global("omg_wind", 1.0)
	Omg.shader_global("omg_night", 0.0)
	Omg.shader_global("omg_late",0.)
	Omg.shader_global("omg_cloud", 0.4)
	Omg.shader_global("omg_season", 1.0)
	Omg.shader_global("omg_year", Vector4.ZERO)
	Omg.events.define("weather", {"kind": TYPE_STRING})
	Omg.config.define("graphics/quality", 2, {"min": 0, "max": 3, "group": "graphics", "label": "sky.option.quality"})
	Omg.config.changed.connect(func(k: String, v: Variant) -> void: if k == "graphics/quality" and env != null and _root != null: quality(int(v)))
	Omg.tools.add_command("season", "sky.command.season", func(a: Array) -> String:
		if Omg.shared:
			return "-"                       # sonst rechnete jeder ein anderes Jahr
		_fixed = clampf(float(a[0]), 0.0, 4.0) if a.size() > 0 and a[0].is_valid_float() else -1.0
		return "%.2f" % _year())
	Omg.config.define("graphics/brightness", 1.0, {"min": 0.6, "max": 1.6, "group": "graphics", "label": "sky.option.brightness"})


func world_begin(params: Dictionary) -> void:
	_rng = OmgRng.new(int(params.seed) + 77)
	hour = float(params.get("hour", 8.5))
	day = int(params.get("day", 1))
	brake = -1.0
	lag = 0.0
	season = _year()
	set_weather(str(params.get("weather", "clear")), true)
	if not Omg.is_headless():
		_build()


func world_end() -> void:
	if _root != null:
		_root.queue_free()
		_root = null


func set_weather(kind: String, instantly := false) -> void:
	if not KINDS.has(kind):
		return
	var fresh := kind != weather
	weather = kind
	called = ""
	_left = _rng.between(70, 200)
	if instantly:
		var k: Dictionary = KINDS[kind]
		cloud = k.cloud
		rain = k.rain
		storm = k.storm
		wind = k.wind
		fog = k.fog
	elif fresh:
		weather_changed.emit(kind)
		Omg.events.send("weather", {"kind": kind})


## Der Gott bestimmt das Wetter der ganzen Insel für eine Weile. Leer gibt es der Natur zurück.
func summon(kind: String, seconds: float) -> void:
	if kind == "":
		called = ""
		_left = minf(_left, 5.0)
		return
	set_weather(kind)
	called = kind
	_left = seconds


## Sekunden, die das gerufene Wetter noch hält.
func held() -> float:
	return _left if called != "" else 0.0


func sim_tick(dt: float) -> void:
	if not frozen:
		hour += dt * 24.0 / DAY
		if hour >= 24.0:
			hour -= 24.0
			day += 1
		var next := _year()
		if brake >= 0.0 and next > brake and next < brake + 1.0:
			lag += (next - brake) * length() / 4.0
			next = _year()
		season = next
	_left -= dt
	if _left <= 0.0:
		set_weather(_rng.pick(TURNS[quarter()][weather]))
	var k: Dictionary = KINDS[weather]
	var f := 1.0 - exp(-dt / 7.0)
	cloud = lerpf(cloud, k.cloud, f)
	rain = lerpf(rain, k.rain, f)
	storm = lerpf(storm, k.storm, f)
	wind = lerpf(wind, k.wind, f)
	fog = lerpf(fog, k.fog, f)


func calendar_visible() -> bool:
	return _fixed>=0. or Omg.rule("seasons",true)


func _year() -> float:
	if _fixed >= 0.0:
		return fposmod(_fixed, 4.0)
	return fposmod((day - 1 + hour / 24.0 - lag) / length() * 4.0, 4.0) if Omg.rule("seasons", true) else 1.0


## Tage je Jahr.
func length() -> float:
	return maxf(float(Omg.world.get("year", YEAR)), 1.0)


## Jahreszeit als Nummer in SEASONS.
func quarter() -> int:
	return int(season + 0.5) % 4


## Tage bis zur nächsten Jahreszeit.
func until_next() -> float:
	return (1.0 - fposmod(season + 0.5, 1.0)) * length() / 4.0


## Wert einer Folge (HARVEST, COLD ...) zum jetzigen Zeitpunkt.
func along(points: Array) -> float:
	var at := season * 2.0
	var i := int(at)
	return lerpf(points[i % 8], points[(i + 1) % 8], at - i)


func _build() -> void:
	_root = Node3D.new()
	add_child(_root)
	env = Environment.new()
	_sky = ShaderMaterial.new()
	_sky.shader = load("res://shaders/sky.gdshader")
	var s := Sky.new()
	s.sky_material = _sky
	s.radiance_size = Sky.RADIANCE_SIZE_256
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_agx_contrast = 1.45
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_aerial_perspective = 0.5
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.2
	env.adjustment_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	_root.add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.6
	sun.light_angular_distance = 0.4
	sun.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_root.add_child(sun)
	_drops = _rain()
	_root.add_child(_drops)
	_drift = preload("res://modules/sky/drift.gd").new()
	_root.add_child(_drift)
	_mist = preload("res://modules/sky/river_mist.gd").new()
	_root.add_child(_mist)
	_banks = preload("res://modules/sky/banks.gd").new()
	_root.add_child(_banks)
	quality(int(Omg.config.get_value("graphics/quality", 2)))
	apply(0.0)


## Grafikstufe 0 (sparsam) bis 3 (sehr hoch).
func quality(q: int) -> void:
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], q < 3)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	# Zwei große Ausschnitte decken Dorf und Umland ab. Die höchste
	# Stufe behält vier fein gestaffelte Kaskaden mit Überblendung.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q < 3 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = q > 2
	get_viewport().mesh_lod_threshold = [1.9, 1.7, 1.48, 0.7][q]
	env.ssao_enabled = q > 0
	env.ssao_radius = 2.4
	env.ssao_intensity = 2.2
	env.ssao_power = 1.4
	env.ssil_enabled = q > 2
	env.ssil_intensity = 0.8
	env.volumetric_fog_enabled = q > 1
	env.volumetric_fog_length = 260
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.25
	env.sdfgi_enabled = false
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_4X][q]
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q in [1,2] else Viewport.SCREEN_SPACE_AA_DISABLED


func _process(delta: float) -> void:
	if _root != null:
		apply(delta)


func apply(delta: float) -> void:
	var a := ((hour - 6.0) / 14.0 if hour >= 6.0 and hour <= 20.0 else 1.0 + fposmod(hour - 20.0, 24.0) / 10.0) * PI
	sun_dir = Vector3(-cos(a) * 0.82, sin(a), 0.46).normalized()
	var e := sun_dir.y
	var light := smoothstep(-0.10, 0.22, e)
	var dusk := smoothstep(-0.16, 0.02, e) * smoothstep(0.42, 0.06, e)
	var morning := smoothstep(4.93,6.53,hour)*(1.-smoothstep(6.9,9.24,hour))
	var evening := smoothstep(16.1,18.65,hour)*(1.-smoothstep(19.8,20.45,hour))*(1.-storm)
	_mist.morning(maxf(morning*(1.-.73*storm),fog*(.86 if env.volumetric_fog_enabled else 1.65)))
	var moon := Vector3(cos(a) * 0.7, maxf(-sin(a), 0.0) * 0.9 + 0.22, -0.55).normalized()
	night = 1.0 - smoothstep(-0.06, 0.14, e)
	var w := Omg.look.weights
	var is_sun := e > -0.04
	_sky.set_shader_parameter("sun", sun_dir)
	_sky.set_shader_parameter("moon", moon)
	_sky.set_shader_parameter("day", light)
	_sky.set_shader_parameter("dusk", dusk)

	_sky.set_shader_parameter("storm", storm)
	sun.basis = Basis.looking_at(-(sun_dir if is_sun else moon))
	if is_sun:
		sun.light_color = Color(1, 0.925, 0.79).lerp(Color(1, 0.695, 0.41), maxf(dusk,evening*.86)) * Omg.look.color("sun").lerp(Color(1.,.979,.965),w.z*.96)
		sun.light_energy = (2.85+.52*evening) * smoothstep(-0.04, 0.16, e) * (1.0 - storm * 0.62)
	else:
		sun.light_color = Color(0.55, 0.68, 1.0).lerp(Color(.77,.68,.85), w.z * .7)
		sun.light_energy = 1.03 * smoothstep(-0.04, -0.16, e) * (1.0 - storm * 0.4)
	# Schattenweite folgt der Kamerahöhe, damit nah scharf und fern vorhanden ist.
	var cam := get_viewport().get_camera_3d()
	var up := 40.0
	if cam != null:
		var ground: OmgModule = Omg.mod("terrain")
		up = clampf(cam.global_position.y - (ground.height(cam.global_position.x, cam.global_position.z) if ground != null else 0.0), 4.0, 1500.0)
		_drops.global_position = cam.global_position + Vector3(0, 9, 0) - cam.global_basis.z * 8.0
	sun.directional_shadow_max_distance = clampf(70.0 + up * 1.52, 94.0, 1500.0) if sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS else clampf(110.0 + up * 3.2, 120.0, 1500.0)
	sun.shadow_normal_bias = 1.6 + clampf(up / 90.0, 0.0, 5.0)
	sun.shadow_bias = 0.05 + clampf(up / 2500.0, 0.0, 0.25)
	sun.directional_shadow_split_1 = 0.07 if sun.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS else .307
	sun.directional_shadow_split_2 = 0.19
	sun.directional_shadow_split_3 = 0.46
	var call_: float = _banks.drift(delta,self,light,up)
	var bank := clampf(cloud+call_*.81,.0,1.)
	_sky.set_shader_parameter("clouds",minf(bank+w.z*.18,1.))
	_sky.set_shader_parameter("gust",.0 if Omg.config.get_value("access/reduced_motion") else call_)
	sun.light_energy *= 1.-.215*call_
	season = _year()
	var spring := 1.-smoothstep(.15,.84,minf(season,4.-season))
	var autumn := 1.-smoothstep(.13,.74,absf(season-2.))
	var winter := 1.-smoothstep(.18,.81,absf(season-3.))
	snow_cover = winter
	var frost := (1.-smoothstep(.3,2.4,absf(hour-6.7)))*maxf(winter,autumn*.51)
	Omg.shader_global("omg_year",Vector4(spring,autumn,winter,frost))
	var calm := bool(Omg.config.get_value("access/reduced_motion"))
	_sky.set_shader_parameter("calm",calm)
	_sky.set_shader_parameter("winter_light",winter)
	var liquid := rain*(1.-smoothstep(.12,.79,winter))
	_drops.amount_ratio = liquid*(.35 if calm else 1.)
	_drops.emitting = liquid>.03 and up<220.
	_drift.update_air(cam,Vector4(spring*(1.-night),night*(1.-maxf(spring,maxf(autumn,winter))),autumn,winter*rain),up,calm)
	sun.light_color = sun.light_color.lerp(Color(.88,.932,1.),winter*.53*light)
	_flash = maxf(0.0, _flash - delta * 5.0)
	if storm > 0.85 and winter < 0.5 and randf() < delta * 0.12:
		flash()
	env.tonemap_exposure = 1.12 * float(Omg.config.get_value("graphics/brightness", 1.0))
	# Kaltes Streulicht im Schatten lässt Kupfer, Holz und Glut unterscheidbar.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if w.z>.01 else Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.-.96*w.z
	env.ambient_light_color = Color(.52,.61,.759)
	env.ambient_light_energy = lerpf(3.62, .937+.32*w.z, light) + _flash * 3.0
	env.background_energy_multiplier = lerpf(1.35, 1.0, light) + _flash * 2.0
	env.adjustment_saturation = (1.23-.13*dusk) * Omg.look.value("sat") * (1.0 - storm * 0.18)
	env.adjustment_contrast = lerpf(1.03, 1.105, light) * Omg.look.value("contrast")*(1.-.066*w.z)
	var haze := Color(0.10, 0.14, 0.26).lerp(Color(0.43, 0.67, 0.93), light).lerp(Color(0.92, 0.58, 0.42), dusk * 0.18+.28*evening)
	haze = haze.lerp(Color(.374,.319,.381) * lerpf(0.35, 1.0, light), w.z * 0.75).lerp(Color(0.34, 0.38, 0.44) * lerpf(0.4, 1.0, light), storm * 0.7)
	haze = haze.lerp(Color(0.72, 0.77, 0.82) * lerpf(0.32, 1.0, light), fog * 0.75)
	env.fog_light_color = haze.lerp(Color("f3c59a"),.24*morning)
	env.fog_light_energy = lerpf(0.75, 0.85, light)
	env.fog_density = (0.00022 + storm * 0.0011 + w.z * 0.0005 + fog * (0.0024 if env.volumetric_fog_enabled else 0.0048)) * clampf(260.0 / (up + 130.0), 0.22, 1.0)
	env.fog_height = 3.0
	env.fog_height_density = (0.0008 + 0.00032 * dusk) * clampf(90.0 / up, 0.0, 1.0)
	env.volumetric_fog_density = 0.00052 + 0.00036 * dusk + rain * 0.003 + w.z * 0.00106
	env.volumetric_fog_albedo = Color(0.95, 0.95, 1).lerp(Color(.66,.56,.63), w.z)
	sun.light_volumetric_fog_energy = lerpf(1.0, .78, dusk)
	Omg.shader_global("omg_season", season)
	Omg.shader_global("omg_night", night)
	Omg.shader_global("omg_late",smoothstep(20.64,26.8,hour+24. if hour<8. else hour))
	Omg.shader_global("omg_wind", wind)
	Omg.shader_global("omg_cloud", bank)


## Wetterleuchten.
func flash(strength := 1.0) -> void:
	_flash = strength*.06 if Omg.config.get_value("access/reduced_motion") else strength


func _rain() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(26, 5, 26)
	m.direction = Vector3(0.12, -1, 0.06)
	m.spread = 2.0
	m.initial_velocity_min = 26.0
	m.initial_velocity_max = 32.0
	m.gravity = Vector3.ZERO
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(.039,.89)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(.79,.895,1.,.42)
	var ramp := GradientTexture2D.new()
	ramp.fill = GradientTexture2D.FILL_RADIAL
	ramp.fill_from = Vector2(.5,.5)
	ramp.fill_to = Vector2(.5,1.)
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([Color.WHITE,Color(1.,1.,1.,0.)])
	look.albedo_texture = ramp
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = look
	p.draw_pass_1 = q
	p.amount = 5000
	p.lifetime = 0.85
	p.visibility_aabb = AABB(Vector3(-32, -34, -32), Vector3(64, 44, 64))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	return p


func save_state() -> Dictionary:
	return {"hour": hour, "day": day, "weather": weather, "left": _left, "rng": _rng.state, "now": [cloud, rain, storm, wind, fog], "called": called, "brake": brake, "lag": lag}


func load_state(s: Dictionary) -> void:
	hour = s.hour
	day = s.day
	weather = s.weather
	_left = s.left
	_rng.state = s.rng
	cloud = s.now[0]
	rain = s.now[1]
	storm = s.now[2]
	wind = s.now[3]
	fog = s.now[4] if s.now.size() > 4 else 0.0
	called = s.get("called", "")
	brake = s.get("brake", -1.0)
	lag = s.get("lag", 0.0)
	season = _year()
