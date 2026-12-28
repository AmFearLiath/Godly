class_name OmgContest
extends RefCounted
## Wettkämpfe in der Kreaturenarena: Tauziehen, Wettlauf und Schaulaufen gegen Gegner aus den Dörfern,
## gegen andere Tiere der Insel und, mit Ruhmeshalle, gegen das Untier des Rivalen.
##
## Der Gott ruft einen Wettkampf aus, das Tier kommt, wenn es mag. Entschieden wird nach dem Auftritt:
## Körper, Übung und Laune zählen, ein kleiner Rest ist Tagesform.

const GAMES := ["pull", "race", "charm"]
const FOES := 5                         ## so viele Gegner kennt jede Disziplin, siehe Texte works.foe.*
const PATIENCE := 1200                  ## so viele Takte warten die Zuschauer
const FAME := 12

var works: OmgModule


func _init(owner: OmgModule) -> void:
	works = owner


## Ruft einen Wettkampf aus. `grand` fordert das Untier des Rivalen heraus.
func call_(id: int, c: OmgCreature, grand := false) -> void:
	var n: int = works.fame.size()
	var game: String = GAMES[(n + id) % GAMES.size()]
	var bout := {"game": game, "who": c.id, "foe": works._rng.below(FOES), "rival": 0, "grand": grand, "until": Omg.tick + PATIENCE}
	bout.level = clampf(0.30 + 0.04 * _wins(c.name) + works._rng.normal() * 0.08, 0.2, 0.82)
	if grand:
		bout.level = clampf(0.62 + works._rng.normal() * 0.08, 0.45, 0.85)
	else:
		# Lebt noch ein zweites Tier in der Nähe, treten die beiden gegeneinander an.
		for o: OmgCreature in Omg.mod("life").list.values():
			if o != c and o.pos.distance_to(works._build.list[id].at.origin) < 160.0 and o.phase != "held":
				bout.rival = o.id
				bout.level = score(o, game)
				break
	works.bouts[id] = bout
	Omg.mod("life").orders.give(c, "show", id, works._build.list[id].at.origin, false)
	Omg.events.send("notice", {"key": "works.bout.call." + game, "args": {"name": c.name, "foe": foe(bout)}, "tone": ""})


func foe(bout: Dictionary) -> String:
	if bout.grand:
		return OmgLoc.t("works.foe.grand")
	if int(bout.rival) > 0:
		return Omg.mod("life").label(int(bout.rival))
	return OmgLoc.t("works.foe.%s.%d" % [bout.game, bout.foe])


## Wie gut ein Tier in einer Disziplin ist, etwa 0..1.
static func score(c: OmgCreature, game: String) -> float:
	var mood: float = 0.08 * c.mind.happiness() - 0.15 * maxf(c.mind.need.fatigue - 0.5, 0.0) - 0.15 * maxf(c.mind.need.hunger - 0.6, 0.0)
	match game:
		"pull": return 0.12 + 0.40 * c.might + 0.05 * minf(c.size(), 6.0) + 0.15 * c.wind + 0.05 * maxf(c.fat, 0.0) + mood
		"race": return 0.18 + 0.32 * c.wind + 0.28 * c.poise + 0.5 * (OmgPhysique.pace(c) - 0.9) + mood
	return 0.15 + 0.03 * minf(int(c.mind.tried.get("dance:square", 0)) + int(c.mind.tried.get("show:arena", 0)), 10) + 0.2 * c.mind.mood.bond + 0.15 * c.poise + 0.15 * (1.0 - c.soul.ways.shy) + mood


## Ein Tier hat seinen Auftritt beendet: Steht ein Wettkampf aus, fällt jetzt die Entscheidung.
func perform(c: OmgCreature, id: int) -> void:
	var bout: Dictionary = works.bouts.get(id, {})
	if bout.is_empty() or int(bout.who) != c.id:
		return
	works.bouts.erase(id)
	var own: float = score(c, bout.game) + works._rng.normal() * 0.11
	var won: bool = own > bout.level
	var b: Object = works._build.list[id]
	var name_ := foe(bout)
	var args := {"name": c.name, "foe": name_}
	Omg.events.send("notice", {"key": "works.bout.%s.%s" % ["won" if won else "lost", bout.game], "args": args, "tone": "good" if won else ""})
	Omg.events.send("contest", {"id": id, "who": c.id, "game": bout.game, "won": won, "grand": bout.grand, "pos": b.at.origin})
	var life := Omg.mod("life")
	life.soul.recall(c, "won" if won else "lost", {"who": name_})
	var other: OmgCreature = life.list.get(int(bout.rival))
	if won:
		c.mind.feel("joy", 0.4)
		c.soul.ways.pride = minf(c.soul.ways.pride + 0.06, 1.0)
		c.soul.ways.shy = maxf(c.soul.ways.shy - 0.05, 0.0)
		works.fame.append({"name": c.name, "game": bout.game, "foe": name_, "day": Omg.mod("sky").day if Omg.mod("sky") != null else 1, "grand": bout.grand})
		if works.fame.size() > FAME:
			works.fame.pop_front()
	else:
		c.mind.feel("stress", 0.1)
		if c.soul.ways.pride > 0.6:
			life.soul.offend(c, "lost", {"who": name_})
	if other != null:
		life.soul.like(c, "c", other.id, 0.06 if c.mind.genes.aggression < 0.5 else -0.08)
		other.mind.feel("joy" if not won else "stress", 0.2)
	works.cheer[b.town] = [Omg.tick + 900, 0.16 if won else 0.08]
	works._town.deed("feast", b.at.origin, 90.0, 0.2, 0.3 if won else 0.1, 0.2)
	if bout.grand and Omg.mod("faith") != null:
		# Ein Sieg über das Untier macht in den Dörfern des Rivalen die Runde.
		for t: Dictionary in works._town.towns:
			if won and t.god != 0:
				Omg.mod("faith").push(t.id, 0, 0.12)
			elif not won and t.god == 0:
				works._town.people.sway(t.id, -0.03, 0.0)


## Wer nicht erscheint, blamiert seinen Gott ein wenig, und alle haben etwas zu lachen.
func tick() -> void:
	for id: int in works.bouts.keys():
		var bout: Dictionary = works.bouts[id]
		if not works._build.list.has(id):
			works.bouts.erase(id)
		elif Omg.tick > int(bout.until):
			works.bouts.erase(id)
			Omg.events.send("notice", {"key": "works.bout.absent", "args": {"name": Omg.mod("life").label(int(bout.who)), "foe": foe(bout)}, "tone": ""})


func _wins(name_: String) -> int:
	return works.fame.filter(func(e: Dictionary) -> bool: return e.name == name_).size()
