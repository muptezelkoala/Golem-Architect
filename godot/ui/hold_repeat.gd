class_name HoldRepeat
extends RefCounted
## Hold to use (Aşama 23.8): when a held button may fire again (pure reads of the player entity; the sim still
## validates every command, so goldens and the command stream format do not change).


static func attack_ready(p: SimEntity) -> bool:
	return p.cooldown_ticks == 0 and p.windup_ticks == 0


static func dodge_ready(p: SimEntity) -> bool:
	return p.dodge_cooldown == 0 and p.dodge_active == 0


static func skill_ready(p: SimEntity, slot: int, unlock: PackedInt32Array) -> bool:
	if slot < 0 or slot >= p.skill_cd.size() or p.skill_cd[slot] > 0:
		return false
	return slot >= unlock.size() or p.level >= unlock[slot]
