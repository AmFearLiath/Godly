extends OmgModule
## Mehrspieler mit autoritativem Server.
##
## Der Server rechnet die Welt und verschickt für jeden Takt ein geordnetes Paket mit
## allen Handlungen seit dem letzten Takt. Clients führen dieselben Handlungen im selben
## Takt aus und rechnen selbst weiter. Reihum vergleichen sie Prüfsummen je Modul; weicht
## eines ab, schickt der Server nur dessen Zustand. Clients äußern nur Wünsche, die der
## Server auf Rechte, Häufigkeit und Plausibilität prüft.

signal joined
signal refused(reason: String)
signal lost
signal players_changed

const PROTOCOL := 1
const PORT := 27420
const CHECK_EVERY := 4                  ## Takte zwischen zwei Prüfsummen
const HAND_HZ := 20.0
const WISH_LIMIT := 4096                ## Bytes je Client-Paket
const COLORS := [Color("#6fd3ff"), Color("#ffb648"), Color("#b58cff"), Color("#7be08a"), Color("#ff7d9c"), Color("#f2f2a0")]

var mode := ""                          ## "", server, client
var players: Dictionary = {}            ## Kennung -> {name, role, color}
var stats := {"in": 0, "out": 0, "fixes": 0, "fixed": {}, "denied": 0, "late": [], "ticks": 0}
## Künstliche Verzögerung in Sekunden, nur für Prüfungen.
var fake_lag := 0.0

var _peer: ENetMultiplayerPeer
var _pass := ""
var _name := ""
var _salts: Dictionary = {}
var _open: Array = []
var _fresh: Array[int] = []             ## warten auf die Welt
var _live: Array[int] = []              ## bekommen Taktpakete
var _pending: Array = []
var _needs: Dictionary = {}             ## Kennung -> Module, die berichtigt werden sollen
var _buckets: Dictionary = {}
var _faults: Dictionary = {}
var _queue: Array = []
var _seq := 0
var _asked: Dictionary = {}
var _hand_due := 0.0
var _held_back: Array = []
var _views: Dictionary = {}
var _entering := false
var _console: Thread


func setup() -> void:
	for r in ["act", "miracle"]:
		Omg.rights.define(r, ["member", "admin"])
	Omg.events.define("player_joined", {"id": TYPE_INT, "name": TYPE_STRING})
	Omg.events.define("player_left", {"id": TYPE_INT, "name": TYPE_STRING})
	Omg.actions.define("leave", func(e: Dictionary, _w: int) -> void: Omg.mod("touch").leave(int(e.who)), {"world": true})
	# Vor jeder Weltübertragung verwerfen alle zugleich ihre Wegfelder, denn die stecken nicht im Zustand.
	Omg.actions.define("resync", func(_e: Dictionary, _w: int) -> void: Omg.mod("settlement").people.forget_ways(), {"world": true})
	Omg.tools.add_command("net", "net.command", func(_a: Array) -> String: return "%s %s\n%s" % [mode, players, stats])
	Omg.tools.add_command("kick", "net.command.kick", func(a: Array) -> String:
		if mode == "server" and a.size() > 0 and players.has(int(a[0])):
			_refuse(int(a[0]), "kicked")
		return str(players.keys()))


func start() -> void:
	Omg.actions.running.connect(_on_running)
	Omg.stepping.connect(_on_step)


func online() -> bool:
	return mode != ""


# ---------------------------------------------------------------- Verbinden

## Öffnet die laufende Welt für Mitspieler.
func host(port := PORT, password := "", name_ := "Host", most := 16) -> bool:
	leave()
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_server(port, most, 3)
	if err != OK:
		_peer = null
		Omg.log.warn("net", "Server startet nicht auf Port %d (%s)" % [port, error_string(err)])
		return false
	mode = "server"
	Omg.shared = true
	_pass = password
	Omg.rights.strict = true
	Omg.rights.roles = {1: "owner"}
	players = {}
	if not Omg.is_headless():
		players[1] = {"name": name_, "role": "owner", "color": COLORS[0]}
	_wire()
	Omg.log.info("net", "Server offen auf Port %d" % port)
	return true


