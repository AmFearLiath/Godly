extends Node
## Kern des Frameworks (Autoload `Omg`).
##
## Hält die Dienste, lädt die Module in Abhängigkeitsreihenfolge und treibt die
## Simulation mit festem Takt an. Spielmechaniken gehören ausschließlich in Module.

const API_VERSION := "0.1.0"
## Simulationsschritte pro Sekunde, unabhängig von Bild- und Physikrate.
const SIM_HZ := 10

signal world_started
signal world_ended
## Unmittelbar vor jedem Simulationsschritt, mit der Nummer des kommenden Takts.
signal stepping(tick: int)

var log := OmgLog.new()
var events := OmgEvents.new()
var config := OmgConfig.new()
var loc := OmgLoc.new()
var content := OmgContent.new()
var modules := OmgModules.new()
var saves := OmgSaves.new()
var look := OmgAppearance.new()
var tools := OmgTools.new()
var rights := OmgRights.new()
var actions := OmgActions.new()

## Entscheidet dieser Rechner über die Welt? Falsch nur auf einem Netzwerk-Client.
var authority := true
## Rechnen mehrere Rechner dieselbe Welt? Dann darf kein Ergebnis von Kamera oder Anzeige abhängen.
var shared := false
## Auf dem Client gesetzt: Callable() -> bool, ob der nächste Takt vorliegt.
var gate := Callable()

## Parameter der laufenden Welt; leer, solange keine Welt läuft.
var world: Dictionary = {}
var tick: int = 0
## Spielgeschwindigkeit im Solospiel; 0 hält die Simulation an.
var speed: float = 1.0
## Letzte Laufzeit je Modul in Mikrosekunden (für Profiler und Budgets).
var sim_cost: Dictionary = {}
## Startparameter der Form name=wert hinter `--`.
var args: Dictionary = {}

var _acc := 0.0
var _globals: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		args[p[0].trim_prefix("--")] = p[1] if p.size() > 1 else "1"
	process_priority = -100
	config.setup(data_dir())
	loc.setup(self)
	content.setup(self)
	look.setup(self)
	saves.setup(self)
	loc.add_folder("res://framework/locale")
	events.define("notice", {"key": TYPE_STRING, "args": TYPE_DICTIONARY, "tone": TYPE_STRING})
	modules.boot(self)
	content.changed.connect(func(key: String) -> void:
		for m in modules.ordered():
			m.content_changed(key))
	loc.set_language(str(args.get("lang", config.get_value("core/language", loc.system_language()))))


## Ordner für Einstellungen und Spielstände. `OMG_DATA` lenkt ihn für Prüfungen um.
func data_dir() -> String:
	var env := OS.get_environment("OMG_DATA")
	var dir := env if env != "" else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


func is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Kurzform für den Zugriff auf ein Modul; null, wenn es fehlt oder inaktiv ist.
func mod(id: String) -> OmgModule:
	return modules.instance(id)


## Meldet einen weltweiten Shaderwert an oder setzt ihn. Shader finden ihn unter
## `global uniform`. Anmeldung gehört in `setup()`, bevor der erste Shader lädt.
func shader_global(key: String, value: Variant) -> void:
	if _globals.has(key):
		RenderingServer.global_shader_parameter_set(key, value)
		return
	_globals[key] = true
	var kind := RenderingServer.GLOBAL_VAR_TYPE_FLOAT
	match typeof(value):
		TYPE_VECTOR2: kind = RenderingServer.GLOBAL_VAR_TYPE_VEC2
		TYPE_VECTOR3: kind = RenderingServer.GLOBAL_VAR_TYPE_VEC3
		TYPE_VECTOR4: kind = RenderingServer.GLOBAL_VAR_TYPE_VEC4
		TYPE_COLOR: kind = RenderingServer.GLOBAL_VAR_TYPE_COLOR
		TYPE_OBJECT: kind = RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D
	RenderingServer.global_shader_parameter_add(key, kind, value)


## Regel der laufenden Welt; steht in `world.rules` und lässt sich mit der Handlung `rule` ändern.
func rule(key: String, fallback: Variant = 1.0) -> Variant:
	return world.get("rules", {}).get(key, world.get(key, fallback))


## Startet eine Welt. `params` landet vollständig im Spielstand.
func begin_world(params: Dictionary) -> void:
	if not world.is_empty():
		end_world()
	world = params.duplicate(true)
	if not world.has("seed"):
		world.seed = randi()
	tick = 0
	_acc = 0.0
	for m in modules.ordered():
		m.world_begin(world)
	for m in modules.ordered():
		m.world_ready()
	world_started.emit()
	log.info("kernel", "Welt gestartet, Startwert %s" % world.seed)


func end_world() -> void:
	var list := modules.ordered()
	list.reverse()
	for m in list:
		m.world_end()
	world = {}
	world_ended.emit()


func _exit_tree() -> void:
	if not world.is_empty():
		end_world()


func _process(delta: float) -> void:
	if look == null:
		# Beim Beenden kann ein letztes Bild ohne Erscheinungsbild kommen; eine Meldung genügt.
		push_error("Kern ohne Erscheinungsbild, Ablauf angehalten")
		set_process(false)
		return
	look.advance(delta)
	if world.is_empty() or speed <= 0.0:
		return
	_acc += delta * speed
	var step := 1.0 / SIM_HZ
	# Höchstens vier Schritte je Bild: lieber langsamer laufen als einfrieren.
	var left := 4
	while _acc >= step and left > 0:
		if gate.is_valid() and not gate.call():
			_acc = step
			return
		_acc -= step
		left -= 1
		sim_step(step)
	if left == 0:
		_acc = minf(_acc, step)


## Ein Simulationsschritt über alle Module; auch von Tests direkt aufrufbar.
func sim_step(dt: float = 1.0 / SIM_HZ) -> void:
	stepping.emit(tick + 1)
	tick += 1
	for m in modules.ticking():
		var t := Time.get_ticks_usec()
		m.sim_tick(dt)
		sim_cost[m.id()] = Time.get_ticks_usec() - t
