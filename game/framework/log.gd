class_name OmgLog
extends RefCounted
## Strukturiertes Protokoll mit Ringpuffer für den Inspektor.

const KEEP := 400

var lines: Array[Dictionary] = []
var errors := 0


func info(source: String, text: String) -> void:
	_add("info", source, text)


func warn(source: String, text: String) -> void:
	_add("warn", source, text)
	push_warning("[%s] %s" % [source, text])


func error(source: String, text: String) -> void:
	errors += 1
	_add("error", source, text)
	push_error("[%s] %s" % [source, text])


func _add(level: String, source: String, text: String) -> void:
	lines.append({"ms": Time.get_ticks_msec(), "level": level, "source": source, "text": text})
	if lines.size() > KEEP:
		lines.pop_front()
	if level == "info":
		print("[%s] %s" % [source, text])
