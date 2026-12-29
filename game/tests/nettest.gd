extends Node
## Netztest mit echten Prozessen. role=server oder role=client; siehe tools/netztest.sh.

var net: OmgModule
var log_: Array[String] = []
var bad := 0
var cheated := 0


func ok(cond: bool, what: String) -> void:
	log_.append("%s %s" % ["ok  " if cond else "FEHLER", what])
	if not cond:
		bad += 1


func _ready() -> void:
	net = Omg.mod("net")
	if Omg.args.role == "server":
		await _server()
	elif Omg.args.role == "bot":
		await _bot()
	else:
		await _client()
	print("\n".join(log_))
	print("%s: %d Prüfungen, %d Fehler" % [Omg.args.role + str(Omg.args.get("nr", "")), log_.size(), bad])
	Omg.end_world()
	net.leave()
	get_tree().quit(1 if bad > 0 else 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _server() -> void:
	Omg.begin_world({"id": "genesis", "seed": 11, "creature_kind": "ringel"})
	for i in 600:
		Omg.sim_step()
	# Ein eigenes Wunder steckt schon in der Welt, das zweite kommt im laufenden Spiel dazu.
	Omg.actions.request("miracle_make", {"slot": 1, "def": {"name": "Netzsegen", "radius": 12.0, "effects": [{"do": "heal", "power": 0.4}]}})
	# Ein Vorfall ist im Gang, während die Mitspieler dazukommen.
	ok(Omg.mod("mishaps").force("queue"), "ein Vorfall läuft")
	ok(net.host(int(Omg.args.port), "geheim"), "Server offen")
	var most := 0
	var t0 := Time.get_ticks_msec()
	# Bleibt offen, bis beide Mitspieler fertig sind; auf langsamen Rechnern dauert das länger.
	while Time.get_ticks_msec() - t0 < float(Omg.args.get("sec", "60")) * 1000.0 and not (most == 2 and net._live.is_empty()):
		most = maxi(most, net._live.size())
		if most == 2 and not Omg.mod("miracles").info.has("own2"):
			Omg.actions.request("miracle_make", {"slot": 2, "def": {"name": "Nachzügler", "radius": 10.0, "effects": [{"do": "plant", "n": 3, "what": "berry"}]}})
		await _wait(0.5)
	ok(most == 2, "zwei Spieler gleichzeitig in der Welt (%d)" % most)
	ok(net.stats.denied >= 6, "ungültige Wünsche abgelehnt (%d)" % net.stats.denied)
	var secs: float = net.stats.ticks / 10.0
	log_.append("     Server sendet im Mittel %.1f kB/s je Spieler, Weltübertragung eingerechnet; Takte %d" % [net.stats.out / 1024.0 / secs / 2.0, net.stats.ticks])


func _client() -> void:
	var nr := int(Omg.args.nr)
	net.fake_lag = float(Omg.args.get("lag", "0")) / 1000.0
	await _wait(3.0 + nr * 1.2)
	if nr == 1:
		var why := [""]
		var heard := func(r: String) -> void: why[0] = r
		net.refused.connect(heard)
		# Auf ausgelasteten Rechnern öffnet der Server später; gezählt wird die Antwort, nicht die Uhr.
		var since := Time.get_ticks_msec()
		while why[0] != "password" and Time.get_ticks_msec() - since < 12000:
			net.join("127.0.0.1", int(Omg.args.port), "falsch", "Dieb")
			var asked := Time.get_ticks_msec()
			while why[0] != "password" and Time.get_ticks_msec() - asked < 2000:
				await _wait(0.05)
		net.refused.disconnect(heard)
		ok(why[0] == "password", "falsches Passwort wird abgelehnt (%s)" % why[0])
	var got := [false]
	net.joined.connect(func() -> void:
		got[0] = true
		# drag=<ms> stellt einen langsamen Rechner nach, der beim Aufbau der Welt stockt.
		OS.delay_msec(int(Omg.args.get("drag", "0"))))
	net.lost.connect(func() -> void: ok(false, "Verbindung zum Server gehalten"))
	net.join("127.0.0.1", int(Omg.args.port), "geheim", "Gott %d" % nr)
	var t0 := Time.get_ticks_msec()
	while not got[0] and Time.get_ticks_msec() - t0 < 12000:
		await _wait(0.05)
	ok(got[0], "Welt erhalten nach %d ms, %d kB" % [Time.get_ticks_msec() - t0, net.stats["in"] / 1024])
	if not got[0]:
		return
	await _wait(2.0)
	var base: int = net.stats["in"]
	var from := Time.get_ticks_msec()
	var town := Omg.mod("settlement")
	var touch := Omg.mod("touch")
	var home: Vector3 = town.towns[0].center
	var me: int = Omg.actions.me
	ok(town.people.count() > 100, "Bewohner in der Welt: %d" % town.people.count())
	ok(Omg.mod("mishaps").past.has("twists:queue"), "laufender Vorfall kam mit der Welt: %s" % Omg.mod("mishaps").describe())
	ok(Omg.mod("miracles").info.has("own1") and Omg.loc.text("miracles.kind.own1") == "Netzsegen", "eigenes Wunder des Gastgebers kam mit der Welt")
	var most := 0
	if nr == 1:
		var power: float = Omg.mod("miracles").power
		Omg.actions.request("cast", {"kind": "heal", "at": home})
		await _wait(1.0)
		ok(Omg.mod("miracles").power < power - 20.0, "Wunder wirkt über den Server (%.0f auf %.0f)" % [power, Omg.mod("miracles").power])
		Omg.actions.request("weather", {"kind": "fog"})
		await _wait(1.0)
		ok(Omg.mod("sky").called == "fog", "gerufener Nebel kommt vom Server zurück")
		# Bewohner greifen, tragen, werfen
		var id: int = town.people.pick(home.x, home.z, 60.0)
		var h: Object = touch.hand(me)
		h.live = town.person(id).pos
		h.hold = h.live + Vector3.UP * 6.0
		h.look = [Transform3D(Basis.IDENTITY, h.hold), "pinch"]
		Omg.actions.request("grab", {"type": "person", "id": id, "at": h.live})
		await _wait(1.2)
		ok(touch.held(me) != null and touch.held(me).kind == "person", "Bewohner liegt in der Hand")
		Omg.actions.request("drop", {"v": Vector3(22, 6, 0), "lift": 0.0, "view": 40.0})
		await _wait(0.8)
		ok(touch.held(me) == null, "Wurf losgelassen")
		# Die Kreatur hochheben, tragen und absetzen
		var beast: Object = Omg.mod("life").list.values()[0]
		h.live = beast.pos
		Omg.actions.request("creature_lift", {"id": beast.id})
		await _wait(1.4)
		ok(beast.held == me and beast.air > 0.5, "Kreatur schwebt in der Hand (%.1f m)" % beast.air)
		h.live = beast.pos + Vector3(8, 0, 4)
		await _wait(0.6)
		Omg.actions.request("creature_drop", {"v": Vector3.ZERO, "view": 40.0})
		await _wait(1.4)
		ok(beast.held == 0 and beast.air < 0.01, "und steht wieder")
		# Unerlaubtes
		for w in [["cast", {"kind": "gibtsnicht", "at": home}], ["cast", {"kind": "rain", "at": Vector3(NAN, 0, 0)}], ["impact", {"what": "hit", "id": 1}], ["grab", {"type": 5}], ["drop", {"v": Vector3.ONE}], ["leave", {"who": 1}], ["find_use", {"id": 1, "use": "keep"}], ["weather", {"kind": "blood"}], ["fare", {"id": 1, "fare": "gift"}], ["creature_plan", {"id": beast.id, "plan": "huge"}], ["creature_drop", {"v": Vector3(NAN, 0, 0)}], ["miracle_make", {"slot": 3, "def": {"effects": [{"do": "heal"}]}}]]:
			Omg.actions.request(w[0], w[1])
		for i in 26:
			Omg.actions.request("cast", {"kind": "heal", "at": home})
	else:
		# Der zweite Spieler wirft einen Feuerball ins Dorf und trägt einen Baum.
		await _wait(4.0)
		var gone := _missing()
		var h: Object = touch.hand(me)
		most = touch.hands.size()
		var build := Omg.mod("structures")
		var aim: Vector3 = home
		for id in build.near(home, 50.0):
			if build.list[id].kind == "house":
				aim = build.list[id].at.origin
		h.live = aim
		h.hold = aim + Vector3.UP * 16.0
		h.look = [Transform3D(Basis.IDENTITY, h.hold), "grab"]
		Omg.actions.request("conjure", {"kind": "fireball", "at": h.hold})
		await _wait(1.0)
		ok(touch.held(me) != null, "Feuerball liegt in der Hand")
		Omg.actions.request("drop", {"v": Vector3(0, -20, 0), "lift": 9.0, "view": 40.0})
		await _wait(4.0)
		ok(_missing() > gone, "Feuerball hat auch hier Bauteile zerstört (%d auf %d fehlend)" % [gone, _missing()])
		# Wiedergutmachen: Die Trümmer fliegen auf allen Rechnern an ihren Platz zurück.
		var ruin := 0
		for id in build.near(aim, 8.0):
			if ruin == 0 and build.fallen(id).size() > 0:
				ruin = id
		var low: float = build.whole(ruin)
		Omg.actions.request("mend", {"id": ruin})
		await _wait(5.0)
		ok(ruin > 0 and build.whole(ruin) > low, "Wiederaufbau wirkt über den Server (%.2f auf %.2f)" % [low, build.whole(ruin)])
		# Absichtliche Abweichung: der Server muss sie bemerken und berichtigen.
		Omg.mod("miracles").power += 7.0
		Omg.mod("flora").take(Omg.mod("flora").around(home, 200.0, "wood")[0])
		town.people.add_stock(0, 3, 500.0)          # Waren: Holz ließe vor der Berichtigung einen Baum fallen, also eine vierte Abweichung
		var until_fix := Time.get_ticks_msec() + 8000
		while net.stats.fixed.size() < 3 and Time.get_ticks_msec() < until_fix:
			await _wait(0.1)
		ok(net.stats.fixed.size() == 3, "eingebaute Abweichungen berichtigt: %s" % net.stats.fixed)
		cheated = net.stats.fixes
	await _wait(6.0 - nr * 2.0)
	most = maxi(most, touch.hands.size())
	ok(most >= 2, "Hände beider Spieler bekannt: %d" % most)
	var secs := (Time.get_ticks_msec() - from) / 1000.0
	log_.append("     Empfang %.1f kB/s, Verzögerung eigener Handlungen %s ms, Berichtigungen %s in %d Takten" % [(net.stats["in"] - base) / 1024.0 / secs, net.stats.late, net.stats.fixed, net.stats.ticks])
	ok(Omg.mod("miracles").info.has("own2") and not Omg.mod("miracles").info.has("own3"), "neues Wunder kam an, ein unerlaubtes nicht")
	# Endvergleich: alle Module im selben Takt gegen den Server prüfen.
	var wrong: Dictionary = {}
	var seen: Dictionary = {}
	var until := Time.get_ticks_msec() + 6500
	var before: int = net.stats.fixes
	net.stats["checked"] = {}
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	seen = net.stats.checked
	ok(seen.size() >= 12, "Prüfsummen verglichen für %s" % [seen.keys()])
	ok(net.stats.fixes == before and before == cheated, "keine ungewollte Abweichung (%d, davon eingebaut %d)" % [net.stats.fixes, cheated])


## Mitspieler, der über dem Dorf kreist und einen Bewohner hochhebt; für Bilder und Handtests.
func _bot() -> void:
	net.join("127.0.0.1", int(Omg.args.port), str(Omg.args.get("pass", "")), "Mira")
	await net.joined
	var touch := Omg.mod("touch")
	var home: Vector3 = Omg.mod("settlement").towns[0].center
	var t0 := Time.get_ticks_msec()
	var asked := false
	while net.online() and Time.get_ticks_msec() - t0 < float(Omg.args.get("sec", "25")) * 1000.0:
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		var at := home + Vector3(cos(t * 0.5) * 9.0, 0, sin(t * 0.5) * 9.0)
		var h: Object = touch.hand(Omg.actions.me)
		h.live = at
		h.hold = at + Vector3.UP * 6.0
		h.look = [Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * 4.0), at + Vector3.UP * 8.0), "pinch"]
		if t > 5.0 and not asked:
			asked = true
			Omg.actions.request("grab", {"type": "person", "id": Omg.mod("settlement").people.pick(at.x, at.z, 60.0), "at": at})
		await get_tree().process_frame
	ok(touch.held(Omg.actions.me) != null, "hält einen Bewohner")


func _missing() -> int:
	var n := 0
	for b in Omg.mod("structures").list.values():
		for p in b.pieces:
			if not p.whole:
				n += 1
	return n
