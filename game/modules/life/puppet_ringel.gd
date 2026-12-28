class_name OmgPuppetRingel
extends OmgPuppet
## Ringelschweif. Stützt sich unterwegs auf die Knöchel und setzt sich zum Beobachten.
## Aufträge, Gesten, Blick und Fußkontakt kommen von derselben Puppe wie bei Brumm.

var _upright := .0
var _pinch := .0
var _bow := .0
var _sleep := .0
var _lean := .0


func _model() -> String:
	return "ringel"


func dress(genome: OmgGenome) -> void:
	super.dress(genome)
	body.skeleton.set_bone_pose_scale(body.bone.head,Vector3.ONE*(1.006+.056*genome.get_("broad")))
	var growth := pow(clampf(genome.get_("tail"),.76,1.25),.12)
	for i in range(1,8):
		body.skeleton.set_bone_pose_scale(body.bone["tail%d"%i],Vector3.ONE*growth)
	body.paint("ringel",1.)
	# Das Erbgut färbt innerhalb der Art: von Fuchsrot bis Sandgold, die Mitte ist Astras Entwurf.
	var coat := Color("deac61")
	coat.h = clampf(coat.h+(genome.get_("coat_h")-.07)*.277,.082,.133)
	coat.s = clampf(coat.s-(genome.get_("coat_l")-.27)*.37,.39,.79)
	coat.v = clampf(coat.v+(genome.get_("coat_l")-.27)*.3,.7,1.)
	_tint(coat)
	body.paint("belly",Color("fff2d6").darkened((.7-genome.get_("belly_l"))*.35))
	body.paint("stripe",Color("89532f").lightened(genome.get_("stripe_l")*.3-.024))
	body.paint("iris",Color.from_hsv(.082+.036*genome.get_("iris_h"),.77,.71))
	body.paint("disc",.66)


func detail(dist: float) -> void:
	var before := _lod
	super.detail(dist)
	if before!=_lod:
		body.view.set_surface_override_material(1,OmgFur.solid("ringel",0))
		body.view.set_surface_override_material(2,OmgFur.solid("ringel",1))


func _torso(delta: float) -> void:
	super._torso(delta)
	var stance:=acting.stance(pose)
	var rest := (1.-smoothstep(.06,.92,_rel())) if stance in ["stand","look"] else .0
	rest *= (1.-smoothstep(.0,.11*size,air))*(1.-acting.arm)
	_upright = lerpf(_upright,rest,1.-exp(-delta*5.7*_tempo))
	var sk := body.skeleton
	var hip: int = body.bone.hip
	var sway := .0 if acting.calm else .087*sin(TAU*_phase)*smoothstep(.2,1.7,_rel())
	# Der Nacken steht höher als bei Brumm. Zum Trinken knickt das Tier zusätzlich
	# in der Hüfte ein, beim Schlafen liegt die Wange zwischen den Händen.
	var low := pose=="eat" and acting.act not in ["eat_bush","eat_person","eat_tree"]
	_bow = lerpf(_bow,(1.17 if stance=="vigil" else float(low)),1.-exp(-delta*6.*_tempo))
	_sleep = lerpf(_sleep,float(stance in ["lie","weary","farewell"]),1.-exp(-delta*5.*_tempo))
	_lean = lerpf(_lean,float(stance=="vigil"),1.-exp(-delta*3.4*_tempo))
	var shift := Vector3(sway,-.274*_upright-.18*_bow-.191*_sleep-.219*_lean,.08*_upright-.359*_lean)
	sk.set_bone_pose_position(hip,sk.get_bone_pose_position(hip)+shift)
	body.turn("hip",sk.get_bone_pose_rotation(hip)*Quaternion(Vector3.RIGHT,.46*_upright-.445*_bow-.535*_sleep))
	var chest: int = body.bone.chest
	body.turn("chest",sk.get_bone_pose_rotation(chest)*Quaternion(Vector3.FORWARD,sway))


