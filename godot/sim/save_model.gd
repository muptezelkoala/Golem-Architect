class_name SaveModel
extends RefCounted
## Golem progress as plain JSON data (Aşama 23.7: the part of the Aşama 25 save that exists today): level, XP, HP,
## loadout, inventory (limbs), materials, gold and the pending loot queue (lootMode direct). Pure: reads / writes a
## SimEntity only; the Save autoload calls it after the sim step has finished (Sim.settle(), thread safety).

const VERSION: int = 1


static func golem_to_dict(e: SimEntity) -> Dictionary:
	var pend: Array = []
	for p: Dictionary in e.pending_loot:
		pend.append({"id": str(p["id"]), "n": int(p["n"])})
	return {
		"v": VERSION,
		"level": e.level,
		"xp": e.xp,
		"hp": e.hp,
		"loadout": e.loadout.duplicate(),
		"inventory": Array(e.inventory),
		"materials": e.materials.duplicate(),
		"gold": e.gold,
		"pendingLoot": pend,
	}


## Restore onto a spawned golem (missing fields keep the spawn values; older saves have no pendingLoot).
static func apply_golem(e: SimEntity, d: Dictionary) -> void:
	e.level = int(d.get("level", e.level))
	e.xp = float(d.get("xp", e.xp))
	e.hp = float(d.get("hp", e.hp))
	if d.has("loadout"):
		e.loadout = (d["loadout"] as Dictionary).duplicate()
	e.inventory.clear()
	for s: Variant in d.get("inventory", []):
		e.inventory.append(str(s))
	e.materials.clear()
	var mats: Dictionary = d.get("materials", {})
	for k: String in mats:
		e.materials[k] = int(mats[k])
	e.gold = int(d.get("gold", e.gold))
	e.pending_loot.clear()
	for p: Variant in d.get("pendingLoot", []):
		var pd: Dictionary = p
		e.pending_loot.append({"id": str(pd["id"]), "n": int(pd["n"])})
