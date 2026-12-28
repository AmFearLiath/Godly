extends RefCounted
## Lokale Mimik und Gesten des Wolfsbären. Liest die laufende Tat und arbeitet
## in Körpermaßen, damit Jungtier und Riese die gleichen Kontaktpunkte haben.
var act := ""
var age := 10.
var _peer := Vector3.INF
var _reach := Vector3.ZERO
var _near := false
var _lead := false
var _shared := .0
var _duet_weight := .0
var tired := .0
var glow := Vector4.ZERO
var dust := .0
var _bath := false
var wet := .0
var ash := .0
var ice := .0
var calm := false
var focus := Vector3.INF
var shift := Vector3.ZERO
var roll := .0
var tilt := .0
var yaw := .0
var nod := .0
var twist := .0
var ear := .0
var tail := .0
var jaw := .0
var tongue := .0
var lid := .0
var grin := .0
var wince := .0
var fierce := .0
var surprise := .0
var compressed := .0
var quiet := .0
var hackles := .0
var tension := .0
var trunk := false
var radius := .0
var arm := .0
var side := .0
var _pull := .0
var _resist := .0
var _pursuit := false
var _why := ""
var _shake := .0
var paw := [Vector3.ZERO,Vector3.ZERO]
var _touch := 0.
var _pet := 0.
var _press := Vector2.ZERO
var _hit := 10.
var _force := .0
var _side := 1.
var _notice := 10.
var _aim := Vector3.INF
var _refuse := .0
var _proud := .0
var _clock := .0
var _action := .0
var _learn := ""
var scratch := .0
var jump := .0
var _creep := .0
var _approach := false
var _resting := false
var posing := false
var _idle_time := .0
var _idle_index := 0
var _breath := .0
var _catch_tick := -100000
var _left := 0.
var _joy := .0
var _air := .0
var _snow := .0
var _rain := .0
var _last_act := ""
var _meat := false
var weight: OmgThing
var press := .0
var _brace := .0
var thanks := .0
var bell := .0
var _returning := false
var _to_go := .0
var _offset := [Vector3.ZERO,Vector3.ZERO]
const COLORS := {"water":Vector3(.034,.49,1.),"nature":Vector3(.14,.81,.068),"fire":Vector3(1.,.139,.012),"storm":Vector3(.51,.21,1.)}


## Nur zwei freie Nachbarn spielen miteinander. Die Zeit beider Rollen kommt aus
## demselben Takt. Weder ein neuer Auftrag noch ein Weg werden dafür angelegt.
func _free(c: OmgCreature) -> bool:
	return c.speed<.22 and c.air<.01 and c.lead.is_empty() and c.orders.is_empty() and not is_instance_valid(c.load_) and (c.phase=="think" or (c.phase=="do" and c.act in ["sleep","rest","play","play_yard"]))


func _nearest(c: OmgCreature, pack: Dictionary) -> OmgCreature:
	var near: OmgCreature
	var best := INF
	var asleep := c.phase=="do" and c.act=="sleep"
	for p: OmgCreature in pack.values():
		if p==c or not _free(p) or asleep!=(p.phase=="do" and p.act=="sleep"): continue
		var d := p.pos.distance_squared_to(c.pos)
		var reach := (p.made+c.made)*2.46
		if d<best and d<reach*reach:
			near = p
			best = d
	return near


func _partner(c: OmgCreature) -> void:
	_peer = Vector3.INF
	_parent=false
	if not _free(c): return
	var life := Omg.mod("life")
	if not life or life.list.size()<2: return
	var p := _nearest(c,life.list)
	if not p or _nearest(p,life.list)!=c: return
	_peer = p.pos+Vector3.UP*(1.68*p.made)
	var delta := c.node.global_basis.inverse()*(p.pos-c.pos)
	_reach = Vector3(delta.x,0,delta.z).normalized()
	_lead = c.id<p.id
	_near = delta.z<-.4 and p.pos.distance_to(c.pos)<(p.made+c.made)*1.98
	_parent=_near and c.id in [p.mother,p.father] and p.age<.42 and c.act!="sleep"
	_shared = (float(Omg.tick)/Omg.SIM_HZ+Omg._acc)+mini(c.id,p.id)*2.2


func _duet(k: float) -> void:
	if act=="sleep":
		shift += _reach*.226*k
		twist += .268*_reach.x*k
		lid = maxf(lid,k)
		ear -= .42*k
		yaw -= .66*_reach.x*k
		return
	focus = _peer
	var t := fposmod(_shared,4.4)
	var play := k*smoothstep(.0,.47,t)*(1.-smoothstep(3.83,4.4,t))
	var beat := TAU*t/1.49
	var response := 0. if _lead else PI
	var hop := maxf(.0,sin(beat+response))*play
	grin = maxf(grin,play)
	tail += sin(beat*2.)*play*.47
	match int(_shared/4.4)%3:
		0: # Spielverbeugung und Gegenhüpfer
			tilt += hop*.49-.13*play
			shift.y += .41*hop-.194*play
			shift += _reach*(.239*play-.315*hop)
			jaw += .52*hop
			ear += hop
			roll += sin(beat+response)*.11*play
			for i in 2: _offset[i] += Vector3((i-.5)*.51,.59,-.34)*hop
		1: # Abwechselnd antäuschen und die andere Pfote wegschieben
			var dodge := maxf(.0,-sin(beat+response))*play
			_offset[int(t/1.48)%2] += (_reach*.915+Vector3.UP*1.04)*hop
			shift += _reach*(.34*hop-.24*dodge)
			roll += .228*(hop-dodge)
			twist -= .39*dodge
			lid += .83*dodge
			jaw += .38*hop
			fierce = hop*.56
		2: # Einmal Ohren putzen, dann Rollen tauschen
			var wash := smoothstep(1.86,2.38,t)
			if _lead: wash = 1.-wash
			var lick := (.5+.5*sin(beat*2.))*wash*play
			shift += _reach*play*(.19+.23*wash)
			twist += (1.-wash)*play*.43
			lid += (1.-wash)*play
			ear -= .73*play
			tilt += .39*lick-.18*play
			if _near:
				jaw += .48*lick
				tongue += lick
			else:
				nod += .53*lick


