class_name CoverScatter
extends RefCounted
## Aşama 32.3a data-driven ground cover placement (godot/data/art/cover.json), render only, pure and thread-safe
## (chunk worker: reads a precomputed CoverScatter.Field and the parsed config, never the SceneTree).
## Used by the debug natural trial area (debug/ground_trial.gd) in 32.3a; the production map keeps GroundClutter
## until the user's choice (32.3b moves the world chunk worker onto this with a Field built from GroundLayers +
## TerrainBake and removes the hard-coded probabilities there).
##
## Placement, per cover type, on a WORLD lattice of cluster cells (cell = cluster.spacing m, jittered centre, rng
## seeded by world seed + type + cell): a cluster belongs to the chunk that holds its centre (no duplicates, no seam,
## the same result whichever chunk loads first or again). Cluster chance = type density x affinity at the centre;
## each tuft re-checks the affinity at its own position (cluster edges follow the ground, no hard rim). Affinity =
## ground classes (Z1-Z6 weights) x moisture preference x slope x path (core clear, edge boost) x settlement x
## rock / tree proximity (precomputed distance fields, no object scan) x macro density noise (8-30 m empty / dense
## areas). Small scale: height, width from the card's photo aspect, yaw, lean and colour per tuft, taller tufts in
## the cluster middle.
## Output per chunk: one card surface (atlas) + one stone surface (photogrammetry stones) = the same two draw calls
## as GroundClutter.

const Z: Array[String] = ["Z1", "Z2", "Z3", "Z4", "Z5", "Z6"]
const KINDS: Array[String] = ["grass", "plant", "fern", "debris", "stone"]
const TYPE_KEYS: Array[String] = ["id", "kind", "cells", "weights", "h", "density", "cluster", "lean_deg", "tint", "tone", "wind",
	"ground", "moisture", "slope_max", "path", "settle", "near", "macro", "quality"]
## Optional (32.3b-1; absent = the 32.3a output, bit for bit): "color" [r, g, b] hue of the type (olive / forest green,
## straw), "tip" [r, g, b] extra tint of the tips (controlled tip variation), "root" root darkening (default 0.62,
## debris 0.5). Atlas cells may carry "tone" (per photo brightness correction, e.g. a pale scan darkened).
const OPT_RGB: Array[String] = ["color", "tip"]


## Precomputed ground data on a square grid (world XZ origin, step m, n x n vertices). Channels are flat arrays.
class Field:
	extends RefCounted
	var ox: float = 0.0
	var oz: float = 0.0
	var step: float = 1.0
	var n: int = 0
	var height: PackedFloat32Array
	var zw: Array[PackedFloat32Array] = [] # Z1..Z6 ground class weights
	var moist: PackedFloat32Array
	var slope: PackedFloat32Array # 0 flat .. 1 vertical (1 - normal.y)
	var path_d: PackedFloat32Array # distance to the path centre line (m)
	var path_half: float = 1.4
	var settle: PackedFloat32Array
	var rock_d: PackedFloat32Array # distance to the nearest rock edge (m)
	var tree_d: PackedFloat32Array # distance to the nearest tree trunk (m)
	var water: PackedFloat32Array

	## Errors for missing or wrongly sized channels (the placement never reads a channel that is not there).
	func check() -> PackedStringArray:
		var e: PackedStringArray = PackedStringArray()
		var nn: int = n * n
		if n < 2:
			e.append("field: n < 2")
		if zw.size() != 6:
			e.append("field: zw needs 6 ground classes (Z1-Z6), has %d" % zw.size())
		for i: int in zw.size():
			if zw[i].size() != nn:
				e.append("field: zw[%d] size %d != %d" % [i, zw[i].size(), nn])
		var ch: Dictionary = {"height": height, "moist": moist, "slope": slope, "path_d": path_d, "settle": settle,
			"rock_d": rock_d, "tree_d": tree_d, "water": water}
		for k: String in ch:
			if (ch[k] as PackedFloat32Array).size() != nn:
				e.append("field: %s size %d != %d" % [k, (ch[k] as PackedFloat32Array).size(), nn])
		return e

	func at(a: PackedFloat32Array, x: float, z: float) -> float:
		var fx: float = clampf((x - ox) / step, 0.0, float(n - 1) - 0.001)
		var fz: float = clampf((z - oz) / step, 0.0, float(n - 1) - 0.001)
		var i: int = int(fx)
		var j: int = int(fz)
		var tx: float = fx - float(i)
		var tz: float = fz - float(j)
		var k: int = j * n + i
		return lerpf(lerpf(a[k], a[k + 1], tx), lerpf(a[k + n], a[k + n + 1], tx), tz)

	func normal_at(x: float, z: float) -> Vector3:
		var e: float = step
		return Vector3(at(height, x - e, z) - at(height, x + e, z), 2.0 * e, at(height, x, z - e) - at(height, x, z + e)).normalized()


