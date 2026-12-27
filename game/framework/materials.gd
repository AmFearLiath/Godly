class_name OmgMaterials
extends RefCounted
## Vorrat gemeinsamer Oberflächen. Modelle nennen nur den Namen ihrer Oberfläche,
## Shader und Texturen stehen hier; Module und Mods ergänzen eigene über `define`.

static var _table: Dictionary = {
	"bark": {"tex": "bark"}, "cloth": {"tex": "cloth"}, "crystal": {"tex": "crystal", "metallic": 0.05, "glow": 0.9},
	"fur": {"tex": "fur"}, "glass": {"tex": "crystal", "rough": 0.6, "metallic": 0.2, "glow": 0.5}, "pane": {"tex": "crystal", "rough": 0.4, "metallic": 0.3, "glow": 0.7, "base": Color(1.0, 0.72, 0.38)},
	"glowing": {"tex": "crystal", "glow": 3.2}, "gold": {"tex": "metal", "metallic": 1.0, "rough": 0.75}, "leather": {"tex": "leather"},
	"brass": {"tex": "metal", "metallic": 0.55, "rough": 0.6, "base": Color(1.0, 0.70, 0.26)}, "ember": {"tex": "crystal", "glow": 2.6, "base": Color(1.0, 0.42, 0.12)},
	"marble": {"tex": "marble"}, "metal": {"tex": "metal", "metallic": 0.92}, "moss": {"tex": "moss"}, "paper": {"tex": "plaster", "bump": 0.3},
	"plaster": {"tex": "plaster", "worn": 1.0}, "skin": {"tex": "plaster", "bump": 0.2, "rough": 0.7}, "rock": {"tex": "rock", "rocky": 1.0}, "slate": {"tex": "stone", "rough": 0.8, "mossy": 0.22, "worn": 0.3},
	"soil": {"tex": "dirt", "base": Color(0.80, 0.72, 0.66)}, "stone": {"tex": "stone", "mossy": 0.45}, "cut": {"tex": "stone", "rough": 0.9, "base": Color(0.80, 0.77, 0.70)}, "thatch": {"tex": "thatch", "mossy": 0.28, "worn": 0.35}, "wood": {"tex": "wood", "worn": 0.55}, "leaf": {"shader": "leaf"},
}
static var _made: Dictionary = {}


static func define(id: String, info: Dictionary) -> void:
	_table[id] = info
	_made.erase(id)


static func tex(id: String) -> Texture:
	return load("res://assets/tex/%s.webp" % id)


static func named(id: String) -> ShaderMaterial:
	if _made.has(id):
		return _made[id]
	var info: Dictionary = _table.get(id, {"tex": "plaster"})
	var m := ShaderMaterial.new()
	m.resource_name = id
	m.shader = load("res://shaders/%s.gdshader" % info.get("shader", "prop"))
	if info.has("tex"):
		m.set_shader_parameter("tex_a", tex(info.tex + "_a"))
		m.set_shader_parameter("tex_n", tex(info.tex + "_n"))
		m.set_shader_parameter("moss_a", tex("moss_a"))
		if info.has("rocky"):
			m.set_shader_parameter("moss_n", tex("moss_n"))
	else:
		m.set_shader_parameter("leaves", tex("leaves"))
	for k in info:
		if not k in ["tex", "shader"]:
			m.set_shader_parameter(k, info[k])
	_made[id] = m
	return m


## Ersetzt alle Oberflächen eines geladenen Netzes durch die des Vorrats.
static func dress(mesh: Mesh) -> Mesh:
	for i in mesh.get_surface_count():
		var old := mesh.surface_get_material(i)
		if not old is ShaderMaterial:
			mesh.surface_set_material(i, named(old.resource_name if old != null else "plaster"))
	return mesh


## Alle Netze einer Modelldatei nach Knotennamen, bereits eingekleidet.
static func meshes(path: String) -> Dictionary:
	var out: Dictionary = {}
	var root: Node = load(path).instantiate()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		out[str(n.name)] = dress(n.mesh)
	root.free()
	return out