func _head_and_tail(delta: float) -> void:
	var small := not acting.weight and acting.radius>0. and acting.radius<=.43 and not acting.trunk
	var jaw := acting.jaw
	if small: acting.jaw -= (1.-acting.arm)*clampf(acting.radius*1.52,.23,.69)
	super._head_and_tail(delta)
	acting.jaw = jaw
	var sk := body.skeleton
	var correction := .46*_upright-.305*_bow-.2*_sleep+.42*maxf(.0,_p[1]-_p[0])
	body.turn("neck",Quaternion(Vector3.RIGHT,-correction)*sk.get_bone_pose_rotation(body.bone.neck))
	# Große Lasten bleiben am Arm, kleine werden mit der Hand untersucht.
	_pinch = move_toward(_pinch,float(small),delta*4.3)
	var wag := .0 if acting.calm else clampf(_tail.x,-.74,.74)
	var lift := clampf(_tail.y,-.46,.45)
	var lean := -.083*_upright-.128*lift+.394*_sleep
	body.turn("tail1",sk.get_bone_pose_rotation(body.bone.hip).inverse()*Quaternion.from_euler(Vector3(lean,.068+.286*_upright+.29*wag-.53*curl*resting_side,0)))
	for j in range(2,8):
		var wave := .0 if acting.calm else .026*sin(_t*3.1-.64*j)
		var turn := Quaternion(Vector3.UP,wag*.094+wave-.246*curl*resting_side)
		if j==3: turn *= Quaternion(Vector3.RIGHT,-lean*.78)
		body.turn("tail%d"%j,turn)
	if not small and acting.arm<.001:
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
	if i==3: acting.paw[1] += Vector3(.013,2.337,-.968)*_pinch
	super._leg(i)
	acting.paw[i/2] = palm
	var side := "r" if i==3 else "l"
	var open := clampf(palm.y+float(_feet[i][2])*.33,.0,1.)
	for f in 4:
		body.turn("finger_"+side+str(f),Quaternion(Vector3.RIGHT,open*(.39+.083*f)-.39*grab))
	body.turn("thumb_"+side,Quaternion(Vector3.UP,(open*.31-.61*grab)*(1. if i==3 else -1.)))
	if i==3 and _pinch>.001 and not acting.weight:
		# Zwischen Daumen und Zeigefinger. Die Fingerspitzen zeigen zur Nase.
		var sk := body.skeleton
		var b: int = body.bone.leg_r3
		var wrist := sk.get_bone_global_pose(b)
		var parent := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
		var lifted := Quaternion.from_euler(Vector3(1.95,.29,-.25))
		body.turn("leg_r3",sk.get_bone_pose_rotation(b).slerp(parent.inverse()*lifted,_pinch))
		for j in 4:
			body.turn("finger_r"+str(j),Quaternion(Vector3.RIGHT,[.13,.91,1.13,1.24][j]*_pinch))
		body.turn("thumb_r",Quaternion(Vector3.RIGHT,-.87*_pinch))
		carry = global_transform*(wrist.origin+lifted*Vector3(-.217,-.36,-.336))
	elif i==3 and grab>.0:
		var palm_pos := body.skeleton.get_bone_global_pose(body.bone.leg_r3)*Vector3(0,-.19,-.093)
		var center := palm_pos+Vector3(acting.side*.84,.0,.0)
		center.y = maxf(center.y,acting.side*.78+.12)
		carry = global_transform*center


func _face(delta: float) -> void:
	super._face(delta)
	# Die Augen sitzen vor der Maske. Beim Blinzeln gleiten sie unter die Lider.
	var shut := smoothstep(.47,.96,body.view.get_blend_shape_value(0))
	var squash := Vector3(.92-.53*shut,.582-.54*shut,.92-.82*shut)
	squash*=1.+_cub*.17*(1.-shut)
	body.paint("pupil",.59+.08*_cub+.09*acting.surprise)
	body.shape(0,maxf(.19+.067*acting.grin,body.view.get_blend_shape_value(0)))
	for eye in ["eye_l","eye_r"]:
		var glance := .21*sin(_t*1.76)*(.0 if acting.calm else .48)+-.28*_pinch
		body.turn(eye,Quaternion.from_euler(Vector3(_gaze.y,_gaze.x+glance,0.)))
		body.skeleton.set_bone_pose_scale(body.bone[eye],squash)
