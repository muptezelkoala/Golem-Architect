class_name InventoryOps
extends RefCounted
## Golem screen operations (Aşama 24; port of src/sim/inventory.ts equipFromInventory + unequip + take all pending).
## Run as sim commands (Equip / Unequip / TakePending, SimWorld._apply) so input still goes command -> sim; the Bag
## window applies them at once with Sim.command_now (the sim is paused while a window is open).


## Equip inventory item `index`: it goes into its slot, the limb that was there goes back to the same inventory place
## (nothing when the slot was empty). Returns the slot, or "" for an invalid index / limb.
static func equip(w: SimWorld, e: SimEntity, index: int) -> String:
	if index < 0 or index >= e.inventory.size():
		return ""
	var limb: Dictionary = w.data.limbs_by_id.get(e.inventory[index], {})
	if limb.is_empty():
		return ""
	var slot: String = str(limb["slot"])
	var old: String = str(e.loadout.get(slot, ""))
	e.loadout[slot] = str(limb["id"])
	if old == "":
		e.inventory.remove_at(index)
	else:
		e.inventory[index] = old
	_restat(w, e)
	return slot


## Take the limb out of `slot` into the inventory (needs a free place). False = slot empty or inventory full.
static func unequip(w: SimWorld, e: SimEntity, slot: String) -> bool:
	var id: String = str(e.loadout.get(slot, ""))
	if id == "" or not Loot.has_free_slot(w, e.inventory, e.materials):
		return false
	e.inventory.append(id)
	e.loadout[slot] = ""
	_restat(w, e)
	return true


## Stats from the new loadout; HP keeps its fraction of the maximum.
static func _restat(w: SimWorld, e: SimEntity) -> void:
	var frac: float = e.hp / float(maxi(1, e.max_hp))
	w.apply_golem_stats(e, w.data.compute_stats(e.loadout, e.level))
	e.hp = minf(float(e.max_hp), maxf(1.0, roundf(frac * float(e.max_hp))))
