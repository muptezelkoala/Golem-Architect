extends GutTest
## Görev 16 tiled map (ui/map_tiles.gd) and marker data (ui/map_markers.gd): level by zoom, only the visible tiles,
## bounded memory on a synthetic 4 km world, identical pictures from any instance (deterministic), markers from data.

const TT := preload("res://tests/test_terrain_tiles.gd")
const HALF: float = 2000.0
const SYN: String = "user://t16_map_h.bin"


func _terrain() -> Terrain:
	var tile: PackedByteArray = TT._syn_tile(0, 0)
	var n: int = int(HALF * 2.0 / 0.5) + 1
	if not FileAccess.file_exists(SYN):
		assert_eq(TilePack.write(SYN, TilePack.KIND_F32, 1, n, 0.5, -HALF, 128.0, null, func(_cx: int, _cz: int) -> PackedByteArray: return tile), "")
	return Terrain.new({"heightTiles": SYN, "bitmapHalf": HALF, "seed": 1,
		"rivers": [{"id": "r", "width": 6, "levelStart": 0.0, "levelEnd": 0.0, "points": [[300, -1990], [300, 0], [300, 1990]]}]})


func _fill(m: MapTiles, want: Array[Vector3i]) -> void:
	for i: int in 400:
		m.update(want, 200000)
		var all: bool = true
		for k: Vector3i in want:
			if m.texture(k) == null:
				all = false
		if all:
			return


func test_levels_visible_tiles_and_memory() -> void:
	var m: MapTiles = MapTiles.create(_terrain(), HALF)
	assert_eq(m.levels, 6, "128 m .. 4096 m")
	assert_eq(m.visible(m.levels - 1, Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0)).size(), 1, "top level = one tile")
	assert_eq(m.level_for(1.0), 0)
	assert_eq(m.level_for(0.25), 2)
	assert_eq(m.level_for(0.001), m.levels - 1)
	# pan across the world at a close zoom (level 0): only the tiles in view are drawn, at most MAX_TILES kept
	for k: int in 12:
		var c: Vector2 = Vector2(-1800.0 + 300.0 * float(k), 200.0 * sin(float(k)))
		var r: Rect2 = Rect2(c - Vector2(200, 130), Vector2(400, 260))
		var want: Array[Vector3i] = m.visible(m.levels - 1, r)
		want.append_array(m.visible(0, r))
		assert_lte(want.size(), 1 + 12, "a screen needs a handful of tiles")
		_fill(m, want)
	assert_lte(m.cached_count(), MapTiles.MAX_TILES)
	assert_lte(m.bytes(), MapTiles.MAX_TILES * MapTiles.PX * MapTiles.PX * 4)
	assert_gt(m.made, 40)
	assert_eq(m.made - m.evicted, m.cached_count(), "made - evicted = kept")
	gut.p("T16 MAP 4km: %d tiles made, %d kept (%d KB), %d evicted; whole world at 1 m/px would be %d KB" % [m.made, m.cached_count(), m.bytes() / 1024, m.evicted, int(HALF * 2.0) * int(HALF * 2.0) * 4 / 1024])


func test_same_picture_from_any_instance_and_budget() -> void:
	var a: MapTiles = MapTiles.create(_terrain(), HALF)
	var b: MapTiles = MapTiles.create(_terrain(), HALF)
	var k: Vector3i = MapTiles.key(1, 9, 7)  # holds the river (x 300)
	b.update([MapTiles.key(0, 3, 3)] as Array[Vector3i], 10000000)
	_fill(a, [k] as Array[Vector3i])
	_fill(b, [k] as Array[Vector3i])
	assert_eq(a.texture(k).get_image().get_data(), b.texture(k).get_image().get_data())
	# a tiny budget makes progress row by row, never the whole tile in one frame
	var c: MapTiles = MapTiles.create(_terrain(), HALF)
	assert_false(c.update([MapTiles.key(0, 1, 1)] as Array[Vector3i], 1))
	assert_null(c.texture(MapTiles.key(0, 1, 1)))


func test_markers_from_data() -> void:
	var w: Dictionary = DataStore.load_json("world")
	var space: WorldSpace = WorldSpace.from_data(w, DataStore.load_json("regions"))
	var villages: Array = DataStore.load_json("villages")["villages"]
	var ms: Array[Dictionary] = MapMarkers.collect(space, villages, w["village"], [], null)
	assert_eq(ms.size(), 1, "the 300 m map: its one village")
	assert_eq(str(ms[0]["kind"]), "village")
	assert_eq(Vector2(float(ms[0]["x"]), float(ms[0]["z"])), Vector2(float(w["village"]["x"]), float(w["village"]["z"])))
	assert_eq(float(ms[0]["r"]), float(w["village"]["r"]))
	# every kind the data can carry (test data, not game content)
	var big: Dictionary = {"id": "syn", "halfSize": 2000.0, "walkHalf": 1990.0, "regionSize": 128.0}
	var reg: Dictionary = {"regions": [{"id": "k1", "parent": "", "border": "kingdom", "rect": [-2000, -2000, 0, 2000]}],
		"settlements": [{"id": "s1", "kind": "capital", "region": "k1", "village": "start"}],
		"dungeons": [{"id": "d1", "entrance": {"x": 100, "z": 200}}]}
	var sp2: WorldSpace = WorldSpace.from_data(big, reg)
	var p: SimEntity = SimEntity.new()
	p.quests = {"q": {"clear_raiders": {"s": "active"}}, "flags": [], "cd": {}}
	var kinds: Dictionary = {}
	for m: Dictionary in MapMarkers.collect(sp2, villages, {}, DataStore.load_json("quests")["quests"], p):
		kinds[m["kind"]] = true
	assert_eq(kinds.keys().size(), 4, "capital, dungeon, border, quest: %s" % [kinds.keys()])
