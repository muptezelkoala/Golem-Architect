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
	quit(0 if ok else 1)
