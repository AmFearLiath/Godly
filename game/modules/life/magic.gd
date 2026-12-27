class_name OmgMagic
extends RefCounted
## Zauberkunst der Kreatur. Vier Neigungen stecken im Erbgut; erst Zuschauen und Üben macht daraus
## Können. Ab `READY` wirkt das Tier selbst Wunder: auf Bitte des Gottes oder aus eigenem Antrieb.

const ELEMENTS := ["water", "nature", "fire", "storm"]
const SPELL := {"water": "rain", "nature": "heal", "fire": "fireball", "storm": "lightning"}
const OF := {"rain": "water", "heal": "nature", "food": "nature", "forest": "nature", "fireball": "fire", "lightning": "storm"}
const READY := 0.3
const WATCHED := 0.035                  ## Zuwachs, wenn der Gott in Sichtweite ein Wunder wirkt
const PRACTISED := 0.09                 ## Zuwachs je Übung in der Wunderarena

var life: OmgModule
var busy := false                       ## Eben wirkt ein Tier: Niemand schaut sich das als Tat des Gottes ab


func _init(owner: OmgModule) -> void:
	life = owner


static func empty() -> Dictionary:
	return {"water": 0.0, "nature": 0.0, "fire": 0.0, "storm": 0.0}


func able(c: OmgCreature, element: String) -> bool:
	return c.craft[element] >= READY


func learn(c: OmgCreature, element: String, amount: float) -> void:
	var before: float = c.craft[element]
	c.craft[element] = minf(before + amount * (0.4 + c.genome.get_(element) * 1.6) * c.mind.genes.learning * (1.0 - before * 0.6), 1.0)
	if before < READY and able(c, element):
		c.mind.feel("joy", 0.3)
		Omg.events.send("notice", {"key": "life.magic.ready", "args": {"name": c.name, "what": Omg.loc.text("miracles.kind." + SPELL[element])}, "tone": "good"})


## Der Gott wirkte ein Wunder: Tiere in Sichtweite lernen daran.
func watch(e: Dictionary) -> void:
	var kind: String = Omg.mod("miracles").element(e.kind)
	if busy or e.god != 0 or not OF.has(kind):
		return
	for c: OmgCreature in life.list.values():
		if c.pos.distance_to(e.pos) < 130.0:
			learn(c, OF[kind], WATCHED)


## Was es beim Üben probiert: den Wunsch des Gottes, sonst seine stärkste Neigung.
func topic(c: OmgCreature) -> String:
	var asked := str(c.goal.get("order", ""))
	if asked.begins_with("learn_"):
		return asked.trim_prefix("learn_")
	var best := ""
	var high := -1.0
	for e: String in ELEMENTS:
		var v: float = c.genome.get_(e) - c.craft[e] * 0.4 + (c.mind.moral * 0.2 if e in ["water", "nature"] else -c.mind.moral * 0.2)
		if v > high:
			high = v
			best = e
	return best


func practise(c: OmgCreature) -> void:
	var e := topic(c)
	learn(c, e, PRACTISED)
	_glow(c, e, 0.8)


## Das Tier wirkt sein Wunder; die Kraft kommt aus ihm selbst, nicht aus dem Glauben.
func cast(c: OmgCreature, element: String, at: Vector3) -> bool:
	var m := Omg.mod("miracles")
	if m == null or not able(c, element):
		return false
	var force: float = 0.45 + 0.55 * c.craft[element]
	busy = true
	if element == "fire":
		m.burn(at, 30.0 * force, 6.0 * force)
	else:
		m.cast(SPELL[element], at, true, 0, force)
	busy = false
	learn(c, element, 0.02)
	_glow(c, element, 1.2)
	return true


func _glow(c: OmgCreature, element: String, size: float) -> void:
	var fx := Omg.mod("fx")
	if fx != null:
		fx.burst("magic", c.pos + Vector3.UP * 2.4 * c.made, size * sqrt(c.made), Color(str(Omg.mod("miracles").info[SPELL[element]].tint)))
		fx.play("cast", c.pos, 0.6, 3.0)


## Was ein kundiges Tier von sich aus täte: Brände löschen, Kranken helfen oder im Zorn um sich blitzen.
func options(c: OmgCreature, town: Dictionary, build: OmgModule) -> Array:
	var out: Array = []
	if Omg.mod("miracles") == null or build == null or c.mind.need.fatigue > 0.8:
		return out
	var put := func(e: String, at: Vector3, push: Array) -> void:
		out.append({"act": "spell_" + e, "kind": "place", "pos": at, "ref": 0, "dist": c.pos.distance_to(at), "push": push})
	if able(c, "water"):
		for id in build.near(c.pos, 90.0):
			if build.list[id].fire > 0.08:
				put.call("water", build.list[id].at.origin, ["fire_seen", 0.5])
				break
	if town.is_empty():
		return out
	if able(c, "nature") and town.center.distance_to(c.pos) < 130.0:
		put.call("nature", town.center, [])
	if c.mind.mood.anger > 0.35 or c.mind.moral < -0.35:
		var homes: Array = build.near(c.pos, 60.0)
		for e in ["fire", "storm"]:
			if able(c, e) and not homes.is_empty():
				put.call(e, build.list[homes[c.mind.rng.below(homes.size())]].at.origin, [])
	return out
