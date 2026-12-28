class_name OmgHall
extends CanvasLayer
## Der Göttersaal: eine Terrasse über den Wolken mit sechs Stationen. Statt Fenstern aufzuklappen, wandert der
## Blick von Station zu Station. Die Bühne liegt in einer eigenen 3D-Welt und bleibt zwischen zwei Besuchen
## stehen; die Seiten (`page_*.gd`) schreiben nur Schrift darüber und lesen ihre Werte selbst.

const DIR := "res://assets/models/hall/"
const SH := "res://modules/book/hall/"
const WIDE := 11.0                      ## Breite eines Felds der Terrasse
const HIGH := 1.0                       ## Wasserspiegel im Weltenbecken
const BOWL := 2.52
const LEAF := 0.6632                    ## Neigung des Buchs, 38 Grad (siehe art/saal.py)
## Station: Kamera und Blickziel relativ zur Feldmitte, Versatz nach links (Anteil des Bildes), Schatten l/r/o/u
const STAND := {
	"map": [Vector3(0, 7.55, 5.15), Vector3(0, 0.9, 0.12), 0.27, Vector4(0, 0.44, 0.0, 0.20)],
	"tasks": [Vector3(0, 3.0, 8.0), Vector3(0, 2.75, -1.6), 0.24, Vector4(0, 0.60, 0.0, 0.17)],
	"power": [Vector3(0, 3.5, 9.6), Vector3(0, 2.35, -0.6), 0.0, Vector4(0.42, 0.0, 0.0, 0.36)],
	"being": [Vector3(0, 4.7, 11.2), Vector3(0, 2.4, 0), 0.0, Vector4(0.36, 0.36, 0.12, 0.17)],
	"creature": [Vector3(0, 2.7, 7.8), Vector3(0, 1.75, 0), 0.24, Vector4(0, 0.58, 0.0, 0.17)],
	"chronicle": [Vector3(0, 5.60, 4.56), Vector3(0, 2.15, 0.15), 0.0, Vector4(0, 0, 0.0, 0.15)],
}

var book: OmgBook
var view: SubViewport
var camera: Camera3D
var spots: Dictionary = {}              ## Station -> Node3D in der Feldmitte
var page: Control
var where := ""
var sockets: Array = []                 ## Edelsteine im Rahmen des Schicksalsfensters
var pane: ShaderMaterial
var span := 5.0                         ## Kantenlänge der ganzen Karte im Becken
var tall := 0.6
var beam: Node3D
var flames: Array = []
var steps: Array[MeshInstance3D]=[]
var gallery:=preload("res://modules/book/hall/gallery.gd").new()
var pet: OmgPuppet
var pet_id := -1
var gaze := false                        ## am Ebenbild: Blick in den Himmel, zum Sternbild der Ahnen
var story := 0                          ## dieses Tier schlägt das Buch der Erinnerung als Nächstes auf
var _lift := 0.0
var _still_dome := false
var _quill: MeshInstance3D
var lean := 0.0                         ## Neigung der Waage, -1 schrecklich .. 1 gütig
var _root: Control
var _shot: TextureRect
var _shade: ColorRect
var _layer: Control
var _star: Star
var _made: Dictionary = {}              ## Name -> Material
var _clock := 0.0
var _go := 1.0
var _was := Transform3D()
var _tilt := 0.0
var _pans: Array = []
var _drift := Vector2.ZERO
var _motes: MultiMeshInstance3D
var _pillar: MeshInstance3D
var _veil := 0.0
var _tween: Tween
var _calm := false


func _ready() -> void:
	layer = 7
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_root = Control.new()
	_root.theme = OmgKit.sky()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	view = SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_2X
	view.positional_shadow_atlas_size = 1024
	_root.add_child(view)
	_shot = TextureRect.new()
	_shot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shot.texture = view.get_texture()
	_root.add_child(_shot)
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.material = ShaderMaterial.new()
	_shade.material.shader = load(SH + "shade.gdshader")
	_shade.material.set_shader_parameter("noise", OmgMaterials.tex("noise"))
	_root.add_child(_shade)
	_layer = Control.new()
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_layer)
	_stage()
	add_child(gallery)
	gallery.build(self)
	_star = Star.new()
	_star.hall = self
	_root.add_child(_star)
	_root.resized.connect(_fit)
	_fit()


