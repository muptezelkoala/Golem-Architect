extends GutTest
## World generation equals docs/golden/world.json (tolerance 1e-4). Until Aşama 26 the fixture came from the TS port
## (tools/dev/world-golden.ts); Aşama 27 (cliffs, falls, new terrain) retook it from Godot on purpose: run once with
## GOLEM_RETAKE=world (test_retake_world rewrites every compared value in place, same layout), then run normally.
## Prints "GOLDEN world: <matched> matched, <mismatched> mismatched" (report line).

const TOL: float = 1e-4

var g: Dictionary = GoldenIO.json("docs/golden/world.json")
var matched: int = 0
var mismatched: int = 0
var notes: PackedStringArray = PackedStringArray()
## Mismatch count per kind (first word of the label), printed with the report line.
var kinds: Dictionary = {}


func _num(a: float, b: float, what: String, tol: float = TOL) -> void:
	if absf(a - b) <= tol:
		matched += 1
	else:
		mismatched += 1
		var kd: String = what.get_slice(" ", 0)
		if kd == "seed":
			kd = "seed:" + what.get_slice(" ", what.get_slice_count(" ") - 1)
		kinds[kd] = int(kinds.get(kd, 0)) + 1
		if notes.size() < 12:
			notes.append("%s: godot %s ts %s" % [what, str(a), str(b)])


func _same(a: Variant, b: Variant, what: String) -> void:
	if a == b:
		matched += 1
	else:
		mismatched += 1
		var kd: String = what.get_slice(" ", 0)
		if kd == "seed":
			kd = "seed:" + what.get_slice(" ", what.get_slice_count(" ") - 1)
		kinds[kd] = int(kinds.get(kd, 0)) + 1
		if notes.size() < 12:
			notes.append("%s: godot %s ts %s" % [what, str(a), str(b)])


func test_world_golden() -> void:
	assert_false(g.is_empty(), "docs/golden/world.json (npx tsx tools/dev/world-golden.ts)")
	var base: WorldGen = WorldGen.new().build(DataStore.load_json)
	var t: Terrain = base.terrain
	# terrain
	var bridges: Array = g["bridges"]
	_same(t.bridges.size(), bridges.size(), "bridge count")
	for i: int in mini(bridges.size(), t.bridges.size()):
		var b: Dictionary = bridges[i]
		var o: Terrain.Bridge = t.bridges[i]
		for k: Array in [["x", o.x], ["z", o.z], ["dx", o.dx], ["dz", o.dz], ["halfLen", o.half_len], ["halfWid", o.half_wid], ["deckY", o.deck_y]]:
			_num(k[1], float(b[k[0]]), "bridge." + str(k[0]))
	for r: Dictionary in g["roads"]:
		for pl: Terrain.Polyline in t.roads:
			if pl.id == r["id"]:
				_same(pl.xs.size(), int(r["points"]), "road %s points" % pl.id)
				_num(pl.length, float(r["length"]), "road %s length" % pl.id)
	for r: Dictionary in g["rivers"]:
		for pl: Terrain.Polyline in t.rivers:
			if pl.id == r["id"]:
				_same(pl.xs.size(), int(r["points"]), "river points")
				_num(pl.length, float(r["length"]), "river length")
	for h: Array in g["heights"]:
		t.sample(float(h[0]), float(h[1]))
		_num(t.out_h, float(h[2]), "height %s,%s" % [h[0], h[1]])
		_num(t.out_path, float(h[3]), "path")
		_num(t.out_wet, float(h[4]), "wet")
	# nodes, NPCs, well, spawn
	var nodes: Array = g["nodes"]
	_same(base.nodes.size(), nodes.size(), "node count")
	for i: int in mini(nodes.size(), base.nodes.size()):
		var n: Array = nodes[i]
		var o: Dictionary = base.nodes[i]
		_same(o["id"], n[0], "node id")
		_same(o["type"], n[1], "node type")
		_num(o["x"], float(n[2]), "node %s x" % n[0])
		_num(o["z"], float(n[3]), "node %s z" % n[0])
		_num(o["rot"], float(n[4]), "node rot")
	var npcs: Array = g["npcs"]
	_same(base.npcs.size(), npcs.size(), "npc count")
	for i: int in mini(npcs.size(), base.npcs.size()):
		_same(base.npcs[i]["id"], npcs[i][0], "npc id")
		_num(base.npcs[i]["x"], float(npcs[i][1]), "npc x")
		_num(base.npcs[i]["z"], float(npcs[i][2]), "npc z")
	_num(base.well["x"], float(g["well"]["x"]), "well x")
	_num(base.well["z"], float(g["well"]["z"]), "well z")
	_num(base.spawn["x"], float(g["spawn"]["x"]), "spawn x")
	_num(base.spawn["z"], float(g["spawn"]["z"]), "spawn z")
	# per seed: decor, village, colliders, camp homes
	for wg: Dictionary in g["worlds"]:
		var seed: int = int(wg["seed"])
		var w: WorldGen = base if seed == WorldGen.LAYOUT_SEED else WorldGen.new().build(DataStore.load_json, seed)
		_check_world(w, wg)
	print("GOLDEN world: %d matched, %d mismatched%s" % [matched, mismatched, (" " + str(kinds)) if mismatched > 0 else ""])
	for s: String in notes:
		print("  " + s)
	assert_eq(mismatched, 0, "world golden mismatches: %s" % ", ".join(notes))


