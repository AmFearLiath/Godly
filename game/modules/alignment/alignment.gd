extends OmgModule
## Gesinnung des Gottes auf sechs Achsen. Taten verschieben sie; Hand, Oberfläche,
## Gebäude und Landschaft folgen allmählich. Keine einfache Gut-Böse-Leiste.

signal shifted(deed: String, change: Dictionary)

var axes: Dictionary = {}
var data: Dictionary = {}
var _style := ""


func setup() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://modules/alignment/deeds.json"))
	_clear()
	Omg.events.define("alignment", {"deed": TYPE_STRING, "divine": TYPE_FLOAT, "infernal": TYPE_FLOAT})
	Omg.tools.add_command("alignment", "alignment.command", func(a: Array) -> String:
		if a.is_empty():
			return str(axes)
		set_look(float(a[0]))
		return "ok")


func start() -> void:
	if Omg.mod("settlement") != null:
		Omg.events.on("deed", func(e: Dictionary) -> void:
			if e.god == 0:
				judge(e.kind, 1.0 if e.seen > 0 else 0.5))


	if Omg.mod("structures") != null:
		Omg.events.on("ruin", func(e: Dictionary) -> void: judge("ruin", clampf(e.count / 8.0, 0.15, 1.0)))


func _clear() -> void:
	for a in data.axes:
		axes[a] = 0.0


func world_begin(_p: Dictionary) -> void:
	_clear()
	_style = ""
	var at: Vector3 = Omg.mod("terrain").place("temple")
	Omg.shader_global("omg_center", Vector4(at.x, at.y, at.z, 0.0))


## Wertet eine Tat. Wer schon weit auf einer Seite steht, bewegt sich dort langsamer weiter.
func judge(deed: String, weight := 1.0) -> void:
	var d: Dictionary = data.deeds.get(deed, {})
	if d.is_empty():
		return
	for a in d:
		var v: float = d[a] * weight
		if signf(v) == signf(axes[a]):
			v *= 1.0 - absf(axes[a]) * 0.8
		axes[a] = clampf(axes[a] + v, -1.0, 1.0)
	_push()
	shifted.emit(deed, d)
	Omg.events.send("alignment", {"deed": deed, "divine": Omg.look.target.x, "infernal": Omg.look.target.z})


## Gesamtneigung -1 (Infernal) .. 1 (Divine) aus den gewichteten Achsen.
func lean() -> float:
	var sum := 0.0
	for a in data.weights:
		sum += axes[a] * data.weights[a]
	return sum


func set_look(value: float, instantly := false) -> void:
	for a in data.weights:
		axes[a] = clampf(value, -1.0, 1.0)
	_push(instantly)


func _push(instantly := false) -> void:
	var l := lean()
	Omg.look.aim(smoothstep(0.10, 0.75, l), smoothstep(0.10, 0.75, -l), instantly)


func sim_tick(_dt: float) -> void:
	if Omg.tick % 30 != 7:
		return
	# Gebäude wechseln den Baustil, sobald eine Seite klar überwiegt.
	var w: Vector3 = Omg.look.weights
	var style := "marble" if w.x > 0.6 else ("stone" if w.z > 0.6 else "")
	if style == "" and maxf(w.x, w.z) < 0.35:
		style = "timber"
	var build := Omg.mod("structures")
	if style == "" or build == null or (style == "timber" and _style == ""):
		return
	_style = style
	var center: Vector3 = Omg.mod("terrain").place("temple")
	var best := 0
	var low := 1e9
	for id in build.list:
		var b: Object = build.list[id]
		if b.style == "mist":
			continue                         # das Nebelvolk bleibt bei Schindeln und Wolle
		if b.town < 0 or b.style == style or b.aim != "" or b.kind == "bridge" or build.info[b.kind].has("model") or style == "timber" and (b.kind == "temple" or build.info[b.kind].has("style")):
			continue
		var d: float = b.at.origin.distance_to(center)
		if d < low:
			low = d
			best = id
	if best:
		build.restyle(best, style)


func save_state() -> Dictionary:
	return {"axes": axes, "style": _style}


func load_state(s: Dictionary) -> void:
	axes = s.axes
	_style = s.style
	_push(true)