func join(address: String, port := PORT, password := "", name_ := "Gott") -> bool:
	leave()
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_client(address, port, 3) != OK:
		_peer = null
		return false
	mode = "client"
	_pass = password
	_name = name_
	_wire()
	get_tree().create_timer(12.0).timeout.connect(_give_up.bind(_peer))
	return true


## Kommt binnen der Frist keine Welt an, gilt der Server als nicht erreichbar.
func _give_up(which: ENetMultiplayerPeer) -> void:
	if which == _peer and mode == "client" and Omg.authority:
		leave()
		refused.emit("unreachable")


func _wire() -> void:
	stats = {"in": 0, "out": 0, "fixes": 0, "fixed": {}, "denied": 0, "late": [], "ticks": 0}
	_peer.peer_connected.connect(_on_peer)
	_peer.peer_disconnected.connect(_on_gone)


func leave() -> void:
	if _peer != null:
		_peer.close()
	_peer = null
	mode = ""
	players = {}
	for a in [_open, _fresh, _live, _pending, _queue, _held_back]:
		a.clear()
	for d in [_salts, _needs, _buckets, _faults, _asked]:
		d.clear()
	for v in _views.values():
		v.queue_free()
	_views.clear()
	Omg.authority = true
	Omg.shared = false
	Omg.gate = Callable()
	Omg.actions.me = 1
	Omg.actions.transport = Callable()
	Omg.rights.strict = false


func world_end() -> void:
	if online() and not _entering:
		leave()


func _on_peer(id: int) -> void:
	if mode == "server":
		_open.append(id)
		_salts[id] = Crypto.new().generate_random_bytes(16).hex_encode()
		_send(id, ["salt", _salts[id], PROTOCOL])


func _on_gone(id: int) -> void:
	if mode == "client":
		var inside := not Omg.authority
		leave()
		if inside:
			lost.emit()
		else:
			refused.emit("unreachable")
		return
	_open.erase(id)
	_live.erase(id)
	_fresh.erase(id)
	_salts.erase(id)
	_needs.erase(id)
	if players.has(id):
		var n: String = players[id].name
		players.erase(id)
		Omg.actions.run("leave", {"who": id}, 0)
		Omg.events.send("player_left", {"id": id, "name": n})
		_tell_players()


## Kennungen aller offenen Verbindungen.
func multiplayer_ids() -> Array:
	return _open


## Module und Fassungen beider Seiten müssen passen, sonst rechnen sie verschieden.
func _fingerprint() -> int:
	var list: Array = []
	for m: OmgModule in Omg.modules.ordered():
		if m.manifest.get("side", "both") == "both":
			list.append("%s %s" % [m.id(), m.manifest.version])
	list.sort()
	return hash(list)


func _secret(salt: String) -> String:
	return (salt + _pass).sha256_text()


func _refuse(id: int, reason: String) -> void:
	Omg.log.info("net", "Spieler %d abgelehnt: %s" % [id, reason])
	_send(id, ["no", reason])
	# Erst zustellen, dann trennen.
	get_tree().create_timer(0.4).timeout.connect(func() -> void: if _peer != null and mode == "server" and id in multiplayer_ids(): _peer.disconnect_peer(id))


func _tell_players() -> void:
	players_changed.emit()
	for id in _live:
		_send(id, ["who", players])


# ---------------------------------------------------------------- Pakete

func _send(to: int, what: Array, loose := false) -> void:
	if _peer == null or _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	var b := var_to_bytes(what)
	_peer.set_target_peer(to)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED if loose else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	_peer.transfer_channel = 1 if loose else 0
	_peer.put_packet(b)
	stats.out += b.size()


