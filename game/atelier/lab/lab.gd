class_name OmgLab
extends OmgModule
## Rechenkern der Glaskugel nach Vertrag V-05.
##
## Führt Simulationsaufträge mit echten Takten (`Omg.sim_step`, 0,1 s, 4800 Takte je Tag)
## aus, zeichnet Messwerte und Ereignisse als JSONL auf und berechnet eine reproduzierbare
## Prüfsumme über den Endzustand aller Module.

const TICKS_PER_DAY := 4800

## Regeln, bei denen ein kleinerer Wert als Standard den Versuch vereinfacht.
const LOWER_IS_RELAXED := ["hunger", "damage", "miracle_cost", "land_cost", "rival_power", "wildlife"]
## Regeln, bei denen ein größerer Wert als Standard den Versuch vereinfacht.
const HIGHER_IS_RELAXED := ["power_gain", "births", "creature_growth"]


## Liest eine Auftragsdatei (JSON) und gibt `{ok, job, error}` zurück.
static func load_job(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "job": {}, "error": "Datei fehlt: " + path}
	var parsed := OmgContent.parse_json(FileAccess.get_file_as_string(path), path, "lab/job")
	if not parsed.ok or not parsed.data is Dictionary:
		var msg := str(parsed.fault.get("args", {}).get("error", "ungültiges JSON"))
		var line := int(parsed.fault.get("args", {}).get("line", 0))
		return {"ok": false, "job": {}, "error": "%s:%d: %s" % [path, line, msg]}
	return {"ok": true, "job": parsed.data, "error": ""}


## Wahr, wenn kein Modul fehlt und keine Spielregel für den Versuch gelockert wurde.
static func is_real(job: Dictionary, params: Dictionary, without: Array) -> bool:
	if not without.is_empty():
		return false
	if str(Omg.args.get("without", "")).strip_edges() != "":
		return false
	if str(Omg.args.get("modules", "")).strip_edges() != "":
		return false
	if not Omg.config.get_value("core/modules_off", []).is_empty():
		return false
	if bool(job.get("simplified", false)) or bool(job.get("relaxed", false)):
		return false
	var rules: Dictionary = params.get("rules", {})
	if rules.is_empty():
		return true
	var settings: Dictionary = Omg.content.read("worlds/settings")
	for k in rules:
		if not settings.has(k):
			return false
		var std: Variant = settings[k].std
		var v: Variant = rules[k]
		if std is bool:
			if std == true and v == false:
				return false
		elif k in LOWER_IS_RELAXED:
			if float(v) < float(std):
				return false
		elif k in HIGHER_IS_RELAXED:
			if float(v) > float(std):
				return false
	return true


