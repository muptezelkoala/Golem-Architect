extends Node
## Data autoload: read-only game content from res://data/*.json (copied from src/data by tools/sync-data).
## Sim code never touches Node APIs; it receives dictionaries from here (or from DataStore in tests).

var _cache: Dictionary = {}


func json(name: String) -> Dictionary:
	return DataStore.load_json(name, _cache)
