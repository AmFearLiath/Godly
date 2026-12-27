class_name OmgAdvisor
extends Node3D
## Eine Beraterfigur mit Gesten, Flügelschlag, Mimik und Lippenbewegung.

## Geste: rechter Arm oben, unten, linker Arm oben, unten (Grad), Rumpf vor, Kopf (nicken, neigen), Stimmung
const GESTURES := {
	"idle": [Vector3(8, 0, -14), Vector3(28, 0, 0), Vector3(8, 0, -14), Vector3(28, 0, 0), 0.0, Vector2(0, 0), ""],
	"talk": [Vector3(38, 0, 12), Vector3(62, 0, 18), Vector3(20, 0, -4), Vector3(50, 0, 0), 2.0, Vector2(2, 5), ""],
	"point": [Vector3(82, 10, 18), Vector3(6, 0, 0), Vector3(-10, 0, 30), Vector3(80, 0, -60), 6.0, Vector2(-4, 0), ""],
	"shrug": [Vector3(20, 0, 22), Vector3(50, 0, 62), Vector3(20, 0, 22), Vector3(50, 0, 62), -4.0, Vector2(-4, 16), "sad"],
	"facepalm": [Vector3(88, -54, -4), Vector3(4, 27, 0), Vector3(0, 0, -10), Vector3(40, 0, 0), 12.0, Vector2(-22, 0), "sad"],
	"laugh": [Vector3(30, -30, -8), Vector3(80, 0, 0), Vector3(30, -30, -8), Vector3(80, 0, 0), -10.0, Vector2(9, 0), "smile"],
	"cheer": [Vector3(20, 0, 118), Vector3(20, 0, 20), Vector3(20, 0, 118), Vector3(20, 0, 20), -6.0, Vector2(12, 0), "smile"],
	"polish": [Vector3(58, -34, 0), Vector3(64, 0, 0), Vector3(52, -20, 10), Vector3(74, 0, 0), 8.0, Vector2(-14, -8), "smile"],
	"torch": [Vector3(88, 0, 4), Vector3(10, 0, 0), Vector3(10, 0, 18), Vector3(70, 0, 0), 22.0, Vector2(6, -6), "smile"],
	"think": [Vector3(56, -56, -4), Vector3(4, 24, 0), Vector3(26, -52, 0), Vector3(16, -8, 0), 4.0, Vector2(6, 12), ""],
	"cross": [Vector3(26, -54, 0), Vector3(14, -8, 0), Vector3(36, -58, -6), Vector3(10, 4, 0), -4.0, Vector2(4, 0), "angry"],
	"scold": [Vector3(62, 0, 24), Vector3(72, 0, 0), Vector3(0, 0, 32), Vector3(84, 0, -60), 12.0, Vector2(-4, 0), "angry"],
	"shock": [Vector3(60, -10, 40), Vector3(96, 0, 0), Vector3(60, -10, 40), Vector3(96, 0, 0), -12.0, Vector2(6, 0), "sad"],
	"tumble": [Vector3(30, 0, 110), Vector3(10, 0, 0), Vector3(-40, 0, 95), Vector3(10, 0, 0), -16.0, Vector2(18, 0), "sad"],
}

var kind := "engel"
var body: OmgBody
var gesture := "idle"
var flying := true
var look_at_ := Vector3.INF
var halo: Node3D
var torch: Node3D
var halo_in_hand := 0.0
var speaking := 0.0                     ## Restzeit der Sprechbewegung

var _g: Array = []
var _mood := Vector4.ZERO               ## blink, smile, sad, angry
var _t := randf() * 10.0
var _blink := 1.5
var _head := Vector3.ZERO
var _jaw := 0.0
var _hold := 0.0
var _arches: Array[MeshInstance3D] = []


static func make(which: String, shells := 16) -> OmgAdvisor:
	var a := OmgAdvisor.new()
	a.kind = which
	a._build(shells)
	return a


