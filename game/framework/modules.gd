class_name OmgModules
extends RefCounted
## Modulverwaltung: findet Manifeste, prüft Fassungen, sortiert nach Abhängigkeiten.
##
## Manifest (`module.json`):
##   id, version, script            Pflicht
##   requires  {id: "^0.1"}         Pflichtabhängigkeiten
##   optional  {id: "^0.1"}         werden vorher geladen, falls vorhanden
##   provides  ["faehigkeit"]       Fähigkeiten für `with_capability`
##   side      "both"|"client"      client = entfällt auf dem Server ohne Bild
##   ticks     bool                 nimmt am Simulationstakt teil

const FOLDERS := ["res://modules"]
## Die Studio-Werkzeuge liegen im selben Projekt, laden aber nur mit dem Startparameter `atelier`.
## Im Spiel und auf dem Server kosten sie damit nichts.
const ATELIER := "res://atelier"

var problems: Array[Dictionary] = []

var _kernel: Node
var _manifests: Dictionary = {}
var _order: Array[OmgModule] = []
var _ticking: Array[OmgModule] = []
var _by_id: Dictionary = {}


func boot(kernel: Node) -> void:
	_kernel = kernel
	var found: Array[Dictionary] = []
	for f in folders(kernel.args):
		found.append_array(scan(f))
	# Fremde Erweiterungen liegen im Datenordner und sind abschaltbar.
	if kernel.config.get_value("core/mods_enabled", true):
		found.append_array(scan(kernel.data_dir().path_join("mods")))
	# `without=hud,shell` lässt Module nur für diesen Start weg, etwa im Studio.
	var off: Array = kernel.config.get_value("core/modules_off", []) + Array(str(kernel.args.get("without", "")).split(",", false))
	var only := str(kernel.args.get("modules", ""))
	var list: Array[Dictionary] = []
	for m in found:
		if m.id in off or (only != "" and not m.id in with_needs(found, only.split(","))):
			continue
		if m.get("side", "both") == "client" and kernel.is_headless() and not kernel.args.has("client"):
			continue
		list.append(m)
	for m in resolve(list):
		_spawn(m)
	for m in _order:
		m.start()


## Eigene Modulordner je nach Startparametern.
static func folders(args: Dictionary) -> Array:
	return FOLDERS + [ATELIER] if args.has("atelier") else FOLDERS.duplicate()


## Liest alle Manifeste eines Ordners.
static func scan(folder: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(folder):
		return out
	for d in DirAccess.get_directories_at(folder):
		var path := folder.path_join(d).path_join("module.json")
		if not FileAccess.file_exists(path):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and data.has("id") and data.has("version") and data.has("script"):
			data.folder = folder.path_join(d)
			out.append(data)
	return out


## Menge der genannten Module samt allen Pflichtabhängigkeiten.
static func with_needs(all: Array[Dictionary], ids: Array) -> Array:
	var map := {}
	for m in all:
		map[m.id] = m
	var todo := ids.duplicate()
	var out := []
	while not todo.is_empty():
		var i = todo.pop_back()
		if i in out or not map.has(i):
			continue
		out.append(i)
		todo.append_array(map[i].get("requires", {}).keys())
	return out


## Sortiert Manifeste so, dass Abhängigkeiten zuerst kommen. Module mit fehlender,
## unpassender oder zirkulärer Pflichtabhängigkeit entfallen und landen in `problems`.
func resolve(list: Array[Dictionary]) -> Array[Dictionary]:
	problems.clear()
	var map := {}
	for m in list:
		if map.has(m.id):
			problems.append({"id": m.id, "code": "duplicate", "other": m.folder})
			continue
		map[m.id] = m
	# Fehlende Pflichtabhängigkeiten pflanzen sich fort, daher bis zum Stillstand.
	var changed := true
	while changed:
		changed = false
		for id in map.keys():
			for need in map[id].get("requires", {}):
				var code := ""
				if not map.has(need):
					code = "missing"
				elif not fits(map[need].version, map[id].requires[need]):
					code = "version"
				if code != "":
					problems.append({"id": id, "code": code, "other": need})
					map.erase(id)
					changed = true
					break
	var out: Array[Dictionary] = []
	var state := {}
	var ids := map.keys()
	ids.sort()
	for id in ids:
		_visit(id, map, state, out, [])
	return out


func _visit(id: String, map: Dictionary, state: Dictionary, out: Array[Dictionary], trail: Array) -> bool:
	if state.get(id, 0) == 2:
		return true
	if state.get(id, 0) == 3:
		return false
	if state.get(id, 0) == 1:
		problems.append({"id": id, "code": "cycle", "other": " > ".join(trail + [id])})
		return false
	state[id] = 1
	for need in map[id].get("requires", {}):
		if not _visit(need, map, state, out, trail + [id]):
			state[id] = 3
			return false
	for need in map[id].get("optional", {}):
		# Eine wahlweise Abhängigkeit darf nie einen Kreis erzwingen.
		if map.has(need) and state.get(need, 0) == 0:
			_visit(need, map, state, out, trail + [id])
	state[id] = 2
	out.append(map[id])
	return true


## Prüft "1.4.2" gegen "^1.2", ">=1.2" oder eine genaue Fassung.
## "^0.x" bindet wie üblich an die zweite Stelle.
static func fits(version: String, wanted: String) -> bool:
	if wanted == "" or wanted == "*":
		return true
	var v := _num(version)
	if wanted.begins_with("^"):
		var w := _num(wanted.substr(1))
		if v[0] != w[0] or (w[0] == 0 and v[1] != w[1]):
			return false
		return v >= w
	if wanted.begins_with(">="):
		return v >= _num(wanted.substr(2))
	return v == _num(wanted)


static func _num(s: String) -> Array:
	var p := s.split(".")
	return [int(p[0]), int(p[1]) if p.size() > 1 else 0, int(p[2]) if p.size() > 2 else 0]


func _spawn(m: Dictionary) -> void:
	var script = load(m.folder.path_join(m.script))
	var node: OmgModule = script.new() if script is GDScript and script.can_instantiate() else null
	if node == null:
		problems.append({"id": m.id, "code": "script", "other": m.script})
		_kernel.log.error("modules", "Modul %s ließ sich nicht laden" % m.id)
		return
	node.manifest = m
	node.name = m.id
	_kernel.loc.add_folder(m.folder.path_join("locale"))
	_by_id[m.id] = node
	_order.append(node)
	if m.get("ticks", false):
		_ticking.append(node)
	_kernel.add_child(node)
	node.setup()


func instance(id: String) -> OmgModule:
	return _by_id.get(id)


func ordered() -> Array[OmgModule]:
	return _order.duplicate()


func ticking() -> Array[OmgModule]:
	return _ticking


func with_capability(cap: String) -> Array[OmgModule]:
	return _order.filter(func(m): return cap in m.manifest.get("provides", []))
