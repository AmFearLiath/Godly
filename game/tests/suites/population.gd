extends OmgTest
## Nativer Bevölkerungskern: Alltag, Wirtschaft, Familien, Gerüchte, Sichern, Leistung.

const N := 256


func _world(seed_value := 7) -> Object:
	var p = ClassDB.instantiate("OmgPopulation")
	p.set_seed(seed_value)
	var h := PackedFloat32Array()
	h.resize(N * N)
	for z in N:
		for x in N:
			h[z * N + x] = 5.0 + 2.0 * sin(x * 0.05) * cos(z * 0.04)
	p.set_heights(N, 1.5, -N * 0.75, h)
	p.set_clock(7.0, 480.0)
	return p


## Kleine Siedlung mit `n` Bewohnern um den Ursprung.
func _village(p: Object, n: int, houses := -1) -> void:
	p.set_site(1, 5, 0, 0, 6, 999, 0, 0)
	p.set_site(2, 7, 18, 0, 9, 999, 0, 0)
	p.set_site(3, 6, -25, 10, 7, 999, 0, 0)
	for i in maxi(1, ceili(n / 90.0)):
		p.set_site(10 + i, 2, 40 + 12 * (i % 5), 30 + 14 * (i / 5), 10, 40, 1.0, 0)
		p.set_site(60 + i, 3, -60, 40 - i * 4, 14, 30, 1.0, 0)
		p.set_site(110 + i, 4, -20 + i * 3, -70, 8, 30, 1.0, 0)
	p.set_site(200, 8, 12, -20, 5, 40, 0, 0)
	var r := OmgRng.new(3)
	var hs := houses if houses >= 0 else ceili(n / 4.0)
	for i in hs:
		var a := i * 2.4
		var d := 30.0 + 4.0 * sqrt(i)
		p.set_site(1000 + i, 1, clampf(cos(a) * d, -150, 150), clampf(sin(a) * d, -150, 150), 3, 6, 0, 0)
	p.add_stock(0, 0, n * 6.0)
	p.add_stock(0, 1, 60)
	p.add_stock(0, 2, 40)
	for i in n:
		p.add(0, r.between(-40, 40), r.between(-40, 40), r.between(2, 50), i % 2, r.below(60), r.below(60))


func _run(p: Object, seconds: float) -> void:
	for i in int(seconds * 10):
		p.run(0.1)


func test_daily_life() -> void:
	var p := _world()
	_village(p, 120)
	p.set_focus(0, 0, 500)
	var acts := {}
	for i in 4800:
		p.run(0.1)
		if i % 100 == 0:
			for id in p.ids():
				acts[p.info_i(id)[4]] = true
	for a in [1, 2, 3, 4, 5]:
		ok(acts.has(a), "Tätigkeit %d kommt an einem Tag vor" % a)
	var s: PackedFloat32Array = p.summary(0)
	ok(s[0] >= 115, "nach einem Tag leben noch %d" % s[0])
	ok(s[6] <= 6, "Obdachlose: %d" % s[6])
	var j: PackedInt32Array = p.jobs(0)
	ok(j[1] > 5 and j[2] > 2 and j[3] > 1, "Berufe verteilt: %s" % str(j))


func test_survives_a_year() -> void:
	var p := _world(11)
	_village(p, 100, 45)
	p.set_focus(0, 0, 100)
	var births := 0
	var deaths := 0
	var hungry := 0
	var weddings := 0
	for i in 30:
		_run(p, 480)
		var e: PackedInt32Array = p.take_events()
		for k in range(0, e.size(), 4):
			births += int(e[k] == 1)
			weddings += int(e[k] == 3)
			if e[k] == 2:
				deaths += 1
				hungry += int((e[k + 3] & 255) == 2)
	note("30 Tage: %d Bewohner, %d Geburten, %d Hochzeiten, %d Todesfälle, davon %d verhungert, Nahrung %d" % [p.count(), births, weddings, deaths, hungry, p.stock(0)[0]])
	ok(p.count() >= 80, "Siedlung überlebt ohne Spieler")
	ok(births > 5 and weddings > 3, "Familien entstehen")
	ok(hungry <= deaths / 4 + 1, "Hunger ist nicht die Regel")


