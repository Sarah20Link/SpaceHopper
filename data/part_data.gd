class_name PartData extends Resource
## One ship part. Only the stats relevant to its slot are set; the rest keep defaults.

enum Slot { HULL, ENGINE, WEAPON, SHIELD, PAINT }

@export var id: StringName
@export var display_name: String
@export var slot: Slot = Slot.HULL
## Price, e.g. {"rp": 20, "iron": 5}. Empty = free.
@export var cost: Dictionary = {}

@export_group("Hull")
## Hull HP at the start of every flight.
@export var hull_max: float = 0.0
@export var weapon_slots: int = 0
@export_group("Engine (multipliers, 1.0 = neutral; all parts are multiplied)")
@export var speed_mult: float = 1.0
@export var handling_mult: float = 1.0
@export_group("Weapon")
## Seconds between shots.
@export var fire_interval: float = 0.0
## Damage per projectile.
@export var damage: float = 0.0
## "single" or "spread".
@export var pattern: StringName = &""
@export_group("Shield")
@export var shield_max: float = 0.0
## Multiplies shield repair prices.
@export var repair_cost_mult: float = 1.0
@export_group("Paint")
@export var paint_color: Color = Color.WHITE