func _process(delta: float) -> void:
	if _peer == null:
		return
	_peer.poll()
	while _peer != null and _peer.get_available_packet_count() > 0:
		var from := _peer.get_packet_peer()
		var raw := _peer.get_packet()
		stats["in"] += raw.size()
		if mode == "server" and raw.size() > WISH_LIMIT:
			_fault(from, "size")
			continue
		var p: Variant = bytes_to_var(raw)
		if not p is Array or p.is_empty() or not p[0] is String:
			if mode == "server":
				_fault(from, "format")
			continue
		if fake_lag > 0.0:
			_held_back.append([Time.get_ticks_msec() + int(fake_lag * 1000.0), from, p])
		else:
			_receive(from, p)
	while _held_back.size() > 0 and _held_back[0][0] <= Time.get_ticks_msec():
		var h: Array = _held_back.pop_front()
		_receive(h[1], h[2])
	_hand_due -= delta
	if _hand_due <= 0.0 and online():
		_hand_due = 1.0 / HAND_HZ
		_share_hands()
	if not Omg.is_headless():
		_draw_hands(delta)


func _receive(from: int, p: Array) -> void:
	if mode == "server":
		_from_client(from, p)
	elif mode == "client" and from == 1:
		_from_server(p)


# ---------------------------------------------------------------- Server

func _fault(id: int, why: String) -> void:
	stats.denied += 1
	_faults[id] = int(_faults.get(id, 0)) + 1
	if _faults[id] == 40:
		_refuse(id, "faults")
	elif why != "":
		_send(id, ["x", why])


func _from_client(id: int, p: Array) -> void:
	match p[0]:
		"hello":
			if not _salts.has(id) or p.size() < 2 or not p[1] is Dictionary:
				return
			var d: Dictionary = p[1]
			var salt: String = _salts[id]
			_salts.erase(id)
			if d.get("proto") != PROTOCOL:
				return _refuse(id, "protocol")
			if d.get("mods") != _fingerprint():
				return _refuse(id, "mods")
			if d.get("pass") != _secret(salt):
				return _refuse(id, "password")
			var n := str(d.get("name", "")).strip_edges().left(20)
			players[id] = {"name": n if n != "" else "Gott %d" % id, "role": "member", "color": COLORS[players.size() % COLORS.size()]}
			Omg.rights.roles[id] = "member"
			_fresh.append(id)
		"w":
			if p.size() < 3 or not p[1] is String or not p[2] is Dictionary or not id in _live:
				return _fault(id, "format")
			_wish(id, p[1], p[2])
		"h":
			if id in _live and p.size() == 5 and p[1] is Vector3 and p[2] is Vector3 and p[3] is Transform3D and p[4] is String and p[1].is_finite() and p[2].is_finite() and p[3].is_finite():
				var h: Object = Omg.mod("touch").hand(id)
				h.active = true
				h.live = p[1].limit_length(8000.0)
				h.hold = p[2].limit_length(8000.0)
				h.look = [p[3], p[4].left(12)]
		"need":
			if id in _live and p.size() == 2 and p[1] is String and Omg.mod(p[1]) != null:
				if not _needs.has(id):
					_needs[id] = []
				if not p[1] in _needs[id]:
					_needs[id].append(p[1])


func _wish(id: int, action: String, args: Dictionary) -> void:
	var a: Dictionary = Omg.actions.table.get(action, {})
	if a.is_empty() or a.get("world", false):
		return _fault(id, "unknown")
	if not Omg.rights.allowed(id, str(a.get("right", "owner"))):
		return _fault(id, "right")
	# Guthabenprinzip: kurze Häufung ist erlaubt, Dauerfeuer nicht.
	var key := "%d %s" % [id, action]
	var now := Time.get_ticks_msec() / 1000.0
	var rate: float = a.get("rate", 5.0)
	var b: Array = _buckets.get(key, [rate, now])
	b = [minf(b[0] + (now - b[1]) * rate, maxf(rate, 2.0)), now]
	_buckets[key] = b
	if b[0] < 1.0:
		return _fault(id, "rate")
	b[0] -= 1.0
	if a.has("check") and not a.check.call(args, id):
		return _fault(id, "check")
	Omg.actions.run(action, args, id)


