extends SceneTree
## Görev 20h visual check, tier comparison (tools/visual-check): for every <world>_low_<spot>.png in DIR with a
## <world>_high_<spot>.png, the mean colour difference (debug/visual_stats.gd frame_diff, 160 x 100) must reach MIN_DIFF on the
## world spots (Low and High must look different). Prints GOLEM_VISUAL_CMP lines + GOLEM_VISUAL_CMP_DONE ok|fail N.
##   godot --headless --path godot -s ../tools/visual_compare.gd -- DIR

const MIN_DIFF: float = 0.012


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var dir: String = a[0] if a.size() > 0 else "user://visual"
	var probe: GDScript = load("res://debug/visual_stats.gd")
	var fails: int = 0
	var pairs: int = 0
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".png") or not "_low_" in f or f.ends_with("_map.png"):
			continue
		var hi: String = f.replace("_low_", "_high_")
		if not FileAccess.file_exists(dir.path_join(hi)):
			continue
		var d: float = probe.call("frame_diff", Image.load_from_file(dir.path_join(f)), Image.load_from_file(dir.path_join(hi)))
		pairs += 1
		var ok: bool = d >= MIN_DIFF
		if not ok:
			fails += 1
		print("GOLEM_VISUAL_CMP %s %s diff=%.4f min=%.4f" % ["ok" if ok else "fail", f.replace("_low_", "_"), d, MIN_DIFF])
	if pairs == 0:
		fails += 1
		print("GOLEM_VISUAL_CMP fail no low/high pairs in " + dir)
	print("GOLEM_VISUAL_CMP_DONE %s %d" % ["ok" if fails == 0 else "fail", fails])
	quit(0 if fails == 0 else 1)