func _fit() -> void:
	var px := Vector2(get_window().size) * clampf(Omg.config.get_value("graphics/scale"), 0.5, 1.0)
	view.size = Vector2i(px.max(Vector2(320, 200)))
	if _still_dome: view.render_target_update_mode = SubViewport.UPDATE_ONCE


# ---------------------------------------------------------------- Bühne

func _mat(kind: String) -> ShaderMaterial:
	if _made.has(kind):
		return _made[kind]
	var m := ShaderMaterial.new()
	m.shader = load(SH + kind + ".gdshader")
	if kind in ["marble", "brass"]:
		m.set_shader_parameter("tex_a", OmgMaterials.tex("marble_a" if kind == "marble" else "metal_a"))
		m.set_shader_parameter("tex_n", OmgMaterials.tex("marble_n" if kind == "marble" else "metal_n"))
	_made[kind] = m
	return m


## Ein Bauteil des Saals mit den Oberflächen des Saals.
func _part(name_: String, into: Node3D, at := Vector3.ZERO, turn := 0.0) -> MeshInstance3D:
	var root: Node = load(DIR + name_ + ".glb").instantiate()
	var m: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0] if not root is MeshInstance3D else root
	var out := MeshInstance3D.new()
	out.mesh = m.mesh
	for i in out.mesh.get_surface_count():
		var old := out.mesh.surface_get_material(i)
		var id := old.resource_name if old != null else "marble"
		if id == "paper" and name_ == "buch":
			out.set_surface_override_material(i, _mat("leaf"))
		elif id in ["marble", "brass"]:
			out.set_surface_override_material(i, _mat(id))
		elif id in ["glowing", "ember"]:
			out.set_surface_override_material(i, _glow(Color("ffe08a") if id == "glowing" and name_ in ["waage", "schale_gut", "balken"] else Color("8fdcff") if id == "glowing" else Color("ff8a3c")))
		else:
			out.set_surface_override_material(i, OmgMaterials.named(id))
	root.free()
	out.position = at
	out.rotation.y = turn
	into.add_child(out)
	return out


## Leuchtstoff fester Farbe; `tint` und `power` lassen sich je Knoten noch ändern.
func _glow(c: Color) -> ShaderMaterial:
	var key := "glow" + c.to_html()
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(SH + "glow.gdshader")
		_made[key] = m
		m.set_shader_parameter("hue", c)
	return _made[key]


