class_name GoldenIO
extends RefCounted
## Reads repo files outside res:// (docs/golden, src/data) for headless tests (editor/CLI only, not in exports).


static func repo_path(rel: String) -> String:
	return ProjectSettings.globalize_path("res://").path_join("..").path_join(rel).simplify_path()


static func json(rel: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(repo_path(rel))
	var v: Variant = JSON.parse_string(text)
	return v if v is Dictionary else {}
