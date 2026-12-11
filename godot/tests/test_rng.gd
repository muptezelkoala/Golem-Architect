extends GutTest
## mulberry32 + integer hash noise must be bit-exact with TS (docs/golden/rng.json, tools/dev/world-golden.ts).

var g: Dictionary = GoldenIO.json("docs/golden/rng.json")


func test_golden_present() -> void:
	assert_false(g.is_empty(), "docs/golden/rng.json (npx tsx tools/dev/world-golden.ts)")


func test_sequences_bit_exact() -> void:
	var total: int = 0
	var bad: int = 0
	for s: Dictionary in g.get("seqs", []):
		var r: Rng = Rng.new(int(s["seed"]))
		var vals: Array = s["values"]
		for i: int in vals.size():
			total += 1
			if r.next_u32() != int(vals[i]):
				bad += 1
		assert_eq(r.state, int(s["endState"]), "end state seed %d" % int(s["seed"]))
	assert_eq(bad, 0, "%d / %d values differ" % [bad, total])
	assert_gt(total, 10000, "10k+ values compared")


func test_next_is_unit_interval() -> void:
	var r: Rng = Rng.new(1337)
	for i: int in 1000:
		var v: float = r.next()
		assert_true(v >= 0.0 and v < 1.0)


func test_hash_and_noise() -> void:
	for h: Array in g.get("hash", []):
		# Exact in TS; Godot's JSON float parsing may round the last bit differently -> 1e-15.
		assert_almost_eq(ValueNoise.hash2f(int(h[0]), int(h[1]), int(h[2])), float(h[3]), 1e-15, "hash2 %s" % str(h))
	for n: Array in g.get("noise", []):
		assert_almost_eq(ValueNoise.noise2(float(n[0]), float(n[1]), int(n[2])), float(n[3]), 1e-12, "noise2 %s" % str(n))


func test_imul_matches_js() -> void:
	assert_eq(I32.imul(0x7fffffff, 2), 0xFFFFFFFE)
	assert_eq(I32.to_i32(I32.imul(-5, 3)), -15)
	assert_eq(I32.to_i32(I32.imul(0xFFFFFFFF, 0xFFFFFFFF)), 1)
	assert_eq(I32.js_round(-2.5), -2.0)
	assert_eq(I32.js_round(2.5), 3.0)
