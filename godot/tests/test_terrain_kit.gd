extends GutTest
## Görev 17 regional bake blending (godot/bake/terrain_kit.gd): the window weights are a partition of unity (sum 1
## at every point, borders and 4-cell corners included), 1 deep inside a cell, continuous, and a blended field of
## per-window values is continuous across borders whatever the per-window offsets.


func test_weights_sum_to_one_everywhere() -> void:
	var r: float = 128.0
	var band: float = 32.0
	var bad: int = 0
	var z: float = 1530.25
	while z < 1930.0:
		var x: float = 1530.25
		while x < 1930.0:
			var sum: float = 0.0
			var cx: int = floori(x / r)
			var cz: int = floori(z / r)
			for dz: int in range(-1, 2):
				for dx: int in range(-1, 2):
					sum += TerrainKit.weight(cx + dx, cz + dz, r, band, x, z)
			if absf(sum - 1.0) > 1e-9:
				bad += 1
			x += 3.5
		z += 3.5
	assert_eq(bad, 0)
	assert_eq(TerrainKit.weight(12, 12, r, band, 1600.0, 1600.0), 1.0, "deep inside: own window only")
	assert_almost_eq(TerrainKit.weight(12, 12, r, band, 1664.0, 1600.0), 0.5, 1e-9, "on a border: half each")
	assert_almost_eq(TerrainKit.weight(12, 12, r, band, 1664.0, 1664.0), 0.25, 1e-9, "on a corner: a quarter each")
	assert_eq(TerrainKit.weight(12, 12, r, band, 1664.0 + 16.0, 1600.0), 0.0, "beyond the band: none")


func test_blend_of_offset_windows_is_continuous() -> void:
	# each window sees the same surface with its own offset (erosion detail differing between windows)
	var r: float = 128.0
	var band: float = 32.0
	var off: Dictionary = {Vector2i(12, 12): 0.3, Vector2i(13, 12): -0.25, Vector2i(12, 13): 0.1, Vector2i(13, 13): -0.4}
	var worst: float = 0.0
	var prev: float = NAN
	var x: float = 1600.0
	while x < 1720.0:
		var z: float = 1664.0  # along the 4-cell corner line
		var sw: float = 0.0
		var sh: float = 0.0
		for k: Vector2i in off:
			var w: float = TerrainKit.weight(k.x, k.y, r, band, x, z)
			sw += w
			sh += w * (sin(x * 0.05) + float(off[k]))
		var h: float = sh / sw
		if not is_nan(prev):
			worst = maxf(worst, absf(h - prev))
		prev = h
		x += 0.5
	# 0.5 m steps of a 0.05 / m sine plus the offset cross-fade over 32 m: small steps only, no jump
	assert_lt(worst, 0.05)
