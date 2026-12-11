extends GutTest
## Combat feel (Aşama 23.9; render only): the golem's hit pauses animation clocks (hit-stop), shake decays and can be
## turned off, hit enemies stagger along the hit direction, crits knock down, the dead crumple.


func before_each() -> void:
	CombatFeel.setup()
	CombatFeel.shake_on = true


func test_hitstop_and_shake() -> void:
	Sim.start_new(1, false)
	var pid: int = Sim.player_id
	var ev: Array[Dictionary] = [{"type": "damage", "target": 999, "source": pid, "amount": 5.0, "crit": false, "x": 1.0, "z": 0.0}]
	CombatFeel.on_events(ev, pid)
	assert_eq(CombatFeel.step(1.0 / 60.0), 0.0, "animation paused during hit-stop")
	assert_ne(CombatFeel.shake_offset(), Vector3.ZERO)
	for i: int in 10:
		CombatFeel.step(1.0 / 60.0)
	assert_almost_eq(CombatFeel.step(1.0 / 60.0), 1.0 / 60.0, 0.0001, "hit-stop ends (< 100 ms)")
	for i: int in 30:
		CombatFeel.step(1.0 / 60.0)
	assert_eq(CombatFeel.shake_offset(), Vector3.ZERO, "shake decays")
	CombatFeel.shake_on = false
	CombatFeel.on_events(ev, pid)
	assert_eq(CombatFeel.shake_offset(), Vector3.ZERO, "shake off in settings")


func test_enemy_reactions() -> void:
	var e: SimEntity = SimEntity.new()
	e.id = 999
	CombatFeel.react[999] = [1.0, 0.0, 0.1, false]
	var pose: Array = CombatFeel.enemy_pose(e)
	assert_gt((pose[0] as Vector3).x, 0.0, "pushed along the hit")
	CombatFeel.react[999] = [1.0, 0.0, 0.3, true]
	assert_gt(float(CombatFeel.enemy_pose(e)[1]), 1.0, "crit: knocked down")
	CombatFeel.react.clear()
	e.dead_ticks = 30
	assert_lt((CombatFeel.enemy_pose(e)[3] as Vector3).y, 0.5, "dead: crumpled")
