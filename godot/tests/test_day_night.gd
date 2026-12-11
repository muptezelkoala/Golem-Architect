extends GutTest
## Day-night cycle (Aşama 23.8, render only): 24 min day (10 day / 2 dusk / 10 night / 2 dawn), starts at dusk,
## curves interpolate, sun by day / moon by night, readability floor, the sim is untouched.


func test_cycle_length_and_start() -> void:
	var c: Dictionary = Data.json("art/daynight")
	assert_eq(int(c["daySec"]), 1440)
	assert_almost_eq(float(c["startHour"]), 17.0, 0.01, "new game starts at dusk")


func test_curves_interpolate_and_wrap() -> void:
	var dn: DayNight = DayNight.new()
	dn.cfg = Data.json("art/daynight")
	var noon: Dictionary = dn.sample(12.0)
	var night: Dictionary = dn.sample(1.0)
	assert_gt(float(noon["light"][1]), float(night["light"][1]), "sun brighter than moon")
	assert_lt(float(noon["exposure"]), float(night["exposure"]))
	var late: Dictionary = dn.sample(23.9)
	assert_almost_eq(float(late["stars"]), 1.0, 0.01, "wraps to midnight")
	assert_false(bool(dn.light_angles(12.0)[2]), "noon: sun")
	assert_true(bool(dn.light_angles(0.0)[2]), "midnight: moon")
	assert_lt(float(dn.light_angles(6.0)[3]), 0.1, "light fades at the sun / moon switch")
	for h: float in [0.0, 3.0, 21.0]:
		assert_gt(float(dn.light_angles(h)[0]), 10.0, "moon high enough for long soft shadows")
	dn.free()


func test_readability_floor() -> void:
	var c: Dictionary = Data.json("art/daynight")
	assert_gt(float(c["readabilityFloor"]["ambient"]), 0.5)
	assert_gt(float(c["readabilityFloor"]["rim"]), 0.0)
