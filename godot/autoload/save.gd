extends Node
## Save autoload (Aşama 25 fills it in): format version and slot paths; Aşama 23.7: the golem's progress (level,
## inventory, gold, pending loot queue; sim/save_model.gd) + time of day (Aşama 23.8) as a JSON slot, written only after the sim step has
## finished (Sim.settle(): no worker tick in flight, thread safety).
## The TS save format is v12 (src/save/save.ts); the Godot save will read it (rule 8 in CLAUDE.md).

const VERSION: int = 12
const DIR: String = "user://saves/"


func slot_path(slot: String) -> String:
	return DIR + slot + ".json"


## Write the golem's progress to a slot (after the running tick completes). Returns OK or the file error.
func save_golem(slot: String) -> Error:
	Sim.settle()
	assert(Sim.readable(), "save while a sim tick is in flight")
	var p: SimEntity = Sim.player()
	if p == null:
		return ERR_UNCONFIGURED
	DirAccess.make_dir_recursive_absolute(DIR)
	var f: FileAccess = FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify({"v": VERSION, "tick": Sim.world.tick, "timeOfDay": DayNight.hour, "golem": SaveModel.golem_to_dict(p)}, "  "))
	f.close()
	return OK


## Read a slot back onto the golem (after the running tick completes).
func load_golem(slot: String) -> Error:
	Sim.settle()
	var p: SimEntity = Sim.player()
	if p == null or not FileAccess.file_exists(slot_path(slot)):
		return ERR_FILE_NOT_FOUND
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	if not d is Dictionary or not (d as Dictionary).has("golem"):
		return ERR_FILE_CORRUPT
	SaveModel.apply_golem(p, d["golem"])
	# Time of day (Aşama 23.8, render only): older slots without it keep the current time.
	if (d as Dictionary).has("timeOfDay"):
		DayNight.hour = fposmod(float(d["timeOfDay"]), 24.0)
	return OK
