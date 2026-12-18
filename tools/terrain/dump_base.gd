extends SceneTree
## Aşama 32 terrain bake, step 1 (headless): samples the analytic terrain (godot/sim/terrain.gd, the pre-32 height
## model, kept as the layout reference) on the bake grid and writes the constraint channels for tools/terrain/erode.c.
##   godot --headless --path godot -s ../tools/terrain/dump_base.gd -- OUT.bin
## File: int32 n, float32 cell, float32 origin, int32 channels, then channels x n x n float32 (row = z, column = x).
## Channels: 0 h_old (full analytic height), 1 h_flat (same without the hills), 2 road distance (m, 99 = none),
## 3 road half width, 4 river edge distance (m, negative in water, 99 = none), 5 cliff factor, 6 settlement (0..1,
## village / centre flats + camps), 7 bridge zone (0..1), 8 pond (0..1, 1 = in the pond), 9 pilot weight (0..1),
## 10 solid (1 = water or cliff in the sim).
## Görev 17 regional window: -- OUT --config WORLD.json --window GX0 GZ0 N: the terrain layout of that world definition
## (its "terrain", "camps" optional), N x N samples from global grid index (GX0, GZ0) (origin GX0 * CELL, GZ0 * CELL;
## the header origin is the x one: erode takes both from its --window arguments), pilot weight 1 everywhere.

const CELL: float = 0.5
const HALF: float = 152.0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "/tmp/terrain_base.bin"
	var ci: int = args.find("--config")
	var wi: int = args.find("--window")
	var regional: bool = ci >= 0 and wi >= 0
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[ci + 1] if regional else "res://data/world.json"))
	var camps: Variant = world.get("camps", []) if regional else JSON.parse_string(FileAccess.get_file_as_string("res://data/camps.json"))
	var def: Dictionary = (world["terrain"] as Dictionary).duplicate(true)
	def.erase("heightmap")
	def.erase("heightTiles")
	def.erase("cliffTiles")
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
	var ox: float = -HALF
	var oz: float = -HALF
	if regional:
		ox = float(int(args[wi + 1])) * CELL
		oz = float(int(args[wi + 2])) * CELL
		n = int(args[wi + 3])
		pilot = {"x0": -1.0e9, "z0": -1.0e9, "x1": 1.0e9, "z1": 1.0e9, "fade": 1.0}
	var ch: int = 11
	var t0: int = Time.get_ticks_msec()
	# Görev 17: the sampling loop lives in godot/bake/terrain_kit.gd (shared with the regional bake)
	var data: Array[PackedFloat32Array] = TerrainKit.dump(t, tf, def, settle, pilot, ox, oz, n)
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	f.store_32(n)
	f.store_float(CELL)
	f.store_float(ox)
	f.store_32(ch)
	for c: int in ch:
		f.store_buffer(data[c].to_byte_array())
	f.close()
	print("DUMP n=%d channels=%d %.1f s -> %s" % [n, ch, (Time.get_ticks_msec() - t0) / 1000.0, out_path])
	quit()
