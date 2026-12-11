extends GutTest
## Hold to use (Aşama 23.8): a tap fires once, a held button repeats after HOLD_DELAY whenever its cooldown ends;
## readiness is a pure read (the sim still refuses early commands).


func test_held_actions_after_delay() -> void:
	var c: TouchControls = TouchControls.new()
	var now: float = Time.get_ticks_msec() * 0.001
	c.hold_button(TouchControls.B_ATTACK, true, now)
	assert_eq(c.held_actions().size(), 0, "a tap (shorter than the delay) does not repeat")
	c.hold_button(TouchControls.B_ATTACK, true)
	c.hold_button(TouchControls.B_DODGE, true)
	c.hold_button(TouchControls.B_SKILL0 + 2, true)
	c.hold_button(TouchControls.B_GATHER, true)
	var h: PackedStringArray = c.held_actions()
	assert_true("attack" in h and "dodge" in h and "skill2" in h)
	assert_false(h.size() > 3, "gather does not repeat")
	c.hold_button(TouchControls.B_DODGE, false)
	assert_false("dodge" in c.held_actions())
	c.free()


func test_ready_reads_cooldowns() -> void:
	var w: SimWorld = SimFixture.bare_world(5)
	var p: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	assert_true(HoldRepeat.attack_ready(p))
	p.cooldown_ticks = 3
	assert_false(HoldRepeat.attack_ready(p))
	assert_true(HoldRepeat.dodge_ready(p))
	p.dodge_cooldown = 1
	assert_false(HoldRepeat.dodge_ready(p))
	var unlock: PackedInt32Array = PackedInt32Array([1, 5, 10, 15])
	p.level = 1
	assert_true(HoldRepeat.skill_ready(p, 0, unlock))
	assert_false(HoldRepeat.skill_ready(p, 1, unlock), "locked skill does not repeat")
	p.skill_cd[0] = 4
	assert_false(HoldRepeat.skill_ready(p, 0, unlock))
