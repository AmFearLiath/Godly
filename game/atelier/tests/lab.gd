extends OmgTest
## Rechenkern der Glaskugel (V-05): Determinismus nach fremden Welten, JSONL-Ausgabe,
## Eingriffe über Omg.actions, Abbruchbedingungen, real vs. vereinfacht und fünf Aufträge.

const JOBS_DIR := "res://atelier/lab/jobs"

var _tmp_files: Array[String] = []


func after() -> void:
	for f in _tmp_files:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	_tmp_files.clear()


func test_lab_module_and_five_jobs() -> void:
	ok(Omg.mod("atelier_lab") != null, "Modul atelier_lab geladen")
	var files: Array[String] = []
	for f in DirAccess.get_files_at(JOBS_DIR):
		if f.ends_with(".json"):
			files.append(f)
	files.sort()
	ok(files.size() >= 5, "mindestens fünf Aufträge mitgeliefert (%d)" % files.size())
	var worlds := Omg.mod("worlds")
	for f in files:
		var path := JOBS_DIR.path_join(f)
		var loaded := OmgLab.load_job(path)
		ok(loaded.ok, "%s lesbar: %s" % [f, loaded.error])
		var j: Dictionary = loaded.job
		ok(str(j.get("name", "")) != "", "%s hat name" % f)
		ok(str(j.get("question", "")).length() > 10, "%s nennt seine Frage" % f)
		ok(j.get("seeds", []) is Array and not j.get("seeds", []).is_empty(), "%s hat Startwerte" % f)
		ok(float(j.get("days", 0)) > 0.0, "%s hat Spieltage" % f)
		var w: Dictionary = j.get("world", {}).duplicate(true)
		w["seed"] = str(j.seeds[0])
		var params: Dictionary = worlds.params(w, j.get("more", {}))
		ok(params.has("seed") and params.has("id"), "%s geht durch worlds.params()" % f)
		ok(OmgLab.is_real(j, params, j.get("without", [])), "%s ist ein echter Versuch (real=true)" % f)
	note("%d Aufträge geprüft" % files.size())


## Derselbe Auftrag liefert zweimal exakt dieselbe Prüfsumme – auch nach einer anderen Welt dazwischen.
func test_deterministic_after_other_world() -> void:
	var job := {
		"name": "repeat_probe",
		"world": {"map": "random", "people": 80, "year": 8},
		"more": {"hour": 9.0},
		"days": 0.15,
		"every": 0.05,
		"gauges": ["people.count", "people.own", "stock.food", "stock.wood", "sky.season"],
		"events": ["chronicle"],
		"do": [],
		"stop": [],
		"without": [],
	}
	var r1 := OmgLab.run_trial(job, 77, {"keep_snapshot": true})
	ok(r1.ok, "erster Lauf geglückt")

	# Eine andere Welt dazwischen laufen lassen, damit kein Modul Zustand mitschleppt.
	var other_params: Dictionary = Omg.mod("worlds").params({"map": "random", "seed": "99", "people": 80}, {"hour": 14.0})
	Omg.begin_world(other_params)
	for i in 300:
		Omg.sim_step()
	Omg.end_world()

	var r2 := OmgLab.run_trial(job, 77, {"keep_snapshot": true})
	ok(r2.ok, "zweiter Lauf nach Zwischenwelt geglückt")
	eq(r1.state_digest, r2.state_digest, "identische Prüfsumme des Endzustands")
	ok(str(r1.state_digest).length() == 64, "SHA-256-Prüfsumme")
	for id in r1.modules:
		var d := OmgModule.differ(r1.modules[id], r2.modules.get(id))
		ok(d == "", "Modul %s im Endzustand identisch: %s" % [id, d])
	note("Prüfsumme %s (%d Module verglichen)" % [str(r1.state_digest).left(12), r1.modules.size()])


