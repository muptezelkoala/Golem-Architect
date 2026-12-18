extends GutTest
## Görev 19 settlement tiers and societies (sim/polity.gd, regions.json settlementTiers + factions): Orin's village a
## village tier and independent, the home village a ruin; the pure tier rule (promotion / demotion, one step, capital
## only for a faction capital, ruin fixed); faction records validated (capital, member lists); relation default 0;
## schema 7 world.polity round trip and older saves opening with the regions.json values; map markers carry the tier.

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


func _regions() -> Dictionary:
	return DataStore.load_json("regions")


func _space(world: String, regions: Dictionary = {}) -> WorldSpace:
	var w: Dictionary = DataStore.load_json("worlds/frontier" if world == "frontier" else "world")
	return WorldSpace.from_data(w, regions if not regions.is_empty() else _regions())


func _st(p: int, w: int, d: int) -> Dictionary:
	return {"population": p, "prosperity": w, "defense": d}


func test_data_valid_and_current_records() -> void:
	for world: String in ["meadow", "frontier"]:
		var sp: WorldSpace = _space(world)
		assert_eq(Polity.validate(sp), PackedStringArray(), world)
		assert_eq(sp.validate(), PackedStringArray(), world)
	var sp2: WorldSpace = _space("frontier")
	var recs: Dictionary = {}
	for r: Dictionary in SettlementReg.records(sp2, Sim.data.villages_by_id):
		recs[str(r["id"])] = r
	assert_eq(str(recs["start"]["tier"]), "village", "Orin's village")
	assert_eq(str(recs["start"]["faction"]), "", "Orin's village is independent")
	assert_eq(str(recs["home"]["tier"]), "ruin", "the home village")
	assert_eq(Polity.ladder_ids(sp2.tiers), PackedStringArray(["hamlet", "village", "town", "city", "capital"]))
	# the data value keeps Orin a village under its own rule
	var orin: Dictionary = sp2.entry("start")
	assert_eq(Polity.next_tier("village", Polity.stats_of(orin), sp2.tiers, false), "village")


func test_tier_rule() -> void:
	var t: Dictionary = _space("meadow").tiers
	assert_eq(Polity.next_tier("hamlet", _st(20, 10, 5), t, false), "village", "meets every village threshold")
	assert_eq(Polity.next_tier("hamlet", _st(20, 10, 4), t, false), "hamlet", "one stat short")
	assert_eq(Polity.next_tier("hamlet", _st(9999, 999, 999), t, false), "village", "one step at a time")
	assert_eq(Polity.next_tier("village", _st(17, 9, 5), t, false), "village", "inside the demote margin: stays")
	assert_eq(Polity.next_tier("village", _st(15, 10, 5), t, false), "hamlet", "under threshold x margin: drops")
	assert_eq(Polity.next_tier("hamlet", _st(0, 0, 0), t, false), "hamlet", "hamlet never drops")
	assert_eq(Polity.next_tier("city", _st(600, 80, 60), t, false), "city", "growth alone makes no capital")
	assert_eq(Polity.next_tier("city", _st(600, 80, 60), t, true), "capital", "a faction capital may take the capital tier")
	assert_eq(Polity.next_tier("capital", _st(600, 80, 60), t, false), "city", "a capital that lost the role")
	assert_eq(Polity.next_tier("capital", _st(600, 80, 60), t, true), "capital")
	assert_eq(Polity.next_tier("capital", _st(100, 80, 60), t, true), "city", "a weak capital drops")
	assert_eq(Polity.next_tier("ruin", _st(9999, 999, 999), t, false), "ruin", "a ruin is not on the ladder")