## Ein Wunder lässt niemanden festwachsen: Wer draußen unterwegs ist, behält sein Ziel und hält höchstens kurz inne.
func test_miracles_do_not_freeze_people() -> void:
	var p := _world(5)
	_village(p, 100)
	p.set_focus(0, 0, 500)
	_run(p, 1500)
	var walkers: Dictionary = {}
	for k in 3:
		for id in p.ids():
			walkers[id] = p.info_f(id)
		_run(p, 1)
		for id in walkers.keys():
			var f: PackedFloat32Array = p.info_f(id)
			if f.size() == 0 or Vector2(f[0] - walkers[id][0], f[2] - walkers[id][2]).length() < 0.05:
				walkers.erase(id)
	ok(walkers.size() > 15, "%d sind unterwegs" % walkers.size())
	var task: Dictionary = {}
	for id in walkers:
		task[id] = p.info_i(id)[4]
	p.witness(1, 0, 0, 70, 0.9, 0.8, 0.8)
	var kept := 0
	for id in walkers:
		kept += int(p.info_i(id)[4] == task[id])
	eq(kept, walkers.size(), "alle behalten ihre Aufgabe")
	# Zwölf Sekunden lang alle zwei Sekunden ein weiteres Wunder: Wie lange stehen die Leute untätig herum?
	var idle := 0
	var most := 0
	for step in 120:
		if step % 20 == 19:
			p.witness(1, 0, 0, 70, 0.9, 0.8, 0.8)
		p.run(0.1)
		var now := 0
		for id in walkers:
			now += int(p.info_i(id).size() > 0 and p.info_i(id)[4] == 0)
		idle += now
		most = maxi(most, now)
	ok(idle < walkers.size() * 12, "untätig im Schnitt %.1f s, höchstens %d zugleich" % [idle * 0.1 / walkers.size(), most])


func test_opinion_and_rumour() -> void:
	var p := _world(5)
	_village(p, 100)
	p.set_focus(0, 0, 500)
	_run(p, 2400)
	var before: PackedFloat32Array = p.summary(0)
	p.witness(1, 0, 0, 60, 1.0, 1.0, 0.8)
	var after: PackedFloat32Array = p.summary(0)
	ok(after[3] > before[3] + 0.02, "Wohltat hebt die Liebe: %.3f auf %.3f" % [before[3], after[3]])
	ok(after[5] > before[5], "Wunder stärken den Glauben")
	p.witness(2, 0, 0, 60, -1.0, 1.0, 0.5)
	ok(p.summary(0)[4] > after[4], "Grausamkeit weckt Furcht")
	_run(p, 900)
	var hearsay := 0
	for id in p.ids():
		var m: PackedFloat32Array = p.memories(id)
		for k in range(0, m.size(), 5):
			hearsay += int(m[k + 2] > 0)
	ok(hearsay > 5, "Gerüchte verbreiten sich: %d" % hearsay)
	var legend := false
	var e: PackedInt32Array = p.take_events()
	for k in range(0, e.size(), 4):
		legend = legend or e[k] == 6
	ok(legend, "aus einem Ereignis wird eine Legende")


func test_repair() -> void:
	var p := _world(9)
	_village(p, 60)
	p.set_focus(0, 0, 500)
	p.set_site(500, 9, 25, 25, 4, 8, 6.0, 0)
	var t := 0
	while p.site_work(500) > 0 and t < 900:
		_run(p, 1)
		t += 1
	ok(p.site_work(500) <= 0, "Baustelle fertig nach %d s" % t)


func test_paths_avoid_water() -> void:
	var p := _world(3)
	# Ein Fluss trennt Bewohner und Lager, nur eine Furt bleibt offen.
	var strip := PackedFloat32Array()
	strip.resize(8 * 200)
	strip.fill(-3.0)
	p.patch_heights(150, 0, 8, 200, strip)
	p.set_site(1, 7, 80, -80, 5, 99, 0, 0)
	var id: int = p.add(0, -20, -80, 25, 0, 1, 1)
	p.set_focus(0, 0, 900)
	var wet := 0
	var arrived := false
	p.add_stock(0, 0, 50)
	for i in 6000:
		p.run(0.1)
		var f: PackedFloat32Array = p.info_f(id)
		wet += int(f[1] < 0.0)
		if Vector2(f[0], f[2]).distance_to(Vector2(80, -80)) < 8:
			arrived = true
			break
	ok(arrived, "Umweg über die Furt gefunden")
	ok(wet < 5, "nicht durchs Wasser gelaufen: %d" % wet)


func test_save_and_determinism() -> void:
	var a := _world(21)
	_village(a, 80)
	a.set_focus(0, 0, 60)
	_run(a, 30)
	var data: PackedByteArray = a.save()
	var b := _world(1)
	eq(b.load(data), 1, "Stand wird geladen")
	b.set_focus(0, 0, 60)
	eq(b.hash(), a.hash(), "gleicher Zustand")
	eq(b.count(), a.count(), "gleiche Zahl")
	var c := _world(21)
	_village(c, 80)
	c.set_focus(0, 0, 60)
	_run(c, 30)
	eq(c.hash(), a.hash(), "gleiche Saat, gleicher Verlauf")
	data[60] = 255
	data.resize(data.size() - 7)
	eq(b.load(data), 0, "beschädigter Stand wird abgelehnt")
	eq(b.load(PackedByteArray()), 0, "leerer Stand wird abgelehnt")