## Prüft JSONL-Kopf, Messzeilen, geplante Eingriffe über Omg.actions, Ereignisse, Fußzeile und Abbruch.
func test_jsonl_actions_events_and_stop() -> void:
	var out_path := Omg.data_dir().path_join("lab_test_%d.jsonl" % Time.get_ticks_usec())
	_tmp_files.append(out_path)
	var job := {
		"name": "action_probe",
		"world": {"map": "random", "people": 80, "year": 8, "awaken": false},
		"more": {"hour": 9.0},
		"days": 0.1,
		"every": 0.05,
		"gauges": ["people.count", "stock.food", "sky.weather", "miracles.power", "life.count", "structures.done"],
		"events": ["weather", "chronicle"],
		"do": [{"tick": 60, "action": "weather", "args": {"kind": "storm"}}],
		"stop": [],
		"without": [],
	}
	var res := OmgLab.run_trial(job, 77, {"out": out_path, "commit": "abc1234", "dirty": false})
	ok(res.ok, "Lauf mit Eingriff und JSONL geglückt")
	ok(FileAccess.file_exists(out_path), "JSONL-Datei geschrieben")

	var raw_lines := FileAccess.get_file_as_string(out_path).strip_edges().split("\n", false)
	ok(raw_lines.size() >= 4, "Kopf, Messzeilen, Ereignis und Fußzeile geschrieben (%d Zeilen)" % raw_lines.size())
	var parsed: Array[Dictionary] = []
	for line in raw_lines:
		var p := OmgContent.parse_json(line, out_path)
		ok(p.ok and p.data is Dictionary, "jede JSONL-Zeile gültiges JSON")
		if p.ok and p.data is Dictionary:
			parsed.append(p.data)

	var head: Dictionary = parsed[0]
	for k in ["job", "seed", "commit", "dirty", "digest", "gen", "api", "without", "real", "started"]:
		ok(head.has(k), "Kopfzeile hat Feld %s" % k)
	eq(head.job, "action_probe", "Kopfzeile nennt Auftrag")
	eq(int(head.seed), 77, "Kopfzeile nennt Startwert")
	eq(head.digest, Omg.content.digest(), "Kopfzeile nennt aktuelle Inhaltsprüfsumme")
	eq(head.real, true, "unveränderter Versuch ist real")
	ok(int(head.gen) >= 1, "Generator-Fassung eingetragen")

	var saw_weather := false
	var saw_storm_gauge := false
	for rec in parsed.slice(1, parsed.size() - 1):
		if rec.get("e") == "weather" and rec.get("a", {}).get("kind") == "storm":
			saw_weather = true
		if rec.has("g") and rec.g.get("sky.weather") == "storm":
			saw_storm_gauge = true
	ok(saw_weather, "Ereignis weather (storm) aus Eingriff protokolliert")
	ok(saw_storm_gauge, "Messwert sky.weather zeigt storm nach Eingriff")

	var foot: Dictionary = parsed[-1]
	eq(foot.get("done"), true, "Fußzeile markiert Abschluss")
	eq(int(foot.get("ticks", 0)), 480, "genau 480 Takte (0,1 Tage) gerechnet")
	ok(float(foot.get("tps", 0.0)) > 0.0, "Takte je Sekunde gemessen")
	ok(foot.get("cost_us", {}) is Dictionary and not foot.cost_us.is_empty(), "Kosten je Modul erfasst")
	eq(str(foot.get("state_digest", "")).length(), 64, "Endzustands-Prüfsumme in Fußzeile")

	# Abbruchbedingung prüft stop[] und beendet vorzeitig.
	var stop_job := job.duplicate(true)
	stop_job["days"] = 2.0
	stop_job["every"] = 0.05
	stop_job["do"] = []
	stop_job["stop"] = [{"gauge": "people.count", "above": 1}]
	var sr := OmgLab.run_trial(stop_job, 77)
	ok(sr.ok, "Abbruch-Lauf geglückt")
	ok(sr.footer.stopped != null, "Abbruchbedingung ausgelöst")
	ok(int(sr.footer.ticks) < 4800, "Lauf wurde vorzeitig beendet (%d Takte)" % int(sr.footer.ticks))


func test_real_vs_simplified_flag() -> void:
	var worlds := Omg.mod("worlds")
	var base_job := {"name": "flag_test", "world": {"map": "random", "people": 80}, "without": []}
	var p_base: Dictionary = worlds.params({"map": "random", "seed": "1", "people": 80})
	eq(OmgLab.is_real(base_job, p_base, []), true, "Standardwelt ohne without ist real")
	eq(OmgLab.is_real(base_job, p_base, ["wild"]), false, "weggenommenes Modul macht Versuch vereinfacht")

	var p_easy: Dictionary = worlds.params({"map": "random", "seed": "1", "people": 80, "hunger": 0.25})
	eq(OmgLab.is_real(base_job, p_easy, []), false, "gelockerter Hunger macht Versuch vereinfacht")

	var p_no_seasons: Dictionary = worlds.params({"map": "random", "seed": "1", "people": 80, "seasons": false})
	eq(OmgLab.is_real(base_job, p_no_seasons, []), false, "abgeschaltete Jahreszeiten machen Versuch vereinfacht")

	var p_hard: Dictionary = worlds.params({"map": "random", "seed": "1", "people": 80, "hunger": 1.5, "mortality": 2})
	eq(OmgLab.is_real(base_job, p_hard, []), true, "strengere Regeln bleiben real")
