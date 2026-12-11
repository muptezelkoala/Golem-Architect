extends GutTest
## Language (R23): English default, every key has en + tr; approved English names (PORT_SPEC §7).


func _rows() -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	var f: FileAccess = FileAccess.open("res://data/loc/strings.csv", FileAccess.READ)
	var header: PackedStringArray = f.get_csv_line()
	assert_eq(header, PackedStringArray(["keys", "en", "tr"]))
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.size() >= 3 and row[0] != "":
			out.append(row)
	return out


func test_every_key_translated() -> void:
	var seen: Dictionary = {}
	for row: PackedStringArray in _rows():
		assert_false(seen.has(row[0]), "duplicate key " + row[0])
		seen[row[0]] = true
		assert_ne(row[1].strip_edges(), "", "en missing: " + row[0])
		assert_ne(row[2].strip_edges(), "", "tr missing: " + row[0])


func test_default_english_and_switch() -> void:
	Loc.set_lang("en")
	assert_eq(tr("ui.dodge"), "Dodge")
	Loc.set_lang("tr")
	assert_eq(tr("ui.dodge"), "Atıl")
	Loc.set_lang("en")


func test_approved_names() -> void:
	var en: Dictionary = {}
	for row: PackedStringArray in _rows():
		en[row[0]] = row[1]
	assert_eq(en.get("village.start"), "Ashford")
	assert_eq(en.get("npc.elder"), "Elder Orin")
	assert_eq(en.get("npc.smith"), "Blacksmith Garrick")
	assert_eq(en.get("npc.gatherer"), "Gatherer Elara")
	assert_eq(en.get("npc.trader"), "Merchant Nolan")
	assert_eq(en.get("npc.master"), "Trainer Kaelen")
	assert_eq(en.get("enemy.minion"), "Skeleton Soldier")
	assert_eq(en.get("enemy.rogue"), "Skeleton Rogue")
	assert_eq(en.get("enemy.warrior"), "Skeleton Warrior")
	assert_eq(en.get("enemy.mage"), "Skeleton Mage")
	assert_eq(en.get("golem.name"), "Stone Golem")
	assert_eq(en.get("camp.west"), "West Camp")


func test_no_hardcoded_text_in_ui() -> void:
	# Visible text goes through tr(): UI scripts must not assign string literals to .text.
	var rx: RegEx = RegEx.create_from_string("\\.text\\s*=\\s*\"")
	for dir: String in ["res://ui", "res://render", "res://"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var src: String = FileAccess.get_file_as_string(dir.path_join(f))
				assert_null(rx.search(src), "literal .text in " + dir.path_join(f))
