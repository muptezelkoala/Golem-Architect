extends SceneTree
## Aşama 32 terrain bake, step 1 (headless): samples the analytic terrain (godot/sim/terrain.gd, the pre-32 height
## model, kept as the layout reference) on the bake grid and writes the constraint channels for tools/terrain/erode.c.
##   godot --headless --path godot -s ../tools/terrain/dump_base.gd -- OUT.bin
## File: int32 n, float32 cell, float32 origin, int32 channels, then channels x n x n float32 (row = z, column = x).
## Channels: 0 h_old (full analytic height), 1 h_flat (same without the hills), 2 road distance (m, 99 = none),
## 3 road half width, 4 river edge distance (m, negative in water, 99 = none), 5 cliff factor, 6 settlement (0..1,
## village / centre flats + camps), 7 bridge zone (0..1), 8 pond (0..1, 1 = in the pond), 9 pilot weight (0..1),
## 10 solid (1 = water or cliff in the sim).

const CELL: float = 0.5
const HALF: float = 152.0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "/tmp/terrain_base.bin"
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var camps: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/camps.json"))
	var def: Dictionary = (world["terrain"] as Dictionary).duplicate(true)
	def.erase("heightmap")
	var t: Terrain = Terrain.new(def)
	var flat_def: Dictionary = def.duplicate(true)
	flat_def["hills"] = []
	var tf: Terrain = Terrain.new(flat_def)
	var pilot: Dictionary = (world["terrain"] as Dictionary).get("pilot", {"x0": -77, "z0": -109, "x1": 73, "z1": 41, "fade": 20})
	var settle: Array = []
	for f: Dictionary in def.get("flats", []):
		settle.append([float(f["x"]), float(f["z"]), float(f["r"])])
	var clist: Array = camps if camps is Array else (camps as Dictionary).get("camps", [])
	for c: Dictionary in clist:
		settle.append([float(c["x"]), float(c["z"]), 11.0])
	var n: int = int(HALF * 2.0 / CELL) + 1
	var ch: int = 11
	var data: Array[PackedFloat32Array] = []
	for c: int in ch:
		var a: PackedFloat32Array = PackedFloat32Array()
		a.resize(n * n)
		data.append(a)
	var t0: int = Time.get_ticks_msec()
	for j: int in n:
		var z: float = -HALF + float(j) * CELL
		for i: int in n:
			var x: float = -HALF + float(i) * CELL
			var k: int = j * n + i
			data[0][k] = t.height_at(x, z)
			data[1][k] = tf.height_at(x, z)
			var rd: float = t.road_d(x, z)
			data[2][k] = minf(rd, 99.0)
			data[3][k] = t.road_half_w()
			var nv: Terrain.Nearest = t._river_idx.nearest(x, z, Terrain.Nearest.new()) if not t.rivers.is_empty() else null
			data[4][k] = (nv.d - t.rivers[nv.poly].half_w) if nv != null and nv.poly >= 0 else 99.0
			data[5][k] = t.cliff_f(x, z)
			var s: float = 0.0
			for st: Array in settle:
				var d: float = Vector2(x - float(st[0]), z - float(st[1])).length() / float(st[2])
				s = maxf(s, 1.0 - smoothstep(0.75, 1.35, d))
			data[6][k] = s
			var bz: float = 0.0
			for b: Terrain.Bridge in t.bridges:
				var rx: float = x - b.x
				var rz: float = z - b.z
				var u: float = absf(rx * b.dx + rz * b.dz)
				var v: float = absf(-rx * b.dz + rz * b.dx)
				bz = maxf(bz, (1.0 - smoothstep(b.half_len + 1.0, b.half_len + 5.0, u)) * (1.0 - smoothstep(b.half_wid + 1.0, b.half_wid + 4.0, v)))
			data[7][k] = bz
			var pd: float = 0.0
			for p: Dictionary in def.get("ponds", []):
				var dx: float = x - float(p["x"])
				var dz: float = z - float(p["z"])
				var r: float = Terrain.pond_radius(p, atan2(dz, dx))
				pd = maxf(pd, 1.0 - smoothstep(1.0, 1.8, sqrt(dx * dx + dz * dz) / r))
			data[8][k] = pd
			var fd: float = float(pilot["fade"])
			var pw: float = minf(minf(x - float(pilot["x0"]), float(pilot["x1"]) - x), minf(z - float(pilot["z0"]), float(pilot["z1"]) - z))
			data[9][k] = smoothstep(0.0, fd, pw)
			data[10][k] = 1.0 if t.is_solid(x, z) else 0.0
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	f.store_32(n)
	f.store_float(CELL)
	f.store_float(-HALF)
	f.store_32(ch)
	for c: int in ch:
		f.store_buffer(data[c].to_byte_array())
	f.close()
	print("DUMP n=%d channels=%d %.1f s -> %s" % [n, ch, (Time.get_ticks_msec() - t0) / 1000.0, out_path])
	quit()
