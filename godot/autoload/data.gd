extends Node
## Data autoload: read-only game content from res://data/*.json (owned here since Aşama 26; the TS copy is frozen in legacy-ts/src/data).
## Sim code never touches Node APIs; it receives dictionaries from here (or from DataStore in tests).

var _cache: Dictionary = {}


func json(name: String) -> Dictionary:
	return DataStore.load_json(name, _cache)
