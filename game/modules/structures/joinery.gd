extends RefCounted
## Lokale Oberflächen des Hausbaus. Werkzeuge und Vorräte behalten ihr eigenes Material.
enum Surface { OAK, BEAM, LIME, TILE, STONE, GLASS, SIGN, WATER, MARBLE, SPRAY }
static var _palette := {}
static var _hearths := {}
static var _sacred := {}


static func _sanctum(id: String) -> ShaderMaterial:
	if not _sacred.has(id):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/sanctum.gdshader")
		var base := OmgMaterials.named(id)
		m.set_shader_parameter("finish_a",base.get_shader_parameter("tex_a"))
		m.set_shader_parameter("finish_n",base.get_shader_parameter("tex_n"))
		m.set_shader_parameter("gilded",id in ["brass","gold"])
		_sacred[id] = m
	return _sacred[id]


static func finish(kind: int) -> ShaderMaterial:
	if _palette.has(kind):
		return _palette[kind]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/village.gdshader")
	m.set_shader_parameter("layer",kind)
	m.set_shader_parameter("oak",preload("res://assets/tex/old_oak.png"))
	m.set_shader_parameter("lime",preload("res://assets/tex/limewash.png"))
	m.set_shader_parameter("stone",OmgMaterials.tex("stone_a"))
	m.set_shader_parameter("relief",OmgMaterials.tex(["wood_n","wood_n","plaster_n","stone_n","rock_n","crystal_n","wood_n","crystal_n","stone_n","crystal_n"][kind]))
	_palette[kind] = m
	return m


## Die aus den GLB-Dateien importierten Teile werden nur optisch eingekleidet.
## Kollision und Abmessungen liest die Simulation weiterhin vom Original.
static func dress(type: String, mesh: Mesh) -> Mesh:
	if mesh==null:
		return null
	if type=="decor_planter":
		# Die Pflanzung liefert trim.gd in einer einzigen Laubfläche.
		var tub := ArrayMesh.new()
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			if mat.resource_name in ["cloth","moss"]: continue
			tub.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.surface_get_arrays(i))
			tub.surface_set_material(tub.get_surface_count()-1,mat)
		mesh = tub
	if type.begins_with("decor_"):
		mesh.set_meta("ornament",type.trim_prefix("decor_"))
	if type in ["decor_campfire","decor_brazier"]:
		for i in mesh.get_surface_count():
			if mesh.surface_get_material(i).resource_name=="glowing":
				if _hearths.has(type):
					mesh.surface_set_material(i,_hearths[type])
					continue
				var fire := ShaderMaterial.new()
				_hearths[type] = fire
				fire.shader = preload("res://shaders/hearth.gdshader")
				fire.set_shader_parameter("base",.79 if type=="decor_brazier" else .09)
				fire.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
				if not Omg.config.changed.is_connected(_calm):
					Omg.config.changed.connect(_calm)
				mesh.surface_set_material(i,fire)
		return mesh
	# Die gemeinsame Steintextur der übrigen Bauten bleibt unverändert.
	if type.begins_with("marble_") or type in ["stone_pillar","stone_arch","decor_monument","decor_oracle","decor_altar","decor_idol","decor_wonder","decor_helix","decor_spellring"]:
		for i in mesh.get_surface_count():
			var id := mesh.surface_get_material(i).resource_name
			if id in ["brass","gold","marble","cut","stone"]:
				mesh.surface_set_material(i,_sanctum(id))
	if type in ["decor_beastfount","decor_fountain"]:
		for i in mesh.get_surface_count():
			match mesh.surface_get_material(i).resource_name:
				"marble": mesh.surface_set_material(i,finish(Surface.MARBLE))
				"cut": mesh.surface_set_material(i,finish(Surface.STONE))
				"glass","crystal": mesh.surface_set_material(i,finish(Surface.SPRAY))
		return mesh
	if type=="decor_signpost":
		mesh.surface_set_material(0,finish(Surface.SIGN))
		return mesh
	# Das Holz der Werkstätten, Ställe, Marktstände und kleinen
	# Gerätschaften bekommt dieselbe Maserung wie der Fachwerkbau.
	if not type.get_slice("_",0) in ["decor","wood","timber","stone","marble"]:
		return mesh
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i)
		match mat.resource_name:
			"wood": mesh.surface_set_material(i,finish(Surface.OAK))
			"plaster": mesh.surface_set_material(i,finish(Surface.LIME))
			"slate": mesh.surface_set_material(i,finish(Surface.TILE))
			"stone","cut": mesh.surface_set_material(i,finish(Surface.STONE))
			"glass":
				if type in ["decor_well","decor_trough","decor_bath","decor_channel"] or not type.begins_with("decor_"):
					mesh.surface_set_material(i,finish(Surface.WATER))
			"pane": mesh.surface_set_material(i,finish(Surface.GLASS))
	return mesh

static func _calm(key: String, on: Variant) -> void:
	if key=="access/reduced_motion":
		for material in _hearths.values():
			material.set_shader_parameter("calm",bool(on))
