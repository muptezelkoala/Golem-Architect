extends Node
## Device smoke probe (debug builds, `--smoke` in user://bench_request): every 0.5 s prints one
## `GOLEM_SMOKE {json}` line: golem position, dodges, touch event counts, and the control rects in
## screen pixels (what `adb shell input` uses). tools/device-smoke reads these lines.

var main: Node
## Main menu run (Aşama 24, --smoke --menu): print GOLEM_MENU lines with the Continue button rect.
var menu_mode: bool = false
var _acc: float = 0.0
var _t: float = 0.0
var _camp: SimWorld.CampState
var _kills: int = 0


## Start 20 u south of the West Camp on dry land (debug smoke only): the script then walks in with the joystick.
func _ready() -> void:
	if menu_mode:
		return
	Sim.ticked.connect(func(evs: Array[Dictionary]) -> void:
		for ev: Dictionary in evs:
			if ev["type"] == "death" and int(ev.get("by", 0)) == Sim.player_id:
				_kills += 1)
	for c: SimWorld.CampState in Sim.world.camps:
		if c.id == "west":
			_camp = c
	# A game continued from a slot keeps its saved place (save -> restart -> Continue check).
	if _camp == null or Save.loaded_slot != "":
		return
	var p: SimEntity = Sim.player()
	var at: PackedFloat64Array = Sim.world.nearest_dry(_camp.x, _camp.z + 20.0, p.radius)
	p.x = at[0]
	p.z = at[1]
	p.prev_x = p.x
	p.prev_z = p.z


## Village flow (Aşama 25, `--smoke --village-flow`): drives the real UI path in the app (interact button handler,
## dialogue choice buttons, trade window Confirm, map tap + Go) and prints one `GOLEM_FLOW {json}` line at the end.
## tools/device-smoke reads it. (In-app driver: the window buttons are pressed through their signals, not adb taps.)
var _flow_started: bool = false


func _press(gu: GameUi, name: String) -> bool:
	var b: Node = gu.window().find_child(name, true, false) if gu.window() != null else null
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()
		return true
	return false


func _flow() -> void:
	var gu: GameUi = main.get("game_ui")
	var p: SimEntity = Sim.player()
	var out: Dictionary = {}
	var vd: Dictionary = Sim.data.village
	Sim.settle()
	QuestSys.add_flag(p, "escort_go")
	QuestSys.add_flag(p, "escort_done")
	# The live escort is over (a loaded game does the same): the elder waits at his welcome spot.
	Sim.world.escort = {}
	VillageSys.sync(Sim.world)
	var el: Dictionary = VillageSys.npc_spot(Sim.data.npcs_by_id["elder"], Sim.world.village_state)
	p.x = float(vd["x"]) + float(el["x"])
	p.z = float(vd["z"]) + float(el["z"])
	p.prev_x = p.x
	p.prev_z = p.z
	await get_tree().create_timer(1.0).timeout
	main.call("_on_interact")
	await get_tree().create_timer(0.5).timeout
	out["dialog_open"] = gu.current == "dialog"
	# Aşama 27 flow: bottom talk panel over the visible world (no full-screen window), sim paused.
	out["dialog_panel"] = gu.find_child("TalkPanel", true, false) != null
	out["dialog_world_visible"] = (main.get("world_view") as Node3D).is_visible_in_tree()
	out["dialog_paused"] = Sim.paused
	for i: int in 3:
		_press(gu, "Choice0")
		await get_tree().create_timer(0.4).timeout
	out["q1"] = QuestSys.status(Sim.world, p, "clear_raiders")
	out["dialog_closed"] = not gu.is_open()
	# Merchant: sell 4 iron.
	Sim.settle()
	VillageSys.force_state(Sim.world, "start", "repaired")
	p.materials = {"iron": 4}
	var tr_spot: Dictionary = VillageSys.npc_spot(Sim.data.npcs_by_id["trader"], "repaired")
	p.x = float(vd["x"]) + float(tr_spot["x"])
	p.z = float(vd["z"]) + float(tr_spot["z"])
	p.prev_x = p.x
	p.prev_z = p.z
	var gold0: int = p.gold
	await get_tree().create_timer(1.0).timeout
	main.call("_on_interact")
	await get_tree().create_timer(0.5).timeout
	out["trade_open"] = gu.current == "trade"
	gu.trade_buy = false
	gu.sel = "iron"
	gu.trade_qty = 4
	gu.refresh()
	await get_tree().create_timer(0.3).timeout
	_press(gu, "Confirm")
	await get_tree().create_timer(0.6).timeout
	out["gold_gain"] = p.gold - gold0
	gu.close()
	await get_tree().create_timer(0.3).timeout
	# Map: tap a point 20 u away, press Go, the golem must walk.
	gu.open("map")
	await get_tree().create_timer(0.6).timeout
	var m: MapWindow = gu.window() as MapWindow
	var tgt: Vector2 = Vector2(p.x - 14.0, p.z + 14.0)
	m._tap(m.to_map(tgt.x, tgt.y))
	out["route"] = m._route.size()
	var x0: float = p.x
	var z0: float = p.z
	_press(gu, "Go")
	await get_tree().create_timer(4.0).timeout
	out["map_closed"] = not gu.is_open()
	out["travel_moved"] = SimMath.hypot(p.x - x0, p.z - z0)
	out["travel_left"] = SimMath.hypot(p.x - tgt.x, p.z - tgt.y)
	print("GOLEM_FLOW ", JSON.stringify(out))


