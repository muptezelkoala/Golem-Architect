extends Node
## Save autoload (Aşama 24): 1 automatic slot ("auto": entering the village border, at most once per
## saves.json villageCooldownSec of play time, and when the app goes to the background) + 5 manual slots
## (saves.json manualSlots). A slot is one JSON file: schema 2 = meta (summary for the slot list), world (golem
## position, village state, map discovery, codex), golem (sim/save_model.gd), time of day, and forward fields for
## Aşama 25 (quests, village, trade: empty objects now; readers keep what they do not know). Schema 4 (Görev 12) adds
## world.id (a slot loads only into its own world; older slots = "meadow") and world.region. Schema 5 (Görev 15) adds
## world.regions (sim/region_save.gd: gathered nodes + regrow time, camp members per region cell; changes only;
## older slots: none, i.e. the regenerated defaults). Schema 6 (Görev 18a) keeps the settlement records' states in
## world.settlements (sim/settlement_reg.gd, keyed by settlement id) instead of world.villages / world.villageState;
## older slots move their village states onto the settlement of that village (Orin's village). Schema 7 (Görev 19) adds
## world.polity (sim/polity.gd: settlement tiers + stats, faction relations; older slots: the regions.json values). Schema-1 files
## (Aşama 23.7–23.9: golem + timeOfDay only) still load. Written only after the sim step has finished (Sim.settle():
## no worker tick in flight). Loading = scene reload with pending_slot: the world is rebuilt, the slot applied on top
## before the views are built, and the loading pre-warm runs again.
## The TS save format is v12 (src/save/save.ts); kept as "v" for the later TS import (rule 8 in CLAUDE.md).

const VERSION: int = 12
const SCHEMA: int = 7
const DIR: String = "user://saves/"
const AUTO: String = "auto"

## Slot folder (tests point it elsewhere).
var dir: String = DIR
## Boot flow: main menu done (false -> main.gd shows the menu), slot to apply after the next world build.
var menu_done: bool = false
var pending_slot: String = ""
## Render-side progress saved with the slot: map discovery (camp ids), codex (enemy kills, loot gained by id).
var discovered: PackedStringArray = PackedStringArray()
var codex: Dictionary = {"enemies": {}, "loot": {}, "drops": {}, "nodes": []}
## Aşama 25: speech bubbles already said ("<speaker>:<state>" -> true), saved with the slot.
var bubbles: Dictionary = {}
## Play time before this world was built (the rest is Sim.world.tick).
var play_base: float = 0.0
## Play time of the last automatic village save (-1e9 = none).
var last_village_auto: float = -1.0e9
## Slot applied to the current world ("" = new game).
var loaded_slot: String = ""


func manual_slots() -> int:
	return int(Data.json("saves").get("manualSlots", 5))


## "auto", "slot1" .. "slotN".
func slots() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray([AUTO])
	for i: int in manual_slots():
		out.append("slot%d" % (i + 1))
	return out


func slot_path(slot: String) -> String:
	return dir + slot + ".json"


func has_any() -> bool:
	return latest() != ""


func play_sec() -> float:
	return play_base + (float(Sim.world.tick) / float(SimWorld.TICK_RATE) if Sim.world != null else 0.0)


## Fresh progress for a new game.
func reset_progress() -> void:
	loaded_slot = ""
	discovered = PackedStringArray()
	codex = {"enemies": {}, "loot": {}, "drops": {}, "nodes": []}
	bubbles = {}
	play_base = 0.0
	last_village_auto = -1.0e9


## Slot contents for the current game.
func to_dict(slot: String) -> Dictionary:
	var p: SimEntity = Sim.player()
	Sim.world.catch_up_frozen()  # Görev 15: sleeping villages / camps up to now before their state is read
	return {
		"v": VERSION,
		"schema": SCHEMA,
		"meta": {"slot": slot, "level": p.level, "playSec": snappedf(play_sec(), 0.1), "time": int(Time.get_unix_time_from_system()),
			"date": Time.get_datetime_string_from_system(false, true), "villageState": Sim.world.village_state},
		"tick": Sim.world.tick,
		"timeOfDay": DayNight.hour,
		"world": {"id": Sim.world.space.id if Sim.world.space != null else "meadow", "region": Sim.world.space.region_at(p.x, p.z) if Sim.world.space != null else "",
			"x": p.x, "z": p.z, "villageRepaired": Sim.village_repaired, "settlements": SettlementReg.save(Sim.world), "markers": SettlementReg.save_markers(Sim.world.space), "polity": Polity.save(Sim.world.space),
			"discovered": Array(discovered), "codex": codex.duplicate(true), "bubbles": bubbles.duplicate(),
			"regions": RegionSave.save(Sim.world)},
		"golem": SaveModel.golem_to_dict(p),
		# Aşama 25: quests live in the golem block (log + NPC / dialog flags + escort flags); the villages are in
		# world.settlements (state, seconds in it, killed raiders); the traders' stock here.
		"quests": {},
		"village": {},
		"trade": VillageSys.save_trade(Sim.world),
	}


