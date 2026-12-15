class_name Pickup
extends Area2D
## Ore, data core or ability module. `pid` is stable (derived from the map cell) and recorded in
## GameState flags so a collected pickup never respawns.

signal collected(kind: StringName)

var kind: StringName = &"ore_iron"  ## manifest id: ore_<material> | data_core | a module art id
var ability: StringName = &""  ## granted on pickup (modules)
var pid: StringName = &""


static func flag_for(id: StringName) -> StringName:
	return StringName("pickup_" + id)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14, 14)
	cs.shape = r
	add_child(cs)
	var s := Art.sprite({&"i": kind})
	s.position = Vector2(0, 0)  # origin = sprite pivot = cell centre
	add_child(s)
	body_entered.connect(_on_body)


func _on_body(b: Node2D) -> void:
	if not b is Pilot:
		return
	if kind.begins_with("ore_"):
		GameState.add_material(StringName(kind.trim_prefix("ore_")), GameState.balance.iron_per_ore)
	elif kind == &"data_core":
		GameState.add_rp(GameState.balance.rp_per_data_core)
	if ability != &"":
		GameState.grant_ability(ability)
	GameState.set_flag(flag_for(pid))
	PlanetFx.sfx(&"sfx_pickup")
	collected.emit(kind)
	queue_free()
