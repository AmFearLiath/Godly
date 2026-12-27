class_name OmgRng
extends RefCounted
## Kleiner, speicherbarer Zufallsgeber (PCG32). Gleiche Saat ergibt auf jedem
## Rechner dieselbe Folge; `state` gehört in den Spielstand.

var state: int = 1


func _init(seed_value: int = 1) -> void:
	state = _mix(seed_value)


static func _mix(v: int) -> int:
	v = (v ^ 0x5DEECE66D) * 6364136223846793005 + 1442695040888963407
	return v ^ ((v >> 31) & 0x1FFFFFFFF)


func u32() -> int:
	var old := state
	state = old * 6364136223846793005 + 1442695040888963407
	var sh18 := (old >> 18) & 0x3FFFFFFFFFFF
	var x := ((sh18 ^ old) >> 27) & 0xFFFFFFFF
	var r := (old >> 59) & 31
	return ((x >> r) | (x << ((-r) & 31))) & 0xFFFFFFFF


## Kommazahl in [0, 1).
func f() -> float:
	return u32() / 4294967296.0


func between(a: float, b: float) -> float:
	return a + (b - a) * f()


## Ganzzahl in [0, n).
func below(n: int) -> int:
	return (u32() * n) >> 32 if n > 0 else 0


func chance(p: float) -> bool:
	return f() < p


## Näherung einer Normalverteilung aus sechs Gleichverteilungen.
func normal(mean: float = 0.0, dev: float = 1.0) -> float:
	var s := 0.0
	for i in 6:
		s += f()
	return mean + (s - 3.0) * 1.41421356 * dev


func pick(list: Array) -> Variant:
	return list[below(list.size())] if not list.is_empty() else null


## Unabhängiger Ableger, etwa für ein einzelnes Lebewesen.
func fork(salt: int) -> OmgRng:
	return OmgRng.new(u32() ^ (salt * 2654435761))
