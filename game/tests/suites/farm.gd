extends OmgTest
## Felder: Wachstum, Ernte, Regen, Feuer, Wunder, alte Spielstände und ausgewogener Ertrag.

var _town: OmgModule


func after() -> void:
	if not Omg.world.is_empty():
		Omg.end_world()


func _begin(more: Dictionary = {}) -> void:
	var p := {"seed": 5, "people": 60, "hour": 8.0, "rival": false, "story": false, "creature": false, "rules": {"self_build": false, "births": 0.0, "migration": false, "tales": false, "finds": false}}
	p.merge(more, true)
	Omg.begin_world(p)
	_town = Omg.mod("settlement")


func _set_all(ripe: float, cut := 0.0) -> void:
	for f in _town.fields:
		f.ripe = ripe
		f.cut = cut
		_town.crops.fit(f)


func test_crops_grow_and_get_harvested() -> void:
	_begin()
	ok(_town.fields.size() >= 3, "%d Felder" % _town.fields.size())
	var kinds := {}
	for f in _town.fields:
		kinds[f.kind] = true
	eq(kinds.size(), 3, "alle drei Früchte kommen vor")
	_set_all(0.5)
	near(_town.people.site_work(_town.fields[0].site), OmgFields.LEAN, 0.001, "wachsende Beete geben wenig")
	simulate(60.0)
	ok(_town.fields.all(func(f: Dictionary) -> bool: return f.ripe > 0.53), "nach einer Minute höher")
	_set_all(0.999)
	simulate(30.0)
	ok(_town.fields.all(func(f: Dictionary) -> bool: return f.ripe >= 1.0), "reif")
	near(_town.people.site_work(_town.fields[0].site), OmgFields.RICH, 0.001, "zur Ernte gibt es viel")
	simulate(90.0)
	ok(_town.fields.any(func(f: Dictionary) -> bool: return f.cut > 0.1 or f.ripe < 0.5), "die Bauern ernten")
	_set_all(1.0, 0.9999)
	simulate(5.0)
	ok(_town.fields.all(func(f: Dictionary) -> bool: return f.ripe < 0.05 and f.cut == 0.0), "danach steht das Feld leer")


func test_rain_fire_and_food_miracle() -> void:
	_begin()
	_set_all(0.4)
	var f: Dictionary = _town.fields[0]
	var far: Dictionary = _town.fields[-1]
	Omg.mod("miracles").power = 500.0
	Omg.mod("discovery").reveal(f.at, 60.0)
	Omg.mod("miracles").clouds.append([f.at, 12.0, 15.0])
	simulate(16.0)
	ok(f.ripe > far.ripe + 0.1, "Regen: %.2f statt %.2f" % [f.ripe, far.ripe])
	Omg.mod("miracles").strike(f.at, 30.0, 5.0)
	ok(f.ripe == 0.0 and far.ripe > 0.3, "Feuer vernichtet nur dieses Feld")
	ok(Omg.actions.request("cast", {"kind": "food", "at": f.at}), "Nahrungswunder auf das Feld")
	simulate(0.5)
	eq(f.ripe, 1.0, "es reift auf der Stelle")
	_town.crops.tend(f.at, 2.0, -0.3)
	near(f.cut, 0.3, 0.03, "wer davon frisst, dem Dorf fehlt es")
	_set_all(0.5)
	_town.crops.tend(f.at, 2.0, -0.3)
	near(f.ripe, 0.2, 0.001, "junge Saat wird zurückgeworfen")


func test_the_hand_knows_the_field() -> void:
	_begin()
	var f: Dictionary = _town.fields[0]
	eq(_town.crops.under(f.at + Vector3(6, 0, 5)).get("site", 0), f.site, "Feld unter dem Zeiger")
	ok(_town.crops.under(f.at + Vector3(40, 0, 40)).is_empty() or _town.crops.under(f.at + Vector3(40, 0, 40)).site != f.site, "daneben nicht mehr dieses")


func test_old_worlds_get_crops() -> void:
	_begin()
	var s: Dictionary = _town.save_state().duplicate(true)
	for f in s.fields:
		for k in ["kind", "ripe", "cut"]:
			f.erase(k)
	_town.load_state(s)
	ok(_town.fields.all(func(f: Dictionary) -> bool: return f.kind in OmgFields.KINDS and f.ripe >= 0.0 and f.ripe < 1.0), "alte Felder tragen jetzt Früchte")


## Der Umlauf aus Wachsen und Ernten soll im Mittel so viel geben wie früher das gleichförmige Feld.
func test_yield_stays_balanced() -> void:
	_begin()
	var sum := 0.0
	var n := 0
	for i in 60:
		simulate(20.0)
		for f in _town.fields:
			sum += _town.people.site_work(f.site)
			n += 1
	note("mittlerer Ertrag %.2f" % (sum / n))
	ok(sum / n > 0.85 and sum / n < 1.25, "Ertrag im Mittel %.2f statt früher 1,00" % (sum / n))
