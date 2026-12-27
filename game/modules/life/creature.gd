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
var age := 1.2                          ## Tage
var health := 1.0
var act := ""                           ## laufende Handlung
var goal: Dictionary = {}
var phase := "think"                    ## think, go, do, carry
var left := 0.0
var stuck := 0.0
var attend := 0.0                       ## so lange hält es still und genießt die Hand
var best := 1e9
var pause := 1.0
var load_: OmgThing
var node: OmgPuppet
var shell: AnimatableBody3D
var shape: CapsuleShape3D
var wooed := 0                          ## gelungene Balz seit dem letzten Ei
var made := 0.0                         ## Größe, für die die Hülle gebaut ist


## Körpergröße als Maßstab; wächst mit dem Alter bis zur erblichen Endgröße.
func size() -> float:
	return lerpf(0.62, genome.get_("size") * 3.4, 1.0 - exp(-age * genome.get_("growth") * 0.16))


func pack() -> Dictionary:
	return {"id": id, "name": name, "female": female, "mother": mother, "father": father, "genome": genome.pack(), "mind": mind.pack(), "pos": pos, "yaw": yaw, "age": age, "health": health, "wooed": wooed}


static func unpack(d: Dictionary) -> OmgCreature:
	var c := OmgCreature.new()
	c.genome = OmgGenome.unpack(d.genome)
	if c.genome == null:
		return null
	c.mind = OmgMind.new(c.genome)
	c.mind.unpack(d.mind)
	for k in ["id", "name", "female", "mother", "father", "pos", "yaw", "age", "health"]:
		c.set(k, d[k])
	c.wooed = d.get("wooed", 0)
	c.was = c.pos
	c.yaw_was = c.yaw
	return c
