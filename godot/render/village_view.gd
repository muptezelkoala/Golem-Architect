class_name VillageView
extends Node3D
## Villagers and the named NPCs (Aşama 25; render only, reads the sim). Looks 0-5 are the villagers (they walk out
## of their houses when the raiders are gone), looks 6-10 the NPCs (elder, smith, gatherer, merchant, trainer; own
## cloth and accessories). One MultiMesh per (look, part); an absent figure hides its look's parts. NPCs walk from
## their house to their place when they unlock; the elder follows the sim's escort. Name + "!" / "?" marker are
## Label3D above the NPCs near the golem.

const NPC_LOOK0: int = 6
const NAME_RANGE: float = 11.0

class Fig:
	extends RefCounted
	var look: int = 0
	var npc: String = ""
	var index: int = 0
	var pos: Vector3 = Vector3.ZERO
	var rot: float = 0.0
	var walking: bool = false
	var shown: bool = false
	var seed_phase: float = 0.0
	var mms: Dictionary = {}
	var nodes: Array[MultiMeshInstance3D] = []
	var label: Label3D
	var marker: Label3D
	var bob: float = 0.0

var figs: Array[Fig] = []
var _gen: WorldGen
var _t: float = 0.0
var _escort_pos: Vector3 = Vector3.ZERO
var _escort_init: bool = false
var _marker_t: float = 0.0


func setup(gen: WorldGen) -> void:
	_gen = gen
	var def: Dictionary = Sim.data.village
	var vl: Dictionary = def.get("villagers", {})
	var list: Array = vl.get("list", [])
	for i: int in list.size():
		var f: Fig = Fig.new()
		f.look = i % NPC_LOOK0
		f.index = i
		f.seed_phase = float(i) * 1.3
		_make(f)
		figs.append(f)
	var k: int = 0
	for n: Dictionary in Sim.data.npcs:
		var f2: Fig = Fig.new()
		f2.look = NPC_LOOK0 + k
		f2.npc = str(n["id"])
		f2.seed_phase = float(k) * 2.1 + 0.4
		_make(f2)
		f2.label = _label(tr("npc." + f2.npc), 0.0042, Color("#e8e2d4"), 2.45)
		f2.marker = _label("", 0.011, Color("#f2c94c"), 2.95)
		figs.append(f2)
		k += 1


func _label(text: String, size: float, color: Color, y: float) -> Label3D:
	var l: Label3D = Label3D.new()
	l.text = text
	l.pixel_size = size
	l.font_size = 64
	l.outline_size = 14
	l.modulate = color
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.visible = false
	l.position.y = y
	add_child(l)
	return l


func _make(f: Fig) -> void:
	var parts: Dictionary = VillagerView.meshes(f.look)
	for part: String in ["body", "head", "arm", "leg"]:
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = parts[part]
		mm.instance_count = 2 if part == "arm" or part == "leg" else 1
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "fig_%d_%s" % [f.look, part]
		mmi.multimesh = mm
		mmi.material_override = ArtDirector.model_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ArtDirector.shadows_on(ArtDirector.quality) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visible = false
		add_child(mmi)
		f.mms[part] = mm
		f.nodes.append(mmi)


## World point along a polyline of village-relative points (doors, path, spot) after walking `dist` units.
static func along(pts: Array[Vector2], dist: float) -> Dictionary:
	var left: float = dist
	for i: int in pts.size() - 1:
		var seg: float = pts[i].distance_to(pts[i + 1])
		if left <= seg:
			var u: float = left / maxf(seg, 0.001)
			return {"p": pts[i].lerp(pts[i + 1], u), "dir": (pts[i + 1] - pts[i]).normalized(), "walking": true}
		left -= seg
	var d: Vector2 = (pts[-1] - pts[-2]).normalized() if pts.size() > 1 else Vector2.ZERO
	return {"p": pts[-1], "dir": d, "walking": false}


func _door(vd: Dictionary, house: int) -> Vector2:
	for b: Dictionary in vd.get("buildings", []):
		if int(b["item"]) == house:
			return Vector2(float(b["door"][0]), float(b["door"][1]))
	return Vector2.ZERO


