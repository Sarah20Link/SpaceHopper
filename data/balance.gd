class_name Balance extends Resource
## All economy numbers. Edit data/balance.tres, not scripts.

@export_group("Rewards")
@export var rp_asteroid: int = 1
@export var rp_enemy: int = 3
## Flat RP for reaching the next dock.
@export var rp_arrival_bonus: int = 10
@export var iron_per_ore: int = 2
@export var rp_per_data_core: int = 15
@export var rp_boss: int = 50
@export_group("Repairs")
## Cheap option: iron per shield point.
@export var shield_repair_iron_per_point: float = 0.5
## Expensive option (~4x the iron value): RP per shield point.
@export var shield_repair_rp_per_point: float = 2.0
@export_group("Pilot")
@export var pilot_max_hp: int = 5