func sample(c: OmgCreature) -> void:
	age = c.age
	_partner(c)
	weight = c.load_ if c.phase=="carry" and c.act=="heave" and is_instance_valid(c.load_) else null
	_returning = c.act=="heave" and c.goal.get("home",false)
	_to_go = .0
	if weight:
		# Die Übergabe an die Physik hängt nur vom Abstand in der Ebene ab.
		var to: Vector3 = c.goal.pos-c.pos
		_to_go = Vector2(to.x,to.z).length()/maxf(c.size(),.1)
	act = c.act if c.phase=="do" or weight else ""
	if c.phase=="do":
		act=OmgMind.acts.get(c.act,{}).get("show",act)
		if act=="greet" and c.soul.get("friends",{}).get("p%d"%int(c.goal.get("ref",0)),[0.])[0]>=OmgSoul.CLOSE:
			act="greet_friend"
		if act=="bathe" and (c.soul.get("scared","")=="water" or c.soul.get("dread",{}).get("water",.0)>.44):
			act="fuss"
	# Beim Folgen und Humpeln beginnt die Bewegung bereits auf dem Weg.
	if c.phase=="go" and c.act in ["trail","limp"]: act=c.act
	nursing=c.act=="nurse" and act=="cradle"
	if _parent:
		act="cradle"
	elif _refuse>.0 and c.speed<.46 and not weight and c.phase not in ["fall","held","carry"]:
		act="refuse"
	# Ein wirklicher Schatz bleibt in der Obhut des Spiels. Die Pfoten zeichnen nur das Absetzen nach.
	var bearing:=c.phase=="carry" and c.act=="treasure" and is_instance_valid(c.load_)
	if _carrying and not bearing:
		_set_down=1.69
	_carrying=bearing
	has_treasure=bearing or _set_down>.0 or (act=="treasure" and c.goal.get("kind","") in ["tree","toy","hoard"])
	if act=="admire" and c.goal.get("kind","")=="hoard": has_treasure=true
	if bearing or (_set_down>.0 and act.is_empty()): act="treasure"
	_left = c.left
	_target=c.goal.get("pos",Vector3.INF) if act in ["admire","greet_friend","cradle","tease"] else Vector3.INF
	if act in ["cradle","vigil","teach","trail"]:
		var other: OmgCreature=Omg.mod("life").list.get(c.goal.get("ref",0))
		if other and is_instance_valid(other.node):
			var buddy:=other.node
			_target=other.pos+Vector3.UP*other.size()*(.81 if act=="vigil" else 1.56)
			if nursing:
				var head:=buddy.body.skeleton.get_bone_global_pose(buddy.body.bone.head)
				var muzzle:=Vector3(0,-.135,-.54 if other.genome.kind=="ringel" else -.91)
				_target=buddy.body.to_global(head*muzzle)
				# Nur die Mimik des freien Jungen folgt dem angebotenen Bissen.
				if other.phase=="think" or other.act in ["trail","look","rest"]:
					buddy.acting._crumb=.09
					buddy.acting._chew=story
					buddy.acting._teacher=c.pos+Vector3.UP*c.size()*1.08
	if _parent:
		_target=_peer
		_peer=Vector3.INF
	if act in ["feed","cure"] and not is_instance_valid(_care):
		var works:=Omg.mod("structures")
		var place: Object=works.list.get(c.goal.get("ref",0)) if works else null
		var fx:=Omg.mod("fx")
		if place and fx and place.kind in ["feeder","beastbath"]:
			var folk: Dictionary=Omg.mod("settlement").town(place.town)
			_care=fx.festival(c.pos,folk.get("folk","vale")=="mist","feed" if act=="feed" else "brush")
			if _care: _care.attend(c)
	if act == "feed":
		var life := Omg.mod("life")
		_meat = life.has_method("fare") and life.call("fare",int(c.goal.get("ref",0)),c) == "meat"
	_approach = c.act=="hunt" and c.phase=="go"
	_resting = (c.phase=="think" or (c.phase=="do" and c.act=="rest")) and c.speed<.18
	_breath = smoothstep(2.7,6.,c.speed/maxf(.3,c.size()))
	_pursuit = c.act=="chase" and c.phase=="go"
	_pull = .0
	if not c.lead.is_empty():
		var d: Vector3 = c.lead.at-c.pos
		var distance := Vector2(d.x,d.z).length()
		var room: float = Omg.mod("life").leash.room(c)
		_pull = smoothstep(.62,1.08,distance/room)
		_resist = clampf(.32+c.mind.mood.anger-c.mind.mood.bond*.6,.08,1.)
	if act=="practice": _learn = Omg.mod("life").magic.topic(c)
	radius = .0
	trunk = false
	if is_instance_valid(c.load_):
		var data := c.load_.data
		var flora := Omg.mod("flora")
		var spec: Dictionary = flora.info.get(data.get("kind",""),{}) if flora else {}
		var relative := float(data.get("size",1.))/maxf(.1,c.size())
		radius = float(spec.get("solid",.35))*relative
		trunk = (weight!=null and spec.has("wood")) or float(spec.get("tall",.0))*relative>2.25
	tired = smoothstep(.47,1.,c.mind.need.fatigue)
	_joy = c.mind.mood.joy
	var land := Omg.mod("terrain")
	_bath = act in ["bathe","cure"] or (land and c.air<.1 and land.is_wet(c.pos.x,c.pos.z))
	var sky := Omg.mod("sky")
	if sky:
		_snow = 1.-smoothstep(.0,.75,absf(sky.season-3.))
		_rain = sky.rain


