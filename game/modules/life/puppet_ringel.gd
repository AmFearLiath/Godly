class_name OmgPuppetRingel
extends OmgPuppet
## Ringelschweif. Stützt sich unterwegs auf die Knöchel und setzt sich zum Beobachten.
## Aufträge, Gesten, Blick und Fußkontakt kommen von derselben Puppe wie bei Brumm.

const CURL := Vector3(1.235,2.92,2.256)
const AXIS := Vector3(-.804,0,.69)
var _upright := .0
var _grip := .0
var _bow := .0
var _sleep := .0


func _model() -> String:
	return "ringel"


func dress(genome: OmgGenome) -> void:
	super.dress(genome)
	body.skeleton.set_bone_pose_scale(body.bone.head,Vector3.ONE*(1.15+.09*genome.get_("broad")))
	var growth := pow(clampf(genome.get_("tail"),.76,1.25),.12)
	for i in range(1,8):
		body.skeleton.set_bone_pose_scale(body.bone["tail%d"%i],Vector3.ONE*growth)
	body.paint("ringel",1.)
	# Das Erbgut färbt innerhalb der Art: von Fuchsrot bis Sandgold, die Mitte ist Astras Entwurf.
	var coat := Color("de821f")
	coat.h = clampf(coat.h+(genome.get_("coat_h")-.07)*.5,.03,.13)
	coat.s = clampf(coat.s-(genome.get_("coat_l")-.27)*.55,.45,.95)
	coat.v = clampf(coat.v+(genome.get_("coat_l")-.27)*.3,.7,1.)
	body.paint("coat",coat)
	body.paint("belly",Color("fff2d6").darkened((.7-genome.get_("belly_l"))*.35))
	body.paint("stripe",Color("542719").lightened(genome.get_("stripe_l")*.3-.024))
	body.paint("iris",Color.from_hsv(genome.get_("iris_h"),.8,1.))
	body.paint("disc",.81)


func detail(dist: float) -> void:
	var before := _lod
	super.detail(dist)
	if before!=_lod:
		body.view.set_surface_override_material(1,OmgFur.solid("ringel",0))
		body.view.set_surface_override_material(2,OmgFur.solid("ringel",1))


func _torso(delta: float) -> void:
	super._torso(delta)
	var rest := (1.-smoothstep(.06,.92,_rel())) if pose in ["stand","look"] else .0
	rest *= (1.-smoothstep(.0,.11*size,air))*(1.-acting.arm)
	_upright = lerpf(_upright,rest,1.-exp(-delta*5.7*_tempo))
	var sk := body.skeleton
	var hip: int = body.bone.hip
	var sway := .0 if acting.calm else .087*sin(TAU*_phase)*smoothstep(.2,1.7,_rel())
	# Der Nacken steht höher als bei Brumm. Zum Trinken knickt das Tier zusätzlich
	# in der Hüfte ein, beim Schlafen liegt die Wange zwischen den Händen.
	var low := pose=="eat" and acting.act not in ["eat_bush","eat_person","eat_tree"]
	_bow = lerpf(_bow,float(low),1.-exp(-delta*6.*_tempo))
	_sleep = lerpf(_sleep,float(pose=="lie"),1.-exp(-delta*5.*_tempo))
	var shift := Vector3(sway,-.636*_upright-.18*_bow-.092*_sleep,.08*_upright)
	sk.set_bone_pose_position(hip,sk.get_bone_pose_position(hip)+shift)
	body.turn("hip",sk.get_bone_pose_rotation(hip)*Quaternion(Vector3.RIGHT,.597*_upright-.445*_bow-.423*_sleep))
	var chest: int = body.bone.chest
	body.turn("chest",sk.get_bone_pose_rotation(chest)*Quaternion(Vector3.FORWARD,sway))


func _head_and_tail(delta: float) -> void:
	var small := acting.radius>0. and acting.radius<=.43 and not acting.trunk
	var jaw := acting.jaw
	if small: acting.jaw -= (1.-acting.arm)*clampf(acting.radius*1.52,.23,.69)
	super._head_and_tail(delta)
	acting.jaw = jaw
	var sk := body.skeleton
	var correction := .597*_upright-.305*_bow-.2*_sleep+.42*maxf(.0,_p[1]-_p[0])
	body.turn("neck",Quaternion(Vector3.RIGHT,-correction)*sk.get_bone_pose_rotation(body.bone.neck))
	# Große Lasten bleiben am Arm. Die letzte Windung schließt sich um kleine Lasten.
	_grip = move_toward(_grip,float(small),delta*5.)
	var wag := .0 if acting.calm else clampf(_tail.x,-.74,.74)*(1.-.84*_grip)
	var lift := clampf(_tail.y,-.46,.45)
	var hook := _grip*clampf((acting.radius-.19)*1.44,-.16,.37)
	var lean := -.083*_upright-.128*lift+.394*_sleep
	body.turn("tail1",sk.get_bone_pose_rotation(body.bone.hip).inverse()*Quaternion.from_euler(Vector3(lean,.068+.286*_upright+.29*wag,0)))
	for j in range(2,8):
		var wave := .0 if acting.calm else .026*sin(_t*3.1-.64*j)*(1.-_grip)
		var turn := Quaternion(Vector3.UP,wag*.094+wave)
		if j==3: turn *= Quaternion(Vector3.RIGHT,-lean*.78)
		if j>=6: turn *= Quaternion(AXIS.normalized(),-hook*(.56 if j==6 else .81))
		body.turn("tail%d"%j,turn)
	if small:
		var tip := sk.get_bone_global_pose(body.bone.tail7)
		carry = global_transform*(tip*(CURL-body.rest("tail7")+Vector3(-.066,.087,-.078)*hook))
	elif acting.arm<.001:
		carry = global_transform*(sk.get_bone_global_pose(body.bone.head)*Vector3(0,-.2,-.572))


func _leg(i: int) -> void:
	# Handflächen schließen sich beim Greifen, Finger lockern sich beim Vorführen.
	if i%2==0:
		super._leg(i)
		return
	var palm: Vector3 = acting.paw[i/2]
	var grab := acting.arm if i==3 else .0
	if acting.arm>.0:
		if i==1: acting.paw[0] -= Vector3(.38+acting.side*.61,.71,-.25)*acting.arm
		else: acting.paw[1] += Vector3(.136,.71,-.29)*grab
	super._leg(i)
	acting.paw[i/2] = palm
	var side := "r" if i==3 else "l"
	var open := clampf(palm.y+float(_feet[i][2])*.33,.0,1.)
	for f in 4:
		body.turn("finger_"+side+str(f),Quaternion(Vector3.RIGHT,open*(.39+.083*f)-.39*grab))
	body.turn("thumb_"+side,Quaternion(Vector3.UP,(open*.31-.61*grab)*(1. if i==3 else -1.)))
	if i==3 and grab>.0:
		var palm_pos := body.skeleton.get_bone_global_pose(body.bone.leg_r3)*Vector3(0,-.19,-.093)
		var center := palm_pos+Vector3(acting.side*.84,.0,.0)
		center.y = maxf(center.y,acting.side*.78+.12)
		carry = global_transform*center


func _face(delta: float) -> void:
	super._face(delta)
	# Die Augen sitzen vor der Maske. Beim Blinzeln gleiten sie unter die Lider.
	var shut := smoothstep(.47,.96,body.view.get_blend_shape_value(0))
	var squash := Vector3(1.-.49*shut,1.-.92*shut,1.-.77*shut)
	for eye in ["eye_l","eye_r"]:
		body.skeleton.set_bone_pose_scale(body.bone[eye],squash)
