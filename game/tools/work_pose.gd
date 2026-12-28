extends RefCounted
## Neue Bewegungen werden einmal in der Werkstatt berechnet. Die Füße der
## Träger behalten die Phase und die Schrittlänge des gebackenen Gehzyklus.
## Gelenk 23 ist der gemeinsame Griffpunkt für alle Lasten und Geräte.
const GRIP := 23
const HIP := Vector3(0,.964,-.018)
const EXTRAS := [
	# Ausgangshaltung, Dauer (bei Schritten aus dem Original)
	[0,6.6],[0,1.52],[0,1.08],[0,4.6],[0,2.4],
	[11,0.],[11,0.],[11,0.],[0,2.98],[0,1.16],[2,0.],
	[13,1.31],[0,1.91],[0,1.24],[2,0.],[0,2.54],
	[0,2.12],[0,7.36],[0,3.8]
]


static func _read(pic: Image, row: int, b: int) -> Transform3D:
	var x := pic.get_pixel(b*3,row)
	var y := pic.get_pixel(b*3+1,row)
	var z := pic.get_pixel(b*3+2,row)
	return Transform3D(Basis(Vector3(x.r,y.r,z.r),Vector3(x.g,y.g,z.g),Vector3(x.b,y.b,z.b)),Vector3(x.a,y.a,z.a))


static func bake(src: Image, info: Array, names: Array, fps: float) -> Image:
	assert(names.size()==16+EXTRAS.size() and names.size()<=48)
	info.resize(16)
	var start := int(info[15][0]+info[15][1])
	var rows := start
	for j in EXTRAS.size():
		var base: Array = info[EXTRAS[j][0]]
		var walk: bool = EXTRAS[j][1]==0.
		var duration: float = base[2] if walk else EXTRAS[j][1]
		var count := int(base[1]) if walk else roundi(fps*duration)
		info.append([rows,count,duration,names[16+j],base[4] if walk else 0.])
		rows += count
	var dst := Image.create((GRIP+1)*3,rows,false,Image.FORMAT_RGBAH)
	dst.blit_rect(src,Rect2i(0,0,GRIP*3,start),Vector2i.ZERO)
	for code in range(16,names.size()):
		var base: Array = info[EXTRAS[code-16][0]]
		for frame in int(info[code][1]):
			var u := float(frame)/float(info[code][1])
			var p: Array[Transform3D] = []
			var row := int(base[0])+int(roundf(u*float(base[1])))%int(base[1])
			for b in GRIP:
				p.append(_read(src,row,b))
			p.append(Transform3D.IDENTITY)
			_pose(code,u,p)
			for b in p.size():
				var a := p[b]
				for k in 3:
					dst.set_pixel(b*3+k,int(info[code][0])+frame,Color(a.basis.x[k],a.basis.y[k],a.basis.z[k],a.origin[k]))
	return dst


static func _pivot(at: Vector3, basis: Basis) -> Transform3D:
	return Transform3D(basis,at-basis*at)


static func _torso(p: Array[Transform3D], pitch: float, yaw: float, roll := 0.) -> void:
	for b in [2,3,4,5,6,7,15]:
		var f := .39 if b==2 else .74 if b==3 else 1.
		var turn := Basis(Vector3.UP,yaw*f)*Basis(Vector3.BACK,roll*f)*Basis(Vector3.RIGHT,pitch*f)
		p[b] = _pivot(HIP,turn)*p[b]
		if b==6:
			p[b] = _pivot(p[b]*Vector3(0,1.53,0),Basis(Vector3.RIGHT,-pitch*.35))*p[b]


static func _link(start: Vector3, end: Vector3, a: Vector3, b: Vector3) -> Transform3D:
	var rot := Basis(Quaternion((end-start).normalized(),(b-a).normalized()))
	return Transform3D(rot,a-rot*start)


## Zweigliedrige Kette mit seitlichem Ellbogenpol und begrenzter Reichweite.
static func _arm(p: Array[Transform3D], side: float, goal: Vector3, lift := 0.) -> void:
	var shoulder := Vector3(side*.148,1.432,-.059)
	var elbow := Vector3(side*.469,1.431,-.079)
	var palm := Vector3(side*.861,1.395,-.051)
	var a := p[4]*shoulder
	var l1 := shoulder.distance_to(elbow)
	var l2 := elbow.distance_to(palm)
	var dir := (goal-a).normalized()
	var d := clampf(a.distance_to(goal),.146,l1+l2-.001)
	var fore := (d*d+l1*l1-l2*l2)/(2.*d)
	var pole := Vector3(.84*side,-.93+lift,-.69)
	var e := a+dir*fore+pole.slide(dir).normalized()*sqrt(maxf(.0,l1*l1-fore*fore))
	var b := 8 if side>0. else 16
	p[b] = _link(shoulder,elbow,a,e)
	p[b+1] = _link(elbow,palm,e,a+dir*d)
	p[b+2] = p[b+1]