func satisfied(which: String) -> void:
	if which=="ask_meal": thanks = 1.94
	if which=="eat_cattle": bell = 3.05


func catch_game() -> void:
	_catch_tick = Omg.tick


func contact(side: float, along: float, speed: float) -> void:
	_press = Vector2(side,along)
	_touch = maxf(_touch,.34+.53*speed)


func praise(amount: float) -> void:
	_touch = clampf(_touch+amount*.005,.44,1.)


func recoil(force: float, side: float, delay: float) -> void:
	_hit = -delay
	_force = force
	_side = side
	_touch = .0
	_notice = 10.


func listen(at: Vector3) -> void:
	_notice = 0.
	_aim = at


func answer(done: bool, why := "") -> void:
	_why = why
	_refuse = 0. if done else 1.
	_proud = 1. if done else 0.


func advance(dt: float, airborne: float, pace: float) -> void:
	calm = Omg.config.get_value("access/reduced_motion")
	var motion := .31 if calm else 1.
	_hit += dt
	_notice += dt
	_clock += dt
	_air = lerpf(_air,airborne,1.-exp(-dt*11.))
	_pet = lerpf(_pet,_touch,1.-exp(-dt*(12. if _touch>_pet else 6.)))
	_touch = maxf(.0,_touch-dt*1.78)
	_proud = maxf(.0,_proud-dt*.54)
	_refuse = maxf(.0,_refuse-dt*.69)
	if _last_act=="chase" and act!="chase": _shake = 1.
	_shake = maxf(.0,_shake-dt*1.27)
	hackles = move_toward(hackles,1. if act=="chase" or _pursuit else .0,dt*4.)
	tension = lerpf(tension,_pull,1.-exp(-dt*11.))
	_action = _action+dt if act==_last_act else 0.
	_last_act = act
	thanks = maxf(.0,thanks-dt)
	bell = maxf(.0,bell-dt)
	_brace = move_toward(_brace,1. if weight else .0,dt*1.27)
	press = smoothstep(.0,1.,_brace)*smoothstep(2.42,3.91,_to_go)
	var tap := smoothstep(.0,.078,_hit)*(1.-smoothstep(.104,.44,_hit))*(.54+.46*_force)
	var shy := smoothstep(.09,.32,_hit)*(1.-smoothstep(.38,1.54,_hit))
	var hear := smoothstep(.0,.135,_notice)*(1.-smoothstep(.81,1.62,_notice))
	var yes := sin(clampf((_notice-.22)/.54,0.,1.)*TAU)
	var purr := _pet*(.52+.48*sin(6.6*_clock))
	var warm := maxf(_pet,_proud)
	var hanging := _air*(.8+.2*sin(_clock*4.))
	focus = _aim if hear>.07 else Vector3.INF
	shift = Vector3(tap*_side*.191,-.24*tap-.127*shy+.061*purr,.124*tap)
	tilt = .32*warm-.224*tap-.357*shy+.132*hear-.21*tired-.16*_refuse
	yaw = -.66*_side*tap+.24*_side*shy-.26*_press.x*_pet+.24*_refuse*sin(_clock*13.)
	twist = -.23*_side*tap+.251*hear+.26*_pet*(_press.x+.32)+.1*_air
	nod = -.23*yes*hear+.072*purr+.124*hanging
	roll = -.15*_side*tap+.071*_pet*_press.x+.083*_air*sin(_clock*3.4)
	ear = .93*hear-.42*_pet-.94*tap-.72*shy-.34*tired-.71*_air
	tail = .54*warm*sin(_clock*11.)-.48*(tap+shy)+.09*hear
	grin = maxf(warm,smoothstep(.57,1.,_joy))
	wince = maxf(maxf(tap,shy),_refuse)
	surprise = maxf(hanging,hear*(1.-smoothstep(.26,.65,_notice)))
	lid = maxf(maxf(.43*tired,.97*tap),_pet*(.79+.41*purr))+.18*shy
	fierce = .0
	quiet = smoothstep(.08,.51,maxf(_pet,hear))
	jaw = .043*_pet+.21*hanging+.037*purr+.09*shy
	tongue = .14*purr
	nod -= .227*sin((1.-_proud)*12.)*_proud
	twist += .26*_shake*sin(_clock*22.)
	tilt += .19*_shake
	if _refuse>.0:
		if _why=="need.fatigue":
			lid += .64*_refuse
			tilt -= .23*_refuse
			ear -= .42*_refuse
		elif _why in ["need.hunger","need.thirst"]:
			tilt -= .24*_refuse
			tongue += .72*_refuse*maxf(0.,sin(_clock*6.))
			jaw += .2*_refuse
		else:
			twist -= .17*_refuse
			yaw += .52*_refuse
			ear -= .52*_refuse
	compressed = _pet
	var power := 0.
	var element := ""
	var a := _action*lerpf(1.,pace,.44)
	var beat := a*TAU
	var rise := smoothstep(0.,.28,_action)
	_offset[0] = Vector3.ZERO
	_offset[1] = Vector3.ZERO
	_creep = move_toward(_creep,float(_approach),dt*2.9)
	scratch = move_toward(scratch,0.,dt*5.)
	jump = .0
	if _creep>.0:
		shift.y -= .32*_creep
		shift.z -= .19*_creep
		tilt -= .27*_creep
		ear += .58*_creep
		tail -= .4*_creep
		fierce = .48*_creep
		lid += .26*_creep
	if _breath>.0 and radius==.0 and act=="" and not _approach:
		jaw += .52*_breath
		tongue += (.84+.12*sin(beat*1.72))*_breath
	posing = false
	var together := _peer.is_finite() and _pet<.1 and _touch<.1 and _notice>1.62 and _air<.1 and _hit>1.4 and _refuse<.1
	_duet_weight = move_toward(_duet_weight,1. if together else .0,dt*3.)
	if not together and _resting and act in ["","rest"] and _pet<.1 and hear<.1 and _air<.1 and _refuse<.1 and _hit>1. and tension<.1 and radius==0. and Omg.tick-_catch_tick>3*Omg.SIM_HZ:
		posing = _idle_index==0
		_idle_time += dt
		_habit(_idle_time)
		if _idle_time>5.4:
			_idle_index = (_idle_index+1)%5
			_idle_time = .0
	else:
		# Bei kurzen Denkpausen nicht immer von vorne anfangen.
		if _idle_time>2.65:
			_idle_index = (_idle_index+1)%5
			_idle_time = .0
	match act:
		"hunt":
			# Die letzten 0,85 s vor der Fangprobe gehören dem Absprung.
			var launch := smoothstep(.0,.32,.86-_left)
			var land := smoothstep(.0,.48,.54-_left)
			var coil := rise*(1.-launch)
			jump = sin(PI*clampf((.86-_left)/.79,.0,1.))*motion
			var reach := launch-land
			shift += Vector3(.0,-.24*coil+.81*jump-.16*land,.19*coil-.84*reach)
			tilt += .39*rise+.56*reach-.17*land
			ear += .5*coil-.83*reach
			fierce = .82*rise
			jaw += .57*reach
			for i in 2:
				_offset[i] = Vector3((i-.5)*.24,.35,-1.16)*reach
		"rest","cure":
			# Ein langsames Ausatmen im Sitzen, bei der Kur den Kopf zurücklegen.
			var sigh := .5-.5*cos(beat*.27)
			tilt += rise*(.21 if act=="cure" else -.19*sigh)
			lid += rise*(.63 if act=="cure" else .23*sigh)
			jaw += .12*sigh
			ear -= .18*rise
		"explore","patrol":
			var sniff := act=="explore"
			yaw += rise*sin(beat*(.48 if sniff else .22))*(.36 if sniff else .63)
			ear += .24*rise
			if sniff:
				nod += .072*sin(beat*2.7)*rise
				shift.z -= .094*rise
		"follow","come","study":
			ear += rise*.39
			twist += rise*(.24 if act=="study" else .1)*sin(beat*.38)
			if act=="study": nod -= rise*.19*maxf(0.,sin(beat*.59))
			elif act=="come":
				grin = maxf(grin,.53)
				tail += .35*sin(beat*1.67)
		"scare","tribute","flee":
			if act=="flee":
				yaw += .56*sin(beat*.68)*rise
				wince = maxf(wince,.56*rise)
				ear -= .37*rise
			else:
				var bark := pow(maxf(.0,sin(beat*.83)),2.)
				fierce = rise
				shift.z -= .23*bark
				tilt += .17*bark
				jaw -= .37*(1.-bark)
				if act=="tribute":
					_offset[1] = Vector3(0,.61,-.46)*rise*(1.-bark)
		"train","play","play_yard":
			var drill := act=="train"
			var leap := maxf(.0,sin(beat*(1.12 if drill else .76)))
			shift.y += .14*leap
			shift.z += (.14 if drill else .24)*cos(beat*.76)*rise
			if drill:
				_offset[0] = Vector3(.04,.77,-.44)*leap
				fierce = .41
			else:
				grin = 1.
				tongue = .66*leap
				roll += .22*sin(beat*.38)*rise
				if act=="play_yard": _offset[1] = Vector3(.0,.56,-.52)*leap
		"heave":
			var shake := .0 if calm else sin(_clock*39.)*press
			var puff := pow(maxf(.0,sin(_clock*7.7)),3.)*press
			if _returning:
				tilt += -.26*press+.47*(1.-press)
				ear += .49*press
				shift.y += .127*press+.029*shake
				grin += .71*rise
				jaw += .4*puff
				lid += .27*puff
				roll += .025*shake
				nod += .061*puff
			else:
				var crouch := rise*(1.-smoothstep(1.23,1.91,_action))
				shift.y -= .215*crouch
				wince += .48*crouch
				tilt += .79*(rise-crouch)
				for i in 2: _offset[i] = Vector3((i-.5)*.51,.19,-.514)*crouch
		"bring_wood","bring_stone":
			var load_up := smoothstep(.1,.76,a)*(1.-smoothstep(.0,.32,.32-_left))
			tilt += load_up*(.39 if act!="bring_wood" else .57)
			shift.y -= load_up*(.12 if act!="bring_wood" else .05)
			jaw -= .32*load_up
		"eat_cattle":
			var gulp := smoothstep(1.45,2.1,_action)
			var bite := .5+.5*cos(_action*10.)
			tilt += rise*(-.15+.191*bite+gulp*1.57)
			shift += Vector3(.0,-.165+.24*gulp,-.39+.65*gulp)*rise
			jaw += rise*(.31+.46*bite)*(1.-gulp)
			lid += .81*gulp
			surprise += smoothstep(2.42,2.72,_action)
			nod += .23*sin(12.*_action)*gulp
			ear -= .42*gulp
		"feed","gnaw","eat_meat":
			var gnaw := act != "feed" or _meat
			# Mit den Pfoten abstützen, dann am zähen Ende ziehen und schlucken.
			var bite := .5+.5*cos(beat*(2.7 if gnaw else 1.4))
			var pull := smoothstep(.47,1.2,a)*(1.-smoothstep(2.52,3.16,a))
			var gulp := smoothstep(2.81,3.15,a)*(1.-smoothstep(3.34,3.95,a))
			tilt += rise*(-.18+.328*pull+.744*gulp)
			shift += Vector3(.087*sin(beat)*pull,-.13+.117*pull,-.18+.304*pull)*rise
			if gnaw:
				twist += .21*pull*sin(beat*1.41)
				tilt += .1*bite*pull
			else:
				# Die Nase folgt dem Obst im Trog. Der letzte Krümel geht nur mit Anlauf.
				shift.z -= .34*pull
				shift.y -= (.106+.091*bite)*pull
				tilt -= .38*pull
				twist += .11*pull*sin(beat*.41)
			jaw += (.253+.43*bite)*rise*(1.-gulp)
			lid += .93*gulp
			ear -= .63*pull
			for i in 2: _offset[i] += Vector3((i-.5)*.24,.39,-.285)*pull
		"ask_meal":
			var rub := _action*5.47
			grin += .21*rise
			surprise += 1.29*rise
			tilt -= .27*rise
			twist += .16*cos(rub*.51)*rise
			jaw += .17*rise
			ear -= .36*rise
			_offset[1] = Vector3(-.27+.16*cos(rub),1.09+.19*sin(rub),.48)*rise
			_offset[0] = Vector3(-.12,.52,-.37)*rise
		"eat_person","eat_gift","eat_fish":
			# Vorschnellen, schnapp, ein kurzer Schluckauf.
			var snap := smoothstep(.0,.21,a)*(1.-smoothstep(.24,.54,a))
			var gulp := smoothstep(.28,.65,a)*(1.-smoothstep(.73,1.04,a))
			var hic := smoothstep(.96,1.06,a)*(1.-smoothstep(1.1,1.36,a))
			shift.z -= .325*snap
			shift.y += .14*hic-.165*snap
			tilt += .714*gulp-.26*snap+.26*hic
			jaw += .86*snap+.56*hic
			lid += .83*gulp
			surprise += .93*hic
			ear += .72*hic
			tongue += .42*hic
		"eat_tree":
			var peel := smoothstep(.33,1.17,_action)
			var strip := smoothstep(1.22,2.39,_action)
			var pick := smoothstep(2.57,3.2,_action)
			jaw += rise*(.25+.32*sin(beat*1.7))*(1.-.83*pick)
			yaw += -.38*peel+.86*strip-.56*pick
			twist += .28*sin(beat*.51)*rise
			tilt += rise*(.85+.53*peel-.24*strip+.34*pick)
			ear += .33*pick
			_offset[1] = Vector3(.11-.23*strip,.46+.67*peel,-.64)*rise
			grin += .77*pick
		"eat_bush","eat_field","eat_store":
			var bite := .5+.5*cos(beat*1.32)
			var gulp := pow(maxf(0.,sin(beat*.46)),4.)
			var high := .21 if act=="eat_bush" else -.165 if act=="eat_field" else 0.
			tilt += rise*(high+.48*gulp-.178*bite)
			nod += rise*.086*sin(beat*1.32)
			yaw += rise*.132*cos(beat*.48)
			jaw += .4*bite*rise
			lid += .4*gulp
			tongue += .38*bite
		"drink":
			var lap := .5+.5*sin(beat*2.35)
			tilt -= (.187+.057*lap)*rise
			shift.y -= .146*rise
			jaw += .14+.23*lap
			tongue = .24+.76*lap
			lid = maxf(lid,.36+.128*sin(beat*.51))
		"sleep":
			shift.y += .032*sin(beat*.215)
			tilt += .23*rise
			twist -= .39*rise
			yaw += .72*rise
			jaw = .04+.04*sin(beat*.215)
			ear -= .47
		"dance","show":
			var step := beat*(1.07 if act=="show" else .89)
			roll += .22*sin(step)*rise
			twist -= .235*sin(step+.56)*rise
			shift += Vector3(.182*sin(step),.179*absf(sin(step)),0)*rise
			for i in 2:
				var lift := maxf(.0,sin(step+PI*i))
				_offset[i] = Vector3(lerpf(-.22,.22,i),.54,-.48)*lift
			grin = 1.
			tongue = .42+.21*cos(step)
			lid += .26*maxf(0.,cos(step*2.))
		"chase":
			var bark := pow(maxf(0.,sin(beat*1.73)),3.)
			ear -= .54*rise
			nod += .25*bark
			shift.z -= .24*bark
			jaw += .43*bark-.18
			fierce = .88
		"fight","smash":
			var swing := clampf(a/(.715 if act=="fight" else 1.),0.,2.)
			for i in 2:
				var t := clampf(swing-i,0.,1.)
				var pull := smoothstep(.0,.41,t)*(1.-smoothstep(.48,.8,t))
				var thrust := smoothstep(.36,.6,t)*(1.-smoothstep(.61,.97,t))
				var side := 1. if i==0 else -1.
				_offset[i] = Vector3(side*(.33*thrust-.18*pull),1.01*pull,-.96*thrust+.18*pull)
				roll += side*(.242*pull-.21*thrust)
				shift.z += .14*pull-.23*thrust
				yaw += side*.24*thrust
			fierce = 1.
		"build","plant","help_field":
			var speed := 1.29 if act=="build" else .64 if act=="plant" else 1.
			for i in 2:
				var t := fposmod(a*speed+.5*i,1.)
				var lift := smoothstep(.02,.31,t)*(1.-smoothstep(.36,.48,t))
				var dig := smoothstep(.16,.48,t)*(1.-smoothstep(.52,.92,t))
				_offset[i] = Vector3(0,lift*(.74 if act=="build" else .47),-dig*.59)
				nod += .13*lift-.112*dig
				shift.y += lift*.058
		"douse":
			tilt -= .61*rise
			shift.z -= .19*rise
			yaw += .31*sin(beat*.6)*rise
			element = "water"
		"comfort","greet","court":
			twist += .26*cos(beat*.41)*rise
			tilt -= .25*(1.-cos(beat*.58))*rise
			shift.z -= .19*rise
			lid += .39*rise
			grin = .61
			if act=="comfort": _offset[0] = Vector3(.11,.33,-.47)*sin(PI*clampf(a/4.,0.,1.))
		"practice","spell_water","spell_nature","spell_fire","spell_storm":
			element = act.trim_prefix("spell_")
			if act=="practice": element = _learn if COLORS.has(_learn) else "water"
			var charge := smoothstep(.0,.82,_action)*(1.-smoothstep(.0,.39,.39-_left))
			shift.y -= .22*charge
			tilt -= .42*charge
			nod += .17*sin(beat*2.)*charge
			ear -= .5*charge
			_offset[0] = Vector3(.0,.35,-.28)*charge
			_offset[1] = Vector3(.0,.35,-.28)*charge
	if thanks>.0:
		var sniff := smoothstep(.0,.4,thanks)*(1.-smoothstep(1.65,1.94,thanks))
		grin += sniff
		tilt -= (.29+.15*sin(thanks*15.))*sniff
		nod += .12*sniff*cos(thanks*15.)
		shift.z -= .26*sniff
		tail += .62*sin(_clock*12.)*sniff
		ear += .46*sniff
	var eating := float(Omg.tick-_catch_tick)/Omg.SIM_HZ
	if eating<2.6:
		var close := smoothstep(2.04,2.6,eating)
		tilt += (-.32+.51*smoothstep(.04,.52,eating))*(1.-close)
		jaw = (.61+.12*sin(eating*8.))*(1.-close)
		tongue = 0.
	arm = move_toward(arm,float(trunk or radius>.43),dt*5.7)
	side = clampf(radius,.32,1.97)
	if radius>.0:
		tilt += .077-.13*arm
		roll -= .11*arm
		jaw += (1.-arm)*clampf(radius*1.52,.23,.69)
		ear -= .18*arm
		_offset[0] += Vector3(.38+side*.61,.71,-.25)*arm
	if _pursuit:
		fierce = .77
		ear -= .47
		tilt -= .18
		shift.z -= .11
	if tension>.01 and act!="sleep":
		var brace := tension*_resist
		var tug := brace*(.63+.37*sin(_clock*7.))
		shift += Vector3(.0,-.17*brace,.21*tug)
		ear -= .69*brace
		tilt -= .27*tug
		twist += .16*tug
		lid += .26*tug
		tail += .14*tension*(1.-_resist)*sin(_clock*8.)
	if COLORS.has(element): power = rise*(.75+.25*(1.-smoothstep(.0,.8,_left)))
	var col: Vector3 = COLORS.get(element,Vector3.ZERO)
	glow = glow.lerp(Vector4(col.x,col.y,col.z,power),1.-exp(-dt*10.))
	var dig: bool = act!="" and OmgMind.acts.get(act,{}).get("pose","")=="dig"
	dust = move_toward(dust,.97 if dig and wet<.26 else .0,dt*(.73 if dig else .034+wet*.55))
	wet = move_toward(wet,1. if _bath else maxf(_rain*(1.-_snow),power if element=="water" else .0),dt*(1.12 if _bath else .52 if _rain>.0 or element=="water" else .042))
	ash = move_toward(ash,power if element=="fire" else .0,dt*(.64 if element=="fire" else .045+wet*.52))
	ice = move_toward(ice,_snow*minf(1.,.47+_rain),dt*.37)
	if together: _duet(_duet_weight)
	_story(_action,dt)
	if _crumb>0.:
		_crumb=maxf(0.,_crumb-dt)
		var bite:=sin(PI*smoothstep(.22,.48,_chew))
		var swallow:=sin(PI*smoothstep(.47,.62,_chew))
		var blink:=sin(PI*smoothstep(.66,.88,_chew))
		focus=_teacher
		jaw+=.54*bite
		nod+=.113*swallow-.105*blink
		lid+=.51*swallow+.84*blink
		grin+=.31*swallow
	_set_down=maxf(.0,_set_down-dt)
	for i in 2: paw[i] = (paw[i] as Vector3).lerp(_offset[i]*motion,1.-exp(-dt*19.))
	shift *= motion
	roll *= motion
	twist *= motion
	nod *= motion
	yaw *= motion
	if calm:
		tail *= .19
		tilt *= .63

