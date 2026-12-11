class_name Loot
extends RefCounted
## Drops, ground stacks, gold and the inventory place rule (ports of src/sim/systems/loot.ts, src/sim/inventory.ts,
## economy.ts dropGold). Drop rolls use w.loot_rng (its own stream). Inventory: inventorySlots places shared by
## unequipped limbs (1 each) and material TYPES (1 each), stacks unlimited.
## Port rule (data/port/sim.json dropWhenFull): a full inventory never deletes an item; it stays on the ground.
## Aşama 23.7 lootMode "direct" (default): kill drops go straight to the killer's inventory, what does not fit waits
## in the golem's pending queue (pending_system moves it in when a place frees up). Same rolls, ids and "drop" events
## as on the ground (combat golden unchanged). "ground": the Aşama 23 stacks.

const GOLD_ID: String = "gold"


class Pickup:
	extends RefCounted
	var id: int = 0
	var material: String = ""
	var count: int = 0
	var x: float = 0.0
	var z: float = 0.0
	var y: float = 0.0
	var src: String = ""
	var born: int = 0
	var blocked: bool = false


# --- inventory ---

static func slots_used(inv: Array[String], mats: Dictionary) -> int:
	var n: int = inv.size()
	for key: String in mats:
		if int(mats[key]) > 0:
			n += 1
	return n


static func has_free_slot(w: SimWorld, inv: Array[String], mats: Dictionary) -> bool:
	return slots_used(inv, mats) < int(w.data.loot["inventorySlots"])


static func can_take_material(w: SimWorld, inv: Array[String], mats: Dictionary, id: String) -> bool:
	return w.data.materials.has(id) and (int(mats.get(id, 0)) > 0 or has_free_slot(w, inv, mats))


## Add n of a material; a NEW type needs a free place. Returns how many were added.
static func add_material(w: SimWorld, e: SimEntity, id: String, n: int) -> int:
	if not w.data.materials.has(id) or n <= 0 or not can_take_material(w, e.inventory, e.materials, id):
		return 0
	e.materials[id] = int(e.materials.get(id, 0)) + n
	return n


## Add a limb if a place is free (false = full, nothing changes).
static func add_limb(w: SimWorld, e: SimEntity, limb_id: String) -> bool:
	if not has_free_slot(w, e.inventory, e.materials) or not w.data.limbs_by_id.has(limb_id):
		return false
	e.inventory.append(limb_id)
	return true


static func add_gold(w: SimWorld, e: SimEntity, n: int) -> int:
	var cap: int = w.data.gold_cap
	var add: int = maxi(0, mini(n, cap - e.gold))
	e.gold += add
	return add


static func _room_for(w: SimWorld, e: SimEntity, id: String) -> bool:
	if id == GOLD_ID:
		return e.gold < w.data.gold_cap
	if w.data.limbs_by_id.has(id):
		return has_free_slot(w, e.inventory, e.materials)
	return can_take_material(w, e.inventory, e.materials, id)


## Ground stacks hold a material, gold or (port) limbs; a limb takes one place each.
static func _collect(w: SimWorld, e: SimEntity, id: String, n: int) -> int:
	if id == GOLD_ID:
		return add_gold(w, e, n)
	if w.data.limbs_by_id.has(id):
		var got: int = 0
		while got < n and add_limb(w, e, id):
			got += 1
		return got
	return add_material(w, e, id, n)


## Give a reward (quest, gather; material, gold or limb) to a golem; with port dropWhenFull what does not fit
## goes on the ground at the golem and can be picked up later (TS: lost, PORT_SPEC §8).
static func give_or_drop(w: SimWorld, e: SimEntity, id: String, n: int, at_x: float, at_z: float) -> int:
	var got: int = _collect(w, e, id, n)
	if got < n and w.loot_mode == "direct":
		queue_pending(w, e, id, n - got)
	elif got < n and bool(w.data.k["port"]["dropWhenFull"]):
		spawn_pickup(w, id, n - got, at_x, at_z, "")
	return got


static func is_direct(w: SimWorld) -> bool:
	return w.loot_mode == "direct"


## Direct mode: the killer (a player) or else the nearest living golem; null = nobody (falls back to the ground).
static func _receiver(w: SimWorld, enemy: SimEntity, by: SimEntity) -> SimEntity:
	if by != null and by.kind == "player" and w.is_alive(by):
		return by
	var best: SimEntity = null
	var best_d: float = INF
	for e: SimEntity in w.entities.values():
		if e.kind != "player" or not w.is_alive(e):
			continue
		var d: float = (e.x - enemy.x) * (e.x - enemy.x) + (e.z - enemy.z) * (e.z - enemy.z)
		if d < best_d:
			best_d = d
			best = e
	return best