func test_benchmark() -> void:
	for n in [2000, 10000, 20000]:
		var p := _world(2)
		_village(p, n)
		p.set_focus(0, 0, 40)
		_run(p, 5)
		var t := Time.get_ticks_usec()
		_run(p, 6)
		var ms := (Time.get_ticks_usec() - t) / 60000.0
		var t2 := Time.get_ticks_usec()
		var buf: PackedFloat32Array = p.render(0, 0, 0, 400, 0)
		note("%d Bewohner: %.2f ms je Schritt (10 je Sekunde), Bilddaten %.2f ms für %d Figuren" % [n, ms, (Time.get_ticks_usec() - t2) / 1000.0, buf.size() / 16])
		if n == 10000:
			ok(ms < 12.0, "10000 Bewohner unter 12 ms je Schritt")


## Spielstände aus der Zeit vor dem kurzen Innehalten sind je Bewohner 16 Bytes kürzer und müssen sich weiter laden lassen.
func test_earlier_saves_still_load() -> void:
	var p := _world(5)
	_village(p, 60)
	_run(p, 200)
	var now: PackedByteArray = p.save()
	var size := now.decode_s32(8)
	var count := now.decode_s32(20)
	var head := now.size() - count * size - now.decode_s32(24) * now.decode_s32(12) - now.decode_s32(28) * now.decode_s32(16) - now.decode_s32(32) * 4
	var old := now.slice(0, head)
	old.encode_s32(8, size - 16)
	for i in count:
		old.append_array(now.slice(head + i * size, head + (i + 1) * size - 16))
	old.append_array(now.slice(head + count * size))
	var q := _world(9)
	eq(q.load(old), 1, "alter Stand lässt sich laden")
	eq(q.count(), p.count(), "alle Bewohner da")
	var id: int = p.ids()[7]
	eq(q.info_f(id), p.info_f(id), "gleiche Werte")
	_run(q, 60)
	ok(q.count() > 0, "und das Leben geht weiter")
	eq(_world(3).load(old.slice(0, old.size() - 5)), 0, "beschädigte Stände werden abgelehnt")


## Übergänge im Bild: Kein Bein springt beim Anhalten, niemand dreht sich in einem Bild um, kein Übergang reißt ab.
func test_movements_flow_into_each_other() -> void:
	var p := _world()
	_village(p, 60)
	p.set_focus(0, 0, 500)
	var strides := PackedFloat32Array()
	strides.resize(32)
	strides[1] = 1.275
	strides[2] = 2.779
	for i in [21, 22, 23]:
		strides[i] = 1.192
	var same := PackedInt32Array(range(32))
	p.set_moves(strides, same)
	_run(p, 30.0)
	var last := {}
	var frames := 0
	var spun := 0
	var leaped := 0
	var torn := 0
	var changes := 0
	var jolts := 0
	for i in 1500:
		p.run(0.1)
		for sub in 6:
			p.set_alpha((sub + 1) / 6.0)
			var now := {}
			for body in 3:
				var d: PackedFloat32Array = p.render(0.0, 0.0, 0.0, 4000.0, body)
				for j in range(0, d.size(), 16):
					var key := body * 1000 + int(fposmod(d[j + 14], 1.0) * 256.0)
					now[key] = [Vector2(d[j + 3], d[j + 11]), atan2(d[j + 2], d[j]), int(d[j + 12]), fposmod(d[j + 12], 1.0), d[j + 13], int(d[j + 15]) >> 4]
			for key in now:
				var a: Array = now[key]
				var b: Array = last.get(key, [])
				if b.is_empty() or a[0].distance_to(b[0]) > 0.5:
					continue
				frames += 1
				if absf(angle_difference(a[1], b[1])) > 0.2:
					spun += 1
				# Zählt nur, wenn die laufende oder die ausklingende Bewegung aus Schritten besteht.
				var walks: bool = strides[a[2]] > 0.0 or (a[3] > 0.05 and strides[a[5]] > 0.0)
				if walks and absf(wrapf(a[4] - b[4], -0.5, 0.5)) > 0.08:
					leaped += 1
				if a[2] != b[2] and b[3] > 0.35 and a[5] != b[2]:
					torn += 1
				elif a[2] != b[2] and b[3] > 0.35 and absf(a[3] - (1.0 - b[3])) > 0.2:
					torn += 1
				if a[2] != b[2]:
					changes += 1
				# Tempo dieses Bilds gegen das vorige.
				a.append(a[0].distance_to(b[0]) * 60.0)
				if b.size() > 6 and absf(a[6] - b[6]) > 0.9:
					jolts += 1
			last = now
	note("%d Bilder: %d ruckartige Drehungen, %d Sprünge im Schritt, %d von %d Übergängen reißen ab, %d Rucke im Tempo" % [frames, spun, leaped, torn, changes, jolts])
	eq(spun, 0, "niemand dreht sich ruckartig")
	eq(leaped, 0, "kein Bein springt")
	ok(torn * 12 <= changes, "Übergänge laufen aus: %d von %d reißen ab" % [torn, changes])
	ok(jolts * 10 <= changes, "Anfahren und Anhalten sind weich: %d Rucke" % jolts)
