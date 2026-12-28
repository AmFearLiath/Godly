class_name OmgLift
extends RefCounted
## Der Gott hebt seine Kreatur hoch, trägt sie und setzt sie ab oder wirft sie. Wie lange sie das
## mitmacht, hängt an Bindung und Wesen: Wer ihren Gott mag, genießt den Flug, andere strampeln sich los.

const CLIMB := 0.22                     ## Anteil, um den Höhe und Ort je Takt der Hand folgen
const FALL := 22.0                      ## Fallbeschleunigung in m/s²; etwas flotter als echt
const SOFT := 9.0                       ## bis zu diesem Tempo tut die Landung nicht weh
const NEAR_SITE := 9.0                  ## so nah an einer Stätte abgesetzt, benutzt sie das Tier

var life: OmgModule


func _init(owner: OmgModule) -> void:
	life = owner


## Zuneigung zum Tragen, etwa -0.6 bis 1.4.
func like(c: OmgCreature) -> float:
	return c.mind.mood.bond + c.mind.genes.affection * 0.5 - c.mind.genes.aggression * 0.4 - c.mind.mood.anger * 0.5 - 0.15


func take(id: int, who: int) -> bool:
	var c: OmgCreature = life.list.get(id)
	if c == null or c.held != 0 or c.phase == "fall" or of(who) != null or not Omg.mod("touch").hands.has(who):
		return false
	if Omg.mod("touch").held(who) != null:
		return false
	life.leash.off(c)
	life._end(c)
	c.phase = "held"
	c.held = who
	c.from = c.pos
	c.patience = clampf(6.0 + like(c) * 22.0, 4.0, 40.0)
	c.way = []
	return true


## Welche Kreatur ein Spieler gerade trägt, oder null.
func of(who: int) -> OmgCreature:
	for c: OmgCreature in life.list.values():
		if c.held == who:
			return c
	return null


func drop(who: int, v: Vector3, view: float) -> bool:
	var c := of(who)
	if c == null:
		return false
	var gentle := v.length() < 5.0 + view * 0.05
	_let(c, Vector3.ZERO if gentle else (v * 0.55 + Vector3.UP * v.length() * 0.3).limit_length(58.0))
	if not gentle:
		c.mind.feel("fear", 0.35)
		c.mind.mood.bond = maxf(c.mind.mood.bond - 0.08, 0.0)
		if Omg.mod("settlement") != null:
			Omg.mod("settlement").deed("creature_bad", c.pos, 90.0, -0.6, 0.5, 0.4)
	return true


func _let(c: OmgCreature, v: Vector3) -> void:
	c.held = 0
	c.phase = "fall"
	c.fly = v


## Ein Takt in der Luft.
func step(c: OmgCreature, dt: float) -> void:
	var size := c.size()
	c.speed = 0.0
	c.air_was = c.air
	if c.phase == "held":
		var h: Object = Omg.mod("touch").hands.get(c.held)
		if h == null:
			_let(c, Vector3.ZERO)
			return
		var to: Vector3 = h.spot
		var map := Omg.mod("discovery")
		if life._ground.inside(to.x, to.z) and (map == null or map.knows(to)):
			var old := c.pos
			c.pos = c.pos.lerp(to, CLIMB)
			var went := Vector2(c.pos.x - old.x, c.pos.z - old.z)
			if went.length() > 0.25:
				c.yaw = lerp_angle(c.yaw, atan2(-went.x, -went.y), 0.06)
		c.air = lerpf(c.air, 1.6 + 0.9 * size, CLIMB)
		var fond := like(c)
		c.mind.feel("joy" if fond > 0.0 else "anger", dt * clampf(absf(fond), 0.1, 1.0) * 0.12)
		if fond > 0.0:
			c.mind.feel("bond", dt * 0.004)
			c.mind.need.lonely = maxf(c.mind.need.lonely - dt * 0.03, 0.0)
		c.patience -= dt
		if c.patience <= 0.0:
			_let(c, Vector3.ZERO)
			c.mind.feel("anger", 0.15)
			Omg.events.send("notice", {"key": "life.lift.free", "args": {"name": c.name}, "tone": "bad"})
		return
	c.fly.y -= FALL * dt
	var y: float = life._ground.height(c.pos.x, c.pos.z) + c.air + c.fly.y * dt
	var p := c.pos + Vector3(c.fly.x, 0, c.fly.z) * dt
	if life._ground.inside(p.x, p.z):
		c.pos = p
	c.air = maxf(y - life._ground.height(c.pos.x, c.pos.z), 0.0)
	if c.air <= 0.0:
		_land(c, c.fly.length())


func _land(c: OmgCreature, speed: float) -> void:
	var size := c.size()
	c.fly = Vector3.ZERO
	c.air_was = 0.0
	c.phase = "think"
	c.pause = 0.8
	if _bad(c.pos):
		c.pos = _dry(c)
		c.was = c.pos
	var fx := Omg.mod("fx")
	# Aus geringer Höhe federt es ab; nur ein Wurf tut weh.
	var harm := maxf(speed - SOFT - 3.0 * sqrt(size), 0.0)
	if fx != null and speed > 6.0:
		fx.burst("dust", c.pos + Vector3.UP * 0.3, clampf(size * 0.8 + harm * 0.1, 0.8, 5.0))
	if harm > 0.0:
		life.kin.wound(c, harm * 0.012)
		c.mind.feel("fear", clampf(harm * 0.02, 0.0, 0.5))
		c.mind.feel("stress", 0.2)
		if like(c) < 0.0:
			c.mind.feel("anger", 0.25)
		return
	_put_to_use(c)


## Neben einer Stätte abgesetzt, versteht das Tier, was gemeint ist.
func _put_to_use(c: OmgCreature) -> void:
	var works := Omg.mod("works")
	var build := Omg.mod("structures")
	if works == null or build == null or c.spent > 0.0:
		return
	for id in build.near(c.pos, NEAR_SITE):
		var b: Object = build.list[id]
		var offers: Array = works.stages.offers(b.kind, build.grade(id))
		var wish: Array = OmgOrders.AT_SITE.get(offers[0] if not offers.is_empty() else "", [])
		if not wish.is_empty():
			life.orders.give(c, wish[0], id, b.at.origin, false)
			Omg.events.send("notice", {"key": "life.lift.use", "args": {"name": c.name, "what": Omg.loc.text("life.order." + wish[0])}, "tone": "good"})
			return


func _bad(p: Vector3) -> bool:
	return life._ground.is_wet(p.x, p.z) or life._town != null and life._town.people.passable(p.x, p.z) == 0


## Nächste freie, trockene Stelle; notfalls der Ort, von dem es hochgehoben wurde.
func _dry(c: OmgCreature) -> Vector3:
	for r in range(3, 180, 3):
		for k in 16:
			var p: Vector3 = life._ground.on(c.pos.x + cos(k * TAU / 16.0) * r, c.pos.z + sin(k * TAU / 16.0) * r)
			if life._ground.inside(p.x, p.z) and not _bad(p):
				return p
	return c.from