func _on_running(action: String, args: Dictionary, who: int) -> void:
	if mode == "server" and _live.size() + _fresh.size() > 0:
		_pending.append([action, args.duplicate(true), who])


func _on_step(tick: int) -> void:
	if mode != "server":
		return
	stats.ticks += 1
	if tick % 10 == 0:
		# Einzelne Fehlgriffe verjähren; nur Dauerverstöße führen zum Rauswurf.
		for id in _faults:
			_faults[id] = maxi(_faults[id] - 2, 0)
	if _fresh.size() > 0 or _needs.values().any(func(l: Array) -> bool: return "settlement" in l):
		Omg.actions.run("resync", {}, 0)
	var spots: Dictionary = {}
	var touch := Omg.mod("touch")
	for id in touch.hands:
		if touch.hands[id].active:
			spots[id] = touch.hands[id].spot
	var check: Array = []
	if tick % CHECK_EVERY == 0 and _live.size() > 0:
		var list := _synced()
		var m: OmgModule = list[(tick / CHECK_EVERY) % list.size()]
		check = [m.id(), m.sync_hash()]
	for id in _live:
		var fix: Dictionary = {}
		for n in _needs.get(id, []):
			var raw := var_to_bytes(Omg.mod(n).sync_state())
			fix[n] = [raw.size(), raw.compress(FileAccess.COMPRESSION_ZSTD)]
		_needs.erase(id)
		_send(id, ["t", tick, _pending, spots, check, fix, Omg.speed])
	for id in _fresh.duplicate():
		_fresh.erase(id)
		var snap := Omg.saves.snapshot()
		var extra: Dictionary = {}
		for m in _synced():
			if m.sync_extra():
				extra[m.id()] = m.sync_state()
		var raw := var_to_bytes(snap)
		_send(id, ["world", id, raw.compress(FileAccess.COMPRESSION_ZSTD), raw.size(), extra, players])
		_live.append(id)
		_send(id, ["t", tick, [], spots, [], {}, Omg.speed])
		Omg.events.send("player_joined", {"id": id, "name": players[id].name})
		_tell_players()
	_pending = []
	_stream_things()


func _synced() -> Array[OmgModule]:
	return Omg.modules.ordered().filter(func(m: OmgModule) -> bool: return m.manifest.get("side", "both") == "both" and not m.save_state_empty())


## Lage aller bewegten Körper, in Paketen unter der üblichen Paketgröße.
func _stream_things() -> void:
	if _live.is_empty():
		return
	var f := PackedFloat32Array()
	for t: OmgThing in Omg.mod("things").list:
		if not is_instance_valid(t) or t.sleeping and not t.held:
			continue
		var q := t.global_basis.get_rotation_quaternion()
		var p := t.global_position
		var v := t.linear_velocity
		f.append_array([t.id, p.x, p.y, p.z, q.x, q.y, q.z, q.w, v.x, v.y, v.z])
		if f.size() >= 11 * 27:
			for id in _live:
				_send(id, ["b", f], true)
			f = PackedFloat32Array()
	if f.size() > 0:
		for id in _live:
			_send(id, ["b", f], true)


# ---------------------------------------------------------------- Client

func _from_server(p: Array) -> void:
	match p[0]:
		"salt":
			_send(1, ["hello", {"proto": PROTOCOL, "mods": _fingerprint(), "name": _name, "pass": _secret(p[1])}])
		"no":
			var why: String = p[1]
			leave()
			refused.emit(why)
		"world":
			_enter(p)
		"t":
			_queue.append(p)
		"who":
			players = p[1]
			players_changed.emit()
		"x":
			stats.denied += 1
		"hs":
			var touch := Omg.mod("touch")
			for id in p[1]:
				if id != Omg.actions.me and not Omg.world.is_empty():
					var h: Object = touch.hand(id)
					h.active = true
					h.live = p[1][id][0]
					h.hold = p[1][id][1]
					h.look = p[1][id][2]
		"b":
			_move_things(p[1])


