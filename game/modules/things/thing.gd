class_name OmgThing
extends RigidBody3D
## Ein loser Gegenstand: ausgerissener Baum, Fels, Trümmerstück oder fliegender Bewohner.

## Stößt an Gelände, feste Objekte, lose Objekte und Gebäude.
const MASK := 1 | 2 | 4 | 16

var id := 0
var kind := ""                          ## tree, rock, piece, person, goods, fireball ...
var data: Dictionary = {}
var volume := 1.0                       ## für Auftrieb
var hard := 0.5                         ## Anteil der Wucht, der beim Gegenüber ankommt
var burning := 0.0
var held := false
## Vereinbarte Ruhelage, auf allen Rechnern gleich; INF, solange das Ding fliegt, rollt oder gehalten wird.
## Die Simulation liest nur sie: `global_position` rechnet die Physik auf jedem Rechner ein wenig anders.
var spot := Vector3.INF
var rested := 0.0                       ## Sekunden in Ruhe
var before := Vector3.ZERO              ## Geschwindigkeit vor dem laufenden Schritt
var wet := false
var last_hit := 0


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var things: OmgModule = Omg.mod("things")
	if things == null:
		return
	if not held:
		for i in state.get_contact_count():
			var v := before - state.get_contact_collider_velocity_at_position(i)
			var into := absf(v.dot(state.get_contact_local_normal(i)))
			if into > 1.6 and Engine.get_physics_frames() - last_hit > 6:
				last_hit = Engine.get_physics_frames()
				things.report.call_deferred(self, state.get_contact_collider(i), state.get_contact_collider_position(i), into)
				break
	before = state.linear_velocity
