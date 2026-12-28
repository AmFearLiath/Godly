class_name OmgDiet
extends RefCounted
## Was eine Kreatur frisst, hängt an ihrem Wesen. Die Grausame verschlingt Vieh, Bäume und Menschen.
## Die Gütige rührt keinen Menschen an, holt sich dafür Fische, bittet im Dorf um Essen und frisst, was der
## Gott in die Krippe füllen lässt. Dazu der Pflegeplan: Er sagt ihr, ob sie schlank, rund oder stark werden soll.

const CRUEL := -0.25                    ## ab hier frisst sie alles
const KIND := 0.25                      ## ab hier nie mehr Menschen
const LOOSEN := 0.1                     ## so weit muss sie zurück, bevor der Wandel wieder gemeldet wird
const STARVING := 0.85                  ## dann vergisst sich auch, wer noch unentschieden ist

## Kost der Krippe: Sättigung, Ansatz überschüssiger Bissen, Baustoff für Muskeln, Nahrung aus dem Lager
const FARES := {
	"mixed": {"fills": 0.8, "rich": 1.0, "fuel": 0.0, "cost": 7.0},
	"fruit": {"fills": 0.55, "rich": 0.25, "fuel": 0.0, "cost": 4.0},
	"honey": {"fills": 0.9, "rich": 2.4, "fuel": 0.0, "cost": 10.0},
	"meat": {"fills": 0.8, "rich": 0.8, "fuel": 1.0, "cost": 9.0},
}
## Ansatz und Baustoff übriger Mahlzeiten; was hier fehlt, zählt als gewöhnliche Kost.
const MEALS := {"eat_fish": [0.5, 0.7], "eat_cattle": [1.3, 1.0], "eat_tree": [0.2, 0.0], "hunt": [1.0, 1.0], "eat_person": [1.0, 0.6]}
const PLANS := ["", "slim", "round", "strong"]
const EATING := ["eat_bush", "eat_field", "eat_store", "eat_gift", "eat_person", "eat_fish", "eat_cattle", "eat_tree", "ask_meal", "feed", "hunt"]
const EFFORTS := ["heave", "train", "bring_wood", "bring_stone", "play_yard"]


## "bad" frisst alles, "good" keine Menschen, "mid" ist unentschieden.
static func side(moral: float) -> String:
	return "bad" if moral <= CRUEL else ("good" if moral >= KIND else "mid")


## Kommt diese Mahlzeit für sie überhaupt in Frage?
static func eats(c: OmgCreature, act: String) -> bool:
	var s := side(c.mind.moral)
	var hunger: float = c.mind.need.hunger
	match act:
		"eat_person":
			return s == "bad" or s == "mid" and hunger > STARVING
		"eat_cattle":
			return s == "bad" or s == "mid" and hunger > 0.7
		"eat_tree":
			return s == "bad"
		"eat_store", "eat_field":
			return s != "good" or hunger > STARVING
		"ask_meal":
			return s != "bad"
	return true


## Ist ein loser Gegenstand für sie Futter? Die Grausame frisst auch Holz.
static func edible(c: OmgCreature, t: OmgThing, info: Dictionary) -> bool:
	if t.kind == "beast":
		return true
	if t.kind != "plant":
		return false
	return info.has("food") or info.has("wood") and side(c.mind.moral) == "bad" and t.mass < 700.0 * c.made


## Nahrhaftigkeit einer Mahlzeit: [Ansatz, Baustoff]
static func worth(act: String, fare: String) -> Array:
	if act == "feed":
		return [FARES[fare].rich, FARES[fare].fuel]
	return MEALS.get(act, [1.0, 0.0])


## Wie viel vom Überschuss ansetzt, wenn sie sich an den Plan hält.
static func spare(c: OmgCreature) -> float:
	return {"slim": 0.25, "round": 1.4, "strong": 0.7}.get(c.plan, 1.0)


## Der Plan legt Gewicht auf Essen oder Übung. Wer seinem Gott vertraut, hält sich besser daran.
static func guide(c: OmgCreature, options: Array) -> void:
	if c.plan == "":
		return
	var trust: float = 0.45 + 0.75 * float(c.mind.mood.bond)
	var hunger: float = c.mind.need.hunger
	for o in options:
		var w := 0.0
		if o.act in EATING:
			match c.plan:
				"slim": w = -0.45 if hunger < 0.5 else 0.0
				"round": w = 0.30 * (1.0 - 0.8 * maxf(c.fat, 0.0))
				"strong": w = 0.12 if hunger > 0.3 and c.fat < 0.3 else -0.1
		elif o.act in EFFORTS:
			match c.plan:
				"slim": w = 0.10
				"round": w = -0.15
				"strong": w = (0.42 if o.act == "heave" else 0.3) * (1.0 - 0.6 * float(c.mind.need.fatigue)) * (1.0 - 0.5 * c.might)
		elif c.plan == "slim" and o.act in ["explore", "play", "follow", "patrol"]:
			w = 0.12
		if w != 0.0:
			o.plan = w * trust