func _enter(p: Array) -> void:
	_entering = true
	Omg.authority = false
	Omg.shared = true
	Omg.actions.me = p[1]
	Omg.actions.transport = func(action: String, args: Dictionary) -> void:
		_asked[action] = Time.get_ticks_msec()
		_send(1, ["w", action, args])
	Omg.gate = _next_tick
	players = p[5]
	Omg.saves.restore(bytes_to_var((p[2] as PackedByteArray).decompress(p[3], FileAccess.COMPRESSION_ZSTD)))
	for m in p[4]:
		Omg.mod(m).sync_apply(p[4][m])
	_entering = false
	joined.emit()


## Vom Kern vor jedem Takt gefragt: führt das nächste Paket aus, falls es da ist.
func _next_tick() -> bool:
	if _queue.is_empty():
		return false
	var p: Array = _queue.pop_front()
	if p[1] != Omg.tick + 1:
		Omg.log.warn("net", "Takt %d erwartet, %d erhalten" % [Omg.tick + 1, p[1]])
	for c in p[2]:
		if c[2] == Omg.actions.me and _asked.has(c[0]):
			stats.late.append(Time.get_ticks_msec() - int(_asked[c[0]]))
			_asked.erase(c[0])
		Omg.actions.run(c[0], c[1], c[2])
	var touch := Omg.mod("touch")
	for id in p[3]:
		var h: Object = touch.hand(id)
		h.active = true
		h.spot = p[3][id]
	if p[4].size() == 2 and Omg.mod(p[4][0]) != null and Omg.mod(p[4][0]).sync_hash() != p[4][1]:
		_send(1, ["need", p[4][0]])
	for m in p[5]:
		var state: Dictionary = bytes_to_var((p[5][m][1] as PackedByteArray).decompress(p[5][m][0], FileAccess.COMPRESSION_ZSTD))
		stats.fixes += 1
		if Omg.args.has("netdebug"):
			print("Abweichung ", m, OmgModule.differ(Omg.mod(m).sync_state(), state))
		stats.fixed[m] = int(stats.fixed.get(m, 0)) + 1
		Omg.mod(m).sync_apply(state)
	stats.ticks += 1
	# Rückstand sanft aufholen, ohne zu springen.
	Omg.speed = maxf(float(p[6]), 0.1) * (1.0 + 0.2 * maxf(_queue.size() - 1.0, 0.0))
	return true


func _move_things(f: PackedFloat32Array) -> void:
	var things := Omg.mod("things")
	var mine: OmgThing = Omg.mod("touch").held(Omg.actions.me)
	for i in f.size() / 11:
		var k := i * 11
		var t: OmgThing = things.by_id(int(f[k]))
		if t == null or t == mine:
			continue
		var at := Vector3(f[k + 1], f[k + 2], f[k + 3])
		var q := Quaternion(f[k + 4], f[k + 5], f[k + 6], f[k + 7]).normalized()
		var far := t.global_position.distance_to(at)
		var share := 1.0 if far > 4.0 else 0.35
		t.global_transform = Transform3D(Basis(t.global_basis.get_rotation_quaternion().slerp(q, share)), t.global_position.lerp(at, share))
		t.linear_velocity = Vector3(f[k + 8], f[k + 9], f[k + 10])


# ---------------------------------------------------------------- Hände der Mitspieler

func _share_hands() -> void:
	if Omg.world.is_empty():
		return
	var touch := Omg.mod("touch")
	if mode == "client":
		var h: Object = touch.hands.get(Omg.actions.me)
		if h != null and h.look.size() == 2:
			_send(1, ["h", h.live, h.hold, h.look[0], h.look[1]], true)
		return
	var all: Dictionary = {}
	for id in touch.hands:
		var h: Object = touch.hands[id]
		if h.active and h.look.size() == 2:
			all[id] = [h.live, h.hold, h.look]
	if all.size() > 0:
		for id in _live:
			_send(id, ["hs", all], true)


