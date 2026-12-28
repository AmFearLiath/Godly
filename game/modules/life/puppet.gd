class_name OmgPuppet
extends Node3D
## Bewegt den Kreaturenkörper ohne vorgefertigte Animationen: Füße haften am Gelände,
## Rumpf, Kopf, Schweif und Mimik folgen Tempo, Blick, Pose und Stimmung.

const Tracks := preload("res://modules/fx/tracks.gd")
const LEGS := ["hind_l", "leg_l", "hind_r", "leg_r"]
## Haltungen: Absenken vorn/hinten, Kopf hoch, Maul, Schweif, Ohren, Lidschluss
const POSES := {
	"stand": [0.0, 0.0, 0.0, 0.0, 0.1, 0.0, 0.0],
	"sit": [-0.10, 0.72, 0.1, 0.1, 0.0, 0.0, 0.1],
	"lie": [0.88, 0.86, -0.75, 0.0, -0.3, -0.2, 1.0],
	"sniff": [0.22, 0.0, -0.75, 0.0, 0.2, 0.3, 0.0],
	"eat": [0.38, 0.05, -0.95, 0.35, 0.1, 0.0, 0.1],
	"nuzzle": [0.30, 0.0, -0.35, 0.1, 0.5, 0.2, 0.3],
	"dance": [0.12, 0.12, 0.35, 0.35, 0.8, 0.3, 0.0],
	"roar": [-0.12, 0.12, 0.55, 0.95, 0.4, -0.5, 0.15],
	"swipe": [-0.10, 0.18, 0.1, 0.5, 0.3, -0.5, 0.0],
	"toss": [0.35, 0.0, -0.7, 0.6, 0.5, 0.3, 0.0],
	"dig": [0.42, 0.0, -0.6, 0.1, 0.5, 0.2, 0.0],
	"look": [0.0, 0.0, 0.3, 0.05, 0.4, 0.5, 0.0],
	"cower": [0.62, 0.35, -0.4, 0.05, -0.7, -0.9, 0.2],
	# Ruheposition zwischen den Bewegungen. Die Phasen bestimmt acting.stance für beide Körper.
	"treasure": [.08,.02,-.27,.12,.43,.46,.0],
	"admire": [-.08,.7,-.18,.06,.36,.33,.0],
	"hide": [.28,.11,-.36,.1,.25,.48,.0],
	"sulk": [.02,.69,-.32,.0,-.52,-.65,.18],
	"refuse": [.22,.1,.22,.11,-.3,-.56,.0],
	"mimic": [-.18,.67,.34,.23,.82,.39,.0],
	"tease": [.34,.06,-.34,.08,.51,.5,.0],
	"bathe": [.05,.63,.1,.18,.7,.14,.0],
	"fuss": [.26,.54,.11,.08,-.32,-.61,.12],
	"greet_friend": [.54,.72,-.38,.22,.82,.39,.0],
	"mourn": [.1,.74,-.61,.0,-.8,-.81,.32],
	"cradle": [.21,.66,-.16,.09,.22,.21,.08],
	"teach": [-.13,.53,.12,.17,.48,.12,.0],
	"trail": [.01,.0,.2,.17,.65,.27,.0],
	"vigil": [.23,.78,-.31,.0,-.39,-.34,.21],
	"weary": [.89,.85,-.59,.05,-.35,-.18,.44],
	"limp": [.14,.11,-.25,.04,-.35,-.29,.17],
	"farewell": [.81,.84,-.51,.0,-.36,-.29,.75],
	"startle": [.62,.39,-.31,.1,-.74,-.87,.13],
}

var acting := preload("res://modules/fx/acting.gd").new()
var body: OmgBody
var size := 1.0
var speed := 0.0                        ## Vorwärtstempo in m/s
var turning := 0.0                      ## Drehung in rad/s
var pose := "stand"
var look_at_ := Vector3.INF             ## Blickziel in der Welt
var joy := 0.0
var anger := 0.0
var fear := 0.0
var air := 0.0                          ## Höhe über dem Boden, wenn es getragen wird oder fliegt
var fat := 0.0                          ## sichtbare Leibesfülle -1..1, folgt `build` weich
var brawn := 0.0                        ## sichtbare Muskeln 0..1
var grey := 0.0                         ## sichtbares Alter 0..1
var _coat := Color.WHITE
var _gene := Vector4(1, 1, 0.5, 0)      ## Fell laut Erbgut, vor Hunger und Pflege
var kick := 0.35                        ## wie heftig es dabei strampelt
var ground := Callable()                ## (x, z) -> Höhe
var carry := Vector3.ZERO               ## Griff an der Schnauze oder unter dem Vorderlauf