func _check_world(w: WorldGen, wg: Dictionary) -> void:
	var tag: String = "seed %d " % int(wg["seed"])
	var c: Dictionary = wg["counts"]
	var inst: Array[Layout.Inst] = w.layout.instances
	var clean: Array[Layout.Inst] = w.village_looks["clean"]
	var ruined: Array[Layout.Inst] = w.village_looks["ruined"]
	var trees: Array[Layout.Inst] = []
	for it: Layout.Inst in inst:
		if Layout.is_tree_id(it.model):
			trees.append(it)
	_same(inst.size(), int(c["instances"]), tag + "instances")
	_same(trees.size(), int(c["trees"]), tag + "trees")
	_same(w.layout.glows.size(), int(c["glows"]), tag + "glows")
	_same(w.colliders.circles.size() / 3, int(c["circles"]), tag + "circles")
	_same(w.colliders.boxes.size() / 6, int(c["boxes"]), tag + "boxes")
	_same(clean.size(), int(c["villageClean"]), tag + "village clean")
	_same(ruined.size(), int(c["villageRuined"]), tag + "village ruined")
	_same(w.ruined_colliders.circles.size() / 3, int(c["ruinedCircles"]), tag + "ruined circles")
	_same(w.ruined_colliders.boxes.size() / 6, int(c["ruinedBoxes"]), tag + "ruined boxes")
	# per-model sums (every instance)
	var sums: Dictionary = {}
	for it: Layout.Inst in inst:
		if not sums.has(it.model):
			sums[it.model] = PackedFloat64Array([0, 0, 0, 0, 0, 0, 0])
		var s: PackedFloat64Array = sums[it.model]
		s[0] += 1.0
		s[1] += it.x
		s[2] += it.z
		s[3] += it.y
		s[4] += it.rot_y
		s[5] += it.scale
		s[6] += it.rank
		sums[it.model] = s
	var models: Dictionary = wg["models"]
	_same(sums.size(), models.size(), tag + "model kinds")
	for m: String in models:
		var ts: Dictionary = models[m]
		var s: PackedFloat64Array = sums.get(m, PackedFloat64Array([0, 0, 0, 0, 0, 0, 0]))
		var n: float = float(ts["n"])
		_same(int(s[0]), int(n), tag + m + " n")
		var tol: float = TOL * maxf(1.0, n)
		_num(s[1], float(ts["x"]), tag + m + " sum x", tol)
		_num(s[2], float(ts["z"]), tag + m + " sum z", tol)
		_num(s[3], float(ts["y"]), tag + m + " sum y", tol)
		_num(s[4], float(ts["rot"]), tag + m + " sum rot", tol)
		_num(s[5], float(ts["scale"]), tag + m + " sum scale", tol)
		_num(s[6], float(ts["rank"]), tag + m + " sum rank", tol)
	# every tree
	var gt: Array = wg["trees"]
	for i: int in mini(gt.size(), trees.size()):
		var a: Array = gt[i]
		var o: Layout.Inst = trees[i]
		_same(o.model, a[0], tag + "tree model")
		_num(o.x, float(a[1]), tag + "tree %d x" % i)
		_num(o.z, float(a[2]), tag + "tree %d z" % i)
		_num(o.y, float(a[3]), tag + "tree %d y" % i)
		_num(o.rot_y, float(a[4]), tag + "tree %d rot" % i)
		_num(o.scale, float(a[5]), tag + "tree %d scale" % i)
	# first 40 instances, every field
	var first: Array = wg["first"]
	for i: int in mini(first.size(), inst.size()):
		var a: Array = first[i]
		var o: Layout.Inst = inst[i]
		_same(o.model, a[0], tag + "first model")
		var vals: Array[float] = [o.x, o.z, o.y, o.rot_y, o.tilt_x, o.tilt_z, o.scale, o.bright, o.warm, o.shadow, o.rank]
		for k: int in vals.size():
			_num(vals[k], float(a[k + 1]), tag + "first %d field %d" % [i, k])
	# village (ruined look)
	var gv: Array = wg["village"]
	for i: int in mini(gv.size(), ruined.size()):
		var a: Array = gv[i]
		var o: Layout.Inst = ruined[i]
		_same(o.model, a[0], tag + "village model")
		for k: int in 5:
			_num([o.x, o.z, o.y, o.rot_y, o.scale][k], float(a[k + 1]), tag + "village %d %s" % [i, ["x", "z", "y", "rot", "scale"][k]])
	# colliders checksum
	var csum: float = 0.0
	for v: float in w.colliders.circles:
		csum += v
	var bsum: float = 0.0
	for v: float in w.colliders.boxes:
		bsum += v
	_num(csum, float(wg["collidersSum"]["circles"]), tag + "circle sum", 1e-3)
	_num(bsum, float(wg["collidersSum"]["boxes"]), tag + "box sum", 1e-3)
	# camp homes
	var gc: Array = wg["camps"]
	_same(w.camps.size(), gc.size(), tag + "camps")
	for i: int in mini(gc.size(), w.camps.size()):
		var cg: Dictionary = gc[i]
		var cw: Dictionary = w.camps[i]
		_same(cw["id"], cg["id"], tag + "camp id")
		_num(cw["x"], float(cg["x"]), tag + "camp x")
		_num(cw["z"], float(cg["z"]), tag + "camp z")
		var sg: Array = cg["slots"]
		var sw: Array = cw["slots"]
		_same(sw.size(), sg.size(), tag + "camp slots")
		for j: int in mini(sg.size(), sw.size()):
			_same(sw[j]["enemy"], sg[j]["enemy"], tag + "slot enemy")
			_num(sw[j]["x"], float(sg[j]["x"]), tag + "slot %s/%d x" % [cg["id"], j])
			_num(sw[j]["z"], float(sg[j]["z"]), tag + "slot %s/%d z" % [cg["id"], j])


