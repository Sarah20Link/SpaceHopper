class_name BossData
extends Resource
## Numbers for one boss. Phases are HP-fraction thresholds -> attack list; reused by every boss.

@export var id: StringName = &"rust_warden"
@export var max_hp := 24
@export var rest_time := 0.8          ## pause between attacks
@export var charge_speed := 210.0
@export var stun_time := 1.5          ## damage window after a charge hits a wall
@export var rock_speed := 70.0        ## slam's rolling rock (slow, jumpable)
@export var rock_life := 6.0
## [{hp_below: fraction, telegraph: seconds, attacks: [&"charge", ...]}], highest threshold first.
@export var phases: Array[Dictionary] = []


## Index of the active phase: the last whose hp_below >= hp_fraction.
func phase_index(hp_fraction: float) -> int:
	var idx := 0
	for i in phases.size():
		if hp_fraction <= float(phases[i].hp_below):
			idx = i
	return idx


## Arena trigger may lock the room only for a fresh (dormant), undefeated boss.
static func can_lock(locked: bool, defeated: bool, dormant: bool) -> bool:
	return not locked and not defeated and dormant
