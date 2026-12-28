extends Node
## Testläufer: `sh tools/test.sh [gruppe ...]`. Beendet sich mit der Fehlerzahl.
## `dir=res://…` wählt einen anderen Ordner mit Testreihen.

var _dir := "res://tests/suites"


func _ready() -> void:
	await get_tree().process_frame
	var want: PackedStringArray = str(Omg.args.get("suite", "")).split(",", false)
	_dir = str(Omg.args.get("dir", _dir))
	var bad := 0
	for f in DirAccess.get_files_at(_dir):
		if not f.ends_with(".gd"):
			continue
		var suite := f.get_basename()
		if not want.is_empty() and not suite in want:
			continue
		bad += await _run(suite)
	get_tree().quit(mini(bad, 100))


func _run(suite: String) -> int:
	var script: GDScript = load(_dir.path_join(suite + ".gd"))
	if script == null or not script.can_instantiate():
		print("[FEHLER] %s lässt sich nicht laden" % suite)
		return 1
	var t: OmgTest = script.new()
	add_child(t)
	var t0 := Time.get_ticks_msec()
	var count := 0
	var only := str(Omg.args.get("test", ""))
	for m in t.get_method_list():
		if not m.name.begins_with("test_") or (only != "" and not m.name.contains(only)):
			continue
		t.current = m.name.trim_prefix("test_")
		count += 1
		var before := t.checks
		await t.before()
		await t.call(m.name)
		await t.after()
		if t.checks == before:
			t.failures.append(t.current + ": hat nichts geprüft")
	if not Omg.world.is_empty():
		Omg.end_world()
	print("[%s] %s: %d Tests, %d Prüfungen, %.1f s" % ["ok" if t.failures.is_empty() else "FEHLER", suite, count, t.checks, (Time.get_ticks_msec() - t0) / 1000.0])
	for n in t.notes:
		print("    " + n)
	for x in t.failures:
		print("  - " + x)
	var n := t.failures.size()
	t.queue_free()
	return n