func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.16
	env.adjustment_contrast = 1.06
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.05
	camera = Camera3D.new()
	camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.environment = env
	camera.fov = 40.0
	camera.near = 0.1
	camera.far = 900.0
	view.add_child(camera)
	camera.current = true
	for e: Array in [[Vector3(-31, 152, 0), 2.7, true], [Vector3(-34, -24, 0), 0.42, false]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = e[0]
		l.light_energy = e[1]
		l.shadow_enabled = e[2]
		l.light_specular = 0.4
		l.directional_shadow_max_distance = 34.0
		l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		view.add_child(l)
		_made["light%d" % int(e[2])] = l
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 420.0
	ball.height = 840.0
	dome.mesh = ball
	dome.material_override = _mat("heaven")
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(dome)
	_made.dome = dome
	var ids: Array = STAND.keys()
	for i in range(-1, ids.size() + 1):
		var x := (i - 2) * WIDE
		var root := Node3D.new()
		root.position.x = x
		view.add_child(root)
		_part("boden", root)
		_part("vorplatz", root, Vector3(0, 0, 9.0))
		_part("bruestung", root)
		gallery._tiers[1].append(_part("saeule", root, Vector3(-WIDE * 0.5, 0, -2.7)))
		if i >= 0 and i < ids.size():
			spots[ids[i]] = root
	_basin(spots.map)
	_window(spots.tasks)
	_stairs(spots.power)
	_balance(spots.being)
	_part("podest", spots.creature)
	var triptych:=MeshInstance3D.new()
	var screen:=QuadMesh.new()
	screen.size=Vector2(6.6,7.15)
	var painted:=ShaderMaterial.new()
	painted.shader=preload("res://modules/book/hall/stage.gdshader")
	painted.set_shader_parameter("triptych",preload("res://assets/ui/theatre.jpg"))
	screen.material=painted
	triptych.mesh=screen
	triptych.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	triptych.position=Vector3(0,2.8,-2.62)
	spots.creature.add_child(triptych)
	for n in ["buch", "lesepult"]:
		_part(n, spots.chronicle)
	_quill = _part("feder", spots.chronicle)
	quill(1.0)
	for m: float in [-1.0, 1.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(3.3 * m, 3.4, 1.0)
		l.light_color = Color("ffb45e")
		l.light_energy = 1.3
		l.omni_range = 4.5
		spots.chronicle.add_child(l)
	Omg.look.changed.connect(_tone)
	_tone()


## Farben, die nicht aus den Shadern kommen: Licht und Spiegelhimmel folgen der Gesinnung.
func _tone() -> void:
	var w := Omg.look.weights
	var mix := func(good: Color, mid: Color, bad: Color) -> Color:
		return Color(good.r * w.x + mid.r * w.y + bad.r * w.z, good.g * w.x + mid.g * w.y + bad.g * w.z, good.b * w.x + mid.b * w.y + bad.b * w.z)
	(_made.light1 as Light3D).light_color = mix.call(Color("ffe6b8"), Color("ffbe7c"), Color("ff6a38"))
	(_made.light0 as Light3D).light_color = mix.call(Color("dfe9ff"), Color("b9c4ff"), Color("8a5cff"))
	var s: ProceduralSkyMaterial = camera.environment.sky.sky_material
	s.sky_top_color = mix.call(Color("4f86dc"), Color("3a4c9a"), Color("1c0c22"))
	s.sky_horizon_color = mix.call(Color("ffe9c4"), Color("ffb27c"), Color("d8401c"))
	s.ground_horizon_color = s.sky_horizon_color
	camera.environment.ambient_light_energy = .53 - .22 * w.x
	(_made.light1 as Light3D).light_energy=2.62-.62*w.x
	camera.environment.tonemap_exposure = 1.0 - 0.10 * w.x
	s.ground_bottom_color = mix.call(Color("c9d2f0"), Color("6f74a8"), Color("240a14"))


# ---------------------------------------------------------------- Weltenbecken

func _basin(into: Node3D) -> void:
	_part("becken", into)
	# Die ganze Insel soll ins Becken passen: das fernste Land bestimmt den Maßstab.
	var ground := Omg.mod("terrain")
	var half: float = ground.half
	var far := 0.0
	for i in 65:
		for j in 65:
			var q := Vector2(i / 32.0 - 1.0, j / 32.0 - 1.0)
			if q.length_squared() > far * far and ground.height(q.x * half, q.y * half) > 0.5:
				far = q.length()
	span = 2.0 * (BOWL - 0.10) / clampf(far, 0.62, 1.42)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * minf(span, BOWL * 2.02)
	plane.subdivide_width = 230
	plane.subdivide_depth = 230
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.material_override = _mat("relief")
	sea.position.y = HIGH
	sea.custom_aabb = AABB(Vector3(-3, -0.2, -3), Vector3(6, 2, 6))
	into.add_child(sea)
	var fog := MeshInstance3D.new()
	fog.mesh = _shells()
	fog.material_override = _mat("shroud")
	fog.position.y = HIGH
	fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	into.add_child(fog)
	for id in ["relief", "shroud"]:
		_mat(id).set_shader_parameter("span", span)
		_mat(id).set_shader_parameter("radius", BOWL)
	_mat("relief").set_shader_parameter("tall", tall)


## Vierzehn Scheiben übereinander, von unten nach oben: daraus formt der Shader die Wolken.
func _shells() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LAYERS := 8
	for k in LAYERS:
		var y := 0.015 + 0.273 * k / (LAYERS - 1.0)
		st.set_uv2(Vector2((k + 0.5) / LAYERS, 0))
		st.set_normal(Vector3.UP)
		for i in 48:
			var a := i / 48.0 * TAU
			var b := (i + 1) / 48.0 * TAU
			for p: Vector3 in [Vector3(0, y, 0), Vector3(cos(a), 0, sin(a)) * BOWL + Vector3.UP * y, Vector3(cos(b), 0, sin(b)) * BOWL + Vector3.UP * y]:
				st.add_vertex(p)
	return st.commit()


## Weltpunkt der Insel -> Punkt im Becken (Bühnenwelt).
func to_bowl(p: Vector3) -> Vector3:
	var half: float = Omg.mod("terrain").half
	var up := 0.0
	var map := Omg.mod("discovery")
	if map == null or map.knows(p):
		up = maxf(Omg.mod("terrain").height(p.x, p.z), 0.0) / float(Omg.mod("terrain").info.get("snow", 122.0)) * tall
	return spots.map.position + Vector3(p.x / half * span * 0.5, HIGH + up, p.z / half * span * 0.5)


## Bildpunkt -> Weltpunkt der Insel, INF neben dem Becken.
func to_island(p: Vector2) -> Vector3:
	var half: float = Omg.mod("terrain").half
	var q := p / extent() * Vector2(view.size)
	var from := camera.project_ray_origin(q)
	var dir := camera.project_ray_normal(q)
	var y := HIGH
	var out := Vector3.INF
	for i in 4:
		if absf(dir.y) < 0.01:
			return Vector3.INF
		var hit: Vector3 = from + dir * ((y - from.y) / dir.y) - spots.map.position
		if Vector2(hit.x, hit.z).length() > BOWL:
			return Vector3.INF
		out = Omg.mod("terrain").on(hit.x / span * 2.0 * half, hit.z / span * 2.0 * half)
		y = to_bowl(out).y
	return out


## Größe der Schriftebene; im ersten Bild ist sie noch nicht verteilt.
func extent() -> Vector2:
	return _root.size if _root.size.x > 1.0 and _root.size.y > 1.0 else _root.get_viewport_rect().size


## Bühnenpunkt -> Bildpunkt der Schriftebene.
func on_screen(p: Vector3) -> Vector2:
	if camera.is_position_behind(p + camera.global_basis.z * 0.5):
		return Vector2(-9999, -9999)
	return (camera.unproject_position(p) / Vector2(view.size) * extent()).clamp(Vector2(-9999, -9999), Vector2(9999, 9999))


# ---------------------------------------------------------------- Schicksalsfenster

func _window(into: Node3D) -> void:
	var at := Vector3(0, 0, -1.6)
	_part("fenster", into, at)
	var r := 1.65
	var spring := 3.2 - 0.49
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var rim := [Vector3(-r, 0, 0), Vector3(-r, spring, 0)]
	for k in range(1, 25):
		rim.append(Vector3(-cos(PI * k / 24.0) * r, spring + sin(PI * k / 24.0) * r, 0))
	rim.append(Vector3(r, 0, 0))
	rim.append(rim[0])
	for k in range(1, rim.size()):
		for p: Vector3 in [Vector3(0, spring * 0.6, 0), rim[k - 1], rim[k]]:
			st.add_vertex(p)
	var glass := MeshInstance3D.new()
	glass.mesh = st.commit()
	pane = _mat("pane")
	pane.set_shader_parameter("extent", Vector2(r * 2.0, spring + r))
	glass.material_override = pane
	glass.position = at + Vector3(0, 0.49, 0)
	into.add_child(glass)
	var ray := MeshInstance3D.new()
	ray.mesh = QuadMesh.new()
	ray.mesh.size = Vector2(3.6, 6.4)
	ray.material_override = _mat("beam")
	ray.position = at + Vector3(0.0, 0.35, 2.7)
	ray.rotation_degrees = Vector3(-62, 0, 0)
	into.add_child(ray)


## Edelsteine im Rahmen, einer je Aufgabe, vom linken Fuß über den Bogen zum rechten.
func gems(count: int) -> void:
	if sockets.size() == count:
		return
	for s in sockets:
		s.queue_free()
	sockets.clear()
	var r := 1.99
	var side := 3.2 - 0.95
	var all := side * 2.0 + PI * r
	for i in count:
		var t := all * (i + 0.5) / count
		var p := Vector2(-r, 0.95 + t) if t < side else Vector2(r, 0.95 + all - t) if t > all - side else Vector2(-cos((t - side) / r) * r, 3.2 + sin((t - side) / r) * r)
		var m:=_part("cut_%02d"%(i%16),spots.tasks)
		m.material_override = _glow(Color.WHITE)
		m.position = Vector3(p.x, p.y, -1.6 + 0.29)
		m.scale.z = 0.6
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sockets.append(m)


# ---------------------------------------------------------------- Himmelstreppe

func step_at(i: int) -> Vector3:
	return Vector3(-4.35 + 1.74 * i, 0.42 + 0.46 * i, -0.9 + 0.42 * absf(i - 2.5) - 0.12 * i)


func _stairs(into: Node3D) -> void:
	for i in 6:
		var at := step_at(i)
		steps.append(_part("stufe%d" % i, into, Vector3(at.x, 0, at.z), PI / 6.0))
		var f := MeshInstance3D.new()
		f.mesh = QuadMesh.new()
		f.mesh.size = Vector2(0.95, 1.25)
		var m := ShaderMaterial.new()
		m.shader = load("res://modules/shell/wick.gdshader")
		m.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
		m.set_shader_parameter("shift", i * 0.37)
		f.material_override = m
		f.position = at + Vector3(0, 0.62, 0)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		into.add_child(f)
		flames.append(f)
	_pillar = MeshInstance3D.new()
	_pillar.mesh = QuadMesh.new()
	_pillar.mesh.size = Vector2(2.3, 7.5)
	_pillar.material_override = _mat("beam").duplicate()
	_pillar.material_override.set_shader_parameter("power", 0.8)
	_made.pillar = _pillar.material_override
	into.add_child(_pillar)
	_motes = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.mesh.size = Vector2.ONE * 0.17
	mm.instance_count = 220
	var rng := OmgRng.new(41)
	for i in mm.instance_count:
		mm.set_instance_custom_data(i, Color(rng.f(), rng.f(), rng.f(), rng.f()))
	_motes.multimesh = mm
	_motes.material_override = _mat("mote")
	_motes.custom_aabb = AABB(Vector3(-6, -3, -4), Vector3(12, 10, 8))
	into.add_child(_motes)


## Stufe, auf der der Gott steht, und die Zahl seiner Gläubigen als Lichtpunkte.
func stand(rank: int, folk: int) -> void:
	gallery.raise_level(rank)
	for i in flames.size():
		flames[i].visible = i <= rank
	_pillar.position = step_at(rank) + Vector3(0, 3.4, -0.3)
	_motes.position = step_at(rank)
	_motes.multimesh.visible_instance_count = clampi(folk, 0, 220)


# ---------------------------------------------------------------- Seelenwaage

func _balance(into: Node3D) -> void:
	_part("waage", into)
	beam = Node3D.new()
	beam.position = Vector3(0, 3.75, 0)
	into.add_child(beam)
	_part("balken", beam)
	for s: Array in [["schale_gut", -1.0], ["schale_boese", 1.0]]:
		var pan:=_part(s[0], into)
		_pans.append([pan, s[1]])
		var work:=preload("res://modules/fx/chisel.gd").new()
		for j in 17:
			var p:=Vector3(cos(j*2.4)*.69,-1.41+.217*sin(1.7*j),sin(j*2.4)*.69)
			if s[1]<0:
				for n in 5: work.bead(p+Vector3(cos(n*TAU/5.),sin(n*TAU/5.),.0)*.087,Vector3.ONE*.065,Color("fff1cb") if j%3==0 else Color("ff9ebe"),.0,5)
				work.bead(p+Vector3.BACK*.06,Vector3.ONE*.063,Color("ffbb3c"),.0,5)
			else:
				p.y+=.36*cos(j*2.3)
				work.bead(p,Vector3(.034,.12,.034),Color("ff792b"),.34*cos(j),5)
		var enamel:=StandardMaterial3D.new()
		enamel.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		enamel.vertex_color_use_as_albedo=true
		work.mount(pan,enamel)
	for e: Array in [[Vector3(-3.4, 2.6, 2.2), Color("ffd98a"), 1.5], [Vector3(3.4, 2.4, 2.2), Color("ff5a22"), 1.7]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = 5.0
		into.add_child(l)


func _weigh(delta: float) -> void:
	var want := lean * 0.27 + (0.0 if _calm else sin(_clock * 0.8) * 0.012)
	_tilt = want if _calm else lerpf(_tilt, want, 1.0 - exp(-delta * 1.8))
	beam.rotation.z = _tilt
	for p: Array in _pans:
		p[0].position = beam.position + Vector3(2.6 * p[1], 0.0, 0).rotated(Vector3.BACK, _tilt)


# ---------------------------------------------------------------- Buch der Erinnerung

## Punkt auf der Buchseite (x nach rechts, v nach oben, Meter ab Mitte) -> Bühnenwelt.
func leaf(x: float, v: float, above := 0.2) -> Vector3:
	return spots.chronicle.position + _on_leaf(x, v, above)


func _on_leaf(x: float, v: float, above: float) -> Vector3:
	return Vector3(x, 2.35 + v * cos(LEAF) + above * sin(LEAF), above * cos(LEAF) - v * sin(LEAF))


## Die Feder schreibt die rechte Seite (0..1) und legt sich danach an den Rand.
func quill(t: float) -> void:
	var line := fposmod(t * 6.0, 1.0)
	var at := _on_leaf(0.45 + 1.8 * line, 0.55 - 1.5 * t, 0.24 + 0.03 * absf(sin(t * 90.0)))
	var rest := _on_leaf(2.91, -1.26, 0.05)
	_quill.position = at.lerp(rest, smoothstep(0.92, 1.0, t))
	_quill.rotation = Vector3(-0.55, 0.0, -0.10 * sin(t * 70.0) * (1.0 - t) - 0.12)


# ---------------------------------------------------------------- Podest

## Das Tier als lebendes Ebenbild. Es atmet, schaut und fühlt wie das echte.
func model(c: OmgCreature) -> void:
	if c!=null: gallery.collection.exhibit(c)
	if c == null or (pet != null and pet_id == c.id):
		return
	if pet != null:
		pet.get_parent().queue_free()
	pet_id = c.id
	pet = load(c.genome.trait_("puppet")).new()
	pet.ground = func(_x: float, _z: float) -> float: return 0.5
	var stand_ := Node3D.new()
	stand_.position = Vector3(0, 0.5, 0)
	spots.creature.add_child(stand_)
	stand_.add_child(pet)
	pet.setup(c.genome)
	pet.acting.age = c.age
	pet.aged(OmgKin.frail(c))
	pet.rotation.y = PI + 0.42
	pet.detail(5.0)
	pet.plant_feet()


func _live(c: OmgCreature) -> void:
	pet.joy = lerpf(pet.joy, c.mind.happiness(), 0.05)
	pet.anger = c.mind.mood.anger
	pet.fear = c.mind.mood.fear
	pet.build(c.fat, c.might)
	pet.aged(OmgKin.frail(c))
	pet.pose = "lie" if c.spent > 0.0 or c.act == "sleep" and c.phase == "do" else "sit" if pet.joy > 0.3 else "stand"
	var m := _root.get_local_mouse_position() / extent()
	pet.look_at_ = camera.global_position + Vector3((m.x - 0.4) * 5.0, (0.5 - m.y) * 2.5 - 0.6, 0)


# ---------------------------------------------------------------- Besuch

func turn(k: String) -> void:
	var first := where == ""
	where = k
	gaze = false
	_calm = Omg.config.get_value("access/reduced_motion")
	if page != null:
		var old := page
		old.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		if _calm:
			old.queue_free()
		else:
			var t := create_tween()
			t.tween_property(old, "modulate:a", 0.0, 0.16)
			t.tween_callback(old.queue_free)
	if first or _calm:
		_go = 1.0
	else:
		_was = camera.transform
		_go = 0.0
	_fields(_go < 1.0)
	gallery.visit(k,first)
	page = book.PAGES[k][2].new()
	page.book = book
	page.hall = self
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(page)
	if not _calm:
		page.modulate.a = 0.0
		create_tween().tween_property(page, "modulate:a", 1.0, 0.14).set_delay(0.10)
	_star.queue_redraw()
	_process(0.0)


## Betreten durch die Wolken.
func enter() -> void:
	visible = true
	where = ""
	_root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_still_dome = false
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	set_process(true)
	_calm = Omg.config.get_value("access/reduced_motion")
	_fade(1.0, 0.0, 0.0 if _calm else 0.24)
	_sound("myth_gate")
	_world(false)


func leave() -> void:
	_sound("myth_shut" if where == "chronicle" else "myth_farewell")
	gallery.silence()
	_root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_world(true)
	_shot.visible = false
	_still_dome = false
	gaze = false
	_lift = 0.0
	if page != null:
		page.queue_free()
		page = null
	_shade.material.set_shader_parameter("sides", Vector4.ZERO)
	_star.visible = false
	_fade(1.0, 0.0, 0.0 if _calm else 0.4)
	_tween.tween_callback(func() -> void:
		visible = false
		where = ""
		set_process(false)
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED)


func _fade(from: float, to: float, time: float) -> void:
	_shot.visible = from == 1.0
	_star.visible = true
	if _tween != null:
		_tween.kill()
	_veil = from
	_tween = create_tween()
	_tween.tween_property(self, "_veil", to, maxf(time, 0.01)).set_trans(Tween.TRANS_SINE)


## Solange der Saal das ganze Bild füllt, braucht die Insel dahinter nicht gezeichnet zu werden.
func _world(on: bool) -> void:
	get_viewport().disable_3d = not on


func _exit_tree() -> void:
	if get_viewport() != null:
		get_viewport().disable_3d = false


func _pose(k: String) -> Transform3D:
	var s: Array = STAND[k]
	var o: Vector3 = spots[k].position
	var eye: Vector3 = o + s[0]
	var aim: Vector3 = o + s[1]
	var wide := extent().x / extent().y
	# Auf schmalen Bildern weiter zurücktreten, damit das Schaustück ganz im Bild bleibt.
	eye = aim + (eye - aim) * clampf(1.777 / wide, 1.0, 1.5)
	var shift: float = eye.distance_to(aim) * tan(deg_to_rad(camera.fov) * 0.5) * wide * float(s[2])
	return Transform3D(Basis.looking_at(aim - eye), eye + Vector3(shift, 0, 0))


func _process(delta: float) -> void:
	if where == "":
		return
	# Hinter dem geöffneten Stammbaum bleibt die Kuppel als Standbild erhalten.
	# Die Sterne bewegen sich auf ihrer eigenen Ebene.
	if _still_dome:
		if gaze and where == "creature": return
		_still_dome = false
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_clock += delta if not _calm else 0.0
	for id: String in _made:
		if _made[id] is ShaderMaterial and not id in ["brass"]:
			_made[id].set_shader_parameter("clock", _clock)
	for f: MeshInstance3D in flames:
		f.material_override.set_shader_parameter("clock", _clock)
	var want := _pose(where)
	var s: Vector4 = STAND[where][3]
	_lift = move_toward(_lift, 1.0 if gaze and where == "creature" else 0.0, 1.0 if _calm else delta / 1.1)
	if _lift > 0.0:
		var up := smoothstep(0.0, 1.0, _lift)
		want.basis = want.basis.rotated(want.basis.x, 0.84 * up)
		s = s.lerp(Vector4(0.52, 0.0, 0.62, 0.20), up)
	if _go < 1.0:
		_go = minf(_go + delta / 0.24, 1.0)
		if _go >= 1.0: _fields(false)
		var t := smoothstep(0.0, 1.0, _go)
		var way := _was.interpolate_with(want, t)
		way.origin += Vector3(0, 0.25, 1.1) * sin(t * PI)
		camera.transform = way
	else:
		camera.transform = want
	if not _calm:
		var m := (_root.get_local_mouse_position() / extent() - Vector2.ONE * 0.5).clamp(Vector2.ONE * -0.5, Vector2.ONE * 0.5)
		_drift = _drift.lerp(m, 1.0 - exp(-delta * 2.5))
		camera.position += camera.basis * Vector3(_drift.x * 0.32, -_drift.y * 0.18, 0)
	(_made.dome as Node3D).position = camera.position
	var mat: ShaderMaterial = _shade.material
	var had: Vector4 = mat.get_shader_parameter("sides") if mat.get_shader_parameter("sides") != null else Vector4.ZERO
	mat.set_shader_parameter("sides", s if _calm else had.lerp(s, 1.0 - exp(-delta * 5.0)))
	mat.set_shader_parameter("veil", _veil)
	mat.set_shader_parameter("round_", smoothstep(0.0, 1.0, _lift))
	mat.set_shader_parameter("clock", _clock)
	if where == "being" or _go < 1.0: _weigh(delta)
	gallery.update(_clock)
	if where == "creature" and pet != null and Omg.mod("life").list.has(pet_id):
		_live(Omg.mod("life").list[pet_id])
	if gaze and _lift >= 1.0 and _go >= 1.0 and _veil < 0.001:
		_still_dome = true
		view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Auf der Fahrt bleiben alle Stationen sichtbar. Im Stand brauchen entfernte
## Stationen weder Schatten noch Licht. Die Nachbarfelder bilden den Rand.
func _fields(travel: bool) -> void:
	var span_ := WIDE * maxf(1.05, extent().x / extent().y * .58)
	for id in spots:
		spots[id].visible = travel or absf(spots[where].position.x - spots[id].position.x) <= span_


func _sound(kind: String) -> void:
	if Omg.mod("fx") != null:
		Omg.mod("fx").ui("myth_leaf" if kind == "page" and where == "chronicle" else kind, -14.0)


## Der Weg zwischen den Stationen: fünf Zeichen an einem goldenen Faden, daneben die Rückkehr zur Insel.
class Star extends Control:
	const GAP := 108.0
	var hall: OmgHall
	var _over := -1
	var _serif: Font = preload("res://assets/fonts/CrimsonText.ttf")
	var _bold: Font = preload("res://assets/fonts/Inter-fett.ttf")

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_PASS
		resized.connect(queue_redraw)
		Omg.loc.language_changed.connect(queue_redraw)
		for i in hall.STAND.size() + 1:
			var g := OmgGlyph.make("", 30)
			add_child(g)

	func _spot(i: int) -> Vector2:
		var n: int = hall.book.pages().size()
		if i == n:
			return Vector2(size.x - 62.0, 60.0)
		return Vector2(size.x * 0.5 + (i - (n - 1) * 0.5) * GAP, size.y - 74.0)

	func _has_point(p: Vector2) -> bool:
		return _hit(p) >= 0

	func _hit(p: Vector2) -> int:
		for i in hall.book.pages().size() + 1:
			if _spot(i).distance_to(p) < 40.0:
				return i
		return -1

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT:
			_over = -1
			queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		var i := _hit(e.position) if e is InputEventMouse else -1
		if e is InputEventMouseMotion and i != _over:
			_over = i
			mouse_default_cursor_shape = CURSOR_POINTING_HAND
			queue_redraw()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and i >= 0:
			accept_event()
			var ids: Array = hall.book.pages()
			if i == ids.size():
				hall.book.close()
			else:
				hall.book.open(ids[i])

	func _draw() -> void:
		var ids: Array = hall.book.pages()
		var gold := Color(0.95, 0.78, 0.44)
		var a := _spot(0)
		var z := _spot(ids.size() - 1)
		OmgBand.strip(get_canvas_item(), Rect2(a.x - 170.0, a.y - 0.75, z.x - a.x + 340.0, 1.5), Color(gold, 0.8), 160.0, 160.0)
		for i in get_child_count():
			var g := get_child(i) as OmgGlyph
			g.visible = i <= ids.size()
			if not g.visible:
				continue
			var shut := i == ids.size()
			var c := _spot(i)
			var on: bool = not shut and ids[i] == hall.where
			var r := (36.0 if on else 28.0 if i != _over else 31.0) if not shut else (25.0 if i != _over else 28.0)
			if on:
				var cloth:=PackedVector2Array([c+Vector2(-27,4),c+Vector2(27,4),c+Vector2(26,55),c+Vector2(0,44),c+Vector2(-26,55)])
				draw_colored_polygon(cloth,Color("872840"))
				draw_polyline(cloth,gold,2.3,true)
				for k in 5:
					draw_circle(c, r + 5.0 + k * 5.0, Color(1.0, 0.82, 0.45, 0.075), true, -1.0, true)
			draw_circle(c, r, Color("0d1128"), true, -1.0, true)
			draw_circle(c, r - 3.0, Color("2a2350") if not on else Color("5a3f1c"), true, -1.0, true)
			draw_arc(c, r, 0.0, TAU, 64, gold if not on else Color("ffeab8"), 2.6, true)
			draw_arc(c, r - 5.0, 0.0, TAU, 64, Color(gold, 0.45), 1.0, true)
			if not shut:
				for k in 4:
					var d := Vector2.from_angle(k * PI * 0.5 + PI * 0.25)
					draw_polygon(PackedVector2Array([c + d * (r + 5.0), c + d * r + d.orthogonal() * 3.0, c + d * (r - 3.0), c + d * r - d.orthogonal() * 3.0]), PackedColorArray([Color.WHITE, gold, gold.darkened(0.3), gold]))
			g.kind = "cross" if shut else hall.book.PAGES[ids[i]][0]
			g.tint = Color("fff2cf") if on or i == _over else Color("f2cf8e")
			g.size = Vector2.ONE * r * 1.06
			g.position = c - g.size * 0.5
			g.queue_redraw()
			var words := OmgLoc.t("book.close" if shut else "book.page." + ids[i])
			if shut:
				if i == _over:
					_words(c + Vector2(-46, 7), words, _bold, 16, Color("fff2cf"), 2)
				continue
			_words(c + Vector2(0, r + 23.0), words, _serif, 23 if on else 20, Color("ffe9b8") if on else Color("e9ddc6"), 1)
			var key: int = hall.book.PAGES[ids[i]][1]
			if key != 0 and (on or i == _over):
				_words(c + Vector2(0, -r - 12.0), OS.get_keycode_string(key), _bold, 14, Color("f0c876"), 1)

	func _words(at: Vector2, words: String, font: Font, px: int, tint: Color, align: int) -> void:
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		at.x -= w * (0.5 if align == 1 else 1.0 if align == 2 else 0.0)
		draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Color(0.02, 0.02, 0.07, 0.91))
		draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