static func _pose(code: int, u: float, p: Array[Transform3D]) -> void:
	var a := u*TAU
	var s := sin(a)
	var c := cos(a)
	var swing := .5-.5*c
	var right := Vector3(-.32,.82,.04)
	var left := Vector3(.32,.82,.04)
	var grip := Transform3D.IDENTITY
	var lift := .0
	match code:
		16: # Zwei Hiebe, Mähen und eine Handvoll Saat aus dem Beutel.
			var harvest := minf(1.,u/.7)
			a = harvest*TAU
			var sow := smoothstep(.66,.775,u)*(1.-smoothstep(.927,1.,u))
			var cast_seed := smoothstep(.788,.867,u)*(1.-smoothstep(.889,.984,u))
			var chop := pow(.5-.5*cos(a*3.),1.56)
			var sweep := smoothstep(.56,.68,harvest)*(1.-smoothstep(.88,1.,harvest))
			var bend := lerpf(chop,.86,sweep)
			var turn := .52*sweep*sin(a*3.)-.13
			_torso(p,.18+.57*bend,turn+.34*sow-.64*cast_seed)
			grip = Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,1.43+.91*bend),Vector3(-.08+.36*turn,1.19-.5*bend,.462+.086*bend))
			grip.origin = grip.origin.lerp(Vector3(-.386,1.03,.298),sow)
			grip.basis = grip.basis.slerp(Basis(Vector3.RIGHT,2.77),sow)
			left = (grip*Vector3(0,.144,0)).lerp(Vector3(.194,.996,.286),sow)
			left = left.lerp(Vector3(.574,1.238,.495),cast_seed)
			right = grip*Vector3(0,-.139,0)
		17,28: # Der schwere Kopf zieht schneller hinunter als er aufsteigt.
			var hit := smoothstep(.26,.55,u)*(1.-smoothstep(.58,.98,u))
			var wind := sin(a)*.16
			_torso(p,-.12+.79*hit,-.22+.28*hit,.083*c)
			grip = Transform3D(Basis(Vector3.UP,-.14)*Basis(Vector3.RIGHT,-.21+2.42*hit),Vector3(-.16,1.748-.98*hit,.243+.351*hit+wind*.31))
			right = grip*Vector3(0,-.155,0)
			left = grip*Vector3(0,.115,0)
			lift = .4*(1.-hit)
		18,29: # Kurzer Hammerschlag mit Rückprall, freie Hand hält das Werkstück.
			var blow := smoothstep(.17,.43,u)*(1.-smoothstep(.58,.96,u))
			blow -= .125*exp(-pow(abs(u-.502)*38.,2.))
			_torso(p,.17+.239*blow,.14*s)
			right = Vector3(-.254,1.54-.48*blow,.286+.258*blow)
			left = Vector3(.226,1.035+.026*c,.52)
			grip = Transform3D(Basis(Vector3.RIGHT,.29+1.24*blow),right)
		19:
			_torso(p,-.118*swing,.41*s)
			right = Vector3(-.45-.17*swing,1.04+.82*swing,.245+.08*s)
			left = Vector3(.47+.1*swing,1.06+.77*swing+.16*sin(a*2.),.29-.065*s)
			lift = .58*swing
		20:
			var thrust := smoothstep(.25,.42,u)*(1.-smoothstep(.49,.77,u))
			_torso(p,.2*thrust,-.29+.48*thrust)
			grip = Transform3D(Basis(Vector3.UP,-.16)*Basis(Vector3.RIGHT,.22+1.31*thrust),Vector3(-.204,1.19+.13*thrust,.29+.176*thrust))
			left = grip*Vector3(.026,.193,0)
			right = grip*Vector3(0,-.26,0)
		21,22,23:
			var sway := sin(a+.5)*.032
			var bob := .032*sin(2.*a)
			_torso(p,.061 if code!=23 else .154,sway,.048 if code==22 else -sway)
			if code==22:
				grip = Transform3D(Basis(Vector3.RIGHT,-.105+sway)*Basis(Vector3.UP,-.128),Vector3(-.342+sway,1.509+bob,-.19))
				right = grip*Vector3(-.045,-.093,.305)
				left = Vector3(.372,.866,.1-.23*s)
			else:
				var food := code==21
				grip = Transform3D(Basis(Vector3.BACK,sway),Vector3(sway,1.02+bob if food else .97+bob,.443 if food else .406))
				left = grip*Vector3(.253,-.03,0)
				right = grip*Vector3(-.253,-.03,0)
		24:
			var dip := pow(swing,1.45)
			_torso(p,.12+.93*dip,.23*s,-.174*dip)
			right = Vector3(-.347,1.411-.888*dip,.42+.14*dip)
			left = Vector3(.294,1.21-.34*dip,.49)
			grip = Transform3D(Basis(Vector3.RIGHT,-.65*dip+.18*s),right)
		25:
			var cut := smoothstep(.23,.44,u)*(1.-smoothstep(.59,.97,u))
			_torso(p,.22*cut,-.51+1.08*cut)
			right = Vector3(-.42+.63*cut,1.58-.52*cut,.19+.249*cut)
			left = Vector3(.41,1.28+.157*s,.359-.36*cut)
			grip = Transform3D(Basis(Vector3.UP,-.64+1.31*cut)*Basis(Vector3.RIGHT,.09+1.72*cut),right)
			lift = .22
		30,31: # Wanderstab. Die Laterne hängt unter dem gebogenen Knauf.
			var run := 1. if code==30 else 0.
			_torso(p,.095*run,.097*c*run)
			right = Vector3(-.386,1.16+.073*s,.337+.221*run*c)
			left = Vector3(.303,1.035+.103*run*c,.302-.241*run*c)
			grip = Transform3D(Basis(Vector3.RIGHT,-.21+.323*run*c),right)
		26,27:
			_torso(p,.06*s,.12*c,.084*s)
			right = Vector3(-.46-.18*s,1.879+.142*c,.093+.28*s)
			left = Vector3(.475-.147*s,1.842-.168*c,.184-.262*s)
			lift = .73
			if code==27:
				for side in [-1,1]:
					var leg := 11 if side>0 else 19
					var hip := p[leg]*Vector3(side*.101,.94,0)
					var bend := _pivot(hip,Basis(Vector3.RIGHT,side*.66*sin(2.*a)))
					var knee := _pivot(p[leg+1]*Vector3(side*.101,.5,0),Basis(Vector3.RIGHT,.52+.48*side*s))
					for b in range(leg,leg+4):
						p[b] = bend*(knee if b>leg else Transform3D.IDENTITY)*p[b]
		32,33: # Erst die Rutenspitze zurücknehmen, dann beschleunigen und nachfedern.
			var casting := code==32
			var back := smoothstep(.02,.385,u)*(1.-smoothstep(.405,.585,u)) if casting else .0
			var flick := smoothstep(.4,.55,u)*(1.-smoothstep(.59,.87,u)) if casting else .0
			var twitch := pow(maxf(.0,sin(a*3.)),15.) if not casting else .0
			var yawn := smoothstep(.56,.71,u)*(1.-smoothstep(.79,.94,u)) if not casting else .0
			var tilt := 1.026-1.82*back+.41*flick-.16*twitch+.036*s
			_torso(p,.091-.218*back+.21*flick-.207*yawn,-.31*back+.127*flick,-.046*yawn)
			grip = Transform3D(Basis(Vector3.UP,-.14)*Basis(Vector3.RIGHT,tilt),Vector3(-.2,1.173+.577*back+.072*twitch,.41-.25*back+.139*flick))
			right = grip*Vector3(0,.086,0)
			left = (grip*Vector3(0,-.116,0)).lerp(p[6]*Vector3(.034,1.593,.219),yawn)
			lift = .43*back+.62*yawn
		34: # Der ganze Oberkörper stemmt sich gegen die Last, die Hände greifen nach.
			var heave := .5-.5*cos(a*2.)
			var lean := smoothstep(.26,.64,u)*(1.-smoothstep(.78,1.,u))
			_torso(p,.413-.31*heave-.141*lean,.206*s,.062*sin(a*2.))
			grip = Transform3D(Basis(Vector3.UP,.27*s)*Basis(Vector3.RIGHT,.16+.34*heave),Vector3(.146*s,.842+.36*heave+.139*lean,.572-.194*heave))
			left = grip*Vector3(.273,.0,.0)
			right = grip*Vector3(-.273,.0,.0)
	_arm(p,-1.,right,lift)
	_arm(p,1.,left,lift)
	p[GRIP] = grip
