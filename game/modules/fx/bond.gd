extends Node3D
## Die sichtbare Hand folgt der Geste. Die Eingabe, der Abwurfpunkt und der
## physische Griff bleiben dabei unverändert. Alle Zeiten sind Sekunden.
const Lines := preload("res://modules/fx/lead.gd")
const IMPACT := .165
var leading := 0
var _hand: OmgModule
var _life: OmgModule
var _lines: Lines
var _time := 0.
var _age := 10.
var _mode := ""
var _id := 0
var _aim := Vector3.ZERO
var _strength := .0
var _tone := "neutral"
var _side := 1.
var _mouse := Vector2.ZERO
var _down := Vector2.ZERO
var _pet := Vector2.ZERO
var _track := Vector2.ZERO
var _lead_age := 0.
var _calm := false
var _blend := .0
var _transition := 1.
var _previous := Transform3D.IDENTITY
var _place := Transform3D.IDENTITY
var _pose := "flat"
var _last_pose: OmgHandPose


func _ready() -> void:
	_hand = Omg.mod("hand")
	_life = Omg.mod("life")
	_last_pose = OmgHandPose.new(_hand.body)
	process_priority = 12
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Omg.actions.running.connect(_action)


func _start_transition() -> void:
	_previous = _hand.body.global_transform
	_transition = .0


func _action(key: String, e: Dictionary, who: int) -> void:
	if not key in ["stroke","slap","order","creature_lift","call"]: return
	var id: int = e.get("creature",e.get("id",0))
	var local := who==Omg.actions.me
	if key=="call":
		if not local or leading!=0: return
		var pet: OmgCreature = _life.closest(e.at)
		if pet==null: return
		id = pet.id
	var c: OmgCreature = _life.list.get(id)
	if c==null or c.node==null: return
	if key=="creature_lift":
		if local:
			_start_transition()
			_mode = ""
		return
	if key=="order" or key=="call":
		if key=="order" and not OmgOrders.KINDS.has(e.kind): return
		c.node.acting.listen(e.at)
		if not local: return
		_tone = OmgOrders.KINDS[e.kind].tone if key=="order" else "neutral"
		_aim = e.at
		_mode = "point"
	elif key=="slap":
		_strength = clampf(e.power,.25,1.)
		var dx: float = _hand._mouse.x-_mouse.x
		_side = signf(dx) if absf(dx)>1. else 1.
		var camera: Camera3D = _hand._cam.node
		var direction := camera.global_basis.x.dot(c.node.global_basis.x)
		c.node.acting.recoil(_strength,_side*(1. if direction>=0. else -1.),IMPACT)
		if not local: return
		_mode = "slap"
	else:
		if e.amount>0.: c.node.acting.praise(e.amount)
		if not local or (_mode=="slap" and _age<.54): return
		if _mode=="pet" and _id==id and e.amount>0.: return
		_mode = "pet"
		_down = _hand._mouse
		_pet = Vector2.ZERO
	_start_transition()
	_id = id
	_age = 0.


## An- und Ableinen sind Handlungen; die Leine selbst steht an der Kreatur, siehe OmgLeash.
func toggle(id: int) -> void:
	if leading==id:
		release()
		return
	var c: OmgCreature = _life.list.get(id)
	if c==null or c.node==null or c.phase in ["held","fall"] or _hand.capture.is_valid() or _hand.held!=null: return
	Omg.actions.request("leash",{"id":id})
	_follow()


func release() -> void:
	if leading!=0: Omg.actions.request("leash_off",{"id":leading})
	_follow()


## Bindet das geführte Tier an diesem Ort fest.
func tie(at: Vector3) -> void:
	if leading!=0: Omg.actions.request("leash_tie",{"id":leading,"at":at})
	_follow()


## Übernimmt, welches Tier gerade an der eigenen Hand geht.
func _follow() -> void:
	var c: OmgCreature = _life.leash.of(Omg.actions.me)
	var now := c.id if c!=null else 0
	if now==leading: return
	var old: OmgCreature = _life.list.get(leading)
	if now==0 and old and old.lead.get("tied",false) and _hand.root:
		_start_transition()
		_id = old.id
		_aim = old.lead.at
		_mode = "tie"
		_age = 0.
	leading = now
	if now==0: return
	_start_transition()
	_mode = ""
	_lead_age = 0.
	if c.node!=null and _hand.root: c.node.acting.listen(_hand.root.global_position)