## Write a slot (after the running tick completes). Returns OK or the file error.
func write(slot: String) -> Error:
	Sim.settle()
	assert(Sim.readable(), "save while a sim tick is in flight")
	if Sim.player() == null:
		return ERR_UNCONFIGURED
	DirAccess.make_dir_recursive_absolute(dir)
	var tmp: String = slot_path(slot) + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dict(slot), "  "))
	f.close()
	# Replace in one step: an interrupted write never leaves a half slot.
	return DirAccess.rename_absolute(tmp, slot_path(slot))


func read(slot: String) -> Dictionary:
	if not FileAccess.file_exists(slot_path(slot)):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	return d if d is Dictionary and (d as Dictionary).has("golem") else {}


func delete(slot: String) -> Error:
	if not FileAccess.file_exists(slot_path(slot)):
		return ERR_FILE_NOT_FOUND
	return DirAccess.remove_absolute(slot_path(slot))


## Slot list summary: {slot, exists, level, playSec, time, date, villageState}. Schema-1 files: level from the golem,
## time from the file date.
func summary(slot: String) -> Dictionary:
	var d: Dictionary = read(slot)
	if d.is_empty():
		return {"slot": slot, "exists": false}
	var m: Dictionary = d.get("meta", {})
	var g: Dictionary = d["golem"]
	var t: int = int(m.get("time", FileAccess.get_modified_time(slot_path(slot))))
	var w: Dictionary = d.get("world", {})
	return {"slot": slot, "exists": true, "level": int(m.get("level", g.get("level", 1))), "playSec": float(m.get("playSec", 0.0)),
		"time": t, "date": str(m.get("date", Time.get_datetime_string_from_unix_time(t, true))),
		"villageState": str(m.get("villageState", w.get("villageState", "invaded")))}


## Newest slot ("" when there is none): Continue.
func latest() -> String:
	var best: String = ""
	var bt: int = -1
	for s: String in slots():
		var m: Dictionary = summary(s)
		if bool(m["exists"]) and int(m["time"]) > bt:
			bt = int(m["time"])
			best = s
	return best


## Apply a slot onto the freshly built world (main.gd, before the views). Returns OK or an error.
func apply(slot: String) -> Error:
	Sim.settle()
	var p: SimEntity = Sim.player()
	var d: Dictionary = read(slot)
	if p == null or d.is_empty():
		return ERR_FILE_NOT_FOUND
	# Schema 4 (Görev 12): the slot names its world; older slots are the default "meadow" world.
	var wid: String = str((d.get("world", {}) as Dictionary).get("id", "meadow"))
	if Sim.world.space != null and wid != Sim.world.space.id:
		return ERR_INVALID_DATA
	SaveModel.apply_golem(p, d["golem"])
	# Stats follow the restored loadout and level.
	var hp: float = p.hp
	Sim.world.apply_golem_stats(p, Sim.data.compute_stats(p.loadout, p.level))
	p.hp = minf(hp, float(p.max_hp))
	var w: Dictionary = d.get("world", {})
	if w.has("x"):
		p.x = float(w["x"])
		p.z = float(w["z"])
		p.prev_x = p.x
		p.prev_z = p.z
	if w.has("settlements") or w.has("villages"):
		# Schema 6 settlement records; schema 3-5 village states moved onto their records.
		SettlementReg.apply(Sim.world, SettlementReg.migrate(w, Sim.world.space))
	elif w.has("villageState"):
		# Schema 1 / 2: one state flag, the single village (Orin's, settlement "start").
		VillageSys.force_state(Sim.world, "start", str(w["villageState"]))
	SettlementReg.apply_markers(Sim.world.space, w.get("markers", {}))
	Polity.apply(Sim.world.space, w.get("polity", {}))  # Görev 19 (schema 7); older slots keep the regions.json values
	VillageSys.apply_trade(Sim.world, d.get("trade", {}))
	RegionSave.apply(Sim.world, w.get("regions", {}))
	VillageSys.escort_skip(p)
	discovered = PackedStringArray(w.get("discovered", []))
	codex = {"enemies": {}, "loot": {}, "drops": {}, "nodes": []}
	var cx: Dictionary = w.get("codex", {})
	codex["nodes"] = Array(cx.get("nodes", [])).duplicate()
	for key: String in ["enemies", "loot", "drops"]:
		codex[key] = (cx.get(key, {}) as Dictionary).duplicate()
	bubbles = (w.get("bubbles", {}) as Dictionary).duplicate()
	play_base = float((d.get("meta", {}) as Dictionary).get("playSec", 0.0))
	last_village_auto = -1.0e9
	loaded_slot = slot
	# Time of day (Aşama 23.8, render only): older slots without it keep the current time.
	if d.has("timeOfDay"):
		DayNight.hour = fposmod(float(d["timeOfDay"]), 24.0)
	return OK


## Automatic save on entering the village border: only on the outside -> inside step, at most once per cooldown.
static func village_auto_due(was_inside: bool, inside: bool, now_sec: float, last_sec: float, cooldown: float) -> bool:
	return inside and not was_inside and now_sec - last_sec >= cooldown


# --- older API (Aşama 23.7 tests / thread stress) ---

func save_golem(slot: String) -> Error:
	return write(slot)


func load_golem(slot: String) -> Error:
	return apply(slot)
