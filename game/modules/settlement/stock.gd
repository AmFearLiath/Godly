class_name OmgStock
extends Node3D
## Sichtbare Vorräte neben dem Lager: Säcke, Stämme und Werksteine. Wie viel dort liegt,
## folgt allein dem Bestand; gespeichert wird nichts. Die Hand kann sich davon nehmen.

const MODEL := ["sack", "trunk", "block"]
const UNIT := [30.0, 8.0, 5.0]          ## Bestand je sichtbarem Stück
const MOST := [30, 21, 36]
const GRAB := [60.0, 16.0, 10.0]        ## so viel hebt die Hand auf einmal
const MASS := [260.0, 520.0, 900.0]
const BIG := [1.7, 1.5, 1.5]
const REACH := 1.7

var _town: OmgModule
var _build: OmgModule
var _draw: OmgInstances
var _piles: Dictionary = {}             ## Dorf * 4 + Ware -> {at, held}


func setup(town: OmgModule, build: OmgModule) -> void:
	_town = town
	_build = build
	if not Omg.is_headless():
		_draw = OmgInstances.new(func(n: String) -> Mesh: return _build.mesh("decor_" + n))
		_draw.far = 260.0
		add_child(_draw)


## Fuß des Stapels einer Ware neben dem Lager.
func spot(town: Dictionary, res: int) -> Transform3D:
	var b: Object = _build.list.get(town.store)
	if b == null:
		return Transform3D(Basis.IDENTITY, Vector3.INF)
	var k: Dictionary = _build.info[b.kind]
	var p: Vector3 = b.at * Vector3(k.w + 2.0, 0, [2.6, -2.9, -0.1][res])
	return Transform3D(b.at.basis, Omg.mod("terrain").on(p.x, p.z))


func refresh() -> void:
	if _draw == null:
		return
	for t in _town.towns:
		var have: PackedFloat32Array = _town.people.stock(t.id)
		for r in 3:
			var at := spot(t, r)
			var key: int = t.id * 4 + r
			var pile: Dictionary = _piles.get_or_add(key, {"at": at, "ids": []})
			var want := mini(ceili(have[r] / UNIT[r]), MOST[r]) if at.origin.is_finite() else 0
			if pile.at != at:
				while pile.ids.size() > 0:
					_draw.remove(pile.ids.pop_back())
				pile.at = at
			while pile.ids.size() > want:
				_draw.remove(pile.ids.pop_back())
			while pile.ids.size() < want:
				var i: int = pile.ids.size()
				pile.ids.append(_draw.add(MODEL[r], at * _place(r, i), Color(0, 0, fposmod(i * 0.618, 1.0), 0)))


## Lage des i-ten Stücks im Stapel.
static func _place(res: int, i: int) -> Transform3D:
	var wob := fposmod(i * 0.754877, 1.0) - 0.5
	match res:
		0:                                  # Säcke, drei Lagen zu 5 × 2
			var level := i / 10
			var n := i % 10
			return Transform3D(Basis(Vector3.UP, wob * 5.0), Vector3((n % 2 - 0.5) * 0.66 + wob * 0.08, level * 0.44, (n / 2 - 2) * 0.56 + (0.2 if level % 2 else 0.0)))
		1:                                  # Stämme als Pyramide 6-5-4-3-2-1
			var row := 0
			while i >= 6 - row:
				i -= 6 - row
				row += 1
			return Transform3D(Basis(Vector3.UP, wob * 0.06), Vector3(wob * 0.16, row * 0.295, (i - (5 - row) * 0.5) * 0.345))
	var n := i % 12                         # Werksteine, drei Lagen zu 3 × 4
	return Transform3D(Basis(Vector3.UP, wob * 0.10), Vector3((n / 4 - 1) * 0.92, (i / 12) * 0.47, (n % 4 - 1.5) * 0.58))


## Stapel, den ein Blickstrahl trifft, sonst -1.
func under(from: Vector3, dir: Vector3) -> int:
	for t in _town.towns:
		var have: PackedFloat32Array = _town.people.stock(t.id)
		for r in 3:
			var at := spot(t, r)
			if have[r] < 1.0 or not at.origin.is_finite():
				continue
			var c := at.origin + Vector3.UP * 0.6
			var along := (c - from).dot(dir)
			if along > 0.0 and (from + dir * along).distance_to(c) < REACH:
				return t.id * 4 + r
	return -1


## Nimmt eine Handvoll vom Stapel; liefert den losen Körper.
func grab(key: int) -> OmgThing:
	var t: Dictionary = _town.town(key / 4)
	var r := key % 4
	if t.is_empty() or r > 2 or not spot(t, r).origin.is_finite():
		return null
	var n: float = minf(_town.people.stock(t.id)[r], GRAB[r])
	if n < 1.0:
		return null
	_town.people.add_stock(t.id, r, -n)
	refresh()
	var x := spot(t, r)
	return Omg.mod("things").make("goods", {"res": r, "amount": n, "from": t.id}, x.translated(Vector3.UP * 1.2))


## Beschreibung eines losen Bündels für `things`.
func loose(d: Dictionary) -> Dictionary:
	var r := int(d.res)
	var s := BoxShape3D.new()
	s.size = [Vector3(0.6, 0.6, 0.55), Vector3(2.2, 0.32, 0.32), Vector3(0.86, 0.46, 0.52)][r] * BIG[r]
	return {"shapes": [[s, Transform3D(Basis.IDENTITY, Vector3(0, s.size.y * 0.5, 0))]], "mass": MASS[r], "volume": MASS[r] / [500.0, 620.0, 2500.0][r],
		"mesh": _build.mesh("decor_" + MODEL[r]) if _draw != null else null, "scale": BIG[r], "hard": 0.5 if r < 2 else 0.9}