func _process(delta: float) -> void:
	if not _hand.root or not _hand.enabled or _hand.capture.is_valid() or _hand.held!=null:
		if _hand.root: _hand.body.transform = Transform3D.IDENTITY
		if _lines: _lines.hide()
		_blend = 0.
		_mode = ""
		_follow()
		return
	_follow()
	_age += delta
	_transition += delta
	_time += delta
	var motion: Vector2 = _hand._mouse-_mouse
	_mouse = _hand._mouse
	if _lines and _lines.visible and leading==0 and _mode!="point": _lines.hide()
	var carried: OmgCreature = _hand.lifted()
	var hover: bool = leading==0 and carried==null and _hand.target.get("type","")=="creature" and _hand._drag==Vector3.INF
	if not hover and carried==null and _mode=="" and leading==0 and _blend<=0.: return
	_calm = Omg.config.get_value("access/reduced_motion")
	var c: OmgCreature = _life.list.get(_id)
	if c==null or c.node==null or c.phase in ["held","fall"]: _mode = ""
	if _mode=="pet" and _hand._touch!=_id: _mode = ""
	if _mode=="slap" and _age>.96: _mode = ""
	if _mode=="point" and _age>1.17: _mode = ""
	if _mode=="tie" and _age>1.12: _mode = ""
	var pet: OmgCreature = _life.list.get(leading)
	if leading!=0 and (pet==null or pet.node==null):
		if _lines: _lines.hide()
		return
	if leading!=0: _lead_age += delta
	elif _lines and _mode!="point" and _lines.visible: _lines.hide()
	var active := true
	match _mode:
		"pet":
			_stroke(c,motion,delta)
		"slap":
			_swat(c)
		"point":
			_direct(c)
		"tie":
			_fix(c)
		_:
			if carried!=null and carried.node!=null:
				_carry(carried)
			elif leading!=0: _hold(pet)
			elif hover:
				var animal: OmgCreature = _life.list.get(_hand.target.id)
				if animal==null or animal.node==null: active = false
				else: _hover(animal,delta)
			else: active = false
	_blend = move_toward(_blend,float(active),delta*(12. if _mode=="slap" else 6.7))
	var weight := smoothstep(.0,1.,_blend)
	if _blend==0.:
		_hand.body.transform = Transform3D.IDENTITY
		return
	var frame: Transform3D = _hand.root.global_transform.interpolate_with(_place,weight)
	if _transition<.14:
		frame = _previous.interpolate_with(frame,smoothstep(.0,.082 if _mode=="slap" else .14,_transition))
	_hand.body.global_transform = frame
	var base: OmgHandPose = _hand.pose
	for i in 4: _last_pose.bend[i] = base.bend[i]
	_last_pose.spread = base.spread
	_last_pose.thumb = base.thumb
	_last_pose.toward(_pose,weight)
	if _mode=="pet":
		for i in 4:
			_last_pose.bend[i] += weight*(.024+.016*i+.021*sin(_age*6.-i*.5))
		_last_pose.apply()
	# Auch beim Streichen und Zeigen bekommen Mitspieler die sichtbare Handhaltung.
	if active:
		var h: Object = Omg.mod("touch").hands.get(Omg.actions.me)
		if h: h.look = [_hand.body.global_transform,_pose]
	if leading!=0 or _mode=="point":
		if not _lines:
			_lines = Lines.new()
			add_child(_lines)
		_lines.begin(_time,_calm)
		if leading!=0:
			var neck := _joint(pet,"neck")
			var palm: Vector3 = _hand.body.global_transform*Lines.GRIP
			_lines.collar(neck,palm,pet.node.size,smoothstep(.15,.43,_lead_age),pet.node.acting.tension)
		if _mode=="point":
			var radius := clampf(_hand._cam.dist*.047,1.05,9.)
			_lines.point(_aim,radius,_age,Lines.GEM)
		_lines.finish()


func _joint(c: OmgCreature, key: String) -> Transform3D:
	var b := c.node.body
	var joint := b.global_transform*b.skeleton.get_bone_global_pose(b.bone[key])
	if key=="neck" and c.node is OmgPuppetRingel:
		# Das schmale Halsband liegt im weißen Kragen unter dem Bart.
		joint = joint.translated_local(Vector3(0,-.106,.094)).scaled_local(Vector3(.76,.79,.78))
	return joint