var _p := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
var _rest: Dictionary = {}
var _feet: Array = []                   ## je Bein: Weltpunkt, Startpunkt, schwingt, Nachstellphase
var _phase := 0.0
var _t := 0.0
var _head := Vector2.ZERO
var _tail := Vector2.ZERO
var _tail_v := Vector2.ZERO
var _blink := 2.0
var _bend := 0.0
var _lod := -1
var _set := false
var _slope := Vector2.ZERO
var _tempo := 1.0                       ## große Körper bewegen sich träger
var _gaze := Vector2.ZERO
var _dart := Vector2.ZERO               ## kleine Blicksprünge
var _dart_in := 0.0
var _pant := .0
var _landing := 3.
var _seated := false
var _flex := .0
var _props: Node3D
var _story: Node3D
var _shoulders := false
var _follow := Vector2.ZERO
var _lag := Vector2.ZERO
var _rocking := false
var _leg_length := 1.
const STORY_PROPS := ["hide","startle","treasure","admire","bathe","sulk","refuse","fuss","greet_friend"]
var curl := 0.0
var resting_side := -1.0
var _cub := .0
var _head_size := Vector3.ONE
var _elder: Node3D
var _eyes_large:=false
var _heard := ""
var _covered := false
var _growth_at := -1.
var _expression := RandomNumberGenerator.new()


func _model() -> String:
	return "kreatur"


func setup(genome: OmgGenome) -> void:
	var base := "res://assets/bodies/"+_model()
	body = OmgBody.make(base+".res")
	add_child(body)
	body.add_fell(base+"_fell.res")
	for l in LEGS:
		_rest[l] = [body.rest(l + "1"), body.rest(l + "2"), body.rest(l + "3")]
		_feet.append([Vector3.ZERO, Vector3.ZERO, false, 0.0])
	dress(genome)
	_head_size = body.skeleton.get_bone_pose_scale(body.bone.head)
	detail(30.0)


## Ruheskelett und IK benutzen dieselben Längen. Das ererbte Kopfmaß bleibt erhalten.
func _grow() -> void:
	var age: float = minf(acting.age,3.8)
	if absf(age-_growth_at)<.001: return
	_growth_at = age
	_cub = 1.-smoothstep(.21,1.13,age)
	var teen := smoothstep(1.31,2.1,age)*(1.-smoothstep(2.15,3.8,age))
	var sk := body.skeleton
	sk.set_bone_pose_scale(body.bone.head,_head_size*Vector3(1.+.211*_cub,1.+.203*_cub,1.+(.16 if _model()=="ringel" else -.09)*_cub)*(1.-.074*teen))
	_leg_length = 1.-.18*_cub+.123*teen
	_figure()
	for leg in LEGS:
		sk.set_bone_pose_scale(body.bone[leg+"3"],Vector3(1.+.32*_cub,1.+.21*_cub,1.+.32*_cub))
		for part in ["2","3"]:
			var b: int = body.bone[leg+part]
			sk.set_bone_pose_position(b,sk.get_bone_rest(b).origin*_leg_length)


## Überträgt das Erbgut auf Körperform und Fell; auch nachträglich aufrufbar.
func dress(genome: OmgGenome) -> void:
	var g := func(n: String) -> float: return genome.get_(n)
	body.skeleton.set_bone_pose_scale(body.bone.head, Vector3.ONE * (1.36 + g.call("broad") * 0.10))
	for e in ["ear_l", "ear_r"]:
		body.skeleton.set_bone_pose_scale(body.bone[e], Vector3.ONE * (0.85 + g.call("ears") * 0.3))
	for i in 3:
		body.skeleton.set_bone_pose_scale(body.bone["tail%d" % (i + 1)], Vector3.ONE * pow(g.call("tail"), 0.4))
	body.shape(4, g.call("snout"))
	body.shape(5, g.call("broad"))
	body.shape(6, g.call("heavy"))
	body.shape(7, g.call("ears"))
	var v := body
	v.paint("disc", 0.70)
	_tint(Color.from_hsv(g.call("coat_h"), 0.42 - g.call("coat_l") * 0.25, 0.10 + g.call("coat_l") * 0.87))
	v.paint("belly", Color.from_hsv(0.10, 0.16, g.call("belly_l")))
	v.paint("stripe", Color.from_hsv(g.call("stripe_h"), 0.35, g.call("stripe_l")))
	_gene = Vector4(g.call("fur"), g.call("dense"), g.call("pattern"), g.call("gloss"))
	_figure()
	v.paint("iris", Color.from_hsv(g.call("iris_h"), 0.85, 0.8))


