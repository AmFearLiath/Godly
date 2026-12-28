extends MultiMeshInstance3D
## Gemeinsame Anzeige für Wild- und Hoftiere. Nase nach -Z, Fußpunkt im Ursprung.
## Die Simulation setzt nur die Weltlage und wählt die Bewegung. Kein eigener Takt.
enum { IDLE, WALK, RUN, EAT, LIE, HOWL, SNAP, DEAD, ALERT, HELD }
const DIR := "res://assets/models/fauna/"
var lengths: PackedFloat32Array

var _single := false

static func model(kind: String, beast: Dictionary) -> String:
	return "fawn" if kind=="doe" and beast.age<OmgWild.GROWN else kind

func setup(kind: String, capacity: int) -> void:
	# Die Einzelansicht liefert die Daten des losen Tiers vor dem Einhängen.
	var owner_view := get_parent()
	_single = capacity==1 and owner_view!=null and "_data" in owner_view and owner_view._data is Dictionary and owner_view._data.has("beast")
	if _single:
		kind = model(kind,owner_view._data.beast)
	var mesh_data: ArrayMesh = load(DIR+kind+".res")
	lengths = mesh_data.get_meta("lengths")
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh_data
	batch.instance_count = capacity
	batch.visible_instance_count = 0
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

## Bei Tempo null ist phase ein fester Zeitpunkt zwischen 0 und 1.
## Sonst versetzt phase die Schleife individuell. Anzahl über visible_instance_count.
func pose(index: int, at: Transform3D, clip: int, phase := .0, speed := 1., shade := 1.) -> void:
	if _single:
		clip = DEAD if get_parent()._data.dead else HELD
		speed = 0. if clip==DEAD or Omg.config.get_value("access/reduced_motion") else .92
	if clip<0 or clip>=lengths.size(): clip = IDLE
	multimesh.set_instance_transform(index,at)
	multimesh.set_instance_custom_data(index,Color(clip,phase,speed/lengths[clip],shade))
