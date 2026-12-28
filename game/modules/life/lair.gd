class_name OmgLair
extends Node3D
## Die Bruthöhle am Nestplatz: Hier werden Eier warm. Sie ist nur Bild; ob ein Ei warm liegt, entscheidet
## allein der Abstand zum Nestplatz (`life.snug`). Bei Nacht und wenn ein Ei wartet, glimmt der Eingang.

const CLEAR := 11.0                     ## so weit bleibt der Platz frei von Bäumen und Felsen
const LEVEL := 6.5

var _light: OmniLight3D


## Räumt den Platz. Gehört zur Simulation und geschieht genau einmal je Welt.
static func settle(at: Vector3) -> void:
	Omg.mod("terrain").flatten(at, LEVEL, at.y, 5.0)
	var flora := Omg.mod("flora")
	if flora != null:
		for id in flora.around(at, CLEAR):
			flora.take(id)


func place(at: Vector3) -> void:
	var town := Omg.mod("settlement")
	var to: Vector3 = town.town(0).center - at if town != null and not town.town(0).is_empty() else Vector3.BACK
	var build := Omg.mod("structures")
	if build == null or build.draw == null:
		return
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	add_child(body)
	var m := MeshInstance3D.new()
	m.mesh = build.mesh("decor_cave")
	body.add_child(m)
	var s := CollisionShape3D.new()
	s.shape = SphereShape3D.new()
	s.shape.radius = 3.7
	s.position = Vector3(0, 1.8, -3.4)      # endet hinter dem Nest, sonst drückte sie das Ei hinaus
	body.add_child(s)
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 2.2, 3.4)
	_light.omni_range = 13.0
	_light.light_color = Color(1.0, 0.72, 0.36)
	_light.shadow_enabled = false
	add_child(_light)
	# Das Nest liegt vor der Höhle auf dem Nestplatz selbst, der Bau dahinter.
	var turn := Basis(Vector3.UP, atan2(to.x, to.z))
	var back: Vector3 = at - turn.z * 2.6
	if Omg.mod("camera") != null:
		Omg.mod("camera").faces.append([at, atan2(to.x, to.z) + 0.35])
	global_transform = Transform3D(turn, Vector3(back.x, minf(Omg.mod("terrain").height(back.x, back.z), at.y) - 0.05, back.z))


func _process(_delta: float) -> void:
	if _light == null:
		return
	var sky := Omg.mod("sky")
	var dark: float = sky.night if sky != null else 0.0
	var beat := 0.0 if Omg.config.get_value("access/reduced_motion") else 0.12 * sin(Time.get_ticks_msec() * 0.0021)
	_light.light_energy = 0.5 + dark * 1.8 + beat
