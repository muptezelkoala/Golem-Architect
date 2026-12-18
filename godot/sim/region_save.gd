class_name RegionSave
extends RefCounted
## Görev 15 save schema 5: world.regions = the changes of every region cell, loaded or not, keyed "cx,cz" (WorldSpace
## region cell of the object's home). Only what differs from the regenerable world is written:
##   nodes: {node id: regrow ticks left}  (gathered nodes; stable ids: n<k> whole-world placement, g<i>_<j> RegionGen)
##   camps: {camp id: [[alive 0/1, respawn timer ticks, hp (-1 = full)], ...]}  (a camp with every member alive and
##          unhurt is not written; village raider camps are in world.settlements)
## Times are relative (ticks left), so a slot loads into a fresh world tick. Villages (state, seconds, raiders),
## NPC flags, quests and trade keep their own fields (stable settlement / NPC ids, schema 2-4 layout).

static func _key_str(w: SimWorld, x: float, z: float) -> String:
	if w.space == null:
		return "0,0"
	var k: int = w.space.region_key_at(x, z)
	return "%d,%d" % [WorldSpace.key_x(k), WorldSpace.key_z(k)]


static func _bucket(out: Dictionary, reg: String, part: String) -> Dictionary:
	if not out.has(reg):
		out[reg] = {}
	var r: Dictionary = out[reg]
	if not r.has(part):
		r[part] = {}
	return r[part]


## Save form (frozen camps / villages are caught up to now first; nothing else changes).
static func save(w: SimWorld) -> Dictionary:
	w.catch_up_frozen()
	var out: Dictionary = {}
	for i: int in w.nodes.size():
		var n: Dictionary = w.nodes[i]
		if n.is_empty() or w.node_regrow_at[i] <= w.tick:
			continue
		_bucket(out, _key_str(w, float(n["x"]), float(n["z"])), "nodes")[str(n["id"])] = w.node_regrow_at[i] - w.tick
	for id: String in w.node_state:
		var at: int = int(w.node_state[id])
		if at > w.tick:
			var reg: String = str(w.node_reg.get(id, ""))
			if w.node_pos.has(id):
				var pos: PackedFloat64Array = w.node_pos[id]
				reg = _key_str(w, pos[0], pos[1])
			_bucket(out, reg if reg != "" else "0,0", "nodes")[id] = at - w.tick
	for c: SimWorld.CampState in w.camps:
		if c.once:
			continue
		var slots: Array = []
		var changed: bool = false
		for s: SimWorld.CampSlot in c.slots:
			var alive: bool = s.alive
			var timer: int = s.timer
			var hp: float = s.hp
			if s.entity_id != 0:
				var e: SimEntity = w.get_entity(s.entity_id)
				alive = e != null and w.is_alive(e)
				hp = e.hp if alive and e.hp < e.max_hp else -1.0
				timer = 0 if alive else c.respawn_ticks
			if not alive or hp >= 0.0:
				changed = true
			slots.append([1 if alive else 0, 0 if alive else timer, snappedf(hp, 0.01) if hp >= 0.0 else -1])
		if changed:
			_bucket(out, _key_str(w, c.x, c.z), "camps")[c.id] = slots
	return out


## Apply onto a freshly built world (player placed): depleted nodes (loaded slot or remembered by id), camp slots
## (an active camp is put to sleep first and wakes with these states when the golem is near).
static func apply(w: SimWorld, regions: Dictionary) -> void:
	w.catch_up_frozen()
	var by_id: Dictionary = {}
	for c: SimWorld.CampState in w.camps:
		by_id[c.id] = c
	for reg: Variant in regions:
		var r: Variant = regions[reg]
		if not r is Dictionary:
			continue
		var nodes: Dictionary = (r as Dictionary).get("nodes", {})
		for id: String in nodes:
			w.set_node_depleted(id, maxi(1, int(nodes[id])), str(reg))
		var camps: Dictionary = (r as Dictionary).get("camps", {})
		for id: String in camps:
			var c: SimWorld.CampState = by_id.get(id)
			var arr: Variant = camps[id]
			if c == null or c.once or not arr is Array or (arr as Array).size() != c.slots.size():
				continue
			w.put_camp_to_sleep(c)
			for i: int in c.slots.size():
				var e: Array = arr[i]
				var s: SimWorld.CampSlot = c.slots[i]
				s.alive = int(e[0]) == 1
				s.timer = 0 if s.alive else maxi(0, int(e[1]))
				s.hp = float(e[2]) if s.alive and float(e[2]) >= 0.0 else -1.0
