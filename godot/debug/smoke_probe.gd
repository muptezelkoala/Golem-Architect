extends Node
## Device smoke probe (debug builds, `--smoke` in user://bench_request): every 0.5 s prints one
## `GOLEM_SMOKE {json}` line: golem position, dodges, touch event counts, and the control rects in
## screen pixels (what `adb shell input` uses). tools/device-smoke reads these lines.

var main: Node
var _acc: float = 0.0
var _t: float = 0.0
var _camp: SimWorld.CampState
var _kills: int = 0


## Start 20 u south of the West Camp on dry land (debug smoke only): the script then walks in with the joystick.
func _ready() -> void:
	Sim.ticked.connect(func(evs: Array[Dictionary]) -> void:
		for ev: Dictionary in evs:
			if ev["type"] == "death" and int(ev.get("by", 0)) == Sim.player_id:
				_kills += 1)
	for c: SimWorld.CampState in Sim.world.camps:
		if c.id == "west":
			_camp = c
	if _camp == null:
		return
	var p: SimEntity = Sim.player()
	var at: PackedFloat64Array = Sim.world.nearest_dry(_camp.x, _camp.z + 20.0, p.radius)
	p.x = at[0]
	p.z = at[1]
	p.prev_x = p.x
	p.prev_z = p.z


var _dashes: int = 0
var _last_cd: int = 0


func _process(delta: float) -> void:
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
	}
	if _camp != null:
		var cam: Camera3D = get_viewport().get_camera_3d()
		var gs: Vector2 = xf * cam.unproject_position(Vector3(p.x, p.y, p.z)) + Vector2(win)
		var cs: Vector2 = xf * cam.unproject_position(Vector3(_camp.x, p.y, _camp.z)) + Vector2(win)
		info["camp_d"] = SimMath.hypot(p.x - _camp.x, p.z - _camp.z)
		info["camp_dir"] = [(cs - gs).normalized().x, (cs - gs).normalized().y]
	print("GOLEM_SMOKE ", JSON.stringify(info))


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