## One kill drop. Ground mode: a stack. Direct mode: the same id + "drop" event (golden), then into the inventory.
static func _drop(w: SimWorld, material: String, count: int, x: float, z: float, enemy: SimEntity, by: SimEntity) -> void:
	var to: SimEntity = _receiver(w, enemy, by) if is_direct(w) else null
	if to == null:
		spawn_pickup(w, material, count, x, z, enemy.def_id)
		return
	if (not w.data.materials.has(material) and material != GOLD_ID and not w.data.limbs_by_id.has(material)) or count <= 0:
		return
	var lim: float = w.walk_half - 0.5
	var id: int = w.alloc_id()
	w.events.append({"type": "drop", "id": id, "material": material, "count": count, "x": SimMath.quantize(clampf(x, -lim, lim)), "z": SimMath.quantize(clampf(z, -lim, lim))})
	deliver(w, to, material, count)


## Into the inventory; the rest to the pending queue (gold over the cap is not queued: TS caps it too).
static func deliver(w: SimWorld, e: SimEntity, id: String, n: int) -> int:
	var got: int = _collect(w, e, id, n)
	if got > 0:
		w.events.append({"type": "lootGain", "id": e.id, "material": id, "count": got, "from": "drop"})
	if got < n and id != GOLD_ID:
		queue_pending(w, e, id, n - got)
	return got


## Pending queue: same material merges into its entry; a limb takes one entry each. Over pendingLootMax: lost
## (event lootLost; the HUD shows the queue as full long before).
static func queue_pending(w: SimWorld, e: SimEntity, id: String, n: int) -> void:
	var limb: bool = w.data.limbs_by_id.has(id)
	if not limb:
		for p: Dictionary in e.pending_loot:
			if p["id"] == id:
				p["n"] = int(p["n"]) + n
				w.events.append({"type": "lootPending", "id": e.id, "material": id, "count": n, "pending": e.pending_loot.size()})
				return
	var left: int = n
	while left > 0:
		if e.pending_loot.size() >= w.pending_max:
			w.events.append({"type": "lootLost", "id": e.id, "material": id, "count": left})
			return
		var take: int = 1 if limb else left
		e.pending_loot.append({"id": id, "n": take})
		left -= take
	w.events.append({"type": "lootPending", "id": e.id, "material": id, "count": n, "pending": e.pending_loot.size()})


## Every pendingTransferTicks: move queued loot in, oldest first, as far as places allow.
static func pending_system(w: SimWorld) -> void:
	if w.tick % w.pending_every != 0:
		return
	for e: SimEntity in w.entities.values():
		if e.kind != "player" or e.pending_loot.is_empty() or not w.is_alive(e):
			continue
		take_pending(w, e)


## Move queued loot in now, oldest first, as far as places allow (pending_system; Bag "Take all", Aşama 24).
static func take_pending(w: SimWorld, e: SimEntity) -> void:
	var i: int = 0
	while i < e.pending_loot.size():
		var p: Dictionary = e.pending_loot[i]
		var got: int = _collect(w, e, p["id"], int(p["n"]))
		if got > 0:
			w.events.append({"type": "lootGain", "id": e.id, "material": p["id"], "count": got, "from": "pending"})
		if got >= int(p["n"]):
			e.pending_loot.remove_at(i)
			continue
		p["n"] = int(p["n"]) - got
		i += 1


# --- drops ---

static func roll_drop(w: SimWorld, enemy: SimEntity, by: SimEntity = null) -> void:
	var table: Array = (w.data.loot["drops"] as Dictionary).get(enemy.def_id, [])
	if table.is_empty():
		return
	var rng: Rng = w.loot_rng
	var s: float = float(w.data.loot["pickup"]["scatter"])
	for d: Dictionary in table:
		var roll: float = rng.next()
		if roll >= float(d["chance"]):
			continue
		var lo: int = int(d["min"])
		var hi: int = int(d["max"])
		var count: int = lo + int(floor(rng.next() * float(hi - lo + 1)))
		var ox: float = (rng.next() - 0.5) * s
		var oz: float = (rng.next() - 0.5) * s
		_drop(w, d["material"], count, enemy.x + ox, enemy.z + oz, enemy, by)


## economy.ts hash (gold amount / scatter of a kill: no RNG draw).
static func gold_hash(a: int, b: int) -> int:
	var h: int = I32.imul(a ^ 0x2c1b3c6d, 0x297a2d39) ^ I32.imul((b + 0x6b43a9b5) & I32.MASK, 0x85ebca6b)
	h ^= h >> 15
	h = I32.imul(h, 0xc2b2ae35)
	h ^= h >> 13
	return h & I32.MASK


