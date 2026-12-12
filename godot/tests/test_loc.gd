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
	var missing_tr: int = 0
	for row: PackedStringArray in _rows():
		assert_false(seen.has(row[0]), "duplicate key " + row[0])
		seen[row[0]] = true
		assert_ne(row[1].strip_edges(), "", "en missing: " + row[0])
		# Turkish is frozen (Aşama 25): a missing tr is a warning; the game shows the English text.
		if row[2].strip_edges() == "":
			missing_tr += 1
	if missing_tr > 0:
		push_warning("%d keys have no Turkish text yet (English is shown)" % missing_tr)


## An empty Turkish cell falls back to the English text (Turkish is frozen).
func test_missing_turkish_falls_back_to_english() -> void:
	Loc.set_lang("tr")
	assert_eq(tr("dlg.elder.offer.c1"), "Let me prepare first.")
	Loc.set_lang("en")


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


## Aşama 24: every key the windows build from data ids exists in both languages, and switching the language
## leaves no key untranslated.
func test_window_keys_complete() -> void:
	var keys: PackedStringArray = PackedStringArray()
	var ui_cfg: Dictionary = Data.json("port/ui")
	for t: Array in ui_cfg["tabs"]:
		keys.append("tab." + str(t[0]))
	for s: String in GolemStats.SLOTS:
		keys.append("slot." + s)
	for r: String in ["common", "rare", "epic", "legendary"]:
		keys.append("rarity." + r)
	for st: Variant in ui_cfg["statOrder"]:
		keys.append("stat." + str(st))
	for l: Dictionary in Data.json("limbs")["items"]:
		keys.append("limb." + str(l["id"]))
	for m: Dictionary in Data.json("materials")["items"]:
		keys.append("material." + str(m["id"]))
	for e: String in Data.json("enemies"):
		if not e.begins_with("_"):
			keys.append("enemy." + e)
	for n: String in Data.json("nodes")["types"]:
		keys.append("node." + n)
	for q: Dictionary in Data.json("quests")["quests"]:
		keys.append("quest." + str(q["id"]))
		keys.append("quest." + str(q["id"]) + ".desc")
		keys.append("npc." + str(q["giver"]))
	for s2: Dictionary in Data.json("skills")["skills"]:
		keys.append("skill." + str(s2["id"]))
		keys.append("skill." + str(s2["id"]) + ".desc")
	for c: Dictionary in Data.json("camps")["camps"]:
		keys.append("camp." + str(c["id"]))
	for v: String in ["invaded", "cleared", "repaired"]:
		keys.append("saves.village." + v)
	# Literal tr("...") keys in the UI scripts.
	var rx: RegEx = RegEx.create_from_string("tr\\(\"([a-z_.0-9]+)\"\\)")
	for f: String in DirAccess.get_files_at("res://ui"):
		if f.ends_with(".gd"):
			for m2: RegExMatch in rx.search_all(FileAccess.get_file_as_string("res://ui/" + f)):
				keys.append(m2.get_string(1))
	var have: Dictionary = {}
	for row: PackedStringArray in _rows():
		have[row[0]] = true
	for key: String in keys:
		assert_true(have.has(key), "missing key " + key)
	for lang: String in ["en", "tr"]:
		Loc.set_lang(lang)
		for key2: String in keys:
			assert_ne(tr(key2), key2, "%s untranslated in %s" % [key2, lang])
	Loc.set_lang("en")
