extends Node3D
## Nutzt die bereits gepflanzten Einzelbäume. Flora behält die Kontrolle über
## Sichtweite, Wachstum, Feuer, Kollision, Fällen und Spielstände.
const Carver := preload("res://modules/fx/memorial.gd")
const Wake := preload("res://modules/fx/farewell.gd")
var _crowns: Dictionary = {}
var _surfaces: Dictionary = {}
var _flash := Vector3.INF
var _tick := -1


func _ready() -> void:
	_restore.call_deferred()


func _restore() -> void:
	if not is_inside_tree() or get_parent().is_queued_for_deletion(): return
	var life := Omg.mod("life")
	for row: Dictionary in life.book.values():
		if row.has("grave"): _replace(row)


func depart(c: OmgCreature, row: Dictionary) -> void:
	_flash = c.pos + Vector3.UP*c.size()
	_tick = Omg.tick
	var scene := Wake.new()
	add_child(scene)
	scene.begin(c)
	var flora := Omg.mod("flora")
	if flora: _after_plant.call_deferred(scene,row,flora.kind.size())


## Die Simulation pflanzt im selben Aufruf nach dem Ereignis.
func _after_plant(scene: Node3D, row: Dictionary, planted: int) -> void:
	if not is_instance_valid(scene) or not is_inside_tree() or get_parent().is_queued_for_deletion(): return
	scene.sapling = _replace(row,planted)
	scene.grow(0.0)


func replaces_flash(pos: Vector3) -> bool:
	if Omg.tick != _tick or not pos.is_equal_approx(_flash): return false
	_tick = -1
	return true


func _replace(row: Dictionary, planted := -1) -> Array:
	var flora := Omg.mod("flora")
	if not flora: return []
	var moral: float = row.get("moral",0.0)
	var mood := -1 if moral <= -0.35 else 1 if moral >= 0.35 else 0
	var species := "dead" if mood < 0 else "blossom"
	for id in flora.around(row.grave,0.04):
		if planted >= 0 and planted != id: continue
		if not flora._single.has(id) or flora.kinds[flora.kind[id]] != species or not is_equal_approx(flora.full[id],1.25):
			continue
		var layers: Array = flora._single[id]
		if not _surfaces.has(mood):
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/memorial.gdshader")
			mat.set_shader_parameter("embers",mood < 0)
			mat.set_shader_parameter("leaves",OmgMaterials.tex("leaves"))
			mat.set_shader_parameter("bark",OmgMaterials.tex("bark_a"))
			_surfaces[mood] = mat
		for lod in layers.size():
			var key := Vector2i(mood,lod)
			if not _crowns.has(key):
				_crowns[key] = Carver.new().carve(mood,lod)
			var m: MeshInstance3D = layers[lod]
			m.mesh = _crowns[key]
			m.material_override = _surfaces[mood]
			m.set_instance_shader_parameter("growth",1.0)
		return layers
	return []