func _build(shells: int) -> void:
	body = OmgBody.make("res://assets/bodies/%s.res" % kind)
	add_child(body)
	OmgFur.dress(body.view, shells)
	var good := kind == "engel"
	var wing := ShaderMaterial.new()
	wing.shader = load("res://shaders/wing.gdshader")
	wing.set_shader_parameter("noise_tex", load("res://assets/tex/noise.webp"))
	wing.set_shader_parameter("kind", 0 if good else 1)
	wing.set_shader_parameter("tint", Color(0.96, 0.94, 0.9) if good else Color(0.42, 0.07, 0.05))
	var v := body.view
	v.set_surface_override_material(5, wing)
	v.set_instance_shader_parameter("coat", Color(.93,.934,.96) if good else Color(.212,.108,.122))
	v.set_instance_shader_parameter("belly", Color(.99,.976,.947) if good else Color(.49,.222,.12))
	v.set_instance_shader_parameter("stripe", Color(0.98, 0.86, 0.62) if good else Color(0.045, 0.03, 0.035))
	v.set_instance_shader_parameter("gene", Vector4(1.02,1.27,.52,.2) if good else Vector4(.824,1.22,.91,.2))
	v.set_instance_shader_parameter("iris", Color(0.16, 0.42, 0.78) if good else Color(0.95, 0.30, 0.04))
	v.set_instance_shader_parameter("disc", .699 if good else .77)
	v.set_instance_shader_parameter("pupil", .641 if good else .538)
	v.set_instance_shader_parameter("own", 1.0)
	for sign_: float in [-1.,1.]:
		var brow := MeshInstance3D.new()
		brow.mesh = _arch(good,sign_)
		body.add_child(brow)
		_arches.append(brow)
	for i in 5:
		_g.append(GESTURES.idle[i])
	_g.append(Vector2.ZERO)
	if good:
		halo = Node3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.255
		ring.outer_radius = 0.315
		ring.rings = 48
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.78, 0.36)
		m.metallic = 1.0
		m.roughness = 0.18
		m.emission_enabled = true
		m.emission = Color(1.0, 0.70, 0.25)
		m.emission_energy_multiplier = 1.7
		ring.material = m
		var r := MeshInstance3D.new()
		r.mesh = ring
		halo.add_child(r)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.45)
		l.omni_range = 1.6
		l.light_energy = 0.35
		halo.add_child(l)
		add_child(halo)


