extends RefCounted
## Lokale Oberflächen des Hausbaus. Werkzeuge und Vorräte behalten ihr eigenes Material.
enum Surface { OAK, BEAM, LIME, TILE, STONE, GLASS, SIGN, WATER }
static var _palette := {}


static func finish(kind: int) -> ShaderMaterial:
	if _palette.has(kind):
		return _palette[kind]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/village.gdshader")
	m.set_shader_parameter("layer",kind)
	m.set_shader_parameter("oak",preload("res://assets/tex/old_oak.png"))
	m.set_shader_parameter("lime",preload("res://assets/tex/limewash.png"))
	m.set_shader_parameter("stone",OmgMaterials.tex("stone_a"))
	m.set_shader_parameter("relief",OmgMaterials.tex(["wood_n","wood_n","plaster_n","stone_n","rock_n","crystal_n","wood_n","crystal_n"][kind]))
	_palette[kind] = m
	return m


## Die aus den GLB-Dateien importierten Teile werden nur optisch eingekleidet.
## Kollision und Abmessungen liest die Simulation weiterhin vom Original.
static func dress(type: String, mesh: Mesh) -> Mesh:
	if mesh==null:
		return null
	if type=="decor_signpost":
		mesh.surface_set_material(0,finish(Surface.SIGN))
		return mesh
	if not type in ["decor_stall","decor_well"] and not type.get_slice("_",0) in ["wood","timber","stone","marble"]:
		return mesh
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i)
		match mat.resource_name:
			"wood": mesh.surface_set_material(i,finish(Surface.OAK))
			"plaster": mesh.surface_set_material(i,finish(Surface.LIME))
			"slate": mesh.surface_set_material(i,finish(Surface.TILE))
			"stone": mesh.surface_set_material(i,finish(Surface.STONE))
			"glass": mesh.surface_set_material(i,finish(Surface.WATER))
			"pane": mesh.surface_set_material(i,finish(Surface.GLASS))
	return mesh
