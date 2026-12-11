extends GutTest
## Fixed 30 Hz clock: accumulator, max steps (no spiral of death), interpolation alpha; FxTimer pause reset.


func test_accumulates_to_ticks() -> void:
	var c: FixedStep = FixedStep.new()
	assert_eq(c.advance(1.0 / 60.0), 0)
	assert_eq(c.advance(1.0 / 60.0 + 1e-6), 1)
	var n: int = 0
	for i: int in 60:
		n += c.advance(1.0 / 60.0)
	assert_between(n, 29, 31, "30 ticks per second at 60 FPS")


func test_alpha_range() -> void:
	var c: FixedStep = FixedStep.new()
	for i: int in 50:
		c.advance(0.013)
		assert_true(c.alpha >= 0.0 and c.alpha < 1.0)


func test_hitch_is_capped() -> void:
	var c: FixedStep = FixedStep.new()
	var n: int = c.advance(3.0)
	assert_eq(n, FixedStep.MAX_STEPS, "at most MAX_STEPS ticks after a hitch")
	assert_eq(c.acc, 0.0, "backlog dropped")
	assert_eq(c.advance(0.0), 0)


func test_fx_timer_resets_when_paused() -> void:
	# TS pink-golem bug: a flash frozen while the frame dt was 0 (paused). Here dt = 0 resets it.
	var f: FxTimer = FxTimer.new(0.2)
	f.trigger()
	assert_gt(f.update(0.05), 0.0)
	assert_eq(f.update(0.0), 0.0, "paused frame clears the flash")
	assert_false(f.active())
	assert_eq(f.update(0.016), 0.0, "stays cleared after resume")


func test_sim_world_tick_counts() -> void:
	var w: SimWorld = SimWorld.new(3)
	var gen: WorldGen = WorldGen.new().build(DataStore.load_json)
	w.setup(gen, DataStore.load_json("activation"), DataStore.load_json("enemies"))
	var cmds: Array[Dictionary] = []
	for i: int in 30:
		w.step(cmds)
	assert_eq(w.tick, 30)