## Führt einen einzelnen Startwert eines Auftrags aus.
## `opts`: `{out, commit, dirty, keep_snapshot}`.
static func run_trial(job: Dictionary, seed_val: Variant, opts: Dictionary = {}) -> Dictionary:
	var worlds := Omg.mod("worlds")
	if worlds == null:
		return {"ok": false, "error": "Modul worlds fehlt"}
	var world_choice: Dictionary = job.get("world", {}).duplicate(true)
	world_choice["seed"] = str(seed_val)
	var more: Dictionary = job.get("more", {}).duplicate(true)
	var params: Dictionary = worlds.params(world_choice, more)

	var without := _effective_without(job)
	var real := is_real(job, params, without)
	var out_path := str(opts.get("out", ""))
	var file: FileAccess = null
	if out_path != "":
		DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
		file = FileAccess.open(out_path, FileAccess.WRITE)
		if file == null:
			return {"ok": false, "error": "Ausgabedatei nicht schreibbar: " + out_path}

	var lines: Array[String] = []
	var emit_line := func(rec: Dictionary) -> void:
		var s := _jsonl(rec)
		lines.append(s)
		if file != null:
			file.store_string(s + "\n")
			file.flush()

	var header := {
		"job": str(job.get("name", "")),
		"seed": _clean_seed(seed_val),
		"commit": str(opts.get("commit", Omg.args.get("commit", ""))),
		"dirty": bool(opts.get("dirty", str(Omg.args.get("dirty", "0")) in ["1", "true"])),
		"digest": Omg.content.digest(),
		"gen": int(params.get("gen", {}).get("v", 0)),
		"api": Omg.API_VERSION,
		"without": without,
		"real": real,
		"started": Time.get_datetime_string_from_system(true),
	}
	emit_line.call(header)

	var prev_speed := Omg.speed
	Omg.speed = 0.0
	var listeners: Array = []
	for ev in job.get("events", []):
		var ev_name := str(ev)
		var cb := func(data: Dictionary) -> void:
			emit_line.call({
				"t": Omg.tick,
				"day": snappedf(float(Omg.tick) / TICKS_PER_DAY, 0.0001),
				"e": ev_name,
				"a": serialize_value(data),
			})
		Omg.events.on(ev_name, cb)
		listeners.append([ev_name, cb])

	var schedule := _build_schedule(job.get("do", []))
	var wanted: Array = job.get("gauges", [])
	var stops: Array = job.get("stop", [])
	var total_ticks := maxi(0, int(round(float(job.get("days", 1.0)) * TICKS_PER_DAY)))
	var sample_every := maxi(1, int(round(float(job.get("every", 0.25)) * TICKS_PER_DAY)))
	var stop_every := mini(sample_every, 240) if not stops.is_empty() else 0

	var t0 := Time.get_ticks_usec()
	Omg.begin_world(params)

	# Anfangsmessung bei Takt 0.
	var g0 := read_gauges(wanted)
	emit_line.call({"t": 0, "day": 0.0, "g": g0})
	var last_sample := 0
	var tick_ids: Array[String] = []
	for m in Omg.modules.ticking():
		tick_ids.append(m.id())
	var cost_sums := PackedInt64Array()
	cost_sums.resize(tick_ids.size())
	var sim_cost := Omg.sim_cost
	var has_schedule := not schedule.is_empty()
	var stop_keys := _stop_gauges(stops)
	var stopped_by: Variant = null

	if has_schedule and schedule.has(0):
		_run_actions(schedule[0])

	var n_mods := tick_ids.size()
	for _step in total_ticks:
		Omg.sim_step()
		for i in n_mods:
			cost_sums[i] += int(sim_cost.get(tick_ids[i], 0))
		var cur_tick := Omg.tick
		if has_schedule and schedule.has(cur_tick):
			_run_actions(schedule[cur_tick])
		var sampled := false
		var cur_g: Dictionary = {}
		if cur_tick % sample_every == 0:
			cur_g = read_gauges(wanted)
			emit_line.call({"t": cur_tick, "day": snappedf(float(cur_tick) / TICKS_PER_DAY, 0.0001), "g": cur_g})
			last_sample = cur_tick
			sampled = true
		if stop_every > 0 and (sampled or cur_tick % stop_every == 0):
			var check_g := cur_g if sampled else read_gauges(stop_keys)
			stopped_by = _check_stops(stops, check_g)
			if stopped_by != null:
				if not sampled:
					emit_line.call({"t": cur_tick, "day": snappedf(float(cur_tick) / TICKS_PER_DAY, 0.0001), "g": read_gauges(wanted)})
					last_sample = cur_tick
				break

	if Omg.tick != last_sample:
		emit_line.call({"t": Omg.tick, "day": snappedf(float(Omg.tick) / TICKS_PER_DAY, 0.0001), "g": read_gauges(wanted)})

	var elapsed := maxf((Time.get_ticks_usec() - t0) / 1000000.0, 0.0001)
	var snap_modules: Dictionary = Omg.saves.snapshot().modules
	var digest := state_digest(snap_modules)
	var kept: Dictionary = bytes_to_var(var_to_bytes(snap_modules)) if bool(opts.get("keep_snapshot", false)) else {}
	var ticks_done := Omg.tick

	Omg.end_world()
	Omg.speed = prev_speed
	for pair in listeners:
		Omg.events.off(pair[0], pair[1])

	var cost_us: Dictionary = {}
	for i in n_mods:
		cost_us[tick_ids[i]] = cost_sums[i]
	var avg_us: Dictionary = {}
	var cost_keys := cost_us.keys()
	cost_keys.sort()
	var sorted_cost: Dictionary = {}
	for k in cost_keys:
		sorted_cost[k] = cost_us[k]
		avg_us[k] = snappedf(float(cost_us[k]) / maxf(float(ticks_done), 1.0), 0.1)

	var footer := {
		"done": true,
		"ticks": ticks_done,
		"days": snappedf(float(ticks_done) / TICKS_PER_DAY, 0.0001),
		"seconds": snappedf(elapsed, 0.001),
		"tps": snappedf(float(ticks_done) / elapsed, 0.1),
		"cost_us": sorted_cost,
		"cost_avg_us": avg_us,
		"state_digest": digest,
		"stopped": stopped_by,
	}
	emit_line.call(footer)
	if file != null:
		file.close()

	return {
		"ok": true,
		"header": header,
		"footer": footer,
		"state_digest": digest,
		"lines": lines,
		"modules": kept,
		"out": out_path,
	}