## Fünf kurze Gesten ohne Zufallsquelle. Hören, Kontakt und Aufträge haben Vorrang.
func _habit(t: float) -> void:
	t -= 2.65
	if t<=.0: return
	var span := smoothstep(.0,.47,t)*(1.-smoothstep(1.82,2.61,t))
	match _idle_index:
		0: # Ein unterdrücktes Lachen, dann drei kleine Hopser der Schultern.
			var laugh := span*(.58+.42*sin(t*11.))
			grin = maxf(grin,span)
			jaw += .64*laugh
			tilt += .27*span
			nod += .13*laugh
			lid += .74*span
			shift.y += .093*laugh
			tongue += .47*laugh
		1: # Tief Luft holen und beim Gähnen die Ohren zurücklegen.
			var yawn := pow(span,2.)
			tilt += .53*span
			jaw += .85*yawn
			tongue += .19*yawn
			lid += .98*yawn
			ear -= .63*span
			twist += .16*span
		2: # Zweimal schnuppern, die Nase hoch, dann niesen.
			var inhale := span*(1.-smoothstep(1.12,1.37,t))
			var sneeze := smoothstep(1.13,1.31,t)*(1.-smoothstep(1.36,1.81,t))
			tilt += (.45+.09*sin(t*13.))*inhale-.76*sneeze
			shift.z += .14*inhale-.34*sneeze
			lid += .48*inhale+sneeze
			ear -= .93*sneeze
			jaw += .65*sneeze
			surprise += .53*span*(1.-sneeze)
		3: # Linke Vorderpfote hinter das Ohr. Kopf und Pfote bewegen sich gegensinnig.
			var rub := .5+.5*sin(t*15.)
			scratch = span*(.91+.09*rub)
			yaw += .24*span
			twist += (.37-.1*rub)*span
			tilt -= .24*span
			roll += .11*span
			ear -= .6*span
			lid += .87*span
		4:
			grin = maxf(grin,.83*span)
			jaw += .64*span
			tongue += (.83+.09*sin(t*8.))*span
			twist -= .29*span
			ear += .52*span