## Geschwungene Brauen folgen dem Kopf und heben sich an den Mundwinkeln
## beim Lachen. Beide Enden laufen in der Fellschicht aus.
static func _arch(good: bool, side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		for j in 8:
			for k in ([0,1,2,1,3,2] if side<0. else [0,2,1,1,2,3]):
				var u := (i+float(k%2))/20.
				var a := TAU*(j+float(k>>1))/8.
				var root := Vector3((u-.5)*.229*side,(.04 if good else .021)*sin(u*PI),.099*u*u-.016*sin(u*PI))
				var r := .001+.029*pow(maxf(0.,sin(u*PI)),.59)*(1.26-.67*u)
				var axis := Vector3(0,cos(a),sin(a))
				st.set_normal(axis)
				st.set_color(Color(1.,.817,.679)*(.72+.21*axis.y))
				st.add_vertex(root+axis*r)
	st.index()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .78
	mat.albedo_color = Color("7c5444") if good else Color("36151e")
	st.set_material(mat)
	return st.commit()


## Spielt eine Geste; `seconds` 0 hält sie bis zur nächsten.
func play(name: String, seconds := 0.0) -> void:
	gesture = name
	_hold = seconds


func say(seconds: float) -> void:
	speaking = seconds


func hand_at(side := "r") -> Vector3:
	return global_transform * (body.skeleton.get_bone_global_pose(body.bone["arm_%s3" % side]) * Vector3(0, -0.02, -0.16))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	speaking = maxf(speaking - delta, 0.0)
	if _hold > 0.0:
		_hold -= delta
		if _hold <= 0.0:
			gesture = "idle"
	var want: Array = GESTURES[gesture]
	var k := 1.0 - exp(-delta * 8.0)
	for i in 6:
		_g[i] = lerp(_g[i], want[i], k)
	var talk := clampf(speaking * 4.0, 0.0, 1.0)
	var beat := sin(_t * 5.3) * talk
	var shake := 0.0
	if gesture == "laugh":
		shake = sin(_t * 22.0) * 2.4
	var rub := Vector3(sin(_t * 11.0) * 9.0, cos(_t * 11.0) * 9.0, 0) if gesture == "polish" else Vector3.ZERO
	_arm("r", _g[0] + Vector3(beat * 9.0, 0, beat * 5.0) + (Vector3(sin(_t * 9.0) * 10.0, 0, 0) if gesture in ["scold", "point"] else Vector3.ZERO), _g[1] + rub + Vector3(beat * 12.0, 0, 0))
	_arm("l", _g[2] + Vector3(-beat * 7.0, 0, -beat * 4.0), _g[3] - rub * 0.3)
	var hover := sin(_t * 2.6) * (0.045 if flying else 0.0)
	var breathe := sin(_t * 2.1) * 0.9
	body.position = Vector3(sin(_t * 1.1) * 0.02, hover, 0)
	body.turn("hip", _q(Vector3(-_g[4] * 0.35, 0, sin(_t * 1.7) * 1.5)))
	body.turn("chest", _q(Vector3(-_g[4] * 0.65 + breathe + shake, beat * 3.0, 0)))
	_look(delta, beat, shake)
	_wings()
	for i in 3:
		body.turn("tail%d" % (i + 1), _q(Vector3(sin(_t * 1.9 - i * 0.8) * 10.0, sin(_t * 1.3 - i * 0.9) * 20.0, 0)))
	for s in [["leg_r", 1.0], ["leg_l", -1.0]]:
		body.turn(s[0], _q(Vector3((-14.0 + sin(_t * 2.4 + s[1]) * 9.0) if flying else 0.0, 0, s[1] * 3.0)))
	_face(delta, str(want[6]), talk)
	if halo != null:
		var head := body.skeleton.get_bone_global_pose(body.bone.head)
		var up := body.transform * head * Transform3D(Basis.from_euler(Vector3(0.10 + sin(_t * 1.5) * 0.05, 0, 0.06)), Vector3(0, 0.98 + sin(_t * 2.0) * 0.015, 0.02))
		var hand := body.transform * body.skeleton.get_bone_global_pose(body.bone.arm_l3) * Transform3D(Basis.from_euler(Vector3(1.0, 0.0, 0.2)), Vector3(-0.10, 0.10, -0.16))
		halo_in_hand = move_toward(halo_in_hand, 1.0 if gesture == "polish" else 0.0, delta * 3.0)
		halo.transform = up.interpolate_with(hand, smoothstep(0.0, 1.0, halo_in_hand))


static func _q(deg: Vector3) -> Quaternion:
	return Quaternion.from_euler(deg * PI / 180.0)


func _arm(side: String, a: Vector3, b: Vector3) -> void:
	var m := 1.0 if side == "r" else -1.0
	body.turn("arm_%s1" % side, _q(Vector3(a.x, a.y * -m, a.z * m)))
	body.turn("arm_%s2" % side, _q(Vector3(b.x, b.y * -m, b.z * m)))
	body.turn("arm_%s3" % side, _q(Vector3(-b.x * 0.15, 0, 0)))


func _look(delta: float, beat: float, shake: float) -> void:
	var goal := Vector3(_g[5].x + beat * 3.0 + shake, sin(_t * 0.6) * 5.0, _g[5].y + sin(_t * 0.9) * 2.0)
	var eyes := Vector2.ZERO
	if look_at_ != Vector3.INF:
		var l := (global_transform * body.transform).affine_inverse() * look_at_ - Vector3(0, 1.35, -0.2)
		var yaw := rad_to_deg(atan2(-l.x, -l.z))
		var tilt := rad_to_deg(atan2(l.y, Vector2(l.x, l.z).length()))
		goal.y = clampf(yaw, -65.0, 65.0) * 0.75
		goal.x += clampf(tilt, -40.0, 40.0) * 0.6
		eyes = Vector2(clampf(yaw - _head.y, -20.0, 20.0), clampf(tilt - _head.x, -14.0, 14.0))
	_head = _head.lerp(goal, 1.0 - exp(-delta * 7.0))
	body.turn("head", _q(_head))
	for e in ["eye_r", "eye_l"]:
		body.turn(e, _q(Vector3(eyes.y, eyes.x, 0)))
	var perk := 8.0 * sin(_t * 0.7) + (14.0 if gesture in ["shock", "cheer"] else (-16.0 if gesture in ["facepalm", "tumble"] else 0.0))
	body.turn("ear_r", _q(Vector3(0, 0, perk + maxf(sin(_t * 1.3) - 0.95, 0.0) * 300.0)))
	body.turn("ear_l", _q(Vector3(0, 0, -perk)))


func _wings() -> void:
	var rate := 13.0 if flying else 1.1
	var amp := 30.0 if flying else 4.0
	var s := sin(_t * rate)
	var c := sin(_t * rate - 1.0)
	var fold := 0.0 if flying else 42.0
	for x in [["r", 1.0], ["l", -1.0]]:
		body.turn("wing_%s1" % x[0], _q(Vector3(0, x[1] * (-18.0 - fold + c * 6.0 * (1.0 if flying else 0.2)), x[1] * (s * amp + (6.0 if flying else -22.0)))))
		body.turn("wing_%s2" % x[0], _q(Vector3(0, x[1] * (-10.0 - fold * 0.8), x[1] * (c * amp * 0.8 - fold * 0.7))))


func _face(delta: float, mood: String, talk: float) -> void:
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.2, 4.5)
	var lid := 1.0 - absf(_blink + 0.065) / 0.065 if _blink < 0.0 else 0.0
	var base := 0.24 if kind == "engel" else 0.32
	var goal := Vector4(maxf(lid, 0.85 if gesture == "facepalm" else (0.5 if gesture == "laugh" else 0.0)), base, 0.0, 0.0 if kind == "engel" else 0.22)
	match mood:
		"smile": goal.y = 1.0
		"sad": goal = Vector4(goal.x, 0.0, 1.0, 0.0)
		"angry": goal = Vector4(goal.x, 0.0, 0.0, 1.0)
	_mood = _mood.lerp(goal, 1.0 - exp(-delta * 10.0))
	_mood.x = maxf(_mood.x, lid)
	var head := body.skeleton.get_bone_global_pose(body.bone.head)
	for eye in ["eye_l","eye_r"]:
		body.skeleton.set_bone_pose_scale(body.bone[eye],Vector3(1.,1.-.84*_mood.x,1.-.33*_mood.x))
	for i in 2:
		var s := float(i*2-1)
		var good := kind=="engel"
		var pos := Vector3(.186*s,.492,-.48) if good else Vector3(.167*s,.403,-.47)
		pos.y += .028*_mood.y+.031*_mood.z-.023*_mood.w+(.051 if gesture=="shock" else 0.)
		var tilt := (-.13 if good else .33)+.29*_mood.w-.41*_mood.z+.07*s*_mood.y
		_arches[i].transform = head*Transform3D(Basis(Vector3.BACK,s*tilt),pos)
	for i in 4:
		body.view.set_blend_shape_value(i, _mood[i])
	var open := talk * (0.35 + 0.35 * sin(_t * 17.0) + 0.25 * sin(_t * 11.3 + 1.0))
	if gesture in ["laugh", "shock", "tumble", "cheer"]:
		open = maxf(open, 0.65 + 0.17 * sin(_t * 20.0))
	_jaw = lerpf(_jaw, clampf(open, 0.0, 1.0), 1.0 - exp(-delta * 24.0))
	body.turn("jaw", Quaternion(Vector3.RIGHT, -_jaw * 0.422))
