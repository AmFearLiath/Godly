extends RefCounted
## Lokale Oberflächen des Hausbaus. Werkzeuge und Vorräte behalten ihr eigenes Material.
enum Surface { OAK, BEAM, LIME, TILE, STONE, GLASS, SIGN, WATER, MARBLE, SPRAY }
static var _tiles: ShaderMaterial
static var _palette := {}
static var _hearths := {}
static var _winter := {}
static var _sacred := {}
static var _mist := {}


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


## Nähte von UV und Normalen duplizieren Punkte. Verbundene Dreiecke
## eines Ziegels bekommen dieselbe Ausfallschwelle in UV2. Nur einmal
## beim Einlesen des Dachteils. Geometrie und Kollision bleiben erhalten.
static func _island(parent: PackedInt32Array, i: int) -> int:
	while parent[i]!=i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i

static func _roof(mesh: Mesh) -> Mesh:
	var roof := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var mat := mesh.surface_get_material(i)
		if mat.resource_name=="slate":
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var same := {}
			var parent := PackedInt32Array()
			for j in v.size():
				var p := Vector3i((v[j]*10000.).round())
				if not same.has(p): same[p] = j
				parent.append(same[p])
			for j in range(0,idx.size(),3):
				var root := _island(parent,idx[j])
				parent[_island(parent,idx[j+1])] = root
				parent[_island(parent,idx[j+2])] = root
			var tags := PackedVector2Array()
			for j in v.size():
				tags.append(Vector2(float(hash(_island(parent,j)) & 65535)/65536.,0.))
			a[Mesh.ARRAY_TEX_UV2] = tags
			if _tiles==null:
				_tiles = ShaderMaterial.new()
				_tiles.shader = preload("res://shaders/shingles.gdshader")
				_tiles.set_shader_parameter("stone",OmgMaterials.tex("stone_a"))
				_tiles.set_shader_parameter("relief",OmgMaterials.tex("stone_n"))
				_tiles.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
				if not Omg.config.changed.is_connected(_calm): Omg.config.changed.connect(_calm)
			mat = _tiles
		roof.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		roof.surface_set_material(i,mat)
	return roof


## Unter dem sichtbaren Kranz liegen fünf Lagen im Erdreich. Die abgeschrägten
## Decksteine bleiben. Darunter schließen vier Mauerflächen den Sockel am Hang.
static func _footing(mesh: Mesh) -> Mesh:
	var bounds := mesh.get_aabb()
	var result := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var tris: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mesh.surface_get_material(i))
		var map := {}
		for j in range(0,tris.size(),3):
			if points[tris[j]].y<-.225 or points[tris[j+1]].y<-.225 or points[tris[j+2]].y<-.225: continue
			for k in range(j,j+3):
				var n := tris[k]
				if not map.has(n):
					map[n]=map.size()
					st.set_uv(a[Mesh.ARRAY_TEX_UV][n])
					st.set_normal(a[Mesh.ARRAY_NORMAL][n])
					st.set_color(a[Mesh.ARRAY_COLOR][n])
					st.add_vertex(points[n])
				st.add_index(map[n])
		if i==0:
			var block := BoxMesh.new()
			block.size = Vector3(bounds.size.x,-.20-bounds.position.y,bounds.size.z)
			var box := block.get_mesh_arrays()
			for j in box[Mesh.ARRAY_VERTEX].size():
				var p: Vector3 = box[Mesh.ARRAY_VERTEX][j]+Vector3(bounds.get_center().x,bounds.position.y+block.size.y*.5,bounds.get_center().z)
				st.set_uv(box[Mesh.ARRAY_TEX_UV][j]*2.)
				st.set_normal(box[Mesh.ARRAY_NORMAL][j])
				st.set_color(Color(.69,.66,.63))
				st.add_vertex(p)
			for index in box[Mesh.ARRAY_INDEX]: st.add_index(map.size()+index)
		if i==0 or not map.is_empty():
			st.generate_tangents()
			st.commit(result)
	# Die Bauplanung und Abnahme der Nebelmodelle nutzen exakt dieselben Maße.
	if not result.get_aabb().is_equal_approx(bounds): return mesh
	result.resource_name = mesh.resource_name
	return result