## Leibesfülle und Muskeln. Der Körper folgt weich, damit keine Mahlzeit einen Sprung macht.
func build(fat_: float, brawn_: float) -> void:
	if absf(fat - fat_) + absf(brawn - brawn_) < 0.002:
		return
	# Der erste Aufruf nach dem Erscheinen gilt sofort.
	var k := 0.02 if _set else 1.0
	_set = true
	fat = lerpf(fat, fat_, k)
	brawn = lerpf(brawn, brawn_, k)
	_figure()


## Ergraut mit dem Alter, siehe `aged` in coat.gdshaderinc.
func aged(k: float) -> void:
	if absf(grey - k) > 0.01 or k == 0.0 and grey > 0.0:
		grey = k
		_tint(_coat)


func _tint(c: Color) -> void:
	_coat = c
	body.paint("coat", Color(c, 1.0 - grey))


func _figure() -> void:
	body.shape(8, maxf(fat, 0.0))
	body.shape(9, maxf(-fat, 0.0))
	# Speck liegt über den Muskeln, an Haut und Knochen bleiben sie sehnig stehen.
	body.shape(10, brawn * (1.0 - 0.45 * maxf(fat, 0.0)) * (1.0 - 0.4 * maxf(-fat, 0.0)))
	# Hunger macht das Fell dünn und stumpf, gutes Futter und Übung glänzen.
	var poor := maxf(-fat, 0.0)
	body.paint("lean",poor)
	body.paint("gene", Vector4(_gene.x*(1.-.39*poor)*(1.+.18*_cub),_gene.y*(1.-.46*poor)*(1.+.19*_cub),_gene.z,clampf(_gene.w*(1.-.87*poor)+.39*brawn,0.,1.)))


## Zahl der Fellschalen nach Abstand in Körperlängen.
func detail(dist: float) -> void:
	var d := dist / maxf(size * 3.0, 0.5)
	var lod := 5 if d < .81 else (4 if d < 1.14 else (3 if d < 2.61 else (2 if d < 12.0 else 1)))
	if lod != _lod:
		_lod = lod
		OmgFur.dress(body.view, lod)
	body.fell.visible = d < 55.0


## Setzt alle Füße unter den Körper, z. B. nach einem Sprung an einen neuen Ort.
func plant_feet() -> void:
	for i in 4:
		_feet[i][0] = _home(i, 0.0)
		_feet[i][1] = _feet[i][0]
		_feet[i][2] = false


func _home(i: int, ahead: float) -> Vector3:
	var r: Vector3 = _rest[LEGS[i]][2]
	var p := global_transform * (Vector3(r.x*(1.+.21*maxf(fat,0.)+.12*brawn), 0, r.z - 0.08))
	p -= global_basis.z.normalized() * ahead
	p.y = ground.call(p.x, p.z)
	return p


func _process(delta: float) -> void:
	if body == null or not is_visible_in_tree():
		return
	# Unter dem Götterbuch bleibt der Griffpunkt für getragene Dinge aktiv.
	# Unsichtbare Fellnetze brauchen weder Blendshapes noch GPU-Skinning.
	var covered := get_viewport().disable_3d
	if covered != _covered:
		_covered = covered
		body.visible = not covered
	_grow()
	delta = minf(delta, 0.05)
	# Froude-Regel: vierfache Größe, halbes Tempo aller Schwingungen.
	_tempo = 1.0 / sqrt(maxf(size, 0.6) / 0.9)
	_t += delta * lerpf(1.0, _tempo, 0.7)
	acting.advance(delta,smoothstep(.04,.75,air/maxf(.1,size)),_tempo)
	if _heard != acting.act:
		_heard = acting.act
		if _heard == "weary" or (_heard == "trail" and _cub > .19):
			var fx := Omg.mod("fx")
			if fx: fx.young_or_tired("myth_sigh" if _heard == "weary" else "myth_cubcry",global_position)
	var want: Array = POSES.get(acting.stance(pose),POSES.stand)
	var k := 1.0 - exp(-delta * 5.0 * lerpf(1.0, _tempo, 0.6))
	for i in 7:
		_p[i] = lerpf(_p[i], want[i], k)
	# Die Kraftprobe passt in eine Denkpause vor dem nächsten Alltagsgestus.
	if pose=="sit" and not _seated: _landing = .0
	_seated = pose=="sit"
	_landing = minf(3.,_landing+delta*_tempo)
	var cycle: float = acting._idle_time
	var relaxed: bool = acting.posing and pose=="stand" and air<.01
	var proud := smoothstep(.44,.9,brawn)*smoothstep(.15,.83,cycle)*(1.-smoothstep(1.84,2.52,cycle))
	_flex = move_toward(_flex,proud if relaxed and not acting.calm else .0,delta*4.)
	_pant = move_toward(_pant,smoothstep(3.,5.,_rel())*maxf(fat,.0),delta*(1.9 if _rel()>3. else .27))
	_gait(delta)
	_torso(delta)
	_head_and_tail(delta)
	if _shoulders or acting.press>.0:
		_shoulders = acting.press>.0
		var sk := body.skeleton
		for leg in ["leg_l1","leg_r1"]:
			var b: int = body.bone[leg]
			var parent := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis
			var shrug := Vector3(0,.51,-.059)*acting.press
			sk.set_bone_pose_position(b,sk.get_bone_rest(b).origin+parent.inverse()*shrug)
	for i in 4:
		_leg(i)
	if not covered: _face(delta)
	if not _props and (acting.weight or acting.act=="eat_tree" or acting.bell>.0):
		_props = preload("res://modules/fx/morsel.gd").new()
		add_child(_props)
	if _props: _props.move_props(self,delta)
	var props := acting._previous in STORY_PROPS or acting.nursing or acting.icon_left>.0
	if not _story and props:
		_story=preload("res://modules/fx/keepsake.gd").new()
		add_child(_story)
	if _story:
		_story.animate(self,delta)
		if not props and absf(wrapf(_story.twist,-PI,PI))<.002:
			body.rotation.y=.0
			_story.queue_free()
			_story=null


