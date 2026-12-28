class_name OmgLivestock
extends RefCounted
## Weidevieh eines Dorfs: zwei Kühe und vier Schafe auf der nächsten freien Wiese. Wo sie stehen, folgt
## allein aus Boden und Bauten; gezeigt werden sie von `fx/meadow.gd`. Gespeichert wird nur, was fehlt.

const HERD := 6
const COWS := 2
const BACK := 7200                      ## Takte, bis ein Jungtier nachgewachsen ist

var gone: Dictionary = {}               ## Dorf -> {Platz: Takt der Rückkehr}
var stamp := 0                          ## zählt Änderungen für die Anzeige


## Plätze der Tiere rund um eine Dorfmitte, Kühe zuerst.
static func spots(mid: Vector3) -> Array[Vector3]:
	var ground := Omg.mod("terrain")
	var build := Omg.mod("structures")
	var flora := Omg.mod("flora")
	var out: Array[Vector3] = []
	var pasture := mid
	for i in 116:
		var dir := Vector2.from_angle(2.4 * i + 0.67)
		var far := 39.0 + float(i % 7) * 3.1 if out.is_empty() else 2.7 + 0.61 * sqrt(float(i))
		var p: Vector3 = (mid if out.is_empty() else pasture) + Vector3(dir.x, 0, dir.y) * far
		if not ground.inside(p.x, p.z) or ground.is_wet(p.x, p.z) or ground.normal(p.x, p.z).y < 0.973 or ground.ground_at("splat", p.x, p.z).g > 0.24:
			continue
		p = ground.on(p.x, p.z)
		if out.any(func(o: Vector3) -> bool: return o.distance_to(p) < 2.73) or not build.near(p, 1.52).is_empty():
			continue
		if flora != null and not flora.around(p, 1.52, "wood").is_empty():
			continue
		if out.is_empty():
			pasture = p
		out.append(p)
		if out.size() >= HERD:
			break
	return out


func here(town: int, slot: int) -> bool:
	return not gone.get(town, {}).has(slot)


## Nächstes Tier im Umkreis: {town, slot, pos} oder leer.
func nearest(towns: Array, at: Vector3, r: float) -> Dictionary:
	var best: Dictionary = {}
	for t in towns:
		if t.center.distance_to(at) > r + 70.0:
			continue
		var all := spots(t.center)
		for i in all.size():
			var d := all[i].distance_to(at)
			if d < r and here(t.id, i):
				r = d
				best = {"town": t.id, "slot": i, "pos": all[i]}
	return best


func take(town: int, slot: int) -> bool:
	if slot < 0 or slot >= HERD or not here(town, slot):
		return false
	gone.get_or_add(town, {})[slot] = Omg.tick + BACK
	stamp += 1
	return true


func tick() -> void:
	for t in gone.keys():
		for s in gone[t].keys():
			if Omg.tick >= gone[t][s]:
				gone[t].erase(s)
				stamp += 1
		if gone[t].is_empty():
			gone.erase(t)
