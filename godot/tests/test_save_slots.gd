extends GutTest
## Aşama 24 save slots: 1 automatic + 5 manual; save / load / delete, slot summary, Continue = newest slot,
## automatic village trigger with its cooldown, schema-1 files still load, forward fields written.

var _old_dir: String


func before_each() -> void:
	_old_dir = Save.dir
	Save.dir = "user://test_saves/"
	_wipe()
	Sim.start_new(1, false)
	Save.reset_progress()


func after_each() -> void:
	_wipe()
	Save.dir = _old_dir


func _wipe() -> void:
	if DirAccess.dir_exists_absolute(Save.dir):
		for f: String in DirAccess.get_files_at(Save.dir):
			DirAccess.remove_absolute(Save.dir + f)


func _set_time(slot: String, t: int) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Save.slot_path(slot)))
	d["meta"]["time"] = t
	var f: FileAccess = FileAccess.open(Save.slot_path(slot), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


func test_slots() -> void:
	assert_eq(Save.slots(), PackedStringArray(["auto", "slot1", "slot2", "slot3", "slot4", "slot5"]))


func test_save_load_delete_roundtrip() -> void:
	var p: SimEntity = Sim.player()
	p.level = 4
	p.gold = 77
	p.materials = {"wood": 9}
	p.inventory.assign(["head_rare"])
	p.loadout["arm_r"] = "arm_r_epic"
	p.x = 3.5
	p.z = -7.25
	Save.discovered.append("west")
	Save.codex["enemies"]["rogue"] = 2
	assert_eq(Save.write("slot2"), OK)
	var d: Dictionary = Save.read("slot2")
	assert_eq(int(d["schema"]), Save.SCHEMA)
	assert_eq(str(d["world"]["id"]), "meadow")
	assert_eq(str(d["world"]["region"]), "meadow")
	for key: String in ["quests", "village", "trade"]:
		assert_true(d.has(key), "forward field " + key)
	var m: Dictionary = Save.summary("slot2")
	assert_true(m["exists"])
	assert_eq(int(m["level"]), 4)
	assert_eq(str(m["villageState"]), Sim.world.village_state)
	# Load into a fresh world.
	Sim.start_new(1, false)
	Save.reset_progress()
	assert_eq(Save.apply("slot2"), OK)
	p = Sim.player()
	assert_eq(p.level, 4)
	assert_eq(p.gold, 77)
	assert_eq(int(p.materials["wood"]), 9)
	assert_eq(str(p.loadout["arm_r"]), "arm_r_epic")
	assert_eq(p.inventory[0], "head_rare")
	assert_almost_eq(p.x, 3.5, 0.001)
	assert_almost_eq(p.z, -7.25, 0.001)
	assert_true(Save.discovered.has("west"))
	assert_eq(int(Save.codex["enemies"]["rogue"]), 2)
	assert_eq(Save.loaded_slot, "slot2")
	# Stats follow the loaded loadout.
	assert_eq(p.max_hp, I32.js_round(float(Sim.data.compute_stats(p.loadout, p.level)["maxHp"])))
	assert_eq(Save.delete("slot2"), OK)
	assert_false(Save.summary("slot2")["exists"])
	assert_eq(Save.apply("slot2"), ERR_FILE_NOT_FOUND)


func test_continue_is_newest() -> void:
	assert_eq(Save.latest(), "")
	assert_false(Save.has_any())
	Save.write("slot1")
	Save.write("auto")
	Save.write("slot4")
	_set_time("slot1", 1000)
	_set_time("auto", 3000)
	_set_time("slot4", 2000)
	assert_eq(Save.latest(), "auto")
	_set_time("slot4", 4000)
	assert_eq(Save.latest(), "slot4")
	Save.delete("slot4")
	assert_eq(Save.latest(), "auto")


func test_schema1_file_loads() -> void:
	DirAccess.make_dir_recursive_absolute(Save.dir)
	var f: FileAccess = FileAccess.open(Save.slot_path("slot3"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"v": 12, "tick": 10, "timeOfDay": 20.5, "golem": {"v": 1, "level": 3, "xp": 5, "hp": 50, "gold": 12, "inventory": [], "materials": {"bone": 2}}}))
	f.close()
	var m: Dictionary = Save.summary("slot3")
	assert_true(m["exists"])
	assert_eq(int(m["level"]), 3)
	assert_eq(Save.apply("slot3"), OK)
	assert_eq(Sim.player().level, 3)
	assert_eq(int(Sim.player().materials["bone"]), 2)


func test_village_auto_trigger() -> void:
	var cd: float = float(Data.json("saves")["villageCooldownSec"])
	assert_true(Save.village_auto_due(false, true, 500.0, -1.0e9, cd), "first entry saves")
	assert_false(Save.village_auto_due(true, true, 500.0, -1.0e9, cd), "only on the outside -> inside step")
	assert_false(Save.village_auto_due(false, false, 500.0, -1.0e9, cd))
	assert_false(Save.village_auto_due(false, true, 500.0 + cd - 1.0, 500.0, cd), "inside the cooldown")
	assert_true(Save.village_auto_due(false, true, 500.0 + cd, 500.0, cd), "after the cooldown")


func test_summary_text() -> void:
	Save.write("slot1")
	var s: String = SavesWindow.describe(Save.summary("slot1"))
	assert_true(s.length() > 10)
	assert_eq(SavesWindow.describe({"exists": false}), tr("saves.empty"))
