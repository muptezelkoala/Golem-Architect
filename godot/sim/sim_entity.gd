class_name SimEntity
extends RefCounted
## One simulated body (src/sim/entity.ts): golem, enemy or projectile. float64 fields only; behaviour lives in
## the systems (combat.gd, status_sys.gd, enemy_ai.gd, loot.gd). Optional TS fields use a sentinel (noted).

const CAMP_IDLE: int = 0
const CAMP_CHASE: int = 1
const CAMP_RETURN: int = 2

var id: int = 0
## "player" | "enemy" | "projectile"
var kind: String = ""
## 0 = players, 1 = monsters
var team: int = 0
var def_id: String = ""
var x: float = 0.0
var z: float = 0.0
var y: float = 0.0
## Previous tick position (render interpolation; not part of the state).
var prev_x: float = 0.0
var prev_z: float = 0.0
var prev_y: float = 0.0
var facing: float = 0.0
var prev_facing: float = 0.0
## Position the cached y was sampled at (ground system skips unchanged bodies: y = f(x, z)).
var ground_x: float = INF
var ground_z: float = INF
var radius: float = 0.5
var move_speed: float = 5.0
var turn_speed: float = PI * 4.0
var move_active: bool = false
var target_x: float = 0.0
var target_z: float = 0.0
var dir_x: float = 0.0
var dir_z: float = 0.0
var dodge_active: int = 0
var dodge_cooldown: int = 0
var dodge_cooldown_total: int = 36
var dodge_dir_x: float = 0.0
var dodge_dir_z: float = 1.0
var hp: float = 1.0
var max_hp: float = 1.0
var armor: float = 0.0
var spawn_ticks: int = 0
var dead_ticks: int = 0
var level: int = 1

# --- attack (AttackState) ---
## "melee" | "ranged"
var atk_kind: String = "melee"
var atk_damage: float = 1.0
var atk_range: float = 1.0
var atk_arc: float = 90.0
var windup_total: int = 1
var windup_ticks: int = 0
var cooldown_total: int = 1
var cooldown_ticks: int = 0
var crit_chance: float = 0.0
var crit_mult: float = 1.0
## Telegraph cone (warrior): radius 0 = none.
var cone_radius: float = 0.0
var cone_angle: float = 0.0
## Projectile of a ranged attack: speed 0 = none.
var proj_speed: float = 0.0
var proj_radius: float = 0.0
var proj_life: float = 0.0

# --- skills (golem; button order of skills.json) ---
var skill_ids: PackedStringArray = PackedStringArray()
var skill_cd: PackedInt32Array = PackedInt32Array()
var skill_cd_total: PackedInt32Array = PackedInt32Array()
## skill id -> rank (missing = 1).
var skill_ranks: Dictionary = {}

# --- status (StatusState; has_status = TS `status` present) ---
var has_status: bool = false
var st_air: int = 0
var st_air_total: int = 0
var st_arc: float = 0.0
var st_vx: float = 0.0
var st_vz: float = 0.0
var st_px: float = 0.0
var st_pz: float = 0.0
var st_down: int = 0
var st_blind: int = 0
## Visual height while airborne (render only).
var lift: float = 0.0

# --- obstacle detour (ai.ts steer; has_nav = TS `nav` present) ---
var has_nav: bool = false
## Last position after collision (collision.ts lastSafe map; fields here: no per-tick allocation).
var has_safe: bool = false
var safe_x: float = 0.0
var safe_z: float = 0.0
var nav_x: float = 0.0
var nav_z: float = 0.0
var nav_t: int = 0
var nav_detour: int = 0
var nav_sign: int = 1

# --- golem progress / inventory ---
var xp: float = 0.0
var loadout: Dictionary = {}
## Unequipped limbs (ids, newest last).
var inventory: Array[String] = []
## Aşama 25 quest log (sim state, saved): {q: {id: {s: "active"|"done", p: [progress per objective]}}, flags: [...],
## cd: {repeatable quest id: ticks left}}.
var quests: Dictionary = {"q": {}, "flags": [], "cd": {}}
## Aşama 25 travel (map "Go"): waypoints (flat x,z pairs) and the next index; empty = not travelling.
var path: PackedFloat64Array = PackedFloat64Array()
var path_i: int = 0
var path_goal_x: float = 0.0
## Görev 16 long routes (NavGraph): coarse waypoints (flat x, z: portal crossings, then the goal) walked in local
## A* segments (path); route_i = next coarse point not yet planned; path_replans: segment replans since progress.
var route: PackedFloat64Array = PackedFloat64Array()
var route_i: int = 0
var path_replans: int = 0
## ticks without getting 1 m closer to the current waypoint, and the best distance so far (long routes: replan
## after WP_TICKS without progress)
var path_wp_t: int = 0
var path_wp_best: float = INF
## Görev 17: the segment search in progress (Pathfind job, sliced per tick), its target route index, and whether it
## starts at the end of the segment being walked (planned ahead) or at the golem.
var nav_job: RefCounted = null
var nav_k: int = 0
var nav_ahead: bool = false
var path_goal_z: float = 0.0
var path_stuck: int = 0
var path_px: float = 0.0
var path_pz: float = 0.0
## material id -> amount (insertion order like a JS object).
var materials: Dictionary = {}
var gold: int = 0
## Pending loot (port lootMode direct, Aşama 23.7): what did not fit, FIFO [{"id": String, "n": int}], moved in when a
## place frees up (Loot.pending_system). Saved with the golem (sim/save_model.gd).
var pending_loot: Array[Dictionary] = []
## Gather under way: node index (-1 = none).
var gather_node: int = -1
var gather_ticks: int = 0
var gather_total: int = 0
## Tick of the last damage taken (-1 = never; well pause).
var hurt_tick: int = -1
var heal_acc: float = 0.0

# --- camp membership (enemies; camp_id "" = free enemy) ---
var camp_id: String = ""
var camp_slot: int = -1
var home_x: float = 0.0
var home_z: float = 0.0
var camp_mode: int = CAMP_IDLE
var camp_notice: float = 9.0
var camp_leash: float = 20.0
var has_leash_center: bool = false
var leash_x: float = 0.0
var leash_z: float = 0.0

# --- projectile ---
var pr_vx: float = 0.0
var pr_vz: float = 0.0
var pr_damage: float = 0.0
var pr_ttl: int = 0
var pr_source: int = 0



func is_airborne() -> bool:
	return has_status and st_air > 0


func is_down() -> bool:
	return has_status and st_down > 0


func is_blind() -> bool:
	return has_status and st_blind > 0


## Airborne or knocked down: no walking, no attacking.
func is_disabled() -> bool:
	return is_airborne() or is_down()
