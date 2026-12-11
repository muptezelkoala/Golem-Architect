extends GutTest
## godot/data/*.json must equal src/data/*.json (TS data is the single source until Aşama 26; tools/sync-data).


func test_data_in_sync() -> void:
	var src: String = GoldenIO.repo_path("src/data")
	var files: PackedStringArray = DirAccess.get_files_at(src)
	var n: int = 0
	for f: String in files:
		if not f.ends_with(".json"):
			continue
		n += 1
		var a: String = FileAccess.get_md5(src.path_join(f))
		var b: String = FileAccess.get_md5("res://data/" + f)
		assert_eq(b, a, "godot/data/%s stale: run tools/sync-data" % f)
	assert_gt(n, 20, "src/data has the JSON tables")
	for f: String in DirAccess.get_files_at("res://data"):
		if f.ends_with(".json"):
			assert_true(FileAccess.file_exists(src.path_join(f)), "godot/data/%s has no source in src/data" % f)


func test_every_table_parses() -> void:
	for f: String in DirAccess.get_files_at("res://data"):
		if f.ends_with(".json"):
			assert_false(DataStore.load_json(f.get_basename()).is_empty(), f)
