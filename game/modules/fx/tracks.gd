extends MultiMeshInstance3D
## Gemeinsamer Ringpuffer. Nur die letzten Tritte in Kameranähe hinterlassen Abdrücke.
const COUNT := 384
enum { HOOF, PAW, SHOE, BRUMM }
static var active: Variant
var _next := 0
var _eye := Vector3.ZERO
var _land: OmgModule
var _shoes := {}
var _stamp := -1
var _pressed := false

func _ready() -> void:
	active = self
	_land = Omg.mod("terrain")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/tracks.gdshader")
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE
	patch.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = patch
	multimesh.instance_count = COUNT
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-3000,-200,-3000),Vector3(6000,1200,6000))
	hide()

func _exit_tree() -> void:
	if active==self: active = null

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var sky := Omg.mod("sky")
	if cam: _ground_contact(cam.global_position)
	if not cam or not sky or sky.snow_cover<.34:
		if visible:
			hide()
			multimesh.visible_instance_count = 0
			_next = 0
			_shoes.clear()
		return
	_eye = cam.global_position
	show()
	if _stamp!=Omg.tick:
		_stamp = Omg.tick
		set_instance_shader_parameter("date",float(_stamp)/Omg.SIM_HZ)
		if _stamp%32==0:
			for k in _shoes.keys():
				if _stamp-_shoes[k][0]>Omg.SIM_HZ: _shoes.erase(k)

func press(at: Vector3, yaw: float, kind: int, width: float) -> void:
	if not visible or _eye.distance_squared_to(at)>4900. or _land.is_wet(at.x,at.z): return
	var axes := Basis(Quaternion(Vector3.UP,_land.normal(at.x,at.z)))*Basis(Vector3.UP,yaw)
	multimesh.set_instance_transform(_next,Transform3D(axes.scaled(Vector3.ONE*width),at+Vector3.UP*.029))
	multimesh.set_instance_custom_data(_next,Color(kind,float(Omg.tick)/Omg.SIM_HZ,0,0))
	_next = (_next+1)%COUNT
	if multimesh.visible_instance_count<COUNT: multimesh.visible_instance_count+=1

func walkers(data: PackedFloat32Array, n: int, who: int) -> void:
	for i in n:
		var j := i*16
		if int(data[j+12]+.001) not in [1,2]: continue
		# Aussehen und Phase sind im Instanzpuffer stabil, der Platz darin wechselt.
		var key := who*256+int(fposmod(data[j+14],1.)*256.)
		var half := int(fposmod(data[j+13],1.)*2.)
		if _shoes.has(key) and _shoes[key][1]==half: continue
		_shoes[key] = [Omg.tick,half]
		var at := Vector3(data[j+3],data[j+7],data[j+11])
		var yaw := atan2(data[j+2],data[j+10])
		at += Vector3.RIGHT.rotated(Vector3.UP,yaw)*(.124 if half else -.124)
		press(at,yaw,SHOE,.29 if who==2 else .41)


## Die vier Abdrücke der nächsten Kreatur. Ohne Änderung an Höhe oder Navigation.
func _ground_contact(eye: Vector3) -> void:
	var life := Omg.mod("life")
	if not life or not _land._mat: return
	var best: OmgPuppet
	var limit := 64.*64.
	for c: OmgCreature in life.list.values():
		if not c.node or not c.node.body or not c.node.is_visible_in_tree() or c.air>.15: continue
		var d := eye.distance_squared_to(c.pos)
		if d<limit:
			limit = d
			best = c.node
	if not best and not _pressed: return
	_pressed = best!=null
	var pads := Projection(Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO)
	if best:
		var s := best.body.skeleton
		var weight := 1.-smoothstep(43.,64.,sqrt(limit))
		for j in 4:
			var paw := best.global_transform*s.get_bone_global_pose(best.body.bone[best.LEGS[j]+"3"]).origin
			var h: float = paw.y-_land.height(paw.x,paw.z)
			var k := weight*(1.-smoothstep(.24,.56,h/maxf(.1,best.size)))
			pads[j] = Vector4(paw.x,paw.z,k,1./maxf(.42,.51*best.size))
	_land._mat.set_shader_parameter("pads",pads)
	if _land._grass:
		var mats: Array = _land._grass._mats
		for i in mini(2,mats.size()): mats[i].set_shader_parameter("pads",pads)
