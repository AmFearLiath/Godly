class_name OmgSeals
extends Node3D
## Je Wirkort höchstens ein bodennahes Siegel und ein gemeinsamer
## Schwarm. Sechs wiederverwendete Plätze, im Leerlauf kein Prozess.
const LIMIT := 6
# Reihenfolge entspricht den Bewegungen im Schwarm. Eigene Erweiterungen dürfen
# weitere Bausteine anmelden, ohne die Zuordnung zu verschieben.
const BLOCKS := ["heal","bless","rain","douse","plant","stock","mend","cheer","belief","calm","warm","grove","strike","ignite","blast","storm"]
const ART := ["heal","star","rain","douse","leaf","food","build","mood","faith","moon","sun","forest","lightning","brazier","blast","storm"]
const INK := ["acff86","ffdd74","8cdfff","7fe2ff","a7ed69","ffcf62","ffb867","ff9bbd","fff1b3","b2b4ff","ffb05b","57e79e","90caff","ff833c","ff6844","baa3ff"]
# Lichtfäden, Segensregen, Nebel, Blätter, Funken, Lichtsäule, Girlande, Sturm.
const ACCENTS := {"heal":1,"food":2,"forest":4,"fireball":5}
const PAIRS := {
	"storm":[8,"a6cfff"],"firestorm":[2,"ff5917"],"steam":[3,"d9faff"],
	"jungle":[4,"50c735"],"harvest":[2,"ffce40"],"banquet":[7,"ff9947"],"grove":[1,"78ffbe"]
}
var _pool: Array[MeshInstance3D] = []
var _time: Array[float] = []
var _speed: Array[float] = []
var _rays: Array[MultiMeshInstance3D] = []
var _next := 0
var _healing: Tween
var _mesh := PlaneMesh.new()
var _swarm := MultiMesh.new()


func _ready() -> void:
	_mesh.size = Vector2.ONE*2.
	_mesh.subdivide_depth = 48
	_mesh.subdivide_width = 48
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/seal.gdshader")
	_mesh.material = mat
	var q := QuadMesh.new()
	var second := ShaderMaterial.new()
	second.shader = preload("res://shaders/omens.gdshader")
	var ink := PackedVector3Array()
	for hex in INK:
		var color := Color(hex).srgb_to_linear()
		ink.append(Vector3(color.r,color.g,color.b))
	second.set_shader_parameter("ink",ink)
	q.material = second
	_swarm.transform_format = MultiMesh.TRANSFORM_3D
	_swarm.mesh = q
	_swarm.instance_count = 84
	for i in _swarm.instance_count:
		_swarm.set_instance_transform(i,Transform3D.IDENTITY)
	# Auch überlagerte Siegel einer Wunderkette belegen fertige Plätze.
	for i in LIMIT: _slot()
	var magic := Omg.mod("miracles")
	if magic: magic.child_entered_tree.connect(_window)
	set_process(false)


func _slot() -> void:
	var m := MeshInstance3D.new()
	m.mesh = _mesh
	var rays := MultiMeshInstance3D.new()
	rays.multimesh = _swarm
	for node in [m,rays]:
		node.hide()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(node)
	_pool.append(m)
	_rays.append(rays)
	_time.append(0.)
	_speed.append(0.)


## Schon beim Laden die Zeichen der Werkstatt zeichnen.
## Alle sechs Siegel teilen sich diese Alpha-Masken. Das Hilfsfenster ruht danach.
var _signs: SubViewport


func prepare_signs() -> void:
	if _signs!=null: return
	_signs = SubViewport.new()
	_signs.size = Vector2i(512,1024)
	_signs.disable_3d = true
	_signs.transparent_bg = true
	_signs.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_signs)
	var all := OmgBlocks.SIGNS+ART
	for i in all.size():
		var glyph := OmgGlyph.make(all[i],116.,Color.WHITE if i<16 else Color(INK[i-16]))
		glyph.size = Vector2.ONE*116.
		glyph.position = Vector2(6+(i%4)*128,6+(i/4)*128)
		_signs.add_child(glyph)
	_mesh.material.set_shader_parameter("signs",_signs.get_texture())
	_swarm.mesh.material.set_shader_parameter("signs",_signs.get_texture())


func _window(node: Node) -> void:
	if node is CanvasLayer: _decorate.call_deferred(node)


func _decorate(node: Node) -> void:
	if not is_instance_valid(node): return
	if node is OmgForge:
		prepare_signs()
		var form := node as OmgForge
		form._list.child_entered_tree.connect(_row.bind(form))
		for row in form._list.get_children(): _row(row,form)
		var popup := form._more.get_popup()
		popup.add_theme_constant_override("icon_max_width",24)
		popup.about_to_popup.connect(_icons.bind(form,popup))
		return
	for child in node.get_children(): _decorate(child)


func _icons(form: OmgForge, popup: PopupMenu) -> void:
	var keys: Array = form._m.blocks.specs.keys()
	for i in keys.size():
		var at := BLOCKS.find(keys[i])
		if at<0: continue
		var cell := AtlasTexture.new()
		cell.atlas = _signs.get_texture()
		cell.region = Rect2((at%4)*128,512+(at/4)*128,128,128)
		popup.set_item_icon(i+1,cell)
		popup.set_item_icon_modulate(i+1,Color(.78,.68,.58))


