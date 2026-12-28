extends Node3D
## Kleine Requisiten am Maul. Nur das sichtbare Netz der Last folgt den Pfoten.
## Die Physik hält ihren bisherigen Anker und bestimmt weiter den Abwurf.
const Cut = preload("res://modules/fx/chisel.gd")
var _roots: Node3D
var _root_rest := Transform3D.IDENTITY
var _load: MeshInstance3D
var _rest := Transform3D.IDENTITY
var _twig: Node3D
var _bark: Node3D
var _leaves := []
var _bell: Node3D
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _flung := false
var _mat := ShaderMaterial.new()
var _puff := .0


func _ready() -> void:
	_mat.shader = preload("res://shaders/regent.gdshader")


func _notification(what: int) -> void:
	if what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()


func _exit_tree() -> void:
	_release()


func _release() -> void:
	if is_instance_valid(_load): _load.transform = _rest
	if is_instance_valid(_roots): _roots.transform = _root_rest
	_roots = null
	_load = null


func move_props(actor: Node3D,dt: float) -> void:
	var a: Object = actor.acting
	if is_instance_valid(_load) and _load.get_parent()!=a.weight: _release()
	if is_instance_valid(a.weight):
		_press(actor,dt)
	var body: OmgBody = actor.body
	var nibble: bool = a.act=="eat_tree"
	if _twig: _twig.visible = nibble
	if _bark: _bark.visible = nibble
	if _bell: _bell.visible = a.bell>.0
	if not nibble and a.bell<=.0:
		_flung = false
		return
	var head := body.skeleton.get_bone_global_pose(body.bone.head)
	var lip := head*Vector3(0,-.17,-.573 if actor._model()=="ringel" else -.947)
	if nibble: _strip(lip,a._action,a.calm)
	if a.bell>.0: _spit(lip,actor,a.bell,a.calm)


func _press(actor: Node3D, dt: float) -> void:
	var a: Object = actor.acting
	if not is_instance_valid(_load):
		for child in a.weight.get_children():
			if child is MeshInstance3D:
				_load = child
				_rest = child.transform
			elif child is Node3D and not child is CollisionShape3D:
				_roots = child
				_root_rest = child.transform
	if not is_instance_valid(_load): return
	if a.press<=.0:
		_load.transform = _rest
		if is_instance_valid(_roots): _roots.transform = _root_rest
		return
	var s: Skeleton3D = actor.body.skeleton
	var left := s.get_bone_global_pose(actor.body.bone.leg_l3).origin
	var right := s.get_bone_global_pose(actor.body.bone.leg_r3).origin
	var origin := (left+right)*.5
	var scale_ := _rest.basis.get_scale()
	var pos := global_transform*(origin+Vector3.UP*.14)
	var orient := global_basis.orthonormalized()
	if a.trunk:
		orient *= Basis(Vector3.BACK,PI*.5)
		pos -= orient*_load.get_aabb().get_center()*scale_.x*.45
	else:
		pos += Vector3.UP*actor.size*minf(.41,a.radius*.21)
	# Beim Absetzen früh zum Griffpunkt zurückblenden.
	var goal: Transform3D = a.weight.global_transform.affine_inverse()*Transform3D(orient.scaled_local(scale_),pos)
	_load.transform = _rest.interpolate_with(goal,a.press)
	if is_instance_valid(_roots): _roots.transform = _load.transform*_rest.affine_inverse()*_root_rest
	_puff -= dt
	if _puff<.0 and a.press>.73:
		_puff = 1.68
		var fx := Omg.mod("fx")
		if fx and not a.calm: fx.play("growl",actor.global_position,.74,-9.)


func _strip(lip: Vector3,t: float,calm: bool) -> void:
	if not _twig:
		var m := Cut.new()
		m.curve([Vector3(-.2,.0,0),Vector3(.34,.05,-.03),Vector3(.79,.07,.07),Vector3(1.33,.16,.0)],[.083,.095,.082,.038],Color("814329"),8)
		m.curve([Vector3(.78,.069,.07),Vector3(.88,.279,.0),Vector3(1.08,.46,.0)],[.06,.044,.013],Color("ad743e"),7)
		_twig = m.mount(self,_mat)
		for j in 6:
			m.bead(Vector3.ZERO,Vector3(.107,.21,.062),Color("add948") if j%2 else Color("4a9236"),.93*(1-2*(j%2)),8)
			_leaves.append(m.mount(_twig,_mat))
		m.curve([Vector3.ZERO,Vector3(.32,-.05,.0),Vector3(.56,-.34,.0),Vector3(.49,-.54,-.039),Vector3(.334,-.46,-.064)],[.106,.094,.084,.063,.029],Color("d89b52"),7,.34)
		_bark = m.mount(self,_mat)
	var peel := smoothstep(.34,1.3,t)
	var pick := smoothstep(2.31,3.04,t)
	_twig.position = lip
	_twig.rotation.z = .65-.83*peel+.49*pick+(.0 if calm else sin(13.*t)*pick*.11)
	_twig.scale = Vector3.ONE*(.97-.39*pick)
	_bark.position = lip+Vector3(-.23,-.33,0)*peel
	_bark.visible = t<1.56
	_bark.scale = Vector3.ONE*maxf(.001,peel*(1.-smoothstep(1.23,1.56,t)))
	for j in 6:
		var fall := smoothstep(1.11+j*.125,1.94+j*.125,t)
		var sprig: Node3D = _leaves[j]
		sprig.position = Vector3(.44+j*.145,.29-.27*(j%2),-.031)+Vector3(.22*cos(j),-.88,.47*sin(j))*fall
		sprig.rotation.x = fall*(.56 if calm else 4.12)
		sprig.scale = Vector3.ONE*maxf(.001,1.-fall)


func _spit(lip: Vector3,actor: Node3D,remaining: float,calm: bool) -> void:
	if not _bell:
		var m := Cut.new()
		m.curve([Vector3(0,-.15,0),Vector3(0,-.087,0),Vector3(0,.122,0),Vector3(0,.17,0)],[.219,.172,.143,.0],Cut.GOLD,14)
		m.hoop(Vector3.UP*.166,Vector2(.065,.078),.019,Cut.COPPER)
		m.hoop(Vector3.DOWN*.141,Vector2(.216,.216),.024,Cut.PALE,PI*.5)
		m.bead(Vector3.DOWN*.177,Vector3.ONE*.083,Cut.COPPER)
		_bell = m.mount(self,_mat)
		_bell.top_level = true
	if not _flung:
		_flung = true
		_from = to_global(lip)
		_to = _from-global_basis.z*1.48+global_basis.x*.83
		_to.y = actor.ground.call(_to.x,_to.z)+.152*actor.size
	var t := minf(1.,(3.05-remaining)/.867)
	_bell.global_position = _from.lerp(_to,t)+Vector3.UP*t*(1.-t)*actor.size*(.0 if calm else 3.2)
	_bell.rotation.z = t*(1.12 if calm else 7.59)
	_bell.scale = Vector3.ONE*actor.size*maxf(.001,smoothstep(.0,.54,remaining))
