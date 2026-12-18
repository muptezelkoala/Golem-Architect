extends GutTest
## Görev 17: the committed cliff bit tiles (data/terrain/cliff_tiles.bin, tools/terrain/tile.gd) are exactly the bits
## Terrain computes from the cliff layout (a stale pack after a layout change fails here).


func test_baked_cliff_bits_match_computed() -> void:
	var td: Dictionary = DataStore.load_json("world")["terrain"]
	assert_true(td.has("cliffTiles"))
	var raw: Dictionary = td.duplicate(true)
	raw.erase("cliffTiles")
	var baked: Terrain = Terrain.new(td)
	var comp: Terrain = Terrain.new(raw)
	assert_not_null(baked._cpack, "pack in use")
	var bad: int = 0
	var solid: int = 0
	var z: float = -149.75
	while z < 150.0:
		var x: float = -149.75
		while x < 150.0:
			var a: bool = baked.is_cliff(x, z)
			if a != comp.is_cliff(x, z):
				bad += 1
			solid += 1 if a else 0
			x += 0.5
		z += 0.5
	assert_eq(bad, 0)
	assert_gt(solid, 1000, "the map has cliffs")