## Gangart nach Tempo und Beinlänge: Riesen gehen noch, wo Kleine längst galoppieren.
func _rel() -> float:
	return speed / maxf(size, 0.1) / _tempo


## Schrittfolge: Schritt, Trab oder Galopp.
func _gait(delta: float) -> void:
	if air > 0.06 * size:
		# In der Luft baumeln die Beine und strampeln.
		for i in 4:
			var r: Vector3 = _rest[LEGS[i]][2]
			var s := sin(_t * (3.0 + kick * 9.0) + [0.0, 2.6, 3.4, 5.6][i])
			if acting.calm: s *= .16
			var to := global_transform * Vector3(r.x * 0.86, -0.05 + maxf(s, 0.0) * 0.45 * kick, r.z + s * 0.4 * kick)
			_feet[i][0] = _feet[i][0].lerp(to, 1.0 - exp(-delta * 16.0)) if _feet[i][0].distance_to(to) < 3.0 * size else to
			_feet[i][2] = false
		return
	var rel := _rel()
	var run := smoothstep(5.0, 8.0, rel)
	var trot := smoothstep(1.8, 3.2, rel)
	var stride := lerpf(1.35, 3.6, clampf(rel / 9.0, 0.0, 1.0))
	stride *= _leg_length
	stride *= 1.-.169*maxf(fat,0.)-.132*maxf(-fat,.0)+.065*brawn
	var move := absf(speed) > 0.05 * size or absf(turning) > 0.25
	var rate := maxf(speed / maxf(size, 0.1) / stride, absf(turning) * 0.45)
	if move:
		_phase = fposmod(_phase + delta * rate, 1.0)
	var duty := lerpf(lerpf(0.66, 0.5, trot), 0.36, run)
	duty = minf(.81,duty+.079*absf(fat)*(1.-run))
	var walk := [0.0, 0.25, 0.5, 0.75]
	var pair := [0.0, 0.5, 0.5, 0.0]
	var jump := [0.0, 0.42, 0.10, 0.54]
	for i in 4:
		var off: float = lerpf(lerpf(walk[i], pair[i], trot), jump[i], run)
		var f: Array = _feet[i]
		var ph := fposmod(_phase + off, 1.0)
		var ahead := (speed * duty / maxf(rate, 0.05) * 0.5) if move else 0.0
		var home := _home(i, ahead)
		if not move:
			# Im Stand rücken Füße nur nach, wenn sie zu weit weg stehen.
			if f[0].distance_to(home) > 0.22 * size and not f[2]:
				f[2] = true
				f[1] = f[0]
				f[3] = 0.0
			if f[2]:
				# Hält die Kreatur mitten im Schritt an, setzt sie dort weich auf.
				if f[3] < 0.0:
					f[1] = f[0]
					f[3] = 0.0
				f[3] = minf(f[3] + delta * 4.0 * _tempo, 1.0)
				f[0] = f[1].lerp(home, f[3]) + Vector3.UP * sin(f[3] * PI) * 0.16 * size
				if f[3] >= 1.0:
					f[2] = false
			continue
		if ph < duty:
			if f[2]:
				f[2] = false
				f[0].y = ground.call(f[0].x, f[0].z)
				if Tracks.active and Tracks.active.visible and not (i==3 and acting.act=="limp"):
					Tracks.active.press(f[0],global_rotation.y,Tracks.BRUMM,.74*size)
			if f[0].distance_to(home) > 2.2 * size:
				f[0] = home
		else:
			if not f[2]:
				f[2] = true
				f[1] = f[0]
			f[3] = -1.0
			var u := (ph - duty) / (1.0 - duty)
			f[0] = f[1].lerp(home, smoothstep(0.0, 1.0, u)) + Vector3.UP * sin(u * PI) * lerpf(0.24, 0.5, run) * size * (1.+.118*brawn-.36*maxf(.0,-fat))


