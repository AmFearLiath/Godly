extends Node
## Prozess-Einstieg der Glaskugel nach Vertrag V-05:
## `sh tools/godot.sh --headless res://atelier/lab/run.tscn -- atelier job=… seed=… out=…`


func _ready() -> void:
	await get_tree().process_frame
	var job_path := str(Omg.args.get("job", ""))
	if job_path == "":
		print("[FEHLER] Glaskugel: Parameter job= fehlt")
		get_tree().quit(1)
		return
	var loaded := OmgLab.load_job(job_path)
	if not loaded.ok:
		print("[FEHLER] Glaskugel: %s" % loaded.error)
		get_tree().quit(1)
		return
	var job: Dictionary = loaded.job
	var seed_arg := str(Omg.args.get("seed", ""))
	var seed_val: Variant = seed_arg
	if seed_arg == "":
		var seeds: Array = job.get("seeds", [77])
		seed_val = seeds[0] if not seeds.is_empty() else 77
	var out_path := str(Omg.args.get("out", ""))
	var res := OmgLab.run_trial(job, seed_val, {
		"out": out_path,
		"commit": str(Omg.args.get("commit", "")),
		"dirty": str(Omg.args.get("dirty", "0")) in ["1", "true"],
	})
	if not res.ok:
		print("[FEHLER] Glaskugel: %s" % res.get("error", "unbekannt"))
		get_tree().quit(1)
		return
	var f: Dictionary = res.footer
	var tag := "real" if res.header.real else "vereinfacht"
	print("[ok] %s seed=%s: %d Takte (%.2f d) in %.1f s (%.0f tps), %s, digest=%s" % [
		res.header.job,
		str(res.header.seed),
		int(f.ticks),
		float(f.days),
		float(f.seconds),
		float(f.tps),
		tag,
		str(f.state_digest).left(12),
	])
	get_tree().quit(0)
