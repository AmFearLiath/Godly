extends OmgTest
## Gegenprobe zur Prüfung aus V-03: Echte Inhalte werden an zufälligen Stellen verfälscht, die Prüfung muss es merken.
## Stammt aus der Abnahme von A1. Wer Kataloge beschreibt, sieht hier, welche Felder niemand prüft.

const TRIES := 6
## Freie Texte, in denen jedes Wort erlaubt ist.
const FREE := ["life/species.*.name", "settlement/folks", "settlement/names", "settlement/towns.#.name", "worlds/names"]


func _leaves(v: Variant, path: Array, out: Array) -> void:
	if v is Dictionary:
		for k in v:
			_leaves(v[k], path + [k], out)
	elif v is Array:
		for i in v.size():
			_leaves(v[i], path + [i], out)
	else:
		out.append([path, v])


func _put(root: Variant, path: Array, v: Variant) -> void:
	var n: Variant = root
	for i in path.size() - 1:
		n = n[path[i]]
	n[path[-1]] = v


func _name(id: String, path: Array) -> String:
	return id + "." + ".".join(path.map(func(p: Variant) -> String: return "#" if p is int else str(p)))


func test_wrong_types_are_noticed() -> void:
	var rng := OmgRng.new(4711)
	var tried := 0
	var missed: Array[String] = []
	for id in Omg.content.ids():
		var data: Variant = Omg.content.base(id).duplicate(true)
		var all: Array = []
		_leaves(data, [], all)
		for i in mini(TRIES, all.size()):
			var pick: Array = all[rng.below(all.size())]
			_put(data, pick[0], {"unsinn": 1} if pick[1] is String else "unsinn")
			tried += 1
			if not Omg.content.check(id, data).any(func(f: Dictionary) -> bool: return f.level == "error"):
				missed.append(_name(id, pick[0]))
			_put(data, pick[0], pick[1])
		ok(OmgModule.differ(data, Omg.content.base(id)) == "", "%s nach der Probe wieder heil" % id)
	note("%d von %d falschen Typen übersehen: %s" % [missed.size(), tried, ", ".join(missed.slice(0, 5))])
	ok(missed.size() <= tried / 20, "höchstens jeder zwanzigste falsche Typ bleibt unbemerkt")


func test_wrong_words_are_noticed() -> void:
	var rng := OmgRng.new(815)
	var tried := 0
	var missed: Array[String] = []
	for id in Omg.content.ids():
		var data: Variant = Omg.content.base(id).duplicate(true)
		var all: Array = []
		_leaves(data, [], all)
		var words := all.filter(func(e: Array) -> bool: return e[1] is String and not FREE.any(func(f: String) -> bool: return _name(id, e[0]).match(f + "*")))
		var before := Omg.content.check(id, data).size()
		for i in mini(TRIES, words.size()):
			var pick: Array = words[rng.below(words.size())]
			_put(data, pick[0], "gibtsnicht")
			tried += 1
			if Omg.content.check(id, data).size() <= before:
				missed.append(_name(id, pick[0]))
			_put(data, pick[0], pick[1])
	note("%d von %d falschen Wörtern übersehen: %s" % [missed.size(), tried, ", ".join(missed.slice(0, 8))])
	ok(missed.size() <= tried / 8, "höchstens jedes achte falsche Wort bleibt unbemerkt")


func test_one_change_is_one_line() -> void:
	for id in Omg.content.ids():
		var data: Variant = Omg.content.base(id)
		var copy: Variant = data.duplicate(true)
		var all: Array = []
		_leaves(copy, [], all)
		var nums := all.filter(func(e: Array) -> bool: return e[1] is float)
		if nums.is_empty():
			continue
		var pick: Array = nums[nums.size() / 2]
		_put(copy, pick[0], float(pick[1]) + 1.0)
		var a := OmgContent.format(data).split("\n")
		var b := OmgContent.format(copy).split("\n")
		var diff := 0
		for i in mini(a.size(), b.size()):
			diff += int(a[i] != b[i])
		ok(a.size() == b.size() and diff == 1, "%s: eine geänderte Zahl ändert %d Zeilen" % [id, diff])
