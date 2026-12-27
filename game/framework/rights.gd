class_name OmgRights
extends RefCounted
## Rechteprüfung. Der Server entscheidet; im Solospiel ist alles erlaubt.

## Recht -> Rollen, die es besitzen.
var table: Dictionary = {}
var roles: Dictionary = {1: "owner"}
var strict := false


func define(right: String, allowed: Array) -> void:
	table[right] = allowed


func allowed(peer: int, right: String) -> bool:
	if not strict:
		return true
	var role := str(roles.get(peer, "guest"))
	return role == "owner" or role in table.get(right, [])
