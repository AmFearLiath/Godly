class_name OmgFur
extends RefCounted
## Baut die Materialkette eines Fellkörpers. Die Schalenzahl richtet sich nach Entfernung
## und Grafikstufe; Knochenverformung fällt trotz vieler Schalen nur einmal an.

static var _chains: Dictionary = {}


static func chain(shells: int) -> ShaderMaterial:
	if _chains.has(shells):
		return _chains[shells]
	var first: ShaderMaterial
	var last: ShaderMaterial
	for i in shells + 1:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fur.gdshader")
		m.set_shader_parameter("shell", float(i) / shells)
		m.set_shader_parameter("hair", load("res://assets/tex/fell3d.png"))
		m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.webp"))
		m.set_shader_parameter("mark_tex", load("res://assets/tex/mark.webp"))
		if last != null:
			last.next_pass = m
		else:
			first = m
		last = m
	_chains[shells] = first
	return first


static func solid(shader: String, mode: int) -> ShaderMaterial:
	var key := shader + str(mode)
	if not _chains.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % shader)
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.webp"))
		m.set_shader_parameter("skin_n", load("res://assets/tex/skin_n.webp"))
		_chains[key] = m
	return _chains[key]


## Material der langen Strähnen (Netze mit der Endung `_fell`).
static func strands() -> ShaderMaterial:
	if not _chains.has("strands"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/strand.gdshader")
		m.set_shader_parameter("strands", load("res://assets/tex/strands.webp"))
		m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.webp"))
		m.set_shader_parameter("mark_tex", load("res://assets/tex/mark.webp"))
		_chains["strands"] = m
	return _chains["strands"]


## Schlichter Schattenwerfer knapp unter der Haut.
static func shade() -> ShaderMaterial:
	if not _chains.has("shade"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fur_shade.gdshader")
		_chains["shade"] = m
	return _chains["shade"]


## Belegt die fünf Flächen eines Kreaturenkörpers.
static func dress(view: MeshInstance3D, shells: int) -> void:
	view.set_surface_override_material(0, chain(shells))
	view.set_surface_override_material(1, solid("horn", 0))
	view.set_surface_override_material(2, solid("horn", 1))
	view.set_surface_override_material(3, solid("eye", 0))
	view.set_surface_override_material(4, solid("horn", 2))
