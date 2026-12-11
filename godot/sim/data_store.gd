class_name DataStore
extends RefCounted
## Loads res://data/<name>.json into Dictionaries (shared by the Data autoload, tests and tools).

const DIR: String = "res://data/"


static func load_json(name: String, cache: Dictionary = {}) -> Dictionary:
	if cache.has(name):
		return cache[name]
	var text: String = FileAccess.get_file_as_string(DIR + name + ".json")
	var parsed: Variant = JSON.parse_string(text)
	var d: Dictionary = parsed if parsed is Dictionary else {}
	if d.is_empty():
		push_error("data: cannot read %s.json" % name)
	cache[name] = d
	return d
