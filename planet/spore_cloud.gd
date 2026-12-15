class_name SporeCloud
extends Hazard
## Drifting spore cloud: hurts until the pilot owns the Spore Filter (Hazard with another look and ability).


func _init() -> void:
	sprite_id = &"spore_cloud"
	ability = &"spore_filter"
	box = Vector2(26, 26)


func _ready() -> void:
	super()
	_sprite.position.y = -box.y / 2.0  # sprite is centre-pivoted, hurt box sits on the floor
