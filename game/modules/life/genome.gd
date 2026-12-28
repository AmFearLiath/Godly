class_name OmgGenome
extends RefCounted
## Doppeltes Erbgut. Jedes Gen trägt zwei Allele mit Wert und Durchsetzungskraft.
## Starke Allele verdecken schwache; verdeckte Anlagen können in Enkeln wieder erscheinen.
## Beide Arten haben dieselben Gene. `species.json` sagt, wohin ihre Wildform neigt und welche Puppe sie zeigt.

const FIRST := "brumm"

static var species: Dictionary = {}
static var table: Dictionary = {}
static var order: PackedStringArray = []
static var starts: PackedInt32Array = []        ## erste Gen-Nummer je Chromosom

var kind := FIRST
var value := [PackedFloat32Array(), PackedFloat32Array()]
var force := [PackedFloat32Array(), PackedFloat32Array()]


static func load_table(path := "res://modules/life/genes.json") -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	table = d.genes
	species = JSON.parse_string(FileAccess.get_file_as_string("res://modules/life/species.json"))
	order = PackedStringArray()
	starts = PackedInt32Array()
	for c in d.chromosomes:
		starts.append(order.size())
		for g in c:
			order.append(g)


## Wildform mit natürlicher Streuung.
static func wild(rng: OmgRng, kind_ := FIRST) -> OmgGenome:
	var g := OmgGenome.new()
	g.kind = kind_ if species.has(kind_) else FIRST
	var lean: Dictionary = species[g.kind].genes
	for s in 2:
		for n in order:
			var t: Dictionary = table[n]
			g.value[s].append(clampf(t.mean + float(lean.get(n, 0.0)) + rng.normal() * t.sd, t.min, t.max))
			g.force[s].append(rng.f())
	return g


## Anteil des ersten Allels am Merkmal, 0..1.
func share(i: int) -> float:
	return clampf(0.5 + (force[0][i] - force[1][i]) * 1.6, 0.0, 1.0)


## Ausgeprägter Wert eines Gens.
func get_(name: String) -> float:
	var i := order.find(name)
	return lerpf(value[1][i], value[0][i], share(i))


## Verdeckter Wert des schwächeren Allels.
func hidden(name: String) -> float:
	var i := order.find(name)
	return value[1][i] if force[0][i] >= force[1][i] else value[0][i]


## Angaben der Art aus species.json.
func trait_(what: String) -> Variant:
	return species[kind][what]


## Mischerbigkeit 0..1; reinerbige Tiere sind anfälliger.
func diversity() -> float:
	var sum := 0.0
	for i in order.size():
		var t: Dictionary = table[order[i]]
		sum += minf(absf(value[0][i] - value[1][i]) / maxf(t.sd * 2.0, 0.001), 1.0)
	return sum / order.size()


## Keimzelle: je Chromosom ein Strang mit Überkreuzungen, dazu seltene Mutationen.
func gamete(rng: OmgRng, mutation := 0.03) -> Array:
	var v := PackedFloat32Array()
	var f := PackedFloat32Array()
	var side := 0
	for i in order.size():
		if i in starts:
			side = rng.below(2)
		elif rng.chance(0.14):
			side = 1 - side
		var x: float = value[side][i]
		var y: float = force[side][i]
		if rng.chance(mutation):
			var t: Dictionary = table[order[i]]
			x = clampf(x + rng.normal() * t.sd * 1.4, t.min, t.max)
			y = clampf(y + rng.normal() * 0.2, 0.0, 1.0)
		v.append(x)
		f.append(y)
	return [v, f]


static func child(mother: OmgGenome, father: OmgGenome, rng: OmgRng, mutation := 0.03) -> OmgGenome:
	var g := OmgGenome.new()
	g.kind = mother.kind
	var a := mother.gamete(rng, mutation)
	var b := father.gamete(rng, mutation)
	g.value = [a[0], b[0]]
	g.force = [a[1], b[1]]
	return g


func pack() -> Dictionary:
	return {"kind": kind, "value": value.duplicate(true), "force": force.duplicate(true)}


static func unpack(d: Dictionary) -> OmgGenome:
	var g := OmgGenome.new()
	g.kind = str(d.get("kind", FIRST))      # ältere Spielstände kennen nur eine Art
	g.value = [PackedFloat32Array(d.value[0]), PackedFloat32Array(d.value[1])]
	g.force = [PackedFloat32Array(d.force[0]), PackedFloat32Array(d.force[1])]
	return g if g.valid() else null


## Prüft fremde Daten: Länge und Wertebereich jedes Gens.
func valid() -> bool:
	if not species.has(kind):
		return false
	for s in 2:
		if value[s].size() != order.size() or force[s].size() != order.size():
			return false
		for i in order.size():
			var t: Dictionary = table[order[i]]
			if not is_finite(value[s][i]) or value[s][i] < t.min - 0.001 or value[s][i] > t.max + 0.001 or not is_finite(force[s][i]) or force[s][i] < 0.0 or force[s][i] > 1.0:
				return false
	return true
