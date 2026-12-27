extends MultiMeshInstance3D
## Gemeinsame Anzeige für Wild- und Hoftiere. Nase nach -Z, Fußpunkt im Ursprung.
## Die Simulation setzt nur die Weltlage und wählt die Bewegung. Kein eigener Takt.
enum { IDLE, WALK, RUN, EAT, LIE, HOWL, SNAP }
const DIR := "res://assets/models/fauna/"
var lengths: PackedFloat32Array

func setup(kind: String, capacity: int) -> void:
	var model: ArrayMesh = load(DIR+kind+".res")
	lengths = model.get_meta("lengths")
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = model
	batch.instance_count = capacity
	batch.visible_instance_count = 0
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

## Bei Tempo null ist phase ein fester Zeitpunkt zwischen 0 und 1.
## Sonst versetzt phase die Schleife individuell. Anzahl über visible_instance_count.
func pose(index: int, at: Transform3D, clip: int, phase := .0, speed := 1., shade := 1.) -> void:
	if clip<0 or clip>=lengths.size(): clip = IDLE
	multimesh.set_instance_transform(index,at)
	multimesh.set_instance_custom_data(index,Color(clip,phase,speed/lengths[clip],shade))
