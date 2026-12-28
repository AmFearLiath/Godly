extends OmgModule
## Gesinnung des Gottes auf sechs Achsen. Taten verschieben sie; Hand, Oberfläche,
## Gebäude und Landschaft folgen allmählich. Keine einfache Gut-Böse-Leiste.

signal shifted(deed: String, change: Dictionary)

## Bauweisen des Nebelvolks zu den drei Baustilen der Gesinnung
const MISTY := {"marble": "pearl", "timber": "mist", "stone": "thorn"}

var axes: Dictionary = {}
var data: Dictionary = {}
var _style := ""
var recent: Array = []                  ## letzte Taten: [Tat, Neigung zum Guten (+) oder Bösen (-)]
var _vision := false                    ## die Startsequenz zeigt gerade, wie die Welt werden könnte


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
	recent = []
	_vision = false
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
	_note(deed, d)
	shifted.emit(deed, d)
	Omg.events.send("alignment", {"deed": deed, "divine": Omg.look.target.x, "infernal": Omg.look.target.z})


## Gesamtneigung -1 (Infernal) .. 1 (Divine) aus den gewichteten Achsen.
func lean() -> float:
	var sum := 0.0
	for a in data.weights:
		sum += axes[a] * data.weights[a]
	return sum


## Wohin eine Tat zieht: über null zum Guten, darunter zum Bösen.
func pull(deed: String) -> float:
	var d: Dictionary = data.deeds.get(deed, {})
	var sum := 0.0
	for a in d:
		sum += d[a] * data.weights.get(a, 0.0)
	return sum


## Merkt sich die letzten Taten für das Fenster „Dein Weg“; gleiche zählen zusammen.
func _note(deed: String, _d: Dictionary) -> void:
	var p := pull(deed)
	if absf(p) < 0.004:
		return
	for i in recent.size():
		if recent[i][0] == deed:
			recent.remove_at(i)
			break
	recent.push_front([deed, p])
	recent = recent.slice(0, 6)


## Ausgeprägtes Wesen: 1 ganz gut, -1 ganz böse, dazwischen fließend. Kleine Ausschläge zählen nicht.
func side() -> float:
	var l := lean()
	return smoothstep(0.10, 0.75, l) - smoothstep(0.10, 0.75, -l)


## Spürbare Folge der Gesinnung als Faktor, siehe `effects` in deeds.json. `at` fragt nach einem
## anderen Wesen als dem jetzigen, etwa 1.0 für ganz gut.
func factor(what: String, at := INF) -> float:
	var e: Dictionary = data.effects.get(what, {})
	if e.is_empty() or not Omg.world.get("awaken", false) and at == INF:
		return 1.0
	var s := side() if at == INF else at
	return lerpf(1.0, float(e.good if s > 0.0 else e.bad), absf(s))


## Zeigt für einen Augenblick, wie die Welt aussähe: 1 himmlisch, -1 höllisch. `envision(0)` beendet
## die Vorschau. Am Wesen des Gottes ändert das nichts, und kein Haus wechselt dabei den Stil.
func envision(value: float, seconds := 1.6) -> void:
	_vision = value != 0.0
	Omg.look.inertia = seconds
	if _vision:
		Omg.look.aim(maxf(value, 0.0), maxf(-value, 0.0))
	else:
		_push()


## Schließt die Vorschau ab: Ab jetzt verwandelt sich die Welt wieder in ihrem ruhigen Takt.
func wake_up() -> void:
	_vision = false
	_push(true)
	Omg.look.inertia = 6.0


func set_look(value: float, instantly := false) -> void:
	for a in data.weights:
		axes[a] = clampf(value, -1.0, 1.0)
	_push(instantly)


func _push(instantly := false) -> void:
	if _vision:
		return
	var l := lean()
	Omg.look.aim(smoothstep(0.10, 0.75, l), smoothstep(0.10, 0.75, -l), instantly)


func sim_tick(_dt: float) -> void:
	if Omg.tick % 30 != 7 or _vision:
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
	var town := Omg.mod("settlement")
	var best := 0
	var into := ""
	var low := 1e9
	for id in build.list:
		var b: Object = build.list[id]
		if b.town < 0 or b.aim != "" or b.kind == "bridge" or build.info[b.kind].has("model"):
			continue
		# Das Nebelvolk behält seine Bauweise: Mondholz im Guten, Dornen im Bösen.
		var misty: bool = town != null and town.town(b.town).get("folk", "vale") == "mist"
		var want: String = MISTY[style] if misty else style
		if b.style == want or not misty and style == "timber" and (b.kind == "temple" or build.info[b.kind].has("style")):
			continue
		var d: float = b.at.origin.distance_to(center)
		if d < low:
			low = d
			best = id
			into = want
	if best:
		build.restyle(best, into)


func save_state() -> Dictionary:
	return {"axes": axes, "style": _style, "recent": recent}


func load_state(s: Dictionary) -> void:
	axes = s.axes
	_style = s.style
	recent = s.get("recent", [])
	_push(true)
