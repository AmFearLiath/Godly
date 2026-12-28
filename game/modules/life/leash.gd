class_name OmgLeash
extends RefCounted
## Die Leine: Der Gott führt seine Kreatur an der Hand oder bindet sie an einem Ort fest. In Reichweite
## der Leine tut sie weiter, was sie will, frisst also dort, wohin man sie führt. An der Hand schaut
## sie sich Taten doppelt gut ab. Der Zustand steht an der Kreatur: `lead` ist leer oder
## {who: Spieler, at: Ort, tied: bool}.

const HAND := 4.0                       ## so viele Meter Leine an der Hand, dazu nach Körpergröße
const POST := 16.0                      ## und am Pflock
const PULL := 40.0                      ## weiter weg lässt sich kein Pflock setzen

var life: OmgModule


func _init(owner: OmgModule) -> void:
	life = owner


## Welche Kreatur ein Spieler an der Hand führt, oder null.
func of(who: int) -> OmgCreature:
	for c: OmgCreature in life.list.values():
		if not c.lead.is_empty() and not c.lead.tied and c.lead.who == who:
			return c
	return null


func take(id: int, who: int) -> bool:
	var c: OmgCreature = life.list.get(id)
	if c == null or c.spent > 0.0 or c.phase in ["held", "fall"] or not Omg.mod("touch").hands.has(who) or Omg.mod("touch").held(who) != null:
		return false
	if not c.lead.is_empty() and not c.lead.tied and c.lead.who != who:
		return false
	var old := of(who)
	if old != null and old != c:
		off(old)
	c.lead = {"who": who, "at": c.pos, "tied": false}
	Omg.events.send("leash", {"id": id, "state": "on"})
	return true


func tie(id: int, who: int, at: Vector3) -> bool:
	var c: OmgCreature = life.list.get(id)
	var ground: Object = life._ground
	if c == null or c.phase in ["held", "fall"] or c.pos.distance_to(at) > PULL + 6.0 * c.size() or ground.is_wet(at.x, at.z):
		return false
	if not c.lead.is_empty() and c.lead.who != who:
		return false
	c.lead = {"who": who, "at": ground.on(at.x, at.z), "tied": true}
	Omg.events.send("leash", {"id": id, "state": "tied"})
	return true


func off(c: OmgCreature) -> bool:
	if c.lead.is_empty():
		return false
	c.lead = {}
	Omg.events.send("leash", {"id": c.id, "state": "off"})
	return true


## So weit reicht die Leine.
func room(c: OmgCreature) -> float:
	return POST + 4.0 * c.size() if c.lead.tied else HAND + 3.0 * c.size()


## Was in Reichweite der Leine liegt.
func within(c: OmgCreature, options: Array) -> Array:
	if c.lead.is_empty():
		return options
	var far := room(c)
	return options.filter(func(o: Dictionary) -> bool: return o.kind == "self" or _flat(o.pos, c.lead.at) < far)


## Ein Takt an der Leine: der Hand folgen oder am Pflock umkehren.
func step(c: OmgCreature, dt: float) -> void:
	if c.lead.is_empty():
		return
	if not c.lead.tied:
		var touch := Omg.mod("touch")
		var h: Object = touch.hands.get(c.lead.who)
		if h == null or touch.held(c.lead.who) != null:
			off(c)
			return
		if life._ground.inside(h.spot.x, h.spot.z) and not life._ground.is_wet(h.spot.x, h.spot.z):
			c.lead.at = h.spot
		# Geführt zu werden ist Gesellschaft; wer seinen Gott nicht mag, wird eher bockig.
		c.mind.need.lonely = maxf(c.mind.need.lonely - dt * 0.004, 0.0)
		c.mind.feel("anger" if c.mind.mood.bond < 0.15 else "bond", dt * 0.002)
	if c.phase == "do" and c.act == "sleep" and c.mind.need.fatigue > 0.6:
		return
	var mine: bool = c.act == "come" and c.goal.get("lead", false)
	# Wer nichts vorhat, folgt der Hand sofort; wer beschäftigt ist, erst am Ende der Leine.
	var idle: bool = not c.lead.tied and (mine or c.phase == "think")
	if _flat(c.pos, c.lead.at) <= (1.0 + 3.0 * c.size() if idle else room(c)):
		if mine and c.phase == "do":
			c.left = minf(c.left, 1.2)
		return
	if mine and c.phase in ["go", "do"]:
		# Auf einem Umweg nicht bei jeder Handbewegung neu suchen.
		if _flat(c.goal.pos, c.lead.at) > (1.0 if c.way.is_empty() else 7.0):
			c.goal.pos = c.lead.at
			c.best = 1e9
			c.way = []
		c.phase = "go"
		return
	life._end(c)
	life._begin(c, {"act": "come", "kind": "place", "pos": c.lead.at, "ref": 0, "dist": 0.0, "why": [], "total": 0.0, "lead": true})


## Tempo an der Leine: je weiter die Hand voraus ist, desto schneller.
func pace(c: OmgCreature, d: float) -> float:
	return clampf(d * 0.55, 1.4, 6.5) * c.gait()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
