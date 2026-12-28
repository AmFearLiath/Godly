class_name OmgCampaign
extends OmgModule
## Solo-Kampagne: sechs Kapitel auf sechs Inseln am Sternenpfad. Alles Inhaltliche steht in `chapters.json`:
## die Welt eines Kapitels, sein Vorspann und seine Aufgaben. Aufgaben laufen im Aufgabenmodul; ein Name
## allein (`"offer"`) übernimmt die Aufgabe samt Texten aus dem Buch der freien Welten.
##
## Der Fortschritt liegt in einer eigenen Datei neben den Spielständen. Wesen des Gottes und Kreatur gehen
## von Kapitel zu Kapitel mit: Beides wird beim Abschluss festgehalten und der nächsten Welt mitgegeben.

signal passed(id: String, result: Dictionary)

const FILE := "campaign.dat"
const SLOT := "kampagne"
const LEAN := 0.25                      ## ab dieser Neigung gilt ein Ende als gütig oder schrecklich

var order: Array = []
var chapters: Dictionary = {}
var progress: Dictionary = {}           ## {v, at, done: {Kapitel -> Ergebnis}}
var _tasks: Dictionary = {}


func setup() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/campaign/chapters.json"))
	order = data.order
	chapters = data.chapters
	recall()
	Omg.events.define("chapter_done", {"id": TYPE_STRING, "end": TYPE_STRING})
	Omg.tools.add_command("chapter", "campaign.command", func(a: Array) -> String:
		if a.size() > 0 and chapters.has(a[0]):
			progress.done[a[0]] = {"end": a[1] if a.size() > 1 else "even", "how": "", "days": 0, "folk": 0, "heir": {}}
			_keep()
		return ", ".join(PackedStringArray(order.map(func(id: String) -> String: return "%s:%s" % [id, progress.done[id].end if progress.done.has(id) else "offen" if is_open(id) else "-"]))))


func start() -> void:
	var q := Omg.mod("quests")
	q.chapter.connect(_on_chapter)
	# Ein Kapitel kann das Jahr anhalten, bis eine Aufgabe erfüllt ist: Der Winter wartet auf die Vorbereitung.
	q.finished.connect(func(id: String, _end: String) -> void:
		if Omg.mod("sky") != null and _brake().size() > 1 and _brake()[1] == id:
			Omg.mod("sky").brake = -1.0)


func _brake() -> Array:
	return chapters.get(str(Omg.world.get("campaign", "")), {}).get("brake", [])


## Gibt der neuen Welt mit, was der Gott aus dem Kapitel davor mitbringt.
func world_ready() -> void:
	if Omg.mod("sky") != null and not _brake().is_empty():
		Omg.mod("sky").brake = float(_brake()[0])
	var map := Omg.mod("discovery")
	for id in Omg.world.get("reveal", []):
		var t: Dictionary = Omg.mod("settlement").town(int(id))
		if map != null and not t.is_empty():
			map.reveal(t.center, 95.0)
	var heir: Dictionary = Omg.world.get("heir", {})
	Omg.world.erase("heir")
	if heir.is_empty():
		return
	var being := Omg.mod("alignment")
	if being != null:
		for a in being.axes:
			being.axes[a] = clampf(float(heir.get("axes", {}).get(a, 0.0)), -1.0, 1.0)
		being.wake_up()
	if Omg.mod("life") != null and not heir.get("pet", {}).is_empty():
		Omg.mod("life").inherit(heir.pet)


# ---------------------------------------------------------------- Inhalt

## Aufgaben eines Kapitels in ihrer Reihenfolge. Jede wartet auf die davor, die letzte schließt das Kapitel.
func tasks(id: String) -> Dictionary:
	if _tasks.has(id) or not chapters.has(id):
		return _tasks.get(id, {})
	var free: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://modules/quests/quests.json"))
	var out := {}
	var last := ""
	for e: Variant in chapters[id].tasks:
		var name_: String = e if e is String else e.id
		var t: Dictionary = {}
		if e is String:
			t = free[name_].duplicate(true)
			t["text"] = "quests." + name_
			for k in ["side", "rule", "after"]:
				t.erase(k)
		else:
			t = e.duplicate(true)
			t.erase("id")
			if not t.has("text"):
				t["text"] = "campaign.task." + name_
		t.needs = [last] if last != "" else []
		if not t.has("after"):
			t.after = 8
		out[name_] = t
		last = name_
	for part: Dictionary in out[last].ends.values() if out[last].has("ends") else [out[last]]:
		part.chapter = order.find(id) + 1
	_tasks[id] = out
	return out