func _torso(delta: float) -> void:
	var sk := body.skeleton
	var rel := _rel()
	var run := smoothstep(5.0, 8.0, rel)
	var beat := _phase * TAU
	var bob := sin(beat * 2.0) * 0.035 * smoothstep(0.2, 2.0, rel) * (1.0 - run) + sin(beat) * 0.14 * run
	if pose == "dance" and not acting.calm:
		bob += sin(_t * 9.0) * 0.12
	var breathe := sin(_t * (1.3 if pose == "lie" else 2.2 + fear * 3.0)) * 0.012
	var front := _p[0]+.14*acting.wince-.054*acting.grin+.117*Omg.look.weights.z
	var hind := _p[1]-.06*Omg.look.weights.x
	var age_bend:=grey*(1.-smoothstep(.19,.83,front))
	front+=.14*age_bend
	hind+=.04*age_bend
	var pitch := (hind - front) / 1.75 + sin(beat + 1.2) * 0.13 * run
	var roll := sin(beat) * 0.035 * smoothstep(0.2, 2.0, rel) + (sin(_t * 4.5) * 0.16 if pose == "dance" and not acting.calm else 0.0)
	# Runde watscheln, Dürre lassen den Kopf hängen (siehe Kopf).
	var mass := maxf(fat,.0)
	var motion := .0 if acting.calm else smoothstep(.1,1.2,rel)
	roll += sin(beat)*(.108*mass+.119*_cub)*motion
	bob += (.053*sin(beat*2.-.72)+.031*sin(beat))*_cub*motion
	bob += (_leg_length-1.)*1.14*(1.-clampf(maxf(hind,front),0.,1.))
	var impact := .0
	if _seated and not acting.calm and _landing<1.32:
		var dt := maxf(.0,_landing-.19)
		impact = -.184*mass*sin(dt*12.7)*exp(-4.*dt)
	bob += impact
	if not acting.calm: breathe += _pant*.026*sin(_t*8.6)
	var proud := brawn*.046*motion+.061*_flex
	pitch += acting.press*.245
	pitch += proud-.059*maxf(.0,-fat)*motion
	# Verzögertes Nachschwingen am Bauch, am Brustbein wieder ausgleichen.
	var rocking := mass*motion>.001 or absf(impact)>.001
	if rocking or _rocking:
		var offset := Vector3(.093*sin(beat-.64),-.107*sin(beat*2.-.94),.045*cos(beat*2.))*mass*motion
		offset.y += .61*impact
		for n in ["spine","chest"]:
			var j: int = body.bone[n]
			sk.set_bone_pose_position(j,sk.get_bone_rest(j).origin+offset*(1. if n=="spine" else -1.))
		_rocking = rocking
	if acting.act=="limp":
		bob+=.075*sin(beat-.4)
		roll+=.071*cos(beat)
	if acting.act in ["weary","farewell"]: breathe+=.035*sin(TAU*acting.story-.91)
	roll += acting.roll
	_bend = lerpf(_bend, clampf(turning * 0.35, -0.5, 0.5), 1.0 - exp(-delta * 5.0))
	sk.set_bone_pose_position(body.bone.hip, body.rest("hip") + acting.shift + Vector3(0, -hind * 0.92 + bob + breathe-.225*curl, 0))
	body.turn("hip", Quaternion.from_euler(Vector3(pitch, -_bend * 0.35-.22*curl*resting_side, roll-.146*curl*resting_side)))
	body.turn("spine", Quaternion.from_euler(Vector3(.118*age_bend-sin(beat + 2.0) * 0.18 * run, _bend * 0.5+.68*curl*resting_side, -roll * 0.6+.13*curl*resting_side)))
	body.turn("chest", Quaternion.from_euler(Vector3(-.197*age_bend-pitch * 0.25 + breathe * 2.0, _bend * 0.5+.46*curl*resting_side, -roll * 0.6)))