## GOLEM_RETAKE=world: rewrites docs/golden/world.json from this build (every field the test compares; same layout).
func test_retake_world() -> void:
	if OS.get_environment("GOLEM_RETAKE") != "world":
		pass_test("retake off")
		return
	var base: WorldGen = WorldGen.new().build(DataStore.load_json)
	var t: Terrain = base.terrain
	for i: int in (g["bridges"] as Array).size():
		var o: Terrain.Bridge = t.bridges[i]
		g["bridges"][i] = {"x": o.x, "z": o.z, "dx": o.dx, "dz": o.dz, "halfLen": o.half_len, "halfWid": o.half_wid, "deckY": o.deck_y}
	for r: Dictionary in g["roads"]:
		for pl: Terrain.Polyline in t.roads:
			if pl.id == r["id"]:
				r["points"] = pl.xs.size()
				r["length"] = pl.length
	for r: Dictionary in g["rivers"]:
		for pl: Terrain.Polyline in t.rivers:
			if pl.id == r["id"]:
				r["points"] = pl.xs.size()
				r["length"] = pl.length
	for h: Array in g["heights"]:
		t.sample(float(h[0]), float(h[1]))
		h[2] = t.out_h
		h[3] = t.out_path
		h[4] = t.out_wet
	var nodes: Array = []
	for o: Dictionary in base.nodes:
		nodes.append([o["id"], o["type"], o["x"], o["z"], o["rot"]])
	g["nodes"] = nodes
	var npcs: Array = []
	for o: Dictionary in base.npcs:
		npcs.append([o["id"], o["x"], o["z"]])
	g["npcs"] = npcs
	g["well"] = {"x": base.well["x"], "z": base.well["z"]}
	g["spawn"] = {"x": base.spawn["x"], "z": base.spawn["z"]}
	for wg: Dictionary in g["worlds"]:
		var seed: int = int(wg["seed"])
		var w: WorldGen = base if seed == WorldGen.LAYOUT_SEED else WorldGen.new().build(DataStore.load_json, seed)
		_retake_world(w, wg)
	var fa: FileAccess = FileAccess.open(GoldenIO.repo_path("docs/golden/world.json"), FileAccess.WRITE)
	fa.store_string(JSON.stringify(g, "", false, true))
	fa.close()
	print("GOLDEN world retaken")
	pass_test("retaken")