func books() -> Array:
	return order.map(func(id: String) -> Dictionary: return tasks(id))


## Weltangaben eines Kapitels für `Omg.begin_world`.
func params(id: String, more := {}) -> Dictionary:
	var c: Dictionary = chapters[id]
	var p: Dictionary = Omg.mod("worlds").params(c.world, {"campaign": id, "arrival": true, "guide": c.get("guide", false)})
	for k in c.get("with", {}):
		# JSON kennt nur Kommazahlen; Nummern von Dörfern und Tage sind ganz.
		var v: Variant = c.with[k]
		p[k] = v.map(func(x: float) -> int: return int(x)) if v is Array else int(v) if v is float and v == floorf(v) and k != "hour" else v
	var heir := heir_for(id)
	if not heir.is_empty():
		p.heir = heir.duplicate(true)
		if not heir.get("pet", {}).is_empty():
			p.creature_name = str(heir.pet.name)
			p.creature_kind = _kind(heir.pet)
	p.merge(more, true)
	return p


## Wesen und Kreatur aus dem Kapitel davor; leer, wenn es keines gibt.
func heir_for(id: String) -> Dictionary:
	var i := order.find(id)
	return progress.done[order[i - 1]].get("heir", {}) if i > 0 and progress.done.has(order[i - 1]) else {}


func _kind(pet: Dictionary) -> String:
	var g := OmgGenome.unpack(pet.genome)
	return g.kind if g != null else OmgGenome.FIRST


# ---------------------------------------------------------------- Fortschritt

func is_open(id: String) -> bool:
	var i := order.find(id)
	return i == 0 or i > 0 and progress.done.has(order[i - 1])


## Das Kapitel, das als Nächstes ansteht; nach dem letzten wieder das letzte.
func upcoming() -> String:
	for id: String in order:
		if not progress.done.has(id):
			return id
	return order.back()


func after(id: String) -> String:
	var i := order.find(id)
	return order[i + 1] if i >= 0 and i + 1 < order.size() else ""


## Merkt sich, welches Kapitel im Spielstand der Kampagne steckt.
func enter(id: String) -> void:
	progress.at = id
	_keep()


func can_resume(id: String) -> bool:
	return progress.at == id and FileAccess.file_exists(Omg.saves.path(SLOT))


## Wie der Gott diese Insel verlässt: gütig, ausgewogen oder schrecklich.
func ending() -> String:
	var being := Omg.mod("alignment")
	var s: float = being.side() if being != null else 0.0
	return "good" if s > LEAN else "bad" if s < -LEAN else "even"


func _on_chapter(_n: int) -> void:
	var id := str(Omg.world.get("campaign", ""))
	if not chapters.has(id):
		return
	var q := Omg.mod("quests")
	var ends: Array = q.done.values()
	var last: String = q.done.get(tasks(id).keys().back(), "")
	var r := {"end": ending(), "how": last if chapters[id].get("two_ends", false) else "", "days": int(Omg.mod("sky").day) if Omg.mod("sky") != null else 0,
		"folk": Omg.mod("ascent").followers() if Omg.mod("ascent") != null else 0, "good": ends.count("good"), "bad": ends.count("bad"), "heir": _heir()}
	if Omg.authority:
		progress.done[id] = r
		_keep()
		Omg.events.send("chapter_done", {"id": id, "end": r.end})
	passed.emit(id, r)


func _heir() -> Dictionary:
	var out := {"axes": Omg.mod("alignment").axes.duplicate() if Omg.mod("alignment") != null else {}, "pet": {}}
	var life := Omg.mod("life")
	if life != null and not life.list.is_empty():
		out.pet = life.list.values()[0].pack().duplicate(true)
	return out


## Liest den Fortschritt; was beschädigt ist, zählt als Neuanfang.
func recall() -> void:
	progress = {"v": 1, "at": "", "done": {}}
	for file: String in [_file(), _file() + ".bak"]:
		var f := FileAccess.open(file, FileAccess.READ)
		var got: Variant = f.get_var() if f != null and f.get_length() > 8 else null
		if got is Dictionary and got.get("done") is Dictionary:
			progress.merge(got, true)
			for id in progress.done.keys():
				if not chapters.has(id):
					progress.done.erase(id)
			return


func _file() -> String:
	return Omg.data_dir().path_join(FILE)


func _keep() -> void:
	var tmp := _file() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		Omg.log.error("campaign", "Fortschritt lässt sich nicht schreiben")
		return
	f.store_var(progress)
	f.close()
	if FileAccess.file_exists(_file()):
		DirAccess.rename_absolute(_file(), _file() + ".bak")
	DirAccess.rename_absolute(tmp, _file())