## Eigene Intervalle bleiben relativ zur tatsächlichen Dauer der Handlung.
const QUIRKS := {
	"teach":"idea","trail":"curiosity","vigil":"","weary":"","limp":"","farewell":"",
	"treasure":"pride","admire":"treasure","hide":"idea","sulk":"jealousy",
	"refuse":"defiance","mimic":"curiosity","tease":"boredom","bathe":"joy",
	"fuss":"fear","greet_friend":"friend","mourn":"friend","cradle":"friend","startle":"fear"
}
var story := .0
var length := 3.8
var mood_icon := ""
var icon_left := .0
var _again := .0
var _previous := ""
var has_treasure:=false
var _parent:=false
var _care: Node3D
var _carrying:=false
var _set_down:=.0
var nursing:=false
var _chew := -1.0
var _crumb := 0.0
var _teacher := Vector3.INF
var _target := Vector3.INF
var _gesture := Vector2.ZERO


func thought(icon: String) -> void:
	if _again>.0 or icon.is_empty(): return
	mood_icon=icon
	icon_left=2.26
	_again=18.


func _story(act_time: float, dt: float) -> void:
	_again=maxf(.0,_again-dt)
	icon_left=maxf(.0,icon_left-dt)
	if not QUIRKS.has(act):
		if not act.is_empty() and act_time<.06 and _again<=0.:
			thought({"sleep":"sleep","drink":"thirst","feed":"hunger","ask_meal":"hunger","eat_bush":"hunger","rest":"boredom","study":"curiosity","heave":"pride"}.get(act,""))
		story=.0
		_previous=""
		return
	if act!=_previous:
		length=clampf(_left,1.65,7.) if _left>.0 else 3.8
		_previous=act
		thought(QUIRKS[act])
	story=clampf(act_time/length,0.,1.)
	if act in ["weary","vigil","limp","trail","farewell"]:
		story=fmod(act_time,3.8)/3.8
	elif act=="refuse" and _refuse>.0:
		story=1.-_refuse
	elif act=="cradle" and _parent:
		story=fmod(act_time/length,1.)
	elif act=="treasure" and _carrying:
		story=.077
	elif act=="treasure" and _set_down>.0:
		story=lerpf(.28,1.,1.-_set_down/1.69)
	var u:=story
	var swell:=smoothstep(.0,.11,u)*(1.-smoothstep(.91,1.,u))
	var late:=smoothstep(.53,.73,u)
	var tap:=sin(PI*smoothstep(.33,.56,u))
	var beat:=sin(5.*TAU*u)
	var hop:=sin(PI*smoothstep(.53,.75,u))
	if _target.is_finite() and act in ["admire","greet_friend","cradle","tease","teach","trail","vigil"]:
		focus=_target
	match act:
		"treasure":
			var down:=sin(PI*smoothstep(.08,.58,u))
			tilt-=.81*down
			shift+=Vector3(.0,-.34*down,.27*late)
			jaw+=.34*(1.-late)
			_offset[1]=Vector3(-.2,.26,-.77)*sin(PI*smoothstep(.44,.69,u))
			grin+=.98*late
			tail+=.83*late
			ear+=.59*late
			nod+=.21*late*sin(23.*u)
		"admire":
			twist+=.53*sin(u*TAU)*swell
			nod-=.51*tap
			shift+=Vector3(0,-.33,-.41)*tap
			surprise+=.68*swell
			tail+=.45*late
		"hide":
			yaw+=sin(smoothstep(.0,.31,u)*TAU)*.91
			var dig:=sin(PI*smoothstep(.18,.84,u))
			for j in 2:
				var p:=u*44.+PI*j
				_offset[j]=Vector3((j-.5)*.11,.38+.32*cos(p),-.39+.59*sin(p))*dig
			shift+=Vector3(.08*beat,-.26,.0)*dig
			tilt-=.67*dig
			ear-=.44*dig
			surprise+=1.17*smoothstep(.77,.85,u)
			grin+=.48*late
		"sulk":
			var peek:=sin(PI*smoothstep(.51,.89,u))
			ear-=.73*swell
			yaw+=1.1*peek
			tilt-=.29*swell
			lid+=.51*swell-.4*peek
			twist-=.28*peek
			quiet=swell
		"refuse":
			var flop:=smoothstep(.64,.83,u)
			for j in 2: _offset[j]=Vector3((j-.5)*.61,.04,-.35)*swell
			yaw+=.79*beat*(1.-flop)*swell
			shift.z+=.24*swell
			roll+=.52*flop
			fierce+=.74*swell
			ear-=.47*swell
		"mimic":
			var hand:=Omg.mod("hand")
			var mirror:=Vector2(sin(12.*u),cos(12.*u))
			if hand and hand.enabled and is_instance_valid(hand.root):
				var cam: Camera3D=hand.root.get_viewport().get_camera_3d()
				if cam:
					var v: Vector2=cam.unproject_position(hand.root.global_position)/cam.get_viewport().get_visible_rect().size
					mirror=(v-Vector2(.5,.5)).clampf(-.5,.5)*2.
			_gesture=_gesture.lerp(mirror,1.-exp(-dt*5.2))
			twist+=.45*_gesture.x*swell
			roll+=.12*beat*swell
			grin+=.62*swell
			for i in 2:
				var t:=u*TAU*1.72-.87*i
				_offset[i]=Vector3((i-.5)*.61+_gesture.x*.39,1.24+.39*sin(t)-.42*_gesture.y,-.32+.22*cos(t))*swell
		"tease","greet_friend":
			var friend:=act=="greet_friend"
			var leap:=sin(PI*smoothstep(.04,.31,u)) if friend else hop
			jump=leap
			shift+=Vector3(.0,.27*leap,-.45*tap+.34*late)
			surprise+=swell*.77
			jaw+=.2*swell
			grin+=.72*swell
			ear+=.68*late
			tail+=swell
			nod+=.18*beat*swell
			if not friend: _offset[1]=Vector3(-.17,.54,-.74)*tap
			if friend: tilt+=.54*late
		"bathe","fuss":
			var happy:=act=="bathe"
			var wave:=swell*(1.-late)
			for j in 2:
				var p:=u*25.+j*PI
				_offset[j]=Vector3((j-.5)*.49,.53+.44*cos(p),-.37+.43*sin(p))*wave if happy else Vector3((j-.5)*.4,.74,-.64)*swell
			roll+=.18*beat*wave if happy else .05*sin(67.*u)*swell
			yaw+=(.57*late if happy else .31)*sin(u*57.)*swell
			ear+=(.47 if happy else -.72)*swell
			surprise+=(.5 if happy else 1.24)*swell
			wince+=.75*late if happy else .21
			grin+=.89*swell if happy else .0
		"mourn":
			ear-=.94*swell
			tilt-=.54*swell
			quiet=swell
			lid+=.62*swell
			shift.y-=.088*swell
			tail=.0
		"teach":
			# Zweimal vormachen, in der Pause den Schüler anschauen.
			var phase:=fposmod(u*2.,1.)
			var lift:=smoothstep(.0,.24,phase)*(1.-smoothstep(.39,.66,phase))
			var flourish:=smoothstep(.20,.41,phase)*(1.-smoothstep(.47,.73,phase))
			var teach:=sin(PI*smoothstep(.03,.61,phase))
			_offset[1]=Vector3(.34*lift,1.31*lift,-.71*flourish)
			twist+=.29*lift-.15*flourish
			roll+=.143*lift
			tilt+=.22*teach-.27*flourish
			ear+=.63*(1.-teach)
			nod-=.11*sin(TAU*smoothstep(.68,.92,phase))
			grin+=.43*late
		"trail":
			var trip:=sin(PI*smoothstep(.27,.44,u))
			var catch_up:=sin(PI*smoothstep(.48,.69,u))
			var bound:=sin(PI*smoothstep(.72,.86,u))
			jump=(.47*catch_up+.21*bound)*(.2 if calm else 1.)
			shift+=Vector3(.10*trip,-.24*trip+.39*catch_up+.19*bound,-.15*trip)
			nod-=.41*trip-.21*catch_up
			roll+=.22*trip
			ear-=.6*trip-.53*catch_up
			_offset[0]=Vector3(-.14,.11,-.47)*trip
			surprise+=.77*trip
			grin+=.48*catch_up
		"vigil":
			var lean:=smoothstep(.1,1.4,act_time)
			shift+=Vector3(.097,-.071,-.26)*lean
			twist+=.36*lean
			tilt-=.23*lean
			ear-=.67*lean
			lid+=.61*lean
			quiet=1.
			_offset[0]=Vector3(.13,.12,-.38)*lean
		"limp":
			ear-=.52
			roll+=.09
			tilt-=.39
			twist-=.13
			lid+=.26
		"weary","farewell":
			var breath:=pow(.5-.5*cos(u*TAU),1.6)
			shift.y+=.072*breath
			nod+=.046*breath
			twist+=.32
			jaw+=.127*(1.-breath)
			lid+=.83
			ear-=.52
			quiet=.7
		"cradle":
			if nursing:
				var present:=smoothstep(.04,.31,u)*(1.-smoothstep(.52,.67,u))
				var wipe:=sin(PI*smoothstep(.61,.96,u))
				_offset[1]=Vector3(-.28,.88,-.68)*present
				_offset[0]=Vector3(.21,.56,-.39)*wipe
				tilt+=.408*present
				nod-=.11*tap
				twist+=.24*wipe
				grin+=.46*late
				shift.z+=.336*swell
				yaw+=.188*present
				return
			var lick:=maxf(.0,sin(u*TAU*3.))*swell
			yaw-=.57*swell
			twist-=.28*swell
			tongue+=.91*lick
			jaw+=.25*lick
			tilt+=.44*swell+.17*lick
			lid-=.77*swell
			_offset[1]=Vector3(-.49,.19,-.4)*swell
			shift.z-=.21*tap
		"startle":
			var leap:=sin(PI*smoothstep(.0,.32,u))
			jump=leap
			ear-=.97*swell
			jaw+=.39*leap
			shift+=Vector3(-.24,.26,.4)*leap
			surprise+=1.27*swell
			tilt+=.46*late
			yaw+=.47*late
			twist-=.47*late


func stance(normal: String) -> String:
	match act:
		"admire","mourn","mimic": return "sit"
		"sulk": return "sit" if story>.32 else "stand"
		"hide": return "dig" if story>.22 and story<.77 else "look"
		"refuse": return "lie" if story>.68 else "stand"
		"greet_friend": return "lie" if story>.41 else "stand"
		"tease": return "cower" if story<.39 else "look"
		"bathe","fuss": return "sit"
		"teach","trail","limp","vigil","weary","farewell": return act
		"cradle": return "cradle" if nursing else "lie"
		"startle": return "cower" if story>.31 else "stand"
		"treasure": return "stand"
	return normal
