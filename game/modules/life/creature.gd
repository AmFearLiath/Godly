class_name OmgCreature
extends RefCounted
## Eine Kreatur in der Welt: Erbgut, Gehirn, Körperzustand und laufende Handlung.

var id := 0
var name := ""
var female := false
var mother := 0
var father := 0
var genome: OmgGenome
var mind: OmgMind
var pos := Vector3.ZERO
var was := Vector3.ZERO
var yaw := 0.0
var yaw_was := 0.0
var speed := 0.0
var age := 1.2                          ## Wachstum in Tagen, abhängig von der Weltregel `creature_growth`
var lived := 1.2                        ## wirklich erlebte Tage, siehe OmgKin
var stage := ""                         ## Lebensabschnitt: cub, young, prime oder elder
var spent := 0.0                        ## Tage bis zur Erholung nach einer Erschöpfung, 0 heißt gesund
var ends := -1.0                        ## Tage bis zum Abschied, -1 heißt: noch lange nicht
var mate := 0                           ## fester Partner
var health := 1.0
var act := ""                           ## laufende Handlung
var goal: Dictionary = {}
var phase := "think"                    ## think, go, do, carry
var left := 0.0
var tries := 0                          ## Umwege für das laufende Ziel; zu viele heißen: unerreichbar
var stuck := 0.0
var attend := 0.0                       ## so lange hält es still und genießt die Hand
var best := 1e9
var pause := 1.0
var way: Array = []                     ## Umweg um Hindernisse, nächster Punkt zuerst
var load_: OmgThing
var node: OmgPuppet
var shell: AnimatableBody3D
var shape: CapsuleShape3D
var orders: Array = []                  ## offene Aufträge, siehe OmgOrders
var wooed := 0                          ## gelungene Balz seit dem letzten Ei
var might := 0.0                        ## Muskeln 0..1, wachsen beim Schleppen und auf dem Trainingsplatz, siehe OmgPhysique
var wind := 0.0                         ## Ausdauer 0..1, wächst beim Laufen: Es ermüdet langsamer
var poise := 0.0                        ## Geschick 0..1, wächst beim Jagen, Toben und Tanzen
var fat := 0.0                          ## Leibesfülle: -1 dürr, 0 gesund, 1 kugelrund
var craft: Dictionary = OmgMagic.empty()   ## Zauberkunst je Kraft 0..1, siehe OmgMagic
var held := 0                           ## Spieler, der es trägt; 0 heißt niemand, siehe OmgLift
var air := 0.0                          ## Höhe über dem Boden
var air_was := 0.0
var fly := Vector3.ZERO                 ## Flug nach dem Loslassen
var patience := 0.0                     ## so viele Sekunden lässt es sich noch tragen
var from := Vector3.ZERO                ## hier wurde es hochgehoben
var plan := ""                          ## Pflegeplan: "", slim, round oder strong, siehe OmgDiet
var fuel := 0.0                         ## Baustoff für Muskeln aus Fleisch und Fisch, 0..1
var side := "mid"                       ## zuletzt gemeldete Seite beim Fressen, siehe OmgDiet
var lead: Dictionary = {}               ## Leine, siehe OmgLeash; leer heißt frei
var soul: Dictionary = {}               ## Lieblinge, Ängste, Freunde, Schätze, Erinnerungen, siehe OmgSoul
var made := 0.0                         ## Größe, für die die Hülle gebaut ist

const YOUNG := 0.62
const GROWN := 4.6                      ## durchschnittliche Endgröße: Rücken auf Firsthöhe, Hörner bei 15 m


## Körpergröße als Maßstab; wächst mit dem Alter bis zur erblichen Endgröße.
func size() -> float:
	return lerpf(YOUNG, genome.get_("size") * GROWN, 1.0 - exp(-age * genome.get_("growth") * 0.22))


## Gangmaß: Tempo wächst mit der Wurzel der Beinlänge, sonst rasten Riesen über die Insel.
func gait() -> float:
	return sqrt(size())


## Wirkung auf die Welt (Fressen, Helfen, Zerstören), schwächer steigend als die Größe.
func heft() -> float:
	return size() * 0.74 * (1.0 + 0.45 * might) * OmgPhysique.weight(self)


## Umhüllende Kugeln um Hinterleib, Brust und Kopf in der Welt, z. B. für die Kamera: [[Ort, Radius], ...]
func bulk() -> Array:
	var s := size()
	var turn := Basis(Vector3.UP, yaw)
	return genome.trait_("bulk").map(func(b: Array) -> Array: return [pos + turn * (Vector3(b[0], b[1], b[2]) * s), b[3] * s])


func pack() -> Dictionary:
	return {"id": id, "name": name, "female": female, "mother": mother, "father": father, "genome": genome.pack(), "mind": mind.pack(), "pos": from if phase in ["held", "fall"] else pos, "yaw": yaw, "age": age, "health": health, "wooed": wooed, "orders": orders, "might": might, "fat": fat, "craft": craft, "lead": lead, "plan": plan, "fuel": fuel, "side": side, "soul": soul, "wind": wind, "poise": poise, "lived": lived, "stage": stage, "spent": spent, "ends": ends, "mate": mate}


static func unpack(d: Dictionary) -> OmgCreature:
	var c := OmgCreature.new()
	c.genome = OmgGenome.unpack(d.genome)
	if c.genome == null:
		return null
	c.mind = OmgMind.new(c.genome)
	c.mind.unpack(d.mind)
	for k in ["id", "name", "female", "mother", "father", "pos", "yaw", "age", "health"]:
		c.set(k, d[k])
	c.lived = d.get("lived", c.age)
	c.stage = d.get("stage", "")
	c.spent = d.get("spent", 0.0)
	c.ends = d.get("ends", -1.0)
	c.mate = d.get("mate", 0)
	c.wooed = d.get("wooed", 0)
	c.orders = d.get("orders", [])
	c.might = d.get("might", 0.0)
	c.fat = clampf(float(d.get("fat", 0.0)), -1.0, 1.0)
	c.wind = d.get("wind", 0.0)
	c.poise = d.get("poise", 0.0)
	c.lead = d.get("lead", {})
	c.plan = d.get("plan", "")
	c.fuel = d.get("fuel", 0.0)
	c.side = d.get("side", OmgDiet.side(c.mind.moral))
	c.craft.merge(d.get("craft", {}), true)
	c.soul = OmgSoul.of(c, d.get("soul", {}))
	c.was = c.pos
	c.yaw_was = c.yaw
	return c
