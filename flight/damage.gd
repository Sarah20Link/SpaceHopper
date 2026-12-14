class_name FlightDamage
extends RefCounted
## Pure damage rule: shield absorbs first, overflow hits the hull.


## Returns Vector2(new_shield, new_hull).
static func apply(shield: float, hull: float, dmg: float) -> Vector2:
	var absorbed := minf(shield, dmg)
	return Vector2(shield - absorbed, maxf(hull - (dmg - absorbed), 0.0))
