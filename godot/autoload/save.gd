extends Node
## Save autoload (Aşama 25 fills it in): format version and slot paths only for now.
## The TS save format is v12 (src/save/save.ts); the Godot save will read it (rule 8 in CLAUDE.md).

const VERSION: int = 12
const DIR: String = "user://saves/"


func slot_path(slot: String) -> String:
	return DIR + slot + ".json"