var _dashes: int = 0
var _last_cd: int = 0


func _process(delta: float) -> void:
	if menu_mode:
		_menu_line(delta)
		return
	if not _flow_started and "--village-flow" in (main.call("launch_args") as PackedStringArray):
		_flow_started = true
		_flow()
	# Real dashes (Aşama 23.8 hold check): the dodge cooldown jumps up when the sim starts a dash.
	var pd: SimEntity = Sim.player()
	if pd.dodge_cooldown > _last_cd:
		_dashes += 1
	_last_cd = pd.dodge_cooldown
	_acc += delta
	_t += delta
	if _acc < 0.5:
		return
	_acc = 0.0
	var c: TouchControls = main.get("controls")
	var p: SimEntity = Sim.player()
	var vp: Viewport = get_viewport()
	var xf: Transform2D = vp.get_final_transform() * c.get_global_transform_with_canvas()
	var win: Vector2i = DisplayServer.window_get_position()
	var info: Dictionary = {
		"t": snappedf(_t, 0.01),
		"x": p.x, "z": p.z, "dodges": Sim.dodge_count, "dashes": _dashes, "dodge_cd_s": float(pd.dodge_cooldown_total) / 30.0,
		"touch": c.touch_events, "drag": c.drag_events,
		"stick": [c.stick.x, c.stick.y],
		"visible": c.is_visible_in_tree(),
		# Aşama 29: loading pre-warm still running (it moves the camera around the world).
		"warm": main.get("prewarm") != null and is_instance_valid(main.get("prewarm")) and (main.get("prewarm") as Prewarm).active(),
		"size": [c.size.x, c.size.y],
		"vp": [vp.get_visible_rect().size.x, vp.get_visible_rect().size.y],
		"win_pos": [win.x, win.y],
		"win_size": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"screen": [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y],
		"joy": _rect(xf, c.joystick_rect(), win),
		"dodge": _rect(xf, c.dodge_rect(), win),
		"attack": _rect(xf, c.attack_rect(), win),
		"slam": _rect(xf, c.skill_rect(0), win),
		"attacks": Sim.attack_count, "skills": Sim.skill_count,
		"dmg": main.get("damage_events"), "dmg_enemy": main.get("damage_to_enemies"),
		"enemy_hp": _enemy_hp(), "active": Sim.world.active_enemy_count(),
		"hp": p.hp, "level": p.level, "xp": p.xp,
		"kills": _kills, "toasts": (main.get("toast") as LootToast).shown, "toast": (main.get("toast") as LootToast).last_text,
		"items": _items(p), "pending": p.pending_loot.size(), "ground": Sim.world.pickups.size(),
		"safe": [DisplayServer.get_display_safe_area().position.x, DisplayServer.get_display_safe_area().position.y, DisplayServer.get_display_safe_area().size.x, DisplayServer.get_display_safe_area().size.y],
		"hud": _rect(xf, (main.get("hud") as Hud).hp_rect(), win),
		# Aşama 24 windows.
		"win": (main.get("game_ui") as GameUi).current, "paused": Sim.paused, "hud_vis": (main.get("hud") as Hud).visible,
		"head": str(p.loadout.get("head", "")), "inv": p.inventory.size(), "sig": sig(p), "loaded": Save.loaded_slot,
	}
	var gu: GameUi = main.get("game_ui")
	var gxf: Transform2D = vp.get_final_transform() * gu.get_global_transform_with_canvas()
	var tabs: Dictionary = {}
	for i: int in gu.bar().size():
		tabs[str(gu.tabs[i][0])] = _rect(gxf, gu.bar()[i], win)
	tabs["pause"] = _rect(gxf, gu.pause_button(), win)
	# Window data on its own line (logcat cuts lines past ~4 KB).
	print("GOLEM_UI ", JSON.stringify({"win": gu.current, "tabs": tabs, "btn": buttons(gu, vp, win)}))
	if _camp != null:
		var cam: Camera3D = get_viewport().get_camera_3d()
		var gs: Vector2 = xf * cam.unproject_position(Vector3(p.x, p.y, p.z)) + Vector2(win)
		# Aşama 29 perspective camera: project a point 2 u toward the camp (the camp itself can lie behind the camera).
		var to: Vector2 = Vector2(_camp.x - p.x, _camp.z - p.z).normalized() * 2.0
		var cs: Vector2 = xf * cam.unproject_position(Vector3(p.x + to.x, p.y, p.z + to.y)) + Vector2(win)
		info["camp_d"] = SimMath.hypot(p.x - _camp.x, p.z - _camp.z)
		info["camp_dir"] = [(cs - gs).normalized().x, (cs - gs).normalized().y]
	print("GOLEM_SMOKE ", JSON.stringify(info))
	if _t > 2.0 and "--auto-save" in (main.call("launch_args") as PackedStringArray) and Save.latest() == "":
		Save.write("slot1")


