extends GutTest
## Aşama 26 parity: the TS ideal bot (tools/bot/bot.ts) ported to Godot (debug/play_bot.gd) plays the starting
## chain on seeds 1 and 2 with the TS loot / camp rules; results vs docs/golden/bot-ideal.json (±5 % on the chain
## times, ±1 kill per type). Also one run with the port's own rules (direct loot, kept camp HP), reported only.


func _golden() -> Array:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(GoldenIO.repo_path("docs/golden/bot-ideal.json")))
	return v if v is Array else []


func _run(seed: int, ts_rules: bool) -> Dictionary:
	var data: SimData = SimFixture.data()
	var port: Dictionary = data.k["port"]
	var keep: bool = bool(port["dropWhenFull"])
	if ts_rules:
		port["dropWhenFull"] = false
	var b: PlayBot = PlayBot.make(SimFixture.gen(), data, seed, ts_rules)
	var r: Dictionary = b.run(30.0)
	port["dropWhenFull"] = keep
	return r


func _sum(d: Dictionary) -> int:
	var n: int = 0
	for k: String in d:
		n += int(d[k])
	return n


func _drops(d: Dictionary) -> int:
	var n: int = 0
	for k: String in d:
		n += _sum(d[k])
	return n


## GOLEM_RETAKE=bot: rewrites docs/golden/bot-ideal.json from this build (every field a run reports and the golden
## holds; same layout). Aşama 28: retaken on purpose when village gate torches got colliders (seed 2 walks round
## them, takes another camp on the Q2 trip: 1.81 -> 2.44 min, no stuck episode).
func test_a_retake_bot() -> void:
	if OS.get_environment("GOLEM_RETAKE") != "bot":
		pass_test("retake off")
		return
	var gold: Array = _golden()
	for g: Dictionary in gold:
		var r: Dictionary = _run(int(g["seed"]), true)
		for key: String in g.keys():
			if r.has(key):
				g[key] = r[key]
	var fa: FileAccess = FileAccess.open(GoldenIO.repo_path("docs/golden/bot-ideal.json"), FileAccess.WRITE)
	fa.store_string(JSON.stringify(gold, "  ", false) + "\n")
	fa.close()
	print("GOLDEN bot retaken")
	pass_test("retaken")


func test_ideal_bot_matches_ts_golden() -> void:
	var gold: Array = _golden()
	assert_eq(gold.size(), 2, "golden runs")
	for g: Dictionary in gold:
		var seed: int = int(g["seed"])
		var r: Dictionary = _run(seed, true)
		var line: String = "BOT seed %d | " % seed
		for k: String in ["q1StartMin", "q1ReadyMin", "clearMin", "q2CollectMin", "totalMin", "levelAtClear", "levelAtEnd", "deaths", "gold", "finalTick"]:
			line += "%s %s/%s " % [k, str(g.get(k)), str(r.get(k))]
		line += "| kills %d/%d drops %d/%d gathered %d/%d | result %s/%s end %s pos %s/%s" % [_sum(g["kills"]), _sum(r["kills"]), _drops(g["dropsByEnemy"]), _drops(r["dropsByEnemy"]), _sum(g["gathered"]), _sum(r["gathered"]), g["result"], r["result"], r["endPhase"], str(g["finalPos"]), str(r["finalPos"])]
		print(line)
		print("BOT seed %d kills ts %s godot %s" % [seed, JSON.stringify(g["kills"]), JSON.stringify(r["kills"])])
		print("BOT seed %d drops ts %s godot %s" % [seed, JSON.stringify(g["dropsByEnemy"]), JSON.stringify(r["dropsByEnemy"])])
		assert_eq(r["result"], g["result"], "seed %d result" % seed)
		for k2: String in ["q1ReadyMin", "clearMin", "totalMin"]:
			if g.get(k2) != null and r.get(k2) != null:
				var gv: float = float(g[k2])
				assert_almost_eq(float(r[k2]), gv, maxf(gv * 0.05, 0.02), "seed %d %s" % [seed, k2])
		for e: String in (g["kills"] as Dictionary):
			assert_almost_eq(int((r["kills"] as Dictionary).get(e, 0)), int(g["kills"][e]), 1, "seed %d kills %s" % [seed, e])


func test_port_rules_report() -> void:
	for seed: int in [1, 2]:
		var r: Dictionary = _run(seed, false)
		print("BOT port seed %d | q1Ready %s clear %s q2Collect %s total %s level %s deaths %s gold %s kills %d tick %s result %s" % [seed, str(r["q1ReadyMin"]), str(r["clearMin"]), str(r["q2CollectMin"]), str(r["totalMin"]), str(r["levelAtEnd"]), str(r["deaths"]), str(r["gold"]), _sum(r["kills"]), str(r["finalTick"]), r["result"]])
		assert_eq(r["result"], "done", "port rules: chain finishes (seed %d)" % seed)
