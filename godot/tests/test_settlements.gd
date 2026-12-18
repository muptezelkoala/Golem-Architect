extends GutTest
## Görev 18a settlement records (sim/settlement_reg.gd, regions.json settlements + markers): every settlement its own
## record, the home village a destroyed ruin with no NPCs and no events, Orin's village the running state machine,
## no shared village records, the meeting point a marker on the general's dungeon; map markers from the records and
## their states; schema 6 save form and the move of older village saves onto Orin's record.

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


func _space(world: String) -> WorldSpace:
	var w: Dictionary = DataStore.load_json("worlds/frontier" if world == "frontier" else "world")
	return WorldSpace.from_data(w, DataStore.load_json("regions"))


func _by_id(recs: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for r: Dictionary in recs:
		out[str(r["id"])] = r
	return out


func test_records_are_valid_in_both_worlds() -> void:
	var npcs: Array = DataStore.load_json("npcs")["npcs"]
	for world: String in ["meadow", "frontier"]:
		var sp: WorldSpace = _space(world)
		assert_eq(sp.validate(), PackedStringArray(), world)
		assert_eq(SettlementReg.validate(sp, Sim.data.villages_by_id, npcs), PackedStringArray(), world)


func test_frontier_records() -> void:
	var recs: Dictionary = _by_id(SettlementReg.records(_space("frontier"), Sim.data.villages_by_id))
	assert_eq(recs.size(), 2, "Orin's village + the home village")
	var home: Dictionary = recs["home"]
	assert_eq(str(home["kind"]), "ruin")
	assert_eq(str(home["state"]), "destroyed")
	assert_eq((home["npcs"] as PackedStringArray).size(), 0)
	assert_eq(str(home["village"]), "")
	assert_eq(str(home["world"]), "frontier")
	var orin: Dictionary = recs["start"]
	assert_eq(str(orin["kind"]), "village")
	assert_eq(str(orin["state"]), "invaded", "villages.json defaultState")
	assert_true((orin["npcs"] as PackedStringArray).has("elder"))
	assert_eq(str(_space("meadow").entry("start").get("village", "")), "start")
	assert_false(_space("meadow").has_id("home"), "the home village is frontier's only")


func test_rule_violations_are_found() -> void:
	var reg: Dictionary = {"regions": [{"id": "r", "parent": "", "rect": [-100, -100, 100, 100]}],
		"settlements": [{"id": "a", "kind": "village", "region": "r", "village": "start", "npcs": ["elder", "smith", "gatherer", "trader", "master"]},
			{"id": "b", "kind": "village", "region": "r", "village": "start", "npcs": []},
			{"id": "h", "kind": "ruin", "region": "r", "state": "destroyed", "npcs": ["elder"]}],
		"markers": [{"id": "m", "kind": "meeting", "dungeon": "nowhere"}]}
	var sp: WorldSpace = WorldSpace.from_data({"id": "t", "halfSize": 100.0}, reg)
	var errs: PackedStringArray = SettlementReg.validate(sp, Sim.data.villages_by_id, DataStore.load_json("npcs")["npcs"])
	var all: String = "\n".join(errs)
	assert_string_contains(all, "share village start")
	assert_string_contains(all, "a ruin has no village")
	assert_string_contains(all, "NPC list differs")
	assert_string_contains("\n".join(sp.validate()), "marker on unknown dungeon")


func test_home_makes_no_village_and_no_events() -> void:
	assert_eq(Sim.world.villages.size(), 1, "only Orin's village runs the state machine")
	assert_eq(Sim.world.villages[0].id, "start")
	var vs: Dictionary = SettlementReg.village_states(Sim.world)
	assert_eq(vs.keys(), ["start"])


func test_markers_from_records() -> void:
	var sp: WorldSpace = _space("frontier")
	var w: Dictionary = DataStore.load_json("worlds/frontier")
	var villages: Array = DataStore.load_json("villages")["villages"]
	var ms: Array[Dictionary] = MapMarkers.collect(sp, villages, w.get("village", {}), [], null, {"start": "repairing"})
	var kinds: Dictionary = {}
	for m: Dictionary in ms:
		kinds[str(m["kind"])] = m
	assert_eq(kinds.keys().size(), 3, "village, ruin, meeting: %s" % [kinds.keys()])
	assert_eq(str(kinds["village"]["state"]), "repairing")
	assert_eq(str(kinds["ruin"]["state"]), "destroyed")
	assert_eq(Vector2(float(kinds["ruin"]["x"]), float(kinds["ruin"]["z"])), Vector2(-620, 620))
	assert_eq(Vector2(float(kinds["meeting"]["x"]), float(kinds["meeting"]["z"])), Vector2(880, -880), "at the general's dungeon entrance")
	assert_false(kinds.has("dungeon"), "the meeting point replaces the plain dungeon marker")
	var ms2: Array[Dictionary] = MapMarkers.collect(sp, villages, w.get("village", {}), [], null, {"start": "repaired"})
	for m: Dictionary in ms2:
		if str(m["kind"]) == "village":
			assert_eq(str(m["state"]), "repaired", "the marker follows the state")


func test_meeting_marker_revealed_flag() -> void:
	var sp: WorldSpace = _space("frontier")
	var w: Dictionary = DataStore.load_json("worlds/frontier")
	var villages: Array = DataStore.load_json("villages")["villages"]
	var def: Dictionary = SettlementReg.save_markers(sp)
	assert_eq(def, {"meeting": {"revealed": true}}, "default true")
	sp.markers[0]["revealed"] = false
	var hidden: Array[Dictionary] = MapMarkers.collect(sp, villages, w.get("village", {}), [], null, {})
	for m: Dictionary in hidden:
		assert_false(str(m["kind"]) in ["meeting", "dungeon"], "hidden: no marker at the entrance")
	var saved: Dictionary = SettlementReg.save_markers(sp)
	assert_false(saved["meeting"]["revealed"])
	var sp2: WorldSpace = _space("frontier")
	SettlementReg.apply_markers(sp2, saved)
	assert_false(sp2.markers[0]["revealed"], "the flag survives a save")
	SettlementReg.apply_markers(sp2, {})
	assert_false(sp2.markers[0]["revealed"], "an old save without the flag changes nothing")


func test_schema6_roundtrip() -> void:
	VillageSys.force_state(Sim.world, "start", "repairing")
	assert_eq(Save.write("slot1"), OK)
	var d: Dictionary = Save.read("slot1")
	assert_eq(int(d["schema"]), Save.SCHEMA)
	assert_eq(str(d["world"]["settlements"]["start"]["state"]), "repairing")
	assert_false((d["world"] as Dictionary).has("villages"))
	Sim.start_new(1, false)
	assert_eq(Sim.world.village_state, "invaded")
	assert_eq(Save.apply("slot1"), OK)
	assert_eq(Sim.world.village_state, "repairing")


func test_schema5_villages_move_to_orin() -> void:
	VillageSys.force_state(Sim.world, "start", "cleared")
	Save.write("slot2")
	var d: Dictionary = Save.read("slot2")
	# rewrite as a schema-5 slot: one village keyed by its village id
	d["schema"] = 5
	d["world"]["villages"] = {"start": {"state": "repairing", "sec": 12.0}}
	(d["world"] as Dictionary).erase("settlements")
	d["world"]["villageState"] = "repairing"
	var f: FileAccess = FileAccess.open(Save.slot_path("slot2"), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	var mig: Dictionary = SettlementReg.migrate(d["world"], Sim.world.space)
	assert_eq(mig.keys(), ["start"], "Orin's settlement record")
	Sim.start_new(1, false)
	assert_eq(Save.apply("slot2"), OK)
	assert_eq(Sim.world.village_state, "repairing")
	assert_eq(Sim.world.villages[0].t, 12 * SimWorld.TICK_RATE)


func test_schema2_flag_moves_to_orin() -> void:
	Save.write("slot3")
	var d: Dictionary = Save.read("slot3")
	d["schema"] = 2
	d["world"] = {"x": 1.0, "z": 2.0, "villageState": "repaired"}
	var f: FileAccess = FileAccess.open(Save.slot_path("slot3"), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	Sim.start_new(1, false)
	assert_eq(Save.apply("slot3"), OK)
	assert_eq(Sim.world.village_state, "repaired")