func _draw_hands(delta: float) -> void:
	var touch := Omg.mod("touch")
	for id in _views.keys():
		if not touch.hands.has(id) or Omg.world.is_empty():
			_views[id].queue_free()
			_views.erase(id)
	for id in touch.hands:
		var h: Object = touch.hands[id]
		if id == Omg.actions.me or h.look.size() != 2:
			continue
		if not _views.has(id):
			_views[id] = _make_view(players.get(id, {}))
		var v: Node3D = _views[id]
		var to: Transform3D = h.look[0]
		v.global_transform = v.global_transform.interpolate_with(to, 1.0 - exp(-delta * 16.0)) if v.global_position.distance_to(to.origin) < 400.0 else to
		v.get_meta("pose").toward(h.look[1] if OmgHandPose.POSES.has(h.look[1]) else "rest", 1.0 - exp(-delta * 12.0))


func _make_view(who: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)
	var b := OmgBody.make("res://assets/bodies/hand.res")
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/skin.gdshader")
	m.set_shader_parameter("skin_n", OmgMaterials.tex("skin_n"))
	m.set_shader_parameter("noise_tex", OmgMaterials.tex("noise"))
	b.view.material_override = m
	n.add_child(b)
	n.set_meta("pose", OmgHandPose.new(b))
	var l := Label3D.new()
	l.text = str(who.get("name", ""))
	l.modulate = who.get("color", Color.WHITE)
	l.outline_size = 10
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true
	l.no_depth_test = true
	l.render_priority = 5
	l.outline_render_priority = 4
	l.font_size = 40
	l.pixel_size = 0.0009
	l.position = Vector3(0, 1.0, 0)
	n.add_child(l)
	return n


# ---------------------------------------------------------------- Eigenständiger Server

## Startet ohne Bild: godot --headless -- server port=27420 pass=... slot=server people=200
func serve() -> void:
	var a: Dictionary = Omg.args
	var slot := str(a.get("slot", "server")).validate_filename()
	if FileAccess.file_exists(Omg.saves.path(slot)) and Omg.saves.load_slot(slot):
		Omg.log.info("net", "Welt %s geladen, Takt %d" % [slot, Omg.tick])
	else:
		Omg.begin_world({"id": "genesis", "people": int(a.get("people", "200"))})
	if not host(int(a.get("port", str(PORT))), str(a.get("pass", "")), str(a.get("name", "Server")), int(a.get("most", "16"))):
		get_tree().quit(2)
		return
	var t := Timer.new()
	t.wait_time = float(a.get("autosave", "300"))
	t.timeout.connect(func() -> void: Omg.saves.save(slot))
	add_child(t)
	t.start()
	get_tree().auto_accept_quit = false
	set_meta("slot", slot)
	_console = Thread.new()
	_console.start(_listen)


## Liest Befehle von der Eingabe des Servers: save, stop, kick und alle Werkzeugbefehle.
func _listen() -> void:
	while true:
		var line := OS.read_string_from_stdin(256).strip_edges()
		if line == "":
			return      # Eingabe geschlossen, etwa bei einem Dienst ohne Konsole
		_order.call_deferred(line)
		if line == "stop":
			return


func _order(line: String) -> void:
	match line:
		"save": print("gespeichert: %s" % Omg.saves.save(get_meta("slot")))
		"stop": _shut()
		_: print(Omg.tools.run(line))


func _shut() -> void:
	Omg.saves.save(get_meta("slot"))
	Omg.log.info("net", "Server beendet, Welt %s gesichert" % get_meta("slot"))
	if _console != null and _console.is_started() and not _console.is_alive():
		_console.wait_to_finish()
	Omg.end_world()
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and has_meta("slot"):
		_shut()
