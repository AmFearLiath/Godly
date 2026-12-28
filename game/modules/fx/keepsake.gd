extends Node3D
## Kleines Bühnenrequisit für Schatz, Erdloch, Deckung und Spritzer.
## Der dargestellte Fund ist rein optisch und erhält keinen Platz im Inventar.
const Cut = preload("res://modules/fx/chisel.gd")
var token: Node3D
var bun: Node3D
var heap: Node3D
var bush: Node3D
var water: Array[Node3D]=[]
var lip_last:=Vector3.ZERO
var last:=""
var bubble: Control
var icon: OmgGlyph
var twist:=.0


func _ready() -> void:
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=.69
	var gem:=Cut.new()
	gem.jewel(Vector3.ZERO,.32)
	gem.hoop(Vector3.ZERO,Vector2(.23,.36),.033,Color("eda942"))
	token=gem.mount(self,m)
	var loaf:=Cut.new()
	loaf.bead(Vector3.ZERO,Vector3(.34,.225,.257),Color("c97826"),0.,12)
	for j in 3:
		loaf.bead(Vector3(.148*(j-1),.192-.033*absf(j-1),.0),Vector3(.038,.037,.181),Color("f6c577"),.16,8)
	bun=loaf.mount(self,m)
	var dirt:=Cut.new()
	var plant:=Cut.new()
	for i in 7:
		var s:=Vector3(cos(i*TAU/7.),.0,sin(i*TAU/7.))
		dirt.bead(s*.36,Vector3(.32,.23,.26),Color("804a33").lightened(.1*(i%2)),0.,7)
		plant.bead(s*.16+Vector3.UP*(.16+.066*(i%3)),Vector3(.22,.31,.23),Color("53843b").lightened(.12*(i%3)),0.,7)
		if i<4: plant.bead(s*.34+Vector3.UP*.43,Vector3.ONE*.064,Color("fb6749"),.0,6)
	for i in 37:
		var theta:=i*2.39996
		var dir:=Vector3(cos(theta),0,sin(theta))
		var stem:=dir*(.12+.05*(i%3))+Vector3.UP*(.217+.066*(i%5))
		plant.leaf(stem,dir*.283+Vector3.UP*(.03+.096*(i%3)),dir.cross(Vector3.UP)*.096,Color("79ab39").darkened((i%5)*.084))
		if i%4==0:
			plant.bead(stem+dir*.175+Vector3.UP*.105,Vector3.ONE*.065,Color("ffc057") if i%3==0 else Color("be2c30"),.0,7)
	heap=dirt.mount(self,m)
	bush=plant.mount(self,m)
	var drop:=Cut.new()
	drop.bead(Vector3.ZERO,Vector3(.056,.116,.056),Color("56d5fc"),.0,7)
	var first:=drop.mount(self,m)
	water.append(first)
	for j in 9:
		var extra:=first.duplicate() as Node3D
		add_child(extra)
		water.append(extra)
	bubble=Bubble.new()
	bubble.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bubble.size=Vector2(68,59)
	add_child(bubble)
	icon=OmgGlyph.make("",36.,Color("4b2b30"))
	bubble.add_child(icon)
	icon.size=Vector2(36,36)
	icon.position=Vector2(16,8)


