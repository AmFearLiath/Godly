extends Node
## Einstieg. Die eigentliche Arbeit machen die Module; `main` wählt nur die Startart.


func _ready() -> void:
	await get_tree().process_frame
	if Omg.args.has("server"):
		Omg.mod("net").serve()
		return
	var shell := Omg.mod("shell")
	if shell != null:
		shell.open()
