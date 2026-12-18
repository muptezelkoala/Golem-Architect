extends SceneTree
## Görev 13 terrain bake, last step (headless): cut data/terrain/height.bin and splat.bin into region tiles
## (sim/tile_pack.gd) -> data/terrain/height_tiles.bin, splat_tiles.bin (region size from world.json regionSize).
## Run: godot --headless --path godot -s ../tools/terrain/tile.gd   (tools/terrain/bake runs it after the splat).

func _init() -> void:
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	var region: float = float(w.get("regionSize", 128))
	var t: Dictionary = w["terrain"]
	var ok: bool = true
	var hb: PackedByteArray = FileAccess.get_file_as_bytes(str(t["heightmap"]))
	var hn: int = hb.decode_s32(0)
	var err: String = TilePack.write(str(t["heightTiles"]), TilePack.KIND_F32, 1, hn, hb.decode_float(4), hb.decode_float(8), region, hb.slice(12).to_float32_array())
	print("TILE height n=%d -> %s %s" % [hn, t["heightTiles"], err if err != "" else "ok"])
	ok = ok and err == ""
	var f: FileAccess = FileAccess.open_compressed(str(t["splat"]), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var sn: int = f.get_32()
	var sc: float = f.get_float()
	var so: float = f.get_float()
	var np: int = f.get_32()
	var planes: Array = []
	for p: int in np:
		planes.append(f.get_buffer(sn * sn * 4))
	f.close()
	err = TilePack.write(str(t["splatTiles"]), TilePack.KIND_RGBA8, np, sn, sc, so, region, planes)
	print("TILE splat n=%d planes=%d -> %s %s" % [sn, np, t["splatTiles"], err if err != "" else "ok"])
	ok = ok and err == ""
	# Görev 14: the Low colour maps (low.bin, low_lb.bin: same grid as the splat) -> one-plane tiles for the GPU window
	for pair: Array in [["res://data/terrain/low.bin", "lowTiles"], ["res://data/terrain/low_lb.bin", "lowLbTiles"]]:
		if not t.has(pair[1]) or not FileAccess.file_exists(pair[0]):
			continue
		var lf: FileAccess = FileAccess.open_compressed(str(pair[0]), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var nl: int = lf.get_32()
		for _i: int in nl * 6 + 3:
			lf.get_float()
		var ln: int = lf.get_32()
		var col: PackedByteArray = lf.get_buffer(ln * ln * 4)
		lf.close()
		if ln != sn:
			print("TILE %s n=%d != splat n=%d" % [pair[0], ln, sn])
			ok = false
			continue
		err = TilePack.write(str(t[pair[1]]), TilePack.KIND_RGBA8, 1, ln, sc, so, region, [col])
		print("TILE low n=%d -> %s %s" % [ln, t[pair[1]], err if err != "" else "ok"])
		ok = ok and err == ""
	# Görev 17: cliff bits, baked once (no cliff_f at run time)
	if t.has("cliffTiles"):
		var cdef: Dictionary = (t as Dictionary).duplicate(true)
		cdef.erase("cliffTiles")
		var tc: Terrain = Terrain.new(cdef)
		var t1: int = Time.get_ticks_msec()
		err = tc.write_cliff_pack(str(t["cliffTiles"]))
		print("TILE cliff -> %s %s (%d ms)" % [t["cliffTiles"], err if err != "" else "ok", Time.get_ticks_msec() - t1])
		ok = ok and err == ""
	quit(0 if ok else 1)