## Die aus den GLB-Dateien importierten Teile werden nur optisch eingekleidet.
## Kollision und Abmessungen liest die Simulation weiterhin vom Original.
static func dress(type: String, mesh: Mesh) -> Mesh:
	if mesh==null:
		return null
	if type.ends_with("_found"): mesh = _footing(mesh)
	var style := type.get_slice("_",0)
	if style in ["mist","pearl","thorn"]:
		if not _mist.has(style):
			var wood := ShaderMaterial.new()
			wood.shader = preload("res://shaders/mistwood.gdshader")
			wood.set_shader_parameter("oak",preload("res://assets/tex/old_oak.png"))
			wood.set_shader_parameter("stone",OmgMaterials.tex("stone_a"))
			wood.set_shader_parameter("grain_n",OmgMaterials.tex("wood_n"))
			wood.set_shader_parameter("house",{"mist":0,"pearl":1,"thorn":-1}[style])
			_mist[style] = wood
		mesh.surface_set_material(0,_mist[style])
		if type.get_slice("_",1) in ["found","floor","ladder","finial"]:
			mesh.set_meta("interior",true)
		return mesh
	if type.get_slice("_",1) in ["slope","rout","rin","rend"] and type.get_slice("_",0) in ["timber","stone","marble"]:
		mesh = _roof(mesh)
	if type.get_slice("_",1) in ["found","floor","ladder","finial"]:
		mesh.set_meta("interior",true)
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
	if type in ["decor_step","decor_step_post","decor_pier","decor_boat","decor_rowboat","decor_bridge_stone"] or type.contains("fence"):
		for i in mesh.get_surface_count():
			var base: Material = mesh.surface_get_material(i)
			if not base is ShaderMaterial or base.shader!=preload("res://shaders/prop.gdshader"): continue
			if not _winter.has(base):
				var dust: ShaderMaterial = base.duplicate()
				dust.set_shader_parameter("cap_snow",true)
				_winter[base] = dust
			if type=="decor_step":
				var slab: ShaderMaterial = _winter[base].duplicate()
				slab.set_shader_parameter("tread",true)
				mesh.surface_set_material(i,slab)
			else:
				mesh.surface_set_material(i,_winter[base])
	if type=="decor_antlers":
		# Vor den vorspringenden Türbalken hängen, ohne die vom Bauplan
		# benutzten Maße und Nachbarschaften des Wandstücks zu verändern.
		for i in mesh.get_surface_count():
			var plaque: ShaderMaterial = mesh.surface_get_material(i).duplicate()
			plaque.set_shader_parameter("mount",Vector3(0.,-.032,.385))
			mesh.surface_set_material(i,plaque)
		return mesh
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
	# Treppenstufen behalten ihren schlichten, hellen Stein.
	if type in ["decor_step","decor_step_post"]:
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
	return _together(mesh)

static func _calm(key: String, on: Variant) -> void:
	if key=="access/reduced_motion":
		if _tiles: _tiles.set_shader_parameter("calm",bool(on))
		if _common: _common.set_shader_parameter("calm",bool(on))
		for material in _hearths.values():
			material.set_shader_parameter("calm",bool(on))


## Für Holz, Putz, Fensterscheiben und Stein reicht eine Oberfläche.
## UV2.x behält den Schlüssel jeder Schindel, UV2.y trägt die Materialnummer.
## Die Geometrie bleibt vollständig, auch für den Aufbau der Zwischenstufen.
static var _common: ShaderMaterial


static func _together(mesh: Mesh) -> Mesh:
	if mesh.get_surface_count()<2: return mesh
	var layers := PackedInt32Array()
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i)
		var id := int(_palette.find_key(mat)) if mat in _palette.values() else -1
		if _tiles and mat==_tiles: id = 3
		if id not in [0,2,3,4,5]: return mesh
		layers.append(id)
	var joined := []
	joined.resize(Mesh.ARRAY_MAX)
	var offset := 0
	for i in layers.size():
		var a := mesh.surface_get_arrays(i)
		var count: int = a[Mesh.ARRAY_VERTEX].size()
		var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k in ids.size(): ids[k] += offset
		a[Mesh.ARRAY_INDEX] = ids
		var tags := PackedVector2Array()
		if a[Mesh.ARRAY_TEX_UV2]!=null: tags = a[Mesh.ARRAY_TEX_UV2]
		tags.resize(count)
		for j in count:
			tags[j] = Vector2(tags[j].x if layers[i]==3 else .0,float(layers[i]))
		a[Mesh.ARRAY_TEX_UV2] = tags
		for k in Mesh.ARRAY_MAX:
			if i==0: joined[k] = a[k]
			elif (a[k]==null)!=(joined[k]==null): return mesh
			elif a[k]!=null: joined[k].append_array(a[k])
		offset += count
	if not _common:
		_common = ShaderMaterial.new()
		_common.shader = preload("res://shaders/together.gdshader")
		_common.set_shader_parameter("oak",preload("res://assets/tex/old_oak.png"))
		_common.set_shader_parameter("lime",preload("res://assets/tex/limewash.png"))
		_common.set_shader_parameter("stone",OmgMaterials.tex("stone_a"))
		_common.set_shader_parameter("relief",OmgMaterials.tex("wood_n"))
		_common.set_shader_parameter("rock_relief",OmgMaterials.tex("stone_n"))
		_common.set_shader_parameter("lime_relief",OmgMaterials.tex("plaster_n"))
		_common.set_shader_parameter("pane_relief",OmgMaterials.tex("crystal_n"))
		_common.set_shader_parameter("calm",Omg.config.get_value("access/reduced_motion"))
		if not Omg.config.changed.is_connected(_calm): Omg.config.changed.connect(_calm)
	var shell := ArrayMesh.new()
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,joined)
	shell.surface_set_material(0,_common)
	shell.resource_name = mesh.resource_name
	for key in mesh.get_meta_list(): shell.set_meta(key,mesh.get_meta(key))
	return shell


## Nur die Startsequenz. Die Vorschau lässt Baupläne und Bauteile unangetastet.
static func vision(amount: float) -> void:
	for m in [_common,_tiles]+_palette.values()+_mist.values():
		if m: m.set_shader_parameter("vision",amount)