var _macc: float = 0.0


func _menu_line(delta: float) -> void:
	_macc += delta
	if _macc < 0.5:
		return
	_macc = 0.0
	var m: MainMenu = main.get("menu")
	var vp: Viewport = get_viewport()
	var win: Vector2i = DisplayServer.window_get_position()
	print("GOLEM_MENU ", JSON.stringify({"latest": Save.latest(), "btn": buttons(m, vp, win)}))
	# Headless check of the Continue path (no taps there).
	if "--auto-continue" in (main.call("launch_args") as PackedStringArray) and Save.latest() != "":
		(m.find_child("Continue", true, false) as Button).pressed.emit()


## Visible buttons under a node: key (row parent "Slot_x/" + name) -> screen rect.
func buttons(root: Node, vp: Viewport, win: Vector2i) -> Dictionary:
	var out: Dictionary = {}
	for n: Node in root.find_children("*", "Button", true, false):
		var b: Button = n
		if not b.is_visible_in_tree() or b.disabled or str(b.name).begins_with("Tab_") or str(b.name).begins_with("Mat_"):
			continue
		if str(b.name).begins_with("Limb_") and out.has("limb"):
			continue
		var key: String = str(b.name)
		var par: Node = b.get_parent()
		while par != null and par != root:
			if str(par.name).begins_with("Slot_"):
				key = str(par.name) + "/" + key
				break
			par = par.get_parent()
		if key.begins_with("Limb_"):
			out["limb"] = true
		out[key] = _rect(vp.get_final_transform() * b.get_global_transform_with_canvas(), Rect2(Vector2.ZERO, b.size), win)
	out.erase("limb")
	return out


## Golem progress signature (save -> restart -> Continue must give the same).
func sig(p: SimEntity) -> String:
	var keys: Array = p.materials.keys()
	keys.sort()
	var mats: PackedStringArray = PackedStringArray()
	for key: Variant in keys:
		mats.append("%s=%d" % [key, int(p.materials[key])])
	var lo: PackedStringArray = PackedStringArray()
	for s: String in GolemStats.SLOTS:
		lo.append(str(p.loadout.get(s, "")))
	return "L%d xp%d g%d [%s] [%s] [%s]" % [p.level, int(p.xp), p.gold, ",".join(lo), ",".join(PackedStringArray(p.inventory)), ",".join(mats)]


## Materials + gold + limbs held (loot reaches the inventory directly, lootMode direct).
func _items(p: SimEntity) -> int:
	var n: int = p.gold + p.inventory.size()
	for k: String in p.materials:
		n += int(p.materials[k])
	return n


## Sum of living enemy HP (drops when the golem hits something).
func _enemy_hp() -> float:
	var t: float = 0.0
	for e: SimEntity in Sim.world.entities.values():
		if e.kind == "enemy" and e.dead_ticks == 0:
			t += e.hp
	return t


## Control-local rect -> screen pixels [x, y, w, h].
func _rect(xf: Transform2D, r: Rect2, win: Vector2i) -> Array[float]:
	var a: Vector2 = xf * r.position + Vector2(win)
	var b: Vector2 = xf * r.end + Vector2(win)
	return [roundf(a.x), roundf(a.y), roundf(b.x - a.x), roundf(b.y - a.y)]