func _hover(c: OmgCreature, delta: float) -> void:
	var head := _joint(c,"head")
	var s: float = minf(_hand._size,c.node.size*1.11)
	var frame := Basis(Vector3.UP,_hand._cam._yaw+.84)*Basis(Vector3.RIGHT,-.41)
	var at := head*Vector3(0,.61,-.17)+frame*Vector3(.34,.72,.92)*s
	var goal := Transform3D(frame.scaled(Vector3.ONE*s),at)
	_place = _place.interpolate_with(goal,1.-exp(-delta*14.)) if _blend>0. else goal
	_pose = "rest"


func _stroke(c: OmgCreature, motion: Vector2, delta: float) -> void:
	var head := _joint(c,"head")
	var cam: Camera3D = _hand._cam.node
	var width := maxf(30.,cam.unproject_position(head.origin).distance_to(cam.unproject_position(head.origin+cam.global_basis.x*c.node.size)))
	var u := ((_mouse-_down)/width).limit_length(.86)
	_pet = _pet.lerp(u,1.-exp(-delta*19.))
	_track = _track.lerp((motion/width).limit_length(.26),1.-exp(-delta*13.))
	var side := clampf(cam.global_basis.x.dot(head.basis.x.normalized())*_pet.x-.32*_pet.y,-.77,.77)
	var along := clampf(_pet.y+_pet.x*.31,-.85,.85)
	var normal := Vector3(.43*side,1.,-.35+.43*along).normalized()
	var at := head*(Vector3(0,.1,-.185)+normal*Vector3(.468,.444,.488))
	var up := (head.basis*normal).normalized()
	var right := cam.global_basis.x.slide(up).normalized()
	if right.length_squared()<.2: right = head.basis.x.normalized()
	var back := right.cross(up).normalized()
	var frame := Basis(up.cross(back),up,back)*Basis(Vector3.UP,.96+side*.4)*Basis(Vector3.RIGHT,-.08)
	var size := c.node.size*clampf(_hand._size/c.node.size,.57,.97)
	var rub := .0 if _calm else sin(_age*7.)*.043*minf(1.,_track.length()*11.)
	_place = Transform3D(frame.scaled(Vector3.ONE*size),at+frame*Vector3(.112,.246+rub,.718)*size)
	c.node.acting.contact(side,along,clampf(_track.length()*18.,0.,1.))
	_pose = "flat"


func _swat(c: OmgCreature) -> void:
	var head := _joint(c,"head")
	var view: Basis = _hand._cam.node.global_basis
	var size := c.node.size
	var across := view.x*_side
	var normal := (view.z*.79-across*.61).normalized()
	var cheek := head*Vector3(0,-.018,-.22)+normal*(.696*size)
	var through := smoothstep(.062,.295,_age)
	var wind := sin(minf(_age/.106,1.)*PI)
	var travel := ((through-smoothstep(.062,.295,IMPACT))*1.56-.34*wind)*(_strength*.51+.57)
	if _calm: travel *= .19
	var up := view.y
	var out := (normal-across*.26).normalized()
	var z := up.cross(out).normalized()
	if z.dot(view.x)<0.: z = -z
	var frame := Basis(out.cross(z),out,z)*Basis(Vector3.UP,-.48)*Basis(Vector3.RIGHT,-.08)
	var scale_ := clampf(_hand._size/size,.61,.95)*size
	var at := cheek+(across*travel+view.z*(.25*absf(travel)+.61*smoothstep(.173,.337,_age))+up*(.205*wind-.17*travel))*size
	_place = Transform3D(frame.scaled(Vector3.ONE*scale_),at+frame*Vector3(.035,.207,.64)*scale_)
	_pose = "open" if _age<IMPACT else "flat"
	if _age>.275:
		var back := smoothstep(.275,.76,_age)
		var arc := sin(PI*back)*(.09 if _calm else .39)
		var end := head*Vector3(0,.58,-.16)+(up*(.34+arc)+across*.43+view.z*.49)*size
		var basis := Basis(Vector3.UP,_hand._cam._yaw+.74)*Basis(Vector3.RIGHT,-.49)
		_place = _place.interpolate_with(Transform3D(basis.scaled(Vector3.ONE*scale_),end+basis*Vector3(.34,.32,.96)*scale_),back)
		if back>.26: _pose = "rest"