func _head_and_tail(delta: float) -> void:
	var yaw := 0.0
	var tilt: float = _p[2]-.086*grey
	var gaze := acting.focus if acting.focus.is_finite() else look_at_
	if air>.06*size:
		tilt = -.27 if kick<.5 else -.49
		yaw = .25*sin(_t*2.7) if not acting.calm else .0
	elif gaze != Vector3.INF and pose!="lie" and acting.compressed<.14:
		var l := global_transform.affine_inverse() * gaze - Vector3(0, 2.1, -1.2)
		yaw = clampf(atan2(-l.x, -l.z), -1.25, 1.25)
		tilt = clampf(tilt * 0.55 + atan2(l.y, Vector2(l.x, l.z).length()) * 0.75, -1.1, 0.95)
	if acting.nursing and _model()=="kreatur":
		# Platz vor der Brust lassen, auch wenn das Junge direkt an der Pfote steht.
		tilt = maxf(tilt,-.713)
		yaw = clampf(yaw,-.56,.56)
	if pose=="stand" and not gaze.is_finite() and air<.01:
		tilt += .098*brawn-.292*maxf(-fat,.0)
		if not acting.calm: tilt += .039*_pant*sin(_t*8.6-.42)
	if _flex>.0:
		yaw = lerpf(yaw,lerpf(-.79,.67,smoothstep(1.21,1.79,acting._idle_time)),_flex)
		tilt = lerpf(tilt,-.36+.44*smoothstep(1.22,1.68,acting._idle_time),_flex)
	if pose == "eat" and acting.act!="drink":
		tilt += sin(_t * 7.0) * 0.06
	if pose == "toss" and not acting.calm and not acting.act in ["bring_wood","bring_stone","heave"]:
		tilt += maxf(sin(_t * 4.0), 0.0) * 1.1
	if pose == "nuzzle" and not acting.calm:
		yaw += sin(_t * 3.0) * 0.25
	yaw = lerpf(yaw,0.,acting.compressed)+acting.yaw+.94*curl*resting_side
	tilt = clampf(lerpf(tilt,.0,acting.compressed)+acting.tilt-.18*curl,-1.23,.99)
	# Ohren und Mähne folgen dem Kopf mit einem eigenen Federweg.
	var shake := Vector2(yaw,tilt)-_head
	if acting.calm:
		_follow = Vector2.ZERO
		_lag = Vector2.ZERO
	else:
		_follow += (shake*32.-_lag*93.-_follow*9.5)*delta
		_lag = (_lag+_follow*delta).limit_length(.37)
	_head = _head.lerp(Vector2(yaw, tilt), 1.0 - exp(-delta * (7.+13.*acting.wince)))
	var nod := sin(_phase * TAU * 2.0 + 0.6) * 0.04 * smoothstep(0.2, 2.0, _rel())
	nod += acting.nod*.34
	body.turn("neck", Quaternion.from_euler(Vector3(_head.y * 0.55 + nod, _head.x * 0.42, 0)))
	body.turn("head", Quaternion.from_euler(Vector3(_head.y * 0.45 - nod + acting.nod, _head.x * 0.5, acting.twist + sin(_t * 0.7) * 0.03 + (0.22 * sin(_t * 1.4) if pose == "look" else 0.0))))
	if acting.press>.0:
		var sk := body.skeleton
		var ducks := .91 if _model()=="kreatur" else .38
		body.turn("neck",sk.get_bone_pose_rotation(body.bone.neck)*Quaternion(Vector3.RIGHT,-ducks*acting.press))
		body.turn("head",sk.get_bone_pose_rotation(body.bone.head)*Quaternion(Vector3.RIGHT,ducks*.75*acting.press))
	# Schweif als gedämpfte Feder, bei Freude wedelnd.
	var goal := Vector2(sin(_t * (4.0 + joy * 8.0)) * (0.10 + maxf(joy, 0.0) * 0.55) - turning * 0.4, _p[4] * 0.55 + joy * 0.2 - fear * 0.6)
	goal.x += acting.tail-.94*curl*resting_side
	goal.y -= acting.wince*.51
	_tail_v += ((goal - _tail) * 60.0 - _tail_v * 8.0) * delta
	_tail += _tail_v * delta
	for i in 3:
		body.turn("tail%d" % (i + 1), Quaternion.from_euler(Vector3(-_tail.y * (0.5 + i * 0.15), _tail.x * (0.6 + i * 0.35), 0)))
	var direct := gaze.is_finite()
	if direct: _dart *= exp(-delta*19.)
	_look(delta, yaw - _head.x + (.12*yaw if direct else .0), tilt - _head.y + (.14*tilt if direct else .0))
	var ear: float = acting.ear + _lag.y*1.07 + _p[5] - fear * 0.7 - anger * 0.6
	for s in [["ear_r", 1.0], ["ear_l", -1.0]]:
		var flick := maxf(sin(_t * 0.9 + s[1] * 2.0) - 0.96, 0.0) * 9.0
		if acting.act in ["weary","farewell"]:
			flick=.0
			if s[0]=="ear_l" and not acting.calm: flick=-.522*sin(PI*smoothstep(.29,.64,acting.story))
		body.turn(s[0], Quaternion.from_euler(Vector3(minf(ear, 0.0) * -0.8 - maxf(ear, 0.0) * 0.25, _head.x * 0.2-_lag.x, -s[1] * (minf(ear, 0.0) * -0.5 - maxf(ear,0.)*.29 + flick))))
	var jaw: float = _p[3] * (0.5 + 0.5 * sin(_t * 9.0) if pose == "eat" else 1.0) + (0.06 + 0.05 * sin(_t * 6.0) if _rel() > 3.0 else 0.0)
	if not acting.calm: jaw += _pant*(.215+.108*sin(_t*8.6))
	jaw = lerpf(clampf(jaw+acting.jaw,.0,1.01),.026,acting.quiet)
	body.turn("jaw", Quaternion(Vector3.RIGHT, -jaw * 0.62))
	var bite := body.skeleton.get_bone_global_pose(body.bone.head)*Vector3(0,-.12-.094*float(acting.radius>.0),-.95)
	if acting.arm>.001:
		# Bei Bäumen zählt der Stammfuß, bei Fels der etwas höhere Mittelpunkt.
		var chest := body.skeleton.get_bone_global_pose(body.bone.chest).origin
		var hand := Vector3(chest.x+.56+acting.side,chest.y-.61,chest.z-.29)
		hand.y = maxf(hand.y,acting.side*.78+.12)
		bite = bite.lerp(hand,acting.arm)
	carry = global_transform * bite


