class_name OmgCampaignTest
extends OmgTest
## Gemeinsame Mittel der Reihen `campaign` und `chapters`: Kapitelwelt beginnen, Schritte über Ereignisse erfüllen.

var _camp: OmgCampaign
var _q: OmgModule
var _town: OmgModule


func before() -> void:
	_camp = Omg.mod("campaign")
	_q = Omg.mod("quests")
	_town = Omg.mod("settlement")
	_camp.progress = {"v": 1, "at": "", "done": {}}


func after() -> void:
	if not Omg.world.is_empty():
		Omg.end_world()
	_camp.progress = {"v": 1, "at": "", "done": {}}
	for f in ["campaign.dat", "campaign.dat.bak", "campaign.dat.tmp"]:
		DirAccess.remove_absolute(Omg.data_dir().path_join(f))


func _enter(id: String, more := {}) -> void:
	if not Omg.world.is_empty():
		Omg.end_world()
	var p: Dictionary = _camp.params(id, more)
	p.arrival = false
	p.merge({"id": "genesis", "story": true, "creature_kind": OmgGenome.FIRST, "creature_name": "Test"})
	Omg.begin_world(p)


## Erfüllt den laufenden Schritt über echte Ereignisse; Prüfungen gelten hier als bestanden.
func _pass(id: String) -> void:
	var s: Dictionary = _q.data[id].steps[_q.open[id].step]
	if not s.has("event"):
		return _q._advance(id)
	for i in 1 if s.has("sum") else int(s.n):
		Omg.events.send(s.event, _sample(s, float(s.n)))


func _sample(s: Dictionary, amount: float) -> Dictionary:
	var out := {}
	var schema: Dictionary = Omg.events.schemas[s.event].fields
	for k in schema:
		out[k] = type_convert(0, schema[k])
	for k in s.get("where", {}):
		out[k] = s.where[k][0] if s.where[k] is Array else s.where[k]
	if s.has("sum"):
		out[s.sum] = amount
	if out.has("god"):
		out.god = 0
	return out
