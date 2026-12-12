class_name DialogOps
extends RefCounted
## Dialog trees (port of src/sim/dialog.ts, dialogs.json): conditions and routing only. The actions of a picked
## choice go to the sim as Dialog commands. Texts come from the loc table: dlg.<dialog>.<node> and
## dlg.<dialog>.<node>.c<choice index>.

static func cond_ok(w: SimWorld, p: SimEntity, c: Dictionary) -> bool:
	if c.has("village"):
		var v: SimWorld.VillageSim = VillageSys.village_sim(w, str(c["village"]))
		var st: String = v.state if v != null else str(VillageSys.def_of(w, str(c["village"])).get("defaultState", "repaired"))
		return (c["is"] as Array).has(st)
	if c.has("quest"):
		return QuestSys.status(w, p, str(c["quest"])) == str(c["is"])
	if c.has("hasMaterials"):
		return QuestSys.has_materials(p.materials, c["hasMaterials"])
	if c.has("canDeliver"):
		return QuestSys.can_deliver(w, p, str(c["canDeliver"]))
	return QuestSys.has_flag(p, str(c["flag"])) == bool(c["set"])


static func all_ok(w: SimWorld, p: SimEntity, cs: Variant) -> bool:
	if cs == null:
		return true
	for c: Dictionary in cs:
		if not cond_ok(w, p, c):
			return false
	return true


## Node to show for `id`: follows routing nodes (next, first match). {} = nothing to show.
static func resolve(w: SimWorld, p: SimEntity, d: Dictionary, id: String) -> Dictionary:
	var cur: String = id
	for hop: int in 16:
		if cur == "":
			return {}
		var node: Dictionary = d["nodes"].get(cur, {})
		if node.is_empty():
			return {}
		if not node.has("next"):
			return {"id": cur, "node": node}
		var nxt: String = ""
		for n: Dictionary in node["next"]:
			if all_ok(w, p, n.get("if")):
				nxt = str(n["goto"]) if n.get("goto") != null else ""
				break
		cur = nxt
	return {}


## Choices whose conditions hold: [{index, choice}].
static func visible_choices(w: SimWorld, p: SimEntity, node: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cs: Array = node.get("choices", [])
	for i: int in cs.size():
		if all_ok(w, p, (cs[i] as Dictionary).get("if")):
			out.append({"index": i, "choice": cs[i]})
	return out