# ---------------------------------------------------------------- config

## Parses and validates cover.json; every error is reported (push_error) and an invalid file gives {}.
static func load_config(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (v is Dictionary):
		push_error("cover: cannot parse " + path)
		return {}
	var errs: PackedStringArray = validate(v)
	for e: String in errs:
		push_error("cover: " + e)
	return {} if not errs.is_empty() else v


static func validate(cfg: Dictionary) -> PackedStringArray:
	var e: PackedStringArray = PackedStringArray()
	for k: String in ["seed", "macro", "profiles", "quality", "types"]:
		if not cfg.has(k):
			e.append("missing key " + k)
	if not e.is_empty():
		return e
	var mac: Dictionary = cfg["macro"]
	for k: String in ["scale_m", "floor", "ceil"]:
		if not mac.has(k):
			e.append("macro: missing " + k)
	for pn: String in cfg["profiles"]:
		var p: Dictionary = cfg["profiles"][pn]
		for k: String in ["density", "count", "radius", "height"]:
			if not (p.get(k) is float) or float(p[k]) < 0.0:
				e.append("profile %s: %s missing or < 0" % [pn, k])
	for qn: String in cfg["quality"]:
		var q: Dictionary = cfg["quality"][qn]
		for k: String in ["density", "fade", "wind", "backlight", "radius"]:
			if not q.has(k):
				e.append("quality %s: missing %s" % [qn, k])
		if q.has("fade") and ((q["fade"] as Array).size() != 2 or float(q["fade"][0]) >= float(q["fade"][1])):
			e.append("quality %s: fade must be [near < far]" % qn)
	var ids: Dictionary = {}
	for t: Dictionary in cfg["types"]:
		var tid: String = str(t.get("id", "?"))
		var missing: bool = false
		for k: String in TYPE_KEYS:
			if not t.has(k):
				e.append("type %s: missing %s" % [tid, k])
				missing = true
		if missing:
			continue
		for k: String in OPT_RGB:
			if t.has(k) and (not (t[k] is Array) or (t[k] as Array).size() != 3):
				e.append("type %s: %s must be [r, g, b]" % [tid, k])
		if t.has("root") and (float(t["root"]) <= 0.0 or float(t["root"]) > 1.0):
			e.append("type %s: root must be in (0, 1]" % tid)
		if ids.has(tid):
			e.append("type %s: duplicate id" % tid)
		ids[tid] = true
		if not KINDS.has(str(t["kind"])):
			e.append("type %s: kind %s not in %s" % [tid, t["kind"], KINDS])
		if (t["cells"] as Array).is_empty() or (t["cells"] as Array).size() != (t["weights"] as Array).size():
			e.append("type %s: cells / weights empty or of different size" % tid)
		var h: Array = t["h"]
		if h.size() != 2 or float(h[0]) <= 0.0 or float(h[0]) > float(h[1]) or float(h[1]) > 1.0:
			e.append("type %s: h must be [min <= max] in (0, 1] m" % tid)
		var cl: Dictionary = t["cluster"]
		for k: String in ["spacing", "radius", "count"]:
			if not cl.has(k):
				e.append("type %s: cluster.%s missing" % [tid, k])
		if cl.has("spacing") and float(cl["spacing"]) < 0.3:
			e.append("type %s: cluster.spacing < 0.3 m" % tid)
		for zk: String in (t["ground"] as Dictionary):
			if not Z.has(zk):
				e.append("type %s: ground class %s not in %s" % [tid, zk, Z])
		for k: String in ["pref", "width"]:
			if not (t["moisture"] as Dictionary).has(k):
				e.append("type %s: moisture.%s missing" % [tid, k])
		for k: String in ["core", "edge", "edge_w"]:
			if not (t["path"] as Dictionary).has(k):
				e.append("type %s: path.%s missing" % [tid, k])
		for k: String in ["rock", "tree", "r"]:
			if not (t["near"] as Dictionary).has(k):
				e.append("type %s: near.%s missing" % [tid, k])
		for qn: String in cfg["quality"]:
			if not (t["quality"] as Dictionary).has(qn):
				e.append("type %s: quality.%s missing" % [tid, qn])
	return e


## Atlas metadata (tools/terrain/cover_cards.py --list): id -> {uv: Rect2 (top-left origin), w, h, kind}.
static func atlas_cells(meta: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for c: Dictionary in meta.get("cells", []):
		var uv: Array = c["uv"]
		out[str(c["id"])] = {"uv": Rect2(float(uv[0]), float(uv[1]), float(uv[2]) - float(uv[0]), float(uv[3]) - float(uv[1])),
			"w": float(c["w_m"]), "h": float(c["h_m"]), "kind": str(c["kind"]), "tone": _tone(c.get("tone", 1.0))}
	return out


## Cell tone: a brightness factor or an [r, g, b] correction (pale / off-hue scans), as a Color (default white).
static func _tone(v: Variant) -> Color:
	if v is Array and (v as Array).size() == 3:
		return Color(float(v[0]), float(v[1]), float(v[2]))
	return Color(float(v), float(v), float(v))


## Errors for type cells that are missing from the atlas / stone set (checked before the worker starts).
static func check_cells(cfg: Dictionary, cells: Dictionary, stones: Dictionary) -> PackedStringArray:
	var e: PackedStringArray = PackedStringArray()
	for t: Dictionary in cfg["types"]:
		for c: Variant in t["cells"]:
			if str(t["kind"]) == "stone":
				if not stones.has(str(c)):
					e.append("type %s: stone %s not in the stone set" % [t["id"], c])
			elif not cells.has(str(c)):
				e.append("type %s: cell %s not in the atlas" % [t["id"], c])
	return e


static func make_macro(cfg: Dictionary) -> FastNoiseLite:
	var nz: FastNoiseLite = FastNoiseLite.new()
	nz.seed = int(cfg["seed"]) + 77
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.frequency = 1.0 / float(cfg["macro"]["scale_m"])
	nz.fractal_octaves = 2
	return nz


# ---------------------------------------------------------------- placement

## Builds one chunk (world XZ rect). opts: profile (cfg.profiles key), quality (cfg.quality key), focus (Vector3,
## Low radius tiers: only clusters within quality.radius + 2 m of it are built; 0 = no limit), macro (FastNoiseLite).
## Returns {"cards": mesh arrays or [], "stones": mesh arrays or [], "tufts": int, "cards_n": int, "stones_n": int}.
static func build(f: Field, cfg: Dictionary, cells: Dictionary, stones: Dictionary, rect: Rect2, opts: Dictionary) -> Dictionary:
	var prof: Dictionary = cfg["profiles"][str(opts["profile"])]
	var qn: String = str(opts["quality"])
	var q: Dictionary = cfg["quality"][qn]
	var macro: FastNoiseLite = opts["macro"]
	var focus: Vector3 = opts.get("focus", Vector3.ZERO)
	var lim: float = float(q["radius"])
	var cv: PackedVector3Array = PackedVector3Array()
	var cn: PackedVector3Array = PackedVector3Array()
	var cc: PackedColorArray = PackedColorArray()
	var cu: PackedVector2Array = PackedVector2Array()
	var c2: PackedVector2Array = PackedVector2Array()
	var sv: PackedVector3Array = PackedVector3Array()
	var sn: PackedVector3Array = PackedVector3Array()
	var sc: PackedColorArray = PackedColorArray()
	var su: PackedVector2Array = PackedVector2Array()
	var s2: PackedVector2Array = PackedVector2Array()
	var tufts: int = 0
	var ncards: int = 0
	var nstones: int = 0
	var per: Dictionary = {}
	var mac: Dictionary = cfg["macro"]
	var seed: int = int(cfg["seed"])
	# 32.3b-2 LB bake: opts.points = no meshes, one record per tuft [x, z, height, type index, r, g, b] (base colour)
	var pts_on: bool = bool(opts.get("points", false))
	var pts: PackedFloat32Array = PackedFloat32Array()
	var pcell: PackedStringArray = PackedStringArray()
	for ti: int in (cfg["types"] as Array).size():
		var t: Dictionary = cfg["types"][ti]
		var tq: float = float(t["quality"][qn])
		if tq <= 0.0:
			continue
		var cl: Dictionary = t["cluster"]
		var s: float = float(cl["spacing"])
		var kind: String = str(t["kind"])
		var hue: Array = t.get("color", [1.0, 1.0, 1.0])
		var tipc: Array = t.get("tip", [1.0, 1.0, 1.0])
		var rootk: float = float(t.get("root", 0.5 if kind == "debris" else 0.62))
		var w_sum: float = 0.0
		for wv: Variant in t["weights"]:
			w_sum += float(wv)
		for gz: int in range(floori(rect.position.y / s) - 1, ceili(rect.end.y / s) + 1):
			for gx: int in range(floori(rect.position.x / s) - 1, ceili(rect.end.x / s) + 1):
				var rng: RandomNumberGenerator = RandomNumberGenerator.new()
				rng.seed = hash([seed, ti, gx, gz])
				var cx: float = (float(gx) + 0.5 + rng.randf_range(-0.45, 0.45)) * s
				var cz: float = (float(gz) + 0.5 + rng.randf_range(-0.45, 0.45)) * s
				if not rect.has_point(Vector2(cx, cz)):
					continue # the owner chunk builds it
				if lim > 0.0 and Vector2(cx - focus.x, cz - focus.z).length() > lim + 2.0:
					continue
				var a0: float = _affinity(f, t, macro, mac, cx, cz)
				var pc: float = a0 * float(t["density"]) * float(prof["density"]) * float(q["density"]) * tq
				if rng.randf() >= minf(pc, 1.0):
					continue
				var cr: Array = cl["radius"]
				var ck: Array = cl["count"]
				var rad: float = rng.randf_range(float(cr[0]), float(cr[1])) * float(prof["radius"])
				var cnt: int = maxi(1, roundi(lerpf(float(ck[0]), float(ck[1]), pow(rng.randf(), 1.3)) * (0.5 + 0.5 * minf(a0, 1.0)) * float(prof["count"])))
				for k: int in cnt:
					var r: float = rad * minf(1.0, absf(_gauss(rng)) * 0.55)
					var ang: float = rng.randf() * TAU
					var px: float = cx + cos(ang) * r
					var pz: float = cz + sin(ang) * r
					if f.at(f.water, px, pz) > 0.5 or f.at(f.slope, px, pz) > float(t["slope_max"]):
						continue
					var al: float = _affinity(f, t, macro, mac, px, pz)
					# relative to the cluster centre: the cluster thins out where the ground turns against it (soft edge)
					if rng.randf() > minf(1.0, al / maxf(a0, 0.001)):
						continue
					var pick: float = rng.randf() * w_sum
					var cell: String = ""
					for ci: int in (t["cells"] as Array).size():
						pick -= float(t["weights"][ci])
						if pick <= 0.0 or ci == (t["cells"] as Array).size() - 1:
							cell = str(t["cells"][ci])
							break
					var y: float = f.at(f.height, px, pz)
					var hr: Array = t["h"]
					var hgt: float = rng.randf_range(float(hr[0]), float(hr[1])) * (1.0 + 0.25 * (1.0 - r / maxf(rad, 0.01))) * float(prof["height"])
					var anchor: Vector2 = Vector2(px, pz)
					var g: float = (1.0 + rng.randf_range(-1.0, 1.0) * float(t["tint"])) * float(t["tone"])
					tufts += 1
					per[t["id"]] = int(per.get(t["id"], 0)) + 1
					if pts_on:
						var tcl: Color = (cells[cell] as Dictionary).get("tone", Color.WHITE) if kind != "stone" else Color.WHITE
						pts.append_array(PackedFloat32Array([px, pz, hgt, float(ti), g * tcl.r * float(hue[0]), g * tcl.g * float(hue[1]), g * tcl.b * float(hue[2])]))
						pcell.append(cell)
						continue
					if kind == "stone":
						var st: Dictionary = stones[cell]
						_stone(rng, st, Vector3(px, y, pz), f.normal_at(px, pz), hgt / maxf(float(st["size_m"][1]), 0.01), g, anchor, sv, sn, sc, su, s2)
						nstones += 1
					elif kind == "debris":
						var cd: Dictionary = cells[cell]
						var td: Color = cd.get("tone", Color.WHITE)
						var colf: Color = Color(g * td.r * float(hue[0]) * rootk, g * td.g * float(hue[1]) * rootk, g * td.b * float(hue[2]) * (0.48 if rootk == 0.5 else rootk * 0.96), 0.0)
						_flat(rng, cd, Vector3(px, y, pz), f.normal_at(px, pz), hgt, colf, anchor, cv, cn, cc, cu, c2)
						ncards += 1
					else:
						var cd2: Dictionary = cells[cell]
						var wind: float = clampf(float(t["wind"]) * clampf(hgt / 0.3, 0.35, 1.3), 0.0, 0.49)
						var quads: int = 3 if kind == "fern" else 2
						var tc: Color = cd2.get("tone", Color.WHITE)
						var base: Color = Color(g * tc.r * float(hue[0]), g * tc.g * float(hue[1]), g * tc.b * float(hue[2]))
						_cross(rng, cd2, Vector3(px, y, pz), hgt, quads, float(t["lean_deg"]), base, tipc, rootk, wind + (0.5 if kind == "fern" else 0.0), anchor, cv, cn, cc, cu, c2)
						ncards += quads
	var out: Dictionary = {"cards": [], "stones": [], "tufts": tufts, "cards_n": ncards, "stones_n": nstones, "per": per}
	if pts_on:
		out["points"] = pts
		out["point_cells"] = pcell
	if not cv.is_empty():
		var ca: Array = []
		ca.resize(Mesh.ARRAY_MAX)
		ca[Mesh.ARRAY_VERTEX] = cv
		ca[Mesh.ARRAY_NORMAL] = cn
		ca[Mesh.ARRAY_COLOR] = cc
		ca[Mesh.ARRAY_TEX_UV] = cu
		ca[Mesh.ARRAY_TEX_UV2] = c2
		out["cards"] = ca
	if not sv.is_empty():
		var sa: Array = []
		sa.resize(Mesh.ARRAY_MAX)
		sa[Mesh.ARRAY_VERTEX] = sv
		sa[Mesh.ARRAY_NORMAL] = sn
		sa[Mesh.ARRAY_COLOR] = sc
		sa[Mesh.ARRAY_TEX_UV] = su
		sa[Mesh.ARRAY_TEX_UV2] = s2
		out["stones"] = sa
	return out


static func _gauss(rng: RandomNumberGenerator) -> float:
	return sqrt(-2.0 * log(maxf(rng.randf(), 1e-6))) * cos(TAU * rng.randf())


static func _affinity(f: Field, t: Dictionary, macro: FastNoiseLite, mac: Dictionary, x: float, z: float) -> float:
	var gr: Dictionary = t["ground"]
	var g: float = 0.0
	for i: int in 6:
		if gr.has(Z[i]):
			g += f.at(f.zw[i], x, z) * float(gr[Z[i]])
	if g <= 0.001:
		return 0.0
	var mo: Dictionary = t["moisture"]
	var m: float = exp(-pow((f.at(f.moist, x, z) - float(mo["pref"])) / maxf(float(mo["width"]), 0.01), 2.0))
	var pa: Dictionary = t["path"]
	var pd: float = f.at(f.path_d, x, z)
	var core: float = 1.0 - smoothstep(f.path_half - 0.5, f.path_half + 0.2, pd)
	var p: float = lerpf(1.0, float(pa["core"]), core) + float(pa["edge"]) * exp(-pow((pd - f.path_half - 0.2) / maxf(float(pa["edge_w"]), 0.05), 2.0))
	var se: float = 1.0 - float(t["settle"]) * f.at(f.settle, x, z)
	var ne: Dictionary = t["near"]
	var nr: float = maxf(float(ne["r"]), 0.1)
	var prox: float = 1.0 + (float(ne["rock"]) - 1.0) * exp(-pow(f.at(f.rock_d, x, z) / nr, 2.0)) + (float(ne["tree"]) - 1.0) * exp(-pow(f.at(f.tree_d, x, z) / nr, 2.0))
	var mn: float = macro.get_noise_2d(x, z) * 0.5 + 0.5
	var ma: float = lerpf(1.0, smoothstep(float(mac["floor"]), float(mac["ceil"]), mn) * 1.6, float(t["macro"]))
	return maxf(0.0, g * m * p * se * prox * ma)


## Upright crossed cards (2, fern 3), base in the ground, card aspect from the photo, lean / yaw per tuft; root
## darker (no black ring: 0.62), tip slightly drier / lighter; COLOR.a at the top = wind weight (fern + 0.5).
static func _cross(rng: RandomNumberGenerator, cd: Dictionary, p: Vector3, h: float, quads: int, lean_deg: float, base: Color, tipc: Array, rootk: float, wind: float, anchor: Vector2, v: PackedVector3Array, nn: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, u2: PackedVector2Array) -> void:
	# the photo keeps a plausible physical size: 0.6-1.6 x its scanned height (a 7 cm rosette never becomes a 1 m bush)
	h = clampf(h, float(cd["h"]) * 0.6, float(cd["h"]) * 1.6)
	var w: float = h * float(cd["w"]) / maxf(float(cd["h"]), 0.01)
	var rot: float = rng.randf() * TAU
	var la: float = deg_to_rad(rng.randf_range(0.0, lean_deg))
	var ld: float = rng.randf() * TAU
	var lean: Vector3 = Vector3(cos(ld), 0.0, sin(ld)) * tan(la) * h
	var r: Rect2 = cd["uv"]
	var root: Color = Color(base.r * rootk, base.g * rootk, base.b * (0.6 if rootk == 0.62 else rootk * (0.6 / 0.62)), 0.0)
	var dry: float = rng.randf_range(0.0, 0.12)
	var tip: Color = Color(base.r * (1.0 + dry) * float(tipc[0]), base.g * (1.0 + dry * 0.8) * float(tipc[1]), base.b * (0.95 + dry * 0.2) * float(tipc[2]), wind)
	for q: int in quads:
		var a: float = rot + float(q) * PI / float(quads)
		var d: Vector3 = Vector3(cos(a), 0, sin(a)) * w * 0.5
		var b0: Vector3 = p - d + Vector3(0, -0.02, 0)
		var b1: Vector3 = p + d + Vector3(0, -0.02, 0)
		var t0: Vector3 = b0 + Vector3(0, h, 0) + lean
		var t1: Vector3 = b1 + Vector3(0, h, 0) + lean
		v.append_array([b0, t1, b1, b0, t0, t1])
		nn.append_array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		c.append_array([root, tip, root, root, tip, tip])
		var ub0: Vector2 = Vector2(r.position.x, r.end.y)
		var ub1: Vector2 = r.end
		var ut1: Vector2 = Vector2(r.end.x, r.position.y)
		var ut0: Vector2 = r.position
		uv.append_array([ub0, ut1, ub1, ub0, ut0, ut1])
		u2.append_array([anchor, anchor, anchor, anchor, anchor, anchor])


## Flat card lying on the ground (leaves, twigs, bark): size = longest photo side scaled to h, no wind.
static func _flat(rng: RandomNumberGenerator, cd: Dictionary, p: Vector3, up: Vector3, size: float, col: Color, anchor: Vector2, v: PackedVector3Array, nn: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, u2: PackedVector2Array) -> void:
	var cw: float = float(cd["w"])
	var ch: float = float(cd["h"])
	var k: float = size / maxf(maxf(cw, ch), 0.01)
	var rot: float = rng.randf() * TAU
	var t: Vector3 = Vector3(cos(rot), 0, sin(rot))
	t = (t - up * t.dot(up)).normalized() * cw * k * 0.5
	var b: Vector3 = up.cross(t).normalized() * ch * k * 0.5
	var o: Vector3 = p + up * 0.012
	# lying debris faces the sky (full ambient): darker than upright cards so leaves do not read as pale patches
	var r: Rect2 = cd["uv"]
	var q0: Vector3 = o - t + b
	var q1: Vector3 = o + t + b
	var q2: Vector3 = o + t - b
	var q3: Vector3 = o - t - b
	v.append_array([q3, q1, q2, q3, q0, q1])
	nn.append_array([up, up, up, up, up, up])
	c.append_array([col, col, col, col, col, col])
	uv.append_array([Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position, Vector2(r.end.x, r.position.y)])
	u2.append_array([anchor, anchor, anchor, anchor, anchor, anchor])


## Photogrammetry stone (stones.json triangle list), scaled to the type height, random yaw, a third buried.
static func _stone(rng: RandomNumberGenerator, st: Dictionary, p: Vector3, up: Vector3, k: float, g: float, anchor: Vector2, v: PackedVector3Array, nn: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, u2: PackedVector2Array) -> void:
	var b: Basis = Basis(Vector3.UP, rng.randf() * TAU)
	b = Basis(Quaternion(Vector3.UP, up.normalized())) * b
	var hs: float = float(st["size_m"][1]) * k
	var o: Vector3 = p - up * hs * rng.randf_range(0.3, 0.42)
	var vs: PackedFloat32Array = st["v"]
	var ns: PackedFloat32Array = st["n"]
	var us: PackedFloat32Array = st["u"]
	# Blender triangles are counter-clockwise; Godot front faces are clockwise: emit 0, 2, 1
	for t: int in vs.size() / 9:
		for j: int in [0, 2, 1]:
			var i: int = t * 3 + j
			var lp: Vector3 = Vector3(vs[i * 3], vs[i * 3 + 1], vs[i * 3 + 2]) * k
			v.append(o + b * lp)
			nn.append(b * Vector3(ns[i * 3], ns[i * 3 + 1], ns[i * 3 + 2]))
			var ao: float = lerpf(0.55, 1.0, clampf(vs[i * 3 + 1] / maxf(float(st["size_m"][1]), 0.01), 0.0, 1.0))
			c.append(Color(g * ao, g * ao, g * ao, 0.0))
			uv.append(Vector2(us[i * 2], us[i * 2 + 1]))
			u2.append(anchor)


## stones.json -> id -> {size_m, v, n, u} packed arrays (ids keep their source prefix, e.g. "G7-A3").
static func stone_set(meta: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for p: Dictionary in meta.get("pieces", []):
		out[str(p["id"])] = {"size_m": p["size_m"], "v": PackedFloat32Array(p["verts"]), "n": PackedFloat32Array(p["normals"]), "u": PackedFloat32Array(p["uvs"])}
	return out
