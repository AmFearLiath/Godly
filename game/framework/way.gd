class_name OmgWay
extends RefCounted
## Rechnen mit Wegen aus Punkten: Länge und Ort nach so vielen Metern.


static func length(way: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, way.size()):
		l += way[i].distance_to(way[i - 1])
	return l


static func spot(way: PackedVector2Array, at: float) -> Vector2:
	for i in range(1, way.size()):
		var l := way[i].distance_to(way[i - 1])
		if at <= l:
			return way[i - 1].lerp(way[i], maxf(at, 0.0) / maxf(l, 0.001))
		at -= l
	return way[-1]