static func gold_for(w: SimWorld, enemy_def: String, entity_id: int, tick: int) -> int:
	var r: Array = ((w.data.loot.get("gold", {}) as Dictionary).get("drops", {}) as Dictionary).get(enemy_def, [])
	if r.is_empty():
		return 0
	var lo: int = int(r[0])
	var hi: int = int(r[1])
	return lo + gold_hash(entity_id, tick) % (maxi(0, hi - lo) + 1)


static func drop_gold(w: SimWorld, enemy: SimEntity, by: SimEntity = null) -> void:
	var n: int = gold_for(w, enemy.def_id, enemy.id, w.tick)
	if n <= 0:
		return
	var s: float = float(w.data.loot["pickup"]["scatter"])
	var h: int = gold_hash(enemy.id * 7 + 3, w.tick)
	var ox: float = (float(h & 0xffff) / 65535.0 - 0.5) * s
	var oz: float = (float(h >> 16) / 65535.0 - 0.5) * s
	_drop(w, GOLD_ID, n, enemy.x + ox, enemy.z + oz, enemy, by)


## Put a stack on the ground (at most maxOnGround: over the cap the oldest goes to the nearest golem with room).
static func spawn_pickup(w: SimWorld, material: String, count: int, x: float, z: float, src: String) -> Pickup:
	if (not w.data.materials.has(material) and material != GOLD_ID and not w.data.limbs_by_id.has(material)) or count <= 0:
		return null
	var cap: int = int(w.data.loot["pickup"]["maxOnGround"])
	var guard: int = w.pickups.size()
	while w.pickups.size() >= cap and guard > 0:
		guard -= 1
		if not _evict_oldest(w):
			break
	var lim: float = w.walk_half - 0.5
	var p: Pickup = Pickup.new()
	p.id = w.alloc_id()
	p.material = material
	p.count = count
	p.x = SimMath.quantize(clampf(x, -lim, lim))
	p.z = SimMath.quantize(clampf(z, -lim, lim))
	p.y = SimMath.quantize(w.terrain.height_at(p.x, p.z)) if w.terrain != null else 0.0
	p.born = w.tick
	p.src = src
	w.pickups.append(p)
	w.events.append({"type": "drop", "id": p.id, "material": material, "count": count, "x": p.x, "z": p.z})
	return p


## Hand the oldest stack to the nearest golem with room. Nobody has room: TS deletes it; with dropWhenFull the
## oldest stack nobody can take stays (returns false: the cap is exceeded instead of losing an item).
static func _evict_oldest(w: SimWorld) -> bool:
	var keep: bool = bool(w.data.k["port"]["dropWhenFull"])
	for i: int in w.pickups.size():
		var p: Pickup = w.pickups[i]
		var best: SimEntity = null
		var best_d: float = INF
		for e: SimEntity in w.entities.values():
			if e.kind != "player" or not w.is_alive(e) or not _room_for(w, e, p.material):
				continue
			var d: float = (e.x - p.x) * (e.x - p.x) + (e.z - p.z) * (e.z - p.z)
			if d < best_d:
				best_d = d
				best = e
		var got: int = _collect(w, best, p.material, p.count) if best != null else 0
		if best != null and got > 0:
			w.pickups.remove_at(i)
			w.events.append({"type": "pickup", "id": best.id, "pickupId": p.id, "material": p.material, "count": got, "x": p.x, "z": p.z, "auto": true})
			if got < p.count and keep:
				spawn_pickup(w, p.material, p.count - got, p.x, p.z, p.src)
			return true
		if not keep:
			w.pickups.remove_at(i)
			w.events.append({"type": "pickupLost", "pickupId": p.id})
			return true
	return false


## Golems collect stacks they walk over (within pickup.collectRadius). Runs after movement.
static func pickup_system(w: SimWorld) -> void:
	if w.pickups.is_empty():
		return
	var r: float = float(w.data.loot["pickup"]["collectRadius"])
	var r2: float = r * r
	for e: SimEntity in w.entities.values():
		if e.kind != "player" or not w.is_alive(e):
			continue
		var i: int = 0
		while i < w.pickups.size():
			var p: Pickup = w.pickups[i]
			if (e.x - p.x) * (e.x - p.x) + (e.z - p.z) * (e.z - p.z) > r2:
				i += 1
				continue
			var got: int = _collect(w, e, p.material, p.count)
			if got > 0:
				w.events.append({"type": "pickup", "id": e.id, "pickupId": p.id, "material": p.material, "count": got, "x": p.x, "z": p.z, "auto": false})
			if got == p.count:
				w.pickups.remove_at(i)
				continue
			p.count -= got
			if not p.blocked:
				p.blocked = true
				w.events.append({"type": "materialFull", "id": e.id, "material": p.material, "x": p.x, "z": p.z})
			i += 1