func _retake_world(w: WorldGen, wg: Dictionary) -> void:
	var inst: Array[Layout.Inst] = w.layout.instances
	var clean: Array[Layout.Inst] = w.village_looks["clean"]
	var ruined: Array[Layout.Inst] = w.village_looks["ruined"]
	var trees: Array = []
	var sums: Dictionary = {}
	for it: Layout.Inst in inst:
		if Layout.is_tree_id(it.model):
			trees.append([it.model, it.x, it.z, it.y, it.rot_y, it.scale])
		if not sums.has(it.model):
			sums[it.model] = {"n": 0, "x": 0.0, "z": 0.0, "y": 0.0, "rot": 0.0, "scale": 0.0, "rank": 0.0}
		var s: Dictionary = sums[it.model]
		s["n"] = int(s["n"]) + 1
		s["x"] = float(s["x"]) + it.x
		s["z"] = float(s["z"]) + it.z
		s["y"] = float(s["y"]) + it.y
		s["rot"] = float(s["rot"]) + it.rot_y
		s["scale"] = float(s["scale"]) + it.scale
		s["rank"] = float(s["rank"]) + it.rank
	wg["counts"] = {"instances": inst.size(), "trees": trees.size(), "glows": w.layout.glows.size(),
		"circles": w.colliders.circles.size() / 3, "boxes": w.colliders.boxes.size() / 6, "villageClean": clean.size(),
		"villageRuined": ruined.size(), "ruinedCircles": w.ruined_colliders.circles.size() / 3,
		"ruinedBoxes": w.ruined_colliders.boxes.size() / 6}
	wg["models"] = sums
	wg["trees"] = trees
	var first: Array = []
	for i: int in mini((wg["first"] as Array).size(), inst.size()):
		var o: Layout.Inst = inst[i]
		first.append([o.model, o.x, o.z, o.y, o.rot_y, o.tilt_x, o.tilt_z, o.scale, o.bright, o.warm, o.shadow, o.rank])
	wg["first"] = first
	var vil: Array = []
	for o: Layout.Inst in ruined:
		vil.append([o.model, o.x, o.z, o.y, o.rot_y, o.scale])
	wg["village"] = vil
	var csum: float = 0.0
	for v: float in w.colliders.circles:
		csum += v
	var bsum: float = 0.0
	for v: float in w.colliders.boxes:
		bsum += v
	wg["collidersSum"] = {"circles": csum, "boxes": bsum}
	var camps: Array = []
	for cw: Dictionary in w.camps:
		var slots: Array = []
		for sl: Dictionary in cw["slots"]:
			slots.append({"enemy": sl["enemy"], "x": sl["x"], "z": sl["z"]})
		camps.append({"id": cw["id"], "x": cw["x"], "z": cw["z"], "slots": slots})
	wg["camps"] = camps
