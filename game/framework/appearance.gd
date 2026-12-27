class_name OmgAppearance
extends RefCounted
## Zentrales Erscheinungsbild. Mischt die Profile Divine, Mortal und Infernal zu
## einem laufenden Zustand und verteilt ihn an Shader (globale Werte) und Oberfläche.
##
## Quelle der Gewichte ist das Modul `alignment`; andere Module lesen nur
## `weights`, `value()` und `color()` oder hören auf `changed`.

## Meldet sich beim Angleichen höchstens alle `PAUSE` Sekunden: die Oberfläche neu zu
## färben ist teuer, die Shader bekommen ihre Werte dagegen in jedem Bild.
signal changed

const PAUSE := 0.25

const PROFILE_FILE := "res://framework/appearance.json"

## Aktuelle Anteile (Summe 1): x = Divine, y = Mortal, z = Infernal.
var weights := Vector3(0, 1, 0)
var target := Vector3(0, 1, 0)
## Sekunden, in denen sich die Welt ungefähr angleicht.
var inertia := 6.0
var profiles: Dictionary = {}

var _sent := Vector3(-1, 0, 0)
var _told := Vector3(-1, 0, 0)
var _quiet := 0.0


func setup(_kernel: Node) -> void:
	profiles = JSON.parse_string(FileAccess.get_file_as_string(PROFILE_FILE))
	for p in ["omg_divine", "omg_infernal"]:
		RenderingServer.global_shader_parameter_add(p, RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	for p in ["omg_glow", "omg_gold"]:
		RenderingServer.global_shader_parameter_add(p, RenderingServer.GLOBAL_VAR_TYPE_COLOR, Color.WHITE)


## Setzt das Ziel der Verwandlung; `instantly` überspringt den Übergang.
func aim(divine: float, infernal: float, instantly := false) -> void:
	divine = clampf(divine, 0, 1)
	infernal = clampf(infernal, 0, 1)
	var over := maxf(1.0, divine + infernal)
	target = Vector3(divine / over, 1.0 - (divine + infernal) / over, infernal / over)
	if instantly:
		weights = target
		_push()
		_tell()


func advance(delta: float) -> void:
	if weights.distance_squared_to(target) > 1e-7:
		weights = weights.lerp(target, 1.0 - exp(-delta * 3.0 / inertia))
	if weights.distance_squared_to(_sent) > 1e-6:
		_push()
	_quiet += delta
	if _quiet >= PAUSE and weights.distance_squared_to(_told) > 1e-4:
		_tell()


func _push() -> void:
	_sent = weights
	RenderingServer.global_shader_parameter_set("omg_divine", weights.x)
	RenderingServer.global_shader_parameter_set("omg_infernal", weights.z)
	RenderingServer.global_shader_parameter_set("omg_glow", color("glow"))
	RenderingServer.global_shader_parameter_set("omg_gold", color("metal"))


func _tell() -> void:
	_told = weights
	_quiet = 0.0
	changed.emit()


## Gemischte Farbe eines Profileintrags.
func color(key: String) -> Color:
	var c := Color(0, 0, 0, 0)
	c += Color(str(profiles.divine[key])) * weights.x
	c += Color(str(profiles.mortal[key])) * weights.y
	c += Color(str(profiles.infernal[key])) * weights.z
	return c


## Gemischter Zahlenwert eines Profileintrags.
func value(key: String) -> float:
	return profiles.divine[key] * weights.x + profiles.mortal[key] * weights.y + profiles.infernal[key] * weights.z


## Name der vorherrschenden Ausprägung.
func dominant() -> String:
	if weights.x > weights.y and weights.x > weights.z:
		return "divine"
	return "infernal" if weights.z > weights.y else "mortal"
