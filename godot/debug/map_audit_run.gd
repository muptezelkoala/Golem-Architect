extends SceneTree
## tools/map-audit: builds the starting map, applies the world theme, prints the MapAudit table (MAP_AUDIT lines)
## and writes it to logs/map-audit.md. Exit 1 when a rule fails. Classes are loaded at run time: a -s script is
## compiled before the autoloads (Data) exist.

func _initialize() -> void:
	var sim: Node = root.get_node("Sim")
	sim.call("start_new", 1, true)
	var ads: GDScript = load("res://render/art_director.gd")
	ads.call("ensure_materials")
	var art: Node = ads.new()
	art.call("apply")
	var ma: GDScript = load("res://debug/map_audit.gd")
	var a: Dictionary = ma.call("run", sim.get("gen"))
	var md: String = ma.call("markdown", a)
	for line: String in md.split("\n"):
		print("MAP_AUDIT ", line)
	var f: FileAccess = FileAccess.open(ProjectSettings.globalize_path("res://").path_join("../logs/map-audit.md"), FileAccess.WRITE)
	if f != null:
		f.store_string(md)
		f.close()
	art.free()
	quit(0 if (a["problems"] as Array).is_empty() else 1)