func _carry(c: OmgCreature) -> void:
	# Greifpunkt im dichten Fell hinter dem Nacken. Die Last selbst bleibt
	# am Simulationspunkt, auch wenn der Zeiger kurz vorauseilt.
	var chest := _joint(c,"chest")
	var frame := Basis(Vector3.UP,_hand._cam._yaw+.95)*Basis(Vector3.RIGHT,-.94)
	var size := clampf(_hand._size/c.node.size,.78,1.31)*c.node.size
	var grip := chest*Vector3(0,.82,.16)
	_place = Transform3D(frame.scaled(Vector3.ONE*size),grip+frame*Vector3(.09,.39,.78)*size)
	_pose = "pinch"


func _hold(c: OmgCreature) -> void:
	var neck := _joint(c,"neck")
	var here := neck*Vector3(0,.85,.67)
	var view: Basis = _hand._cam.node.global_basis
	var s: float = minf(_hand._size,1.29*c.node.size)
	var grip: Vector3 = _hand.root.global_position
	var clear := here+view.x*1.04*s+Vector3.UP*.68*s
	if _calm:
		# Bei ruhiger Bewegung fehlt der Bogen über dem Halsband. Auch ein
		# weiter entfernter Zeiger kann dabei genau vor dem Gesicht stehen.
		var eye := _joint(c,"head")*Vector3(0.,.04,-.35)
		var origin: Vector3 = _hand._cam.node.global_position
		var depth := maxf(.01,(origin-grip).dot(view.z))
		var on_face := origin+(grip-origin)*(origin-eye).dot(view.z)/depth
		var clearance := maxf(1.38*c.node.size,1.3*s)
		var cover := 1.-smoothstep(clearance,clearance*1.52,on_face.distance_to(eye))
		var above := eye+view.x*(clearance+.74*s)+view.y*(1.08*s)
		grip = grip.lerp(above,cover)
	else: grip = clear.lerp(grip,smoothstep(.13,.61,_lead_age))
	if not _calm:
		grip += (here-grip).normalized()*c.node.acting.tension*.26*s
	var frame := Basis(Vector3.UP,_hand._cam._yaw+.91)*Basis(Vector3.RIGHT,-.45)*Basis(Vector3.BACK,-.42)
	_place = Transform3D(frame.scaled(Vector3.ONE*s),grip)
	_pose = "grab" if _lead_age>.14 else "open"


func _fix(c: OmgCreature) -> void:
	var cam: Basis = _hand._cam.node.global_basis
	var tall := .64+.39*c.node.size
	var s: float = minf(_hand._size,1.3*tall)
	var lift := 1. if _calm else smoothstep(.2,.72,_age)
	var push := .0 if _calm else 1.-smoothstep(.0,.225,_age)
	var palm := _aim+Vector3.UP*tall*(1.12+.96*push)+cam.x*s*lift*1.38
	palm += (cam.y*(.77*lift+.23*sin(lift*PI))+cam.z*.21)*s
	var frame := Basis(Vector3.UP,_hand._cam._yaw+.9)*Basis(Vector3.RIGHT,-.49+.32*lift)
	_place = Transform3D(frame.scaled(Vector3.ONE*s),palm+frame*Vector3(.1,.31,.76)*s)
	_pose = "grab" if _age<.24 else "open"


func _direct(c: OmgCreature) -> void:
	var view: Basis = _hand._cam.node.global_basis
	var s: float = _hand._size
	var point := .0 if _calm else smoothstep(.04,.24,_age)-smoothstep(.31,.77,_age)
	if not _calm and _tone=="bad":
		point = 1.26*(smoothstep(.09,.19,_age)-smoothstep(.24,.51,_age))
	var position_ := _aim+(view.x*(1.16-.37*point)+Vector3.UP*(2.15-.47*point)+view.z*.55)*s
	# Bei nahen Aufträgen von der freien Seite aus zeigen.
	var center := _joint(c,"head").origin
	var side := signf((_aim-center).dot(view.x))
	if side==0.: side = 1.
	if (position_-center).slide(view.z).length()<c.node.size*1.53:
		position_ += view.x*(side*1.7*c.node.size-(position_-center).dot(view.x))+view.z*.47*s
	var frame := Basis.looking_at((_aim-position_).normalized(),view.y)
	_place = Transform3D(frame.scaled(Vector3.ONE*s),position_+frame.x*.39*s)
	_pose = "point" if _age>.088 else "open"
	if _tone=="good" and _age>.41:
		var offer := smoothstep(.41,.89,_age)
		_place.basis = _place.basis*Basis(Vector3.BACK,offer*.72)*Basis(Vector3.RIGHT,offer*.41)
		_pose = "open"
	elif _tone=="bad" and _age>.54:
		_pose = "fist"
