extends Node
## Drei gleich lange Klänge blenden mit den Gewichten der Gesinnung über.
const SOUNDS:={"map":"basin","tasks":"window","power":"ascent","being":"scales","creature":"breath","chronicle":"unseal"}
var voices: Array[AudioStreamPlayer]=[]


func visit(id: String,first: bool) -> void:
	if DisplayServer.get_name()=="headless": return
	if voices.is_empty():
		for k in ["radiance","twilight","cinders"]:
			var v:=AudioStreamPlayer.new()
			var stream: AudioStreamWAV=load("res://assets/sfx/myth_"+k+".wav").duplicate()
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
			v.stream=stream
			v.bus="Effects"
			add_child(v)
			voices.append(v)
	if first:
		for v in voices:
			v.volume_db=-65.
			v.play()
		set_process(true)
	if SOUNDS.has(id) and Omg.mod("fx"): Omg.mod("fx").ui("myth_"+SOUNDS[id],-10.)


func _process(dt: float) -> void:
	for i in voices.size():
		var v:=voices[i]
		var goal: float=Omg.look.weights[i]
		v.volume_db=lerpf(v.volume_db,-22.+linear_to_db(maxf(goal,.001)),1.-exp(-dt*5.))


func stop() -> void:
	for v in voices: v.stop()
	set_process(false)