func _row(row: Node, form: OmgForge) -> void:
	if not row is HBoxContainer or row.get_index()>=form.def.effects.size(): return
	var at := BLOCKS.find(form.def.effects[row.get_index()]["do"])
	if at<0: return
	var icon := OmgGlyph.make(ART[at],24.,Color(INK[at]).darkened(.39))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	row.move_child(icon,0)



func illuminate(e: Dictionary) -> void:
	var spell: Dictionary = Omg.mod("miracles").info.get(e.kind,{})
	if not spell.is_empty():
		var icon := OmgBlocks.SIGNS.find(spell.get("sign","")) if spell.get("own",false) else -1
		var parts := Vector4(-1.,-1.,-1.,-1.)
		var effects: Array = spell.get("effects",[])
		var stages := mini(4,effects.size()) if spell.get("own",false) else 0
		var notes: Tween
		for i in mini(4,effects.size()):
			var id := BLOCKS.find(effects[i]["do"])
			parts[i] = id
			if stages>0 and id>=0:
				if not notes: notes = create_tween().set_parallel(true)
				notes.tween_callback(Omg.mod("fx").play.bind("sigil_"+BLOCKS[id],e.pos,1.,-1.-stages)).set_delay(.18*i)
			if id==0:
				OmgCrowd.recover(e.pos,spell.radius)
				if _healing: _healing.kill()
				_healing = create_tween()
				_healing.tween_method(_green.bind(e.pos,spell.radius),.0,1.,5.4)
		if icon<0 and parts.x>=0.: icon = 16+int(parts.x)
		var mood: int = ACCENTS.get(Omg.mod("miracles").element(e.kind),0)
		var dye := Color(str(spell.tint))
		var shadow := smoothstep(.3,.88,Omg.look.weights.z)
		if parts.x==0.: dye = dye.lerp(Color("ff5975"),shadow)
		if parts.x==2.: dye = dye.lerp(Color("a9ff21"),shadow)
		mark(e.pos,spell.radius,dye,mood,.46 if e.kind in ["heal","rain"] else .62,icon,parts,stages)


## Ein Impuls über die beiden vorhandenen Materialien, unabhängig vom Spielstand.
func _green(t: float, at: Vector3, radius: float) -> void:
	var land := Omg.mod("terrain")
	if not land or not land._mat or not land._grass: return
	var life := Vector4(at.x,at.z,radius if t<1. else .0,t)
	land._mat.set_shader_parameter("renew",life)
	for m: ShaderMaterial in land._grass._mats:
		if m.shader==preload("res://shaders/grass.gdshader"): m.set_shader_parameter("renew",life)


func _exit_tree() -> void:
	_green(1.,Vector3.ZERO,.0)


func combo(e: Dictionary) -> void:
	if PAIRS.has(e.kind):
		var entry: Array = PAIRS[e.kind]
		mark(e.pos,e.radius,Color(entry[1]),entry[0],.36)


func mark(at: Vector3, radius: float, color: Color, motif: int, rate := .62, icon := -1, parts := Vector4(-1.,-1.,-1.,-1.), stages := 0) -> void:
	var calm: bool = Omg.config.get_value("access/reduced_motion")
	var tint := color.srgb_to_linear()
	var seal := _pool[_next]
	seal.position = at
	seal.rotation.y = 0.
	if icon>=0:
		prepare_signs()
		var camera := get_viewport().get_camera_3d()
		if camera!=null:
			seal.rotation.y = camera.global_rotation.y
	seal.set_instance_shader_parameter("symbol",icon)
	seal.scale = Vector3(radius,1.,radius)
	seal.extra_cull_margin = radius*2.
	seal.set_instance_shader_parameter("tint",tint)
	seal.set_instance_shader_parameter("still",float(calm))
	seal.set_instance_shader_parameter("age",0.)
	seal.visible = true
	var rays := _rays[_next]
	rays.visible = (motif>0 or parts.x>=0.) and not calm
	if rays.visible:
		rays.position = at
		rays.extra_cull_margin = radius+32.
		rays.set_instance_shader_parameter("dye",tint)
		rays.set_instance_shader_parameter("reach",radius)
		rays.set_instance_shader_parameter("motif",motif)
		rays.set_instance_shader_parameter("parts",parts)
		rays.set_instance_shader_parameter("stages",stages)
		rays.set_instance_shader_parameter("age",0.)
	_speed[_next] = rate
	_time[_next] = 0.
	_next = (_next+1)%LIMIT
	set_process(true)


func _process(delta: float) -> void:
	var active := false
	for i in _pool.size():
		var seal := _pool[i]
		if seal.visible:
			_time[i] += delta*_speed[i]
			seal.visible = _time[i]<1.
			seal.set_instance_shader_parameter("age",_time[i])
			if _rays[i].visible:
				_rays[i].visible = seal.visible
				_rays[i].set_instance_shader_parameter("age",_time[i])
			active = active or seal.visible
	set_process(active)
