class_name SimEntity
extends RefCounted
## One simulated body (src/sim/entity.ts subset for Aşama 22: golem + placeholder enemies). float64 fields only.

var id: int = 0
## "player" | "enemy"
var kind: String = ""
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
var windup_ticks: int = 0
var spawn_ticks: int = 0
var dead_ticks: int = 0
var level: int = 1
## Camp membership (enemies): camp id and slot index, home.
var camp_id: String = ""
var camp_slot: int = -1
var home_x: float = 0.0
var home_z: float = 0.0
