class_name OmgHandPose
extends RefCounted
## Fingerstellungen der göttlichen Hand und weiches Überblenden dazwischen.

const FINGERS := ["zeige", "mittel", "ring", "klein"]
## Name -> [Beugung je Finger (0..1), Daumenbeugung, Daumenabspreizung, Spreizung]
const POSES := {
	"rest": [[0.12, 0.16, 0.22, 0.28], 0.15, 0.25, 0.3],
	"open": [[-0.08, -0.08, -0.06, -0.04], 0.0, 0.8, 1.0],
	"grab": [[0.62, 0.66, 0.70, 0.74], 0.75, 0.1, 0.1],
	"pinch": [[0.55, 0.60, 0.72, 0.80], 0.62, 0.0, 0.0],
	"fist": [[1.0, 1.0, 1.0, 1.0], 1.0, -0.1, -0.2],
	"point": [[-0.02, 0.85, 0.92, 0.95], 0.85, 0.0, 0.0],
	"flat": [[0.02, 0.02, 0.02, 0.02], 0.1, 0.5, 0.15],
	"flick_ready": [[0.92, 0.10, 0.16, 0.22], 0.55, 0.0, 0.2],
	"drape": [[0.46, 0.42, 0.44, 0.50], 0.3, 1.0, 1.5],
	"cast": [[0.05, 0.18, 0.42, 0.10], 0.3, 0.9, 1.1],
}

var body: OmgBody
var bend := [0.12, 0.16, 0.22, 0.28]
var thumb := Vector2(0.15, 0.25)
var spread := 0.3


func _init(b: OmgBody) -> void:
	body = b


## Nähert sich der Pose an; `k` von 0 bis 1.
func toward(pose: String, k: float) -> void:
	var p: Array = POSES[pose]
	for i in 4:
		bend[i] = lerpf(bend[i], p[0][i], k)
	thumb = thumb.lerp(Vector2(p[1], p[2]), k)
	spread = lerpf(spread, p[3], k)
	apply()


func apply() -> void:
	for i in 4:
		var b: float = bend[i]
		var side := (i - 1.4) * -0.085 * spread
		body.turn(FINGERS[i] + "1", Quaternion(Vector3.UP, side) * Quaternion(Vector3.RIGHT, -b * 1.35))
		body.turn(FINGERS[i] + "2", Quaternion(Vector3.RIGHT, -maxf(b, 0.0) * 1.75))
		body.turn(FINGERS[i] + "3", Quaternion(Vector3.RIGHT, -maxf(b, 0.0) * 1.05))
	var ax := Vector3(-0.35, 0.25, 0.9).normalized()
	body.turn("daumen1", Quaternion(Vector3.UP, 0.28 * thumb.y - 0.45 * thumb.x) * Quaternion(ax, 0.75 * thumb.x))
	body.turn("daumen2", Quaternion(Vector3.UP, -0.55 * thumb.x) * Quaternion(ax, 0.25 * thumb.x))
	body.turn("daumen3", Quaternion(Vector3.UP, -0.70 * thumb.x))