## Prüfsumme ausschließlich über `snapshot().modules` (ohne Zeitstempel `meta.saved`).
static func state_digest(modules_state: Dictionary) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes(modules_state))
	return h.finish().hex_encode()


## Liest Messwerte der Module: zuerst über `gauges()` (V-04), sonst aus öffentlichen Feldern.
static func read_gauges(wanted: Array = []) -> Dictionary:
	var want_all := wanted.is_empty()
	var want_set := {}
	var prefixes := {}
	for w in wanted:
		var ks := str(w)
		want_set[ks] = true
		var dot := ks.find(".")
		if dot > 0:
			prefixes[ks.substr(0, dot)] = true

	var all: Dictionary = {}
	# V-04: Module mit eigener `gauges()`-Methode haben Vorrang.
	for m in Omg.modules.ordered():
		if m.has_method("gauges"):
			var mg: Variant = m.call("gauges")
			if mg is Dictionary:
				for k in mg:
					all[str(k)] = mg[k]

	if want_all or prefixes.has("people") or prefixes.has("stock") or prefixes.has("fields"):
		_gauges_settlement(all)
	if want_all or prefixes.has("year"):
		_gauges_year(all)
	if want_all or prefixes.has("sky"):
		_gauges_sky(all)
	if want_all or prefixes.has("miracles"):
		_gauges_miracles(all)
	if want_all or prefixes.has("ascent"):
		_gauges_ascent(all)
	if want_all or prefixes.has("faith"):
		_gauges_faith(all)
	if want_all or prefixes.has("alignment"):
		_gauges_alignment(all)
	if want_all or prefixes.has("structures"):
		_gauges_structures(all)
	if want_all or prefixes.has("life"):
		_gauges_life(all)
	if want_all or prefixes.has("wild"):
		_gauges_wild(all)
	if want_all or prefixes.has("chronicle"):
		_gauges_chronicle(all)
	if want_all or prefixes.has("flora"):
		_gauges_flora(all)

	if want_all:
		return all
	var out: Dictionary = {}
	for w in wanted:
		var ks := str(w)
		if all.has(ks):
			out[ks] = all[ks]
	return out


static func _put_if_absent(d: Dictionary, k: String, v: Variant) -> void:
	if not d.has(k):
		d[k] = v


static func _gauges_settlement(out: Dictionary) -> void:
	var s := Omg.mod("settlement")
	if s == null or s.people == null:
		return
	var total := 0
	var own := 0
	var own_towns := 0
	var food := 0.0
	var wood := 0.0
	var stone := 0.0
	var food_all := 0.0
	var wood_all := 0.0
	var stone_all := 0.0
	var hunger_sum := 0.0
	var love_sum := 0.0
	var fear_sum := 0.0
	var belief_sum := 0.0
	for t in s.towns:
		var sum: PackedFloat32Array = s.people.summary(t.id)
		var st: PackedFloat32Array = s.people.stock(t.id)
		var n := int(sum[0])
		total += n
		food_all += st[0]
		wood_all += st[1]
		stone_all += st[2]
		if int(t.get("god", -1)) == 0:
			own += n
			own_towns += 1
			food += st[0]
			wood += st[1]
			stone += st[2]
			hunger_sum += sum[2] * n
			love_sum += sum[3] * n
			fear_sum += sum[4] * n
			belief_sum += sum[5] * n
	var denom := maxf(float(own), 1.0)
	_put_if_absent(out, "people.count", total)
	_put_if_absent(out, "people.own", own)
	_put_if_absent(out, "people.towns", s.towns.size())
	_put_if_absent(out, "people.own_towns", own_towns)
	_put_if_absent(out, "people.hunger", snappedf(hunger_sum / denom, 0.001))
	_put_if_absent(out, "people.love", snappedf(love_sum / denom, 0.001))
	_put_if_absent(out, "people.fear", snappedf(fear_sum / denom, 0.001))
	_put_if_absent(out, "people.belief", snappedf(belief_sum / denom, 0.001))
	_put_if_absent(out, "stock.food", snappedf(food, 0.1))
	_put_if_absent(out, "stock.wood", snappedf(wood, 0.1))
	_put_if_absent(out, "stock.stone", snappedf(stone, 0.1))
	_put_if_absent(out, "stock.food_all", snappedf(food_all, 0.1))
	_put_if_absent(out, "stock.wood_all", snappedf(wood_all, 0.1))
	_put_if_absent(out, "stock.stone_all", snappedf(stone_all, 0.1))
	_put_if_absent(out, "fields.count", s.fields.size())