## Augen eilen dem Kopf voraus und springen zwischendurch in kleinen Schritten.
func _look(delta: float, yaw: float, tilt: float) -> void:
	_dart_in -= delta
	if _dart_in <= 0.0:
		_dart_in = _expression.randf_range(0.5, 2.6)
		_dart = Vector2(_expression.randf_range(-0.16, 0.16), _expression.randf_range(-0.07, 0.07)) * (1.0 + fear)
	_gaze = _gaze.lerp(Vector2(clampf(yaw * 0.9 + _dart.x, -0.34, 0.34), clampf(tilt * 0.6 + _dart.y, -0.20, 0.16)), 1.0 - exp(-delta * 16.0))
	for e in ["eye_l", "eye_r"]:
		body.turn(e, Quaternion.from_euler(Vector3(_gaze.y, _gaze.x, 0)))


## Zwei-Gelenk-Lösung vom Schulter- oder Hüftgelenk zum Fuß.
func _leg(i: int) -> void:
	var n: String = LEGS[i]
	var sk := body.skeleton
	var r: Array = _rest[n]
	var up: Transform3D = sk.get_bone_global_pose(sk.get_bone_parent(body.bone[n + "1"]))
	var s: Vector3 = up * (r[0] - sk.get_bone_global_rest(sk.get_bone_parent(body.bone[n + "1"])).origin)
	if i%2==1 and acting.press>.0: s = sk.get_bone_global_pose(body.bone[n+"1"]).origin
	var foot: Vector3 = global_transform.affine_inverse() * _feet[i][0]
	if acting.jump>.0:
		foot += Vector3(0.,.78,.53 if i%2==0 else -.24)*acting.jump
	if i%2==1:
		foot += acting.paw[i/2]
		if i==3: foot += Vector3(.535,1.14,-.348)*_flex
	if i==3 and acting.act=="limp":
		foot=foot.lerp(Vector3(r[2].x,.35+.048*cos(TAU*_phase),r[2].z+.31),.89)
	if pose == "lie" or acting.act in ["weary","farewell"]:
		foot = foot.lerp(Vector3(r[2].x * 1.35, foot.y, r[2].z + (-0.55 if i % 2 else -0.35)), _p[0] * 0.95)
	if curl > 0.0:
		foot = foot.lerp(Vector3(s.x * .91,foot.y,s.z + (.09 if i%2 else -.38)),curl)
	var t: Vector3 = foot + Vector3(0, r[2].y, 0.08)
	if acting.nursing and acting._target.is_finite() and i%2==1:
		var u: float=acting.story
		var feed:=smoothstep(.08,.38,u)*(1.-smoothstep(.47,.68,u))
		var wipe:=smoothstep(.61,.73,u)*(1.-smoothstep(.79,.94,u))
		var mouth:=to_local(acting._target)
		var aim:=mouth+Vector3(.033,-.18,.04) if i==3 else mouth+Vector3(lerpf(-.22,.19,smoothstep(.67,.89,u)),.01,.02)
		t=t.lerp(aim,feed if i==3 else wipe)
	if i%2==1 and acting.press>.0:
		var skull := sk.get_bone_global_pose(body.bone.head).origin
		var aim := Vector3((1. if i==3 else -1.)*.53,skull.y+1.24,lerpf(skull.z,s.z,.63))
		t = t.lerp(aim,acting.press)
	if i==1 and acting.scratch>.0:
		var ear := sk.get_bone_global_pose(body.bone.ear_l).origin
		t = t.lerp(ear+Vector3(-.25,-.145,.125),acting.scratch)
	var a: float = r[0].distance_to(r[1])*_leg_length
	var b: float = r[1].distance_to(r[2])*_leg_length
	var d := clampf(s.distance_to(t), absf(a - b) + 0.05, a + b - 0.01)
	var dir := (t - s).normalized()
	var line: Vector3 = (r[2] - r[0]).normalized()
	var pole: Vector3 = ((r[1] - r[0]) - line * (r[1] - r[0]).dot(line)).normalized()
	var pole_now := Quaternion(line, dir) * pole
	var c := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var knee := s + dir * a * c + pole_now * a * sqrt(1.0 - c * c)
	var wrist := s + dir * d
	var q1 := _frame(knee - s, pole_now) * _frame(r[1] - r[0], pole).inverse()
	var q2 := _frame(wrist - knee, pole_now) * _frame(r[2] - r[1], pole).inverse()
	var parent := up.basis.get_rotation_quaternion()
	body.turn(n + "1", parent.inverse() * q1)
	body.turn(n + "2", q1.inverse() * q2)
	var lift := clampf((_feet[i][0].y - ground.call(_feet[i][0].x, _feet[i][0].z)) / maxf(size, 0.1), 0.0, 1.0)
	var wrist_tilt := -clampf(lift*1.3+(acting.paw[i/2].y*.66 if i%2==1 else 0.),0.,1.3)
	if i%2==1: wrist_tilt = lerpf(wrist_tilt,2.38,acting.press)
	body.turn(n + "3",q2.inverse()*Quaternion(Vector3.RIGHT,wrist_tilt))