func _pts(first: Vector2, mid: Array, last: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = [first]
	for m: Array in mid:
		out.append(Vector2(float(m[0]), float(m[1])))
	out.append(last)
	return out


## Where figure f stands this frame (world x, z, rot, walking) or hidden.
func _place(f: Fig, w: SimWorld, dt: float) -> void:
	f.shown = false
	f.walking = false
	var speed: float = float(Data.json("villages")["villagerLook"]["walkSpeed"])
	if f.npc == "":
		var vd: Dictionary = w.data.village
		var vs: SimWorld.VillageSim = VillageSys.village_sim(w, str(vd["id"]))
		if vs == null or vs.state == "invaded":
			return
		var e: Dictionary = vd["villagers"]["list"][f.index]
		var spot: Vector2 = Vector2(float(e["spot"][0]), float(e["spot"][1]))
		var sec: float = float(vs.t) / float(SimWorld.TICK_RATE) if vs.state == "cleared" else INF
		sec -= float(f.index) * 1.6
		if sec < 0.0:
			return
		var pts: Array[Vector2] = _pts(_door(vd, int(e["house"])), e.get("path", []), spot)
		var r: Dictionary = along(pts, sec * speed if sec != INF else 1.0e9)
		var p: Vector2 = r["p"]
		f.pos = Vector3(float(vd["x"]) + p.x, 0.0, float(vd["z"]) + p.y)
		f.walking = bool(r["walking"])
		var dir: Vector2 = r["dir"]
		f.rot = atan2(dir.x, dir.y) if f.walking else atan2(-spot.x, -spot.y)
		f.shown = true
		return
	var n: Dictionary = w.data.npcs_by_id[f.npc]
	var vd2: Dictionary = VillageSys.def_of(w, str(n["village"]))
	var v: SimWorld.VillageSim = VillageSys.village_sim(w, str(n["village"]))
	if v == null or not VillageSys.npc_unlocked(w, n, v):
		return
	f.shown = true
	var es: Dictionary = w.escort
	if f.npc == "elder" and not es.is_empty() and str(es["phase"]) != "done":
		var target: Vector3 = Vector3(float(es["x"]), 0.0, float(es["z"]))
		if not _escort_init:
			_escort_pos = target
			_escort_init = true
		_escort_pos = _escort_pos.lerp(target, 1.0 - exp(-dt * 18.0))
		f.pos = _escort_pos
		f.rot = float(es["rot"])
		f.walking = bool(es["walking"])
		return
	var sp: Dictionary = VillageSys.npc_spot(n, v.state)
	var spot2: Vector2 = Vector2(float(sp["x"]), float(sp["z"]))
	var base: Vector2 = Vector2(float(vd2["x"]), float(vd2["z"]))
	var rot: float = deg_to_rad(float(sp["rot"]))
	var pts2: Array[Vector2] = []
	var sec2: float = INF
	if n.has("outside") and v.state != "invaded":
		var o: Dictionary = n["outside"]
		pts2 = _pts(Vector2(float(o["x"]), float(o["z"])), n.get("path", []), spot2)
		sec2 = float(v.t) / float(SimWorld.TICK_RATE) if v.state == "cleared" else INF
	elif n.has("from") and (n["from"] as Dictionary).has("house"):
		pts2 = _pts(_door(vd2, int((n["from"] as Dictionary)["house"])), n.get("path", []), spot2)
		sec2 = VillageSys.npc_unlock_sec(w, n, v)
	if pts2.is_empty() or sec2 == INF:
		f.pos = Vector3(base.x + spot2.x, 0.0, base.y + spot2.y)
		f.rot = rot
		return
	var r2: Dictionary = along(pts2, maxf(0.0, sec2) * speed)
	var q: Vector2 = r2["p"]
	f.pos = Vector3(base.x + q.x, 0.0, base.y + q.y)
	f.walking = bool(r2["walking"])
	var d2: Vector2 = r2["dir"]
	f.rot = atan2(d2.x, d2.y) if f.walking else rot


## Per frame: place, pose and show the figures near the focus; labels and markers on the NPCs near the golem.
func sync(w: SimWorld, dt: float, focus: Vector3, player: SimEntity) -> void:
	_t += dt
	_marker_t += dt
	for f: Fig in figs:
		_place(f, w, dt)
		var near: bool = f.shown and Vector2(f.pos.x - focus.x, f.pos.z - focus.z).length() < 70.0
		for node: MultiMeshInstance3D in f.nodes:
			node.visible = near
		if f.label != null:
			var close: bool = near and Vector2(f.pos.x - player.x, f.pos.z - player.z).length() < NAME_RANGE
			f.label.visible = close
			var mk: String = QuestSys.marker(w, player, f.npc) if close else ""
			f.marker.visible = mk != ""
			if mk != "":
				f.marker.text = mk
				f.marker.modulate = Color("#f2c94c") if mk == "!" else Color("#9fd8ff")
				f.bob = sin(_marker_t * 3.0) * 0.06
		if not near:
			continue
		f.pos.y = _gen.terrain.height_at(f.pos.x, f.pos.z)
		var xf: Transform3D = Transform3D(Basis(Vector3.UP, f.rot), f.pos)
		var ps: Array[Transform3D] = VillagerView.pose("walk" if f.walking else "idle", _t, f.seed_phase, f.look)
		(f.mms["body"] as MultiMesh).set_instance_transform(0, xf * ps[0])
		(f.mms["head"] as MultiMesh).set_instance_transform(0, xf * ps[1])
		(f.mms["arm"] as MultiMesh).set_instance_transform(0, xf * ps[2])
		(f.mms["arm"] as MultiMesh).set_instance_transform(1, xf * ps[3])
		(f.mms["leg"] as MultiMesh).set_instance_transform(0, xf * ps[4])
		(f.mms["leg"] as MultiMesh).set_instance_transform(1, xf * ps[5])
		if f.label != null:
			f.label.global_position = Vector3(f.pos.x, f.pos.y + 2.45, f.pos.z)
			f.marker.global_position = Vector3(f.pos.x, f.pos.y + 2.95 + f.bob, f.pos.z)