func animate(actor: Node3D,dt: float) -> void:
	var a: Object=actor.acting
	var u: float=a.story
	var key: String=a.act
	var head: Transform3D=actor.body.skeleton.get_bone_global_pose(actor.body.bone.head)
	var lip:=head*Vector3(0,-.17,-.573 if actor._model()=="ringel" else -.947)
	var fx:=Omg.mod("fx")
	if key!=last:
		if fx:
			if key in ["sulk","refuse","fuss","greet_friend","treasure"]:
				var species: String="ape" if actor._model()=="ringel" else "wolf"
				fx.play("myth_"+species+("joy" if key in ["treasure","greet_friend"] else "pout"),actor.global_position,.94,-4.)
			elif key=="bathe": fx.play("myth_bath",actor.global_position,1.,-5.)
		last=key
		lip_last=lip
	var cam:=get_viewport().get_camera_3d()
	var target:=.0
	if key=="sulk" and cam:
		var eye:=actor.to_local(cam.global_position)
		target=atan2(eye.x,eye.z)*smoothstep(.0,.32,u)
		if a.calm: target=clampf(target,-.42,.42)
	twist=lerp_angle(twist,target,1.-exp(-dt*7.))
	actor.body.rotation.y=twist
	token.visible=not a.has_treasure and key in ["treasure","admire","hide"]
	heap.visible=key=="hide"
	bush.visible=key=="startle"
	var place:=Vector3(.0,.22,-2.14 if actor._model()=="ringel" else -2.52)
	if token.visible:
		var nudge:=sin(PI*smoothstep(.33,.56,u))
		if u<.32: lip_last=lip
		token.position=place+Vector3(-.2,.0,-.26)*nudge if key=="admire" else lip_last.lerp(place,smoothstep(.32,.49,u))
		token.rotation.y=1.21*smoothstep(.44,.67,u)
		if heap.visible:
			heap.position=place-Vector3.UP*.19
			heap.scale.y=.25+1.47*smoothstep(.53,.79,u)
			token.position.y-=.53*smoothstep(.56,.71,u)
			token.visible=u<.72
	bun.visible=heap.visible and token.visible
	if bun.visible:
		bun.transform=token.transform
		token.hide()
	if a.nursing and u<.56:
		var hand: Transform3D=actor.body.skeleton.get_bone_global_pose(actor.body.bone.leg_r3)
		var scale_: float=smoothstep(.01,.12,u)*(1.-smoothstep(.37,.56,u))
		bun.visible=scale_>.001
		bun.position=hand.origin+Vector3(.0,.172,-.055)
		bun.rotation=Vector3(.21,-.37,.1)
		bun.scale=Vector3.ONE*maxf(.001,scale_*.56)
	bush.position=Vector3(.0,.0,-2.43)
	for j in water.size():
		var drop: Node3D=water[j]
		drop.visible=key=="bathe" and not a.calm
		if drop.visible:
			var t:=fposmod(u*4.+j*.248,1.)
			drop.position=Vector3((-1. if j%2==0 else 1.)*(.44+t*.97),.45+sin(t*PI)*(1.+.26*(j%3)),-1.7+.25*(j%4))
			drop.rotation.z=(-1. if j%2==0 else 1.)*(t-.5)
			drop.scale=Vector3.ONE*maxf(.01,sin(PI*t))
	bubble.visible=false
	if a.icon_left<=0. or not cam or not actor.is_visible_in_tree() or not Omg.mod("hud").shown: return
	var at: Vector3=actor.body.to_global(head.origin+Vector3.UP*1.04)
	if cam.is_position_behind(at) or cam.global_position.distance_to(at)>60.: return
	var hud:=get_viewport().get_visible_rect()
	var pt:=cam.unproject_position(at)
	if not hud.grow(-44.).has_point(pt): return
	bubble.position=pt-Vector2(34,58)
	bubble.visible=true
	bubble.modulate.a=smoothstep(.0,.24,a.icon_left)*(1.-smoothstep(2.,2.26,a.icon_left))
	if icon.kind!="mind_"+a.mood_icon:
		icon.kind="mind_"+a.mood_icon
		icon.queue_redraw()


class Bubble extends Control:
	func _draw() -> void:
		for blob in [Vector3(15,62,3),Vector3(22,53,5),Vector3(21,27,17),Vector3(47,27,17),Vector3(34,22,22)]:
			draw_circle(Vector2(blob.x,blob.y),blob.z,Color("462f37"),true,-1,true)
		for blob in [Vector3(15,62,3),Vector3(22,53,5),Vector3(21,27,17),Vector3(47,27,17),Vector3(34,22,22)]:
			draw_circle(Vector2(blob.x,blob.y),blob.z-1.6,Color("fff1cb"),true,-1,true)