static func _gauges_year(out: Dictionary) -> void:
	var y := Omg.mod("year")
	if y == null:
		return
	_put_if_absent(out, "year.frost", y.frost.size())
	_put_if_absent(out, "year.famine", y.famine.size())


static func _gauges_sky(out: Dictionary) -> void:
	var sky := Omg.mod("sky")
	if sky == null:
		return
	_put_if_absent(out, "sky.day", int(sky.day))
	_put_if_absent(out, "sky.hour", snappedf(float(sky.hour), 0.01))
	_put_if_absent(out, "sky.season", snappedf(float(sky.season), 0.001))
	_put_if_absent(out, "sky.weather", str(sky.weather))


static func _gauges_miracles(out: Dictionary) -> void:
	var m := Omg.mod("miracles")
	if m == null:
		return
	_put_if_absent(out, "miracles.power", snappedf(float(m.power), 0.1))
	_put_if_absent(out, "miracles.found", m.found.size())


static func _gauges_ascent(out: Dictionary) -> void:
	var a := Omg.mod("ascent")
	if a == null:
		return
	_put_if_absent(out, "ascent.rank", int(a.rank))
	_put_if_absent(out, "ascent.folk", int(a.folk))


static func _gauges_faith(out: Dictionary) -> void:
	var f := Omg.mod("faith")
	if f == null:
		return
	_put_if_absent(out, "faith.foe_power", snappedf(float(f.foe.get("power", 0.0)), 0.1))
	_put_if_absent(out, "faith.foe_awake", 1 if f.foe.get("awake", false) else 0)
	_put_if_absent(out, "faith.foe_beaten", 1 if f.foe.get("beaten", false) else 0)
	_put_if_absent(out, "faith.peace", int(f.parley.peace()))


static func _gauges_alignment(out: Dictionary) -> void:
	var a := Omg.mod("alignment")
	if a == null:
		return
	_put_if_absent(out, "alignment.lean", snappedf(float(a.lean()), 0.001))


static func _gauges_structures(out: Dictionary) -> void:
	var st := Omg.mod("structures")
	if st == null:
		return
	var done := 0
	for b in st.list.values():
		if b.done:
			done += 1
	_put_if_absent(out, "structures.count", st.list.size())
	_put_if_absent(out, "structures.done", done)


static func _gauges_life(out: Dictionary) -> void:
	var l := Omg.mod("life")
	if l == null:
		return
	_put_if_absent(out, "life.count", l.list.size())
	_put_if_absent(out, "life.born", l.book.size())
	var c: OmgCreature = l.own() if not l.list.is_empty() else null
	if c != null:
		_put_if_absent(out, "life.own_health", snappedf(c.health, 0.001))
		_put_if_absent(out, "life.own_hunger", snappedf(float(c.mind.need.get("hunger", 0.0)), 0.001))
		_put_if_absent(out, "life.own_age", snappedf(c.age, 0.01))
		_put_if_absent(out, "life.own_fat", snappedf(c.fat, 0.001))
		_put_if_absent(out, "life.own_might", snappedf(c.might, 0.001))
		_put_if_absent(out, "life.own_bond", snappedf(float(c.mind.mood.get("bond", 0.0)), 0.001))
		_put_if_absent(out, "life.own_moral", snappedf(float(c.mind.moral), 0.001))


static func _gauges_wild(out: Dictionary) -> void:
	var w := Omg.mod("wild")
	if w == null:
		return
	var deer := 0
	var wolves := 0
	for b in w.beasts.values():
		var k := str(b.get("kind", ""))
		if k == "wolf":
			wolves += 1
		elif k in ["deer", "doe"]:
			deer += 1
	_put_if_absent(out, "wild.deer", deer)
	_put_if_absent(out, "wild.wolves", wolves)
	_put_if_absent(out, "wild.herds", w.herds.size())


