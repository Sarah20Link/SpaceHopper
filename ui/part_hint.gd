class_name PartHint
extends RefCounted
## Pure text helpers for the ship builder: a stat line and a trade-off hint vs the equipped part.


static func stat_line(p: PartData) -> String:
	match p.slot:
		PartData.Slot.HULL: return "%d HP, %d weapon slot%s" % [p.hull_max, p.weapon_slots, "" if p.weapon_slots == 1 else "s"]
		PartData.Slot.ENGINE: return "Speed x%.2f, handling x%.2f" % [p.speed_mult, p.handling_mult]
		PartData.Slot.WEAPON: return "%d damage, %.2fs, %s shot" % [p.damage, p.fire_interval, p.pattern]
		PartData.Slot.SHIELD: return "%d shield, repair cost x%.1f" % [p.shield_max, p.repair_cost_mult]
	return "Cosmetic"


## e.g. "+25% speed, −20% handling". `cur` is the equipped part of the same slot (may be null).
static func hint(cur: PartData, p: PartData) -> String:
	if cur == null or cur.id == p.id:
		return ""
	var parts: Array[String] = []
	match p.slot:
		PartData.Slot.HULL:
			_add(parts, p.hull_max, cur.hull_max, "hull HP")
			if p.weapon_slots != cur.weapon_slots:
				parts.append("%+d weapon slot" % (p.weapon_slots - cur.weapon_slots))
		PartData.Slot.ENGINE:
			_add(parts, p.speed_mult, cur.speed_mult, "speed")
			_add(parts, p.handling_mult, cur.handling_mult, "handling")
		PartData.Slot.WEAPON:
			_add(parts, cur.fire_interval, p.fire_interval, "fire rate")  # shorter interval = faster
			_add(parts, p.damage, cur.damage, "damage")
			if p.pattern != cur.pattern:
				parts.append("%s shot" % p.pattern)
		PartData.Slot.SHIELD:
			_add(parts, p.shield_max, cur.shield_max, "shield")
			_add(parts, p.repair_cost_mult, cur.repair_cost_mult, "repair cost")
		PartData.Slot.PAINT:
			return "Cosmetic only"
	return ", ".join(parts) if not parts.is_empty() else "Same stats"


static func _add(out: Array[String], new_v: float, old_v: float, label: String) -> void:
	if old_v <= 0.0:
		return
	var pct := roundi((new_v / old_v - 1.0) * 100.0)
	if pct != 0:
		out.append("%s%d%% %s" % ["+" if pct > 0 else "−", absi(pct), label])