static func _frame(along: Vector3, side: Vector3) -> Quaternion:
	var y := along.normalized()
	var x := side.cross(y).normalized()
	return Basis(x, y, x.cross(y)).get_rotation_quaternion()


func _face(delta: float) -> void:
	_blink -= delta
	if _blink < -0.14:
		_blink = _expression.randf_range(1.6, 5.5)
	var lid := maxf(_p[6], 1.0 - absf(_blink + 0.07) / 0.07 if _blink < 0.0 else 0.0)
	var v := body
	lid = maxf(lid,acting.lid)-.18*acting.surprise+.167*maxf(.0,-fat)
	if _flex>.0: _gaze.x = lerpf(_gaze.x,.26,_flex)
	lid+=.135*grey-.062*_cub+.41*curl
	v.shape(0, clampf(lid - fear * 0.2, -0.2, 1.0))
	v.shape(1, clampf(maxf(acting.grin+.65*_flex,joy*1.2)*(1.-acting.wince)*(1.-.33*acting.quiet), 0.0, 1.1))
	v.shape(2, clampf(acting.wince-joy * 0.8 + fear * 0.7, 0.0, 1.1))
	v.shape(3, clampf(maxf(acting.fierce+anger * 1.3, 0.8 if pose in ["roar", "swipe"] else 0.0)*(1.-acting.quiet), 0.0, 1.1))
	if _cub>0. or _eyes_large:
		var ratio:=_cub*(1.-smoothstep(.26,.86,lid))
		for eye in ["eye_l","eye_r"]:
			v.skeleton.set_bone_pose_scale(v.bone[eye],Vector3.ONE*(1.+ratio*.194))
		_eyes_large=_cub>.0
	v.paint("pupil", clampf(.36+.127*_cub+.24*acting.surprise+.08*acting.grin + fear * 0.3 + joy * 0.1, 0.2, 0.75))

	v.paint("pelage",Vector4(_lag.x,_lag.y,acting.dust,1.+_cub))
	v.paint("state",Vector4(acting.grin+acting.glow.w,acting.wet,acting.ash,acting.ice))
	v.paint("spell",acting.glow)
	v.paint("breeze",Vector2(acting.compressed-acting.hackles,.0 if acting.calm else smoothstep(.2,2.,air/maxf(.1,size))))
	if grey > .045 and _lod >= 2:
		if _elder == null:
			_elder = preload("res://modules/fx/elder.gd").new()
			v.add_child(_elder)
			_elder.fit(_model()=="ringel")
		_elder.visible = true
		_elder.follow(v,grey,_lag.y)
	elif _elder != null:
		_elder.visible = false
	var head := v.skeleton.get_bone_global_pose(v.bone.head).basis
	var tongue := v.skeleton.get_bone_global_pose(v.bone.jaw).basis
	v.paint("crown",Vector4(head.y.x,head.y.y,head.y.z,1.))
	v.paint("tongue_dir",tongue*Vector3(.045*sin(_t*3.),.078,-.423)*acting.tongue)