static func _gauges_chronicle(out: Dictionary) -> void:
	var c := Omg.mod("chronicle")
	if c == null:
		return
	var sagas := 0
	for e in c.list:
		if int(e.get("told", 0)) > 0:
			sagas += 1
	_put_if_absent(out, "chronicle.count", c.list.size())
	_put_if_absent(out, "chronicle.sagas", sagas)


static func _gauges_flora(out: Dictionary) -> void:
	var fl := Omg.mod("flora")
	if fl == null:
		return
	var n := 0
	for b in fl.alive:
		if b > 0:
			n += 1
	_put_if_absent(out, "flora.count", n)


# ---------------------------------------------------------------- Ablauf-Helfer

static func _effective_without(job: Dictionary) -> Array:
	var seen := {}
	var out: Array = []
	for x in job.get("without", []):
		var s := str(x).strip_edges()
		if s != "" and not seen.has(s):
			seen[s] = true
			out.append(s)
	for x in str(Omg.args.get("without", "")).split(",", false):
		var s := x.strip_edges()
		if s != "" and not seen.has(s):
			seen[s] = true
			out.append(s)
	out.sort()
	return out


static func _clean_seed(v: Variant) -> Variant:
	if v is int:
		return v
	if v is float and v == floor(v):
		return int(v)
	var s := str(v).strip_edges()
	return s.to_int() if s.is_valid_int() else s


static func _build_schedule(items: Array) -> Dictionary:
	var out: Dictionary = {}
	for item in items:
		if not item is Dictionary or not item.has("action"):
			continue
		var at := int(item.tick) if item.has("tick") else int(round(float(item.get("day", 0.0)) * TICKS_PER_DAY))
		if not out.has(at):
			out[at] = []
		out[at].append(item)
	return out


static func _run_actions(list: Array) -> void:
	for item in list:
		var action := str(item.action)
		var args: Dictionary = _prepare_args(item.get("args", {}))
		Omg.actions.request(action, args)


static func _prepare_args(raw: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var terrain := Omg.mod("terrain")
	for k in raw:
		var ks := str(k)
		var v: Variant = raw[k]
		if ks in ["at", "pos"]:
			if v is Array and v.size() == 3:
				out[ks] = Vector3(float(v[0]), float(v[1]), float(v[2]))
				continue
			if v is String and terrain != null:
				out[ks] = terrain.place(v)
				continue
		if v is float and is_finite(v) and v == floor(v) and ks in ["id", "slot", "creature", "ref", "town"]:
			out[ks] = int(v)
		else:
			out[ks] = v
	return out


static func _stop_gauges(stops: Array) -> Array:
	var out: Array = []
	for s in stops:
		if s is Dictionary and s.has("gauge"):
			out.append(str(s.gauge))
	return out


static func _check_stops(stops: Array, g: Dictionary) -> Variant:
	for s in stops:
		if not s is Dictionary or not s.has("gauge"):
			continue
		var key := str(s.gauge)
		if not g.has(key):
			continue
		var v: Variant = g[key]
		if s.has("below") and (v is int or v is float) and float(v) < float(s.below):
			return s
		if s.has("above") and (v is int or v is float) and float(v) > float(s.above):
			return s
		if s.has("at_most") and (v is int or v is float) and float(v) <= float(s.at_most):
			return s
		if s.has("at_least") and (v is int or v is float) and float(v) >= float(s.at_least):
			return s
		if s.has("equals") and v == s.equals:
			return s
	return null


## Wandelt Godot-Typen (Vector3, Color, ...) in reine JSON-Werte um.
static func serialize_value(v: Variant) -> Variant:
	match typeof(v):
		TYPE_VECTOR3:
			var p: Vector3 = v
			return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
		TYPE_VECTOR2:
			var p2: Vector2 = v
			return [snappedf(p2.x, 0.01), snappedf(p2.y, 0.01)]
		TYPE_COLOR:
			return "#" + (v as Color).to_html(false)
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k in v:
				d[str(k)] = serialize_value(v[k])
			return d
		TYPE_ARRAY:
			var a: Array = []
			for el in v:
				a.append(serialize_value(el))
			return a
	return v


static func _jsonl(rec: Dictionary) -> String:
	return OmgContent._fmt_inline(rec)