func test_factions_validate_and_relation() -> void:
	var reg: Dictionary = _regions().duplicate(true)
	reg["factions"] = [{"id": "fx", "nameKey": "faction.fx", "capital": "start", "settlements": ["start"]}]
	(reg["settlements"][0] as Dictionary)["faction"] = "fx"
	var sp: WorldSpace = _space("meadow", reg)
	assert_eq(Polity.validate(sp), PackedStringArray())
	assert_true(Polity.is_capital(sp, "start"))
	assert_eq(Polity.relation(sp, "fx"), 0, "default relation")
	assert_eq(Polity.relation(sp, "nope"), 0)
	# a capital outside its member list, a member that names another faction, a capital tier without the role
	reg["factions"][0]["capital"] = "elsewhere"
	(reg["settlements"][0] as Dictionary)["tier"] = "capital"
	var bad: PackedStringArray = Polity.validate(_space("meadow", reg))
	assert_true(bad.size() >= 2, str(bad))
	var reg2: Dictionary = _regions().duplicate(true)
	(reg2["settlements"][0] as Dictionary)["faction"] = "ghost"
	(reg2["settlements"][0] as Dictionary)["tier"] = "metropolis"
	assert_eq(Polity.validate(_space("meadow", reg2)).size(), 2)


func test_schema7_roundtrip() -> void:
	var sp: WorldSpace = Sim.world.space
	sp.entry("start")["tier"] = "hamlet"
	sp.entry("start")["population"] = 7
	assert_eq(Save.write("slot1"), OK)
	var d: Dictionary = Save.read("slot1")
	assert_eq(int(d["schema"]), 7)
	var pol: Dictionary = d["world"]["polity"]
	assert_eq(str(pol["settlements"]["start"]["tier"]), "hamlet")
	assert_eq(int(pol["settlements"]["start"]["population"]), 7)
	assert_true(pol["relations"] is Dictionary)
	Sim.start_new(1, false)
	assert_eq(str(Sim.world.space.entry("start")["tier"]), "village", "a new game: the data value")
	assert_eq(Save.apply("slot1"), OK)
	assert_eq(str(Sim.world.space.entry("start")["tier"]), "hamlet")
	assert_eq(int(Sim.world.space.entry("start")["population"]), 7)


func test_relations_saved() -> void:
	var reg: Dictionary = _regions().duplicate(true)
	reg["factions"] = [{"id": "fx", "nameKey": "faction.fx", "capital": "start", "settlements": ["start"]}]
	var sp: WorldSpace = _space("meadow", reg)
	sp.entry("fx")["relation"] = -12
	var saved: Dictionary = Polity.save(sp)
	assert_eq(int(saved["relations"]["fx"]), -12)
	var sp2: WorldSpace = _space("meadow", reg)
	Polity.apply(sp2, JSON.parse_string(JSON.stringify(saved)))
	assert_eq(Polity.relation(sp2, "fx"), -12)
	Polity.apply(sp2, {})
	assert_eq(Polity.relation(sp2, "fx"), -12, "an old save without polity changes nothing")


func test_schema6_save_opens_with_defaults() -> void:
	VillageSys.force_state(Sim.world, "start", "repairing")
	Save.write("slot2")
	var d: Dictionary = Save.read("slot2")
	d["schema"] = 6
	(d["world"] as Dictionary).erase("polity")
	var f: FileAccess = FileAccess.open(Save.slot_path("slot2"), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	Sim.start_new(1, false)
	assert_eq(Save.apply("slot2"), OK)
	assert_eq(Sim.world.village_state, "repairing", "the schema 6 settlement state still loads")
	assert_eq(str(Sim.world.space.entry("start")["tier"]), "village", "regions.json default tier")
	assert_eq(str(Sim.world.space.entry("start")["faction"]), "")
	assert_eq(int(Sim.world.space.entry("start")["population"]), 24)


func test_markers_carry_tier() -> void:
	var sp: WorldSpace = _space("frontier")
	var villages: Array = DataStore.load_json("villages")["villages"]
	var ms: Array[Dictionary] = MapMarkers.collect(sp, villages, DataStore.load_json("worlds/frontier").get("village", {}), [], null)
	var tiers: Dictionary = {}
	for m: Dictionary in ms:
		if m.has("tier"):
			tiers[str(m["id"])] = str(m["tier"])
	assert_eq(tiers, {"start": "village", "home": "ruin"})
	var ui: Dictionary = DataStore.load_json("port/ui")["mapMarkers"]
	for t: String in Polity.ladder_ids(sp.tiers):
		var key: String = str((ui["tiers"] as Dictionary).get(t, ""))
		assert_true((ui.get(key, {}) as Dictionary).has("size"), "a map dot style for tier " + t)
