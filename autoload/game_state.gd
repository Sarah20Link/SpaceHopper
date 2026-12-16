extends Node
## Player progress: plain data + one `changed` signal. No scene references.

signal changed

const PARTS_DIR := "res://data/parts"
const STARTERS: Array[StringName] = [&"hull_scout", &"engine_std", &"weapon_pulse", &"shield_std", &"paint_rust"]

var rp: int = 0
var materials: Dictionary = {}  # StringName -> int
var shield: float = 0.0  # persists between flights
var owned_parts: Array[StringName] = []
var loadout: Dictionary = {}  # slot name ("hull", "engine", ...) -> part id
var abilities: Array[StringName] = []
var flags: Dictionary = {}  # story/area flags, collected pickup ids
var claimed: Array[StringName] = []  # planet ids whose boss is beaten
var location: StringName = &"mars_dock"  # "mars_dock" | "phobos_dock"
var settings: Dictionary = {}  # planet_scheme: int, sfx_volume: float, left_handed: bool, show_fps: bool
## Mock monetization (see Monetization). Kept across new_game(): a purchase and today's caps are not story progress.
var ad_free: bool = false
var ad_day: String = ""  # calendar date the counts belong to, "YYYY-MM-DD"
var ad_counts: Dictionary = {}  # offer kind (String) -> rewards granted on ad_day
## True once new_game() or a successful load; Platform only saves then.
var in_progress: bool = false

var balance: Balance = load("res://data/balance.tres")
var _parts: Dictionary = {}  # StringName -> PartData


func _init() -> void:
	_load_parts()
	new_game()
	in_progress = false


func _load_parts() -> void:
	for f in DirAccess.get_files_at(PARTS_DIR):
		f = f.trim_suffix(".remap")  # exported builds list remapped files
		if f.ends_with(".tres"):
			var p := load(PARTS_DIR + "/" + f) as PartData
			if p:
				_parts[p.id] = p


func new_game() -> void:
	rp = 0
	materials = {&"iron": 0}
	owned_parts.assign(STARTERS)
	loadout = {}
	for id in STARTERS:
		loadout[_slot_key(_parts[id].slot)] = id
	abilities = []
	flags = {}
	claimed = []
	location = &"mars_dock"
	settings = {"planet_scheme": 0, "sfx_volume": 1.0, "left_handed": false, "show_fps": false}
	in_progress = true
	shield = ship_stats().shield_max
	changed.emit()


func _slot_key(slot: int) -> String:
	return (PartData.Slot.keys()[slot] as String).to_lower()


func get_part(id: StringName) -> PartData:
	return _parts.get(id)


func all_parts() -> Array:
	return _parts.values()


func add_rp(n: int) -> void:
	rp += n
	changed.emit()


func add_material(id: StringName, n: int) -> void:
	materials[id] = int(materials.get(id, 0)) + n
	changed.emit()


## cost: {"rp": n, "iron": n, ...}
func can_afford(cost: Dictionary) -> bool:
	for k: Variant in cost:
		var have: int = rp if k == "rp" else int(materials.get(StringName(k), 0))
		if have < int(cost[k]):
			return false
	return true


func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for k: Variant in cost:
		if k == "rp":
			rp -= int(cost[k])
		else:
			materials[StringName(k)] = int(materials.get(StringName(k), 0)) - int(cost[k])
	changed.emit()
	return true


func has_ability(id: StringName) -> bool:
	return id in abilities


func grant_ability(id: StringName) -> void:
	if id not in abilities:
		abilities.append(id)
		changed.emit()


func set_flag(id: StringName, value: Variant = true) -> void:
	flags[id] = value
	changed.emit()


func get_flag(id: StringName) -> Variant:
	return flags.get(id, false)


func is_claimed(planet: StringName) -> bool:
	return planet in claimed


## Marks a planet as claimed (boss beaten). Unknown ids are ignored.
func claim_planet(planet: StringName) -> void:
	if planet in PLANETS and planet not in claimed:
		claimed.append(planet)
		changed.emit()


## Galaxy-map rule: Mars and Phobos always; Kryo after Mars is claimed; Verdance after Kryo.
func is_charted(dest: StringName) -> bool:
	match dest:
		&"mars_dock", &"phobos_dock":
			return true
		&"ice_dock":
			return is_claimed(&"mars")
		&"verdant_dock":
			return is_claimed(&"kryo")
	return false


func buy_part(id: StringName) -> bool:
	var p := get_part(id)
	if p == null or id in owned_parts or not spend(p.cost):
		return false
	owned_parts.append(id)
	changed.emit()
	return true


## Equips an owned part into its slot. Swapping is free. False if not owned.
func equip(id: StringName) -> bool:
	var p := get_part(id)
	if p == null or id not in owned_parts:
		return false
	loadout[_slot_key(p.slot)] = id
	shield = minf(shield, ship_stats().shield_max)
	changed.emit()
	return true


## Equipped part for a PartData.Slot.
func part(slot: PartData.Slot) -> PartData:
	return get_part(loadout.get(_slot_key(slot), &""))


## Combined stats of the loadout. Multipliers multiply across all parts.
func ship_stats() -> Dictionary:
	var s := {"hull_max": 0.0, "shield_max": 0.0, "speed_mult": 1.0, "handling_mult": 1.0,
		"fire_interval": 0.0, "damage": 0.0, "pattern": &"", "weapon_slots": 0,
		"repair_cost_mult": 1.0, "paint_color": Color.WHITE}
	for slot in PartData.Slot.values():
		var p := part(slot)
		if p == null:
			continue
		s.speed_mult *= p.speed_mult
		s.handling_mult *= p.handling_mult
		s.repair_cost_mult *= p.repair_cost_mult
	var hull := part(PartData.Slot.HULL)
	var weapon := part(PartData.Slot.WEAPON)
	if hull:
		s.hull_max = hull.hull_max
		s.weapon_slots = hull.weapon_slots
	if weapon:
		s.fire_interval = weapon.fire_interval
		s.damage = weapon.damage
		s.pattern = weapon.pattern
	if part(PartData.Slot.SHIELD):
		s.shield_max = part(PartData.Slot.SHIELD).shield_max
	if part(PartData.Slot.PAINT):
		s.paint_color = part(PartData.Slot.PAINT).paint_color
	return s


## Ship art id for the equipped hull (flying or parked); paint tint is applied by the caller.
func ship_art(parked: bool) -> StringName:
	var hauler := part(PartData.Slot.HULL).id == &"hull_hauler"
	return (&"ship_hauler_parked" if parked else &"ship_hauler") if hauler else (&"ship_parked" if parked else &"ship_player")


## True once all three planets are claimed.
func all_claimed() -> bool:
	return claimed.size() >= PLANETS.size()


## Price of repairing `points` shield: {"iron": n} or {"rp": n} (rounded up).
func shield_repair_cost(points: float, use_rp: bool) -> Dictionary:
	var rate := balance.shield_repair_rp_per_point if use_rp else balance.shield_repair_iron_per_point
	return {("rp" if use_rp else "iron"): ceili(points * rate * ship_stats().repair_cost_mult)}


## Repairs up to `points` (clamped to missing shield), paying iron or RP.
func repair_shield(points: float, use_rp: bool) -> bool:
	points = minf(points, ship_stats().shield_max - shield)
	if points <= 0.0 or not spend(shield_repair_cost(points, use_rp)):
		return false
	shield += points
	changed.emit()
	return true


## Adds `fraction` of max shield (capped at max).
func restore_shield(fraction: float) -> void:
	var mx: float = ship_stats().shield_max
	shield = minf(shield + mx * fraction, mx)
	changed.emit()


func to_dict() -> Dictionary:
	return {"rp": rp, "materials": materials, "shield": shield, "owned_parts": owned_parts,
		"loadout": loadout, "abilities": abilities, "flags": flags, "claimed": claimed,
		"location": location, "settings": settings, "ad_free": ad_free, "ad_day": ad_day, "ad_counts": ad_counts}


const AD_KINDS: Array[String] = ["arrival", "repair", "interstitial"]
const PLANETS: Array[StringName] = [&"mars", &"kryo", &"verdance"]
const DOCKS: Array[StringName] = [&"mars_dock", &"phobos_dock", &"ice_dock", &"verdant_dock"]
const FIELD_TYPES := {"rp": TYPE_FLOAT, "materials": TYPE_DICTIONARY, "shield": TYPE_FLOAT, "owned_parts": TYPE_ARRAY,
	"loadout": TYPE_DICTIONARY, "abilities": TYPE_ARRAY, "flags": TYPE_DICTIONARY, "location": TYPE_STRING,
	"settings": TYPE_DICTIONARY, "claimed": TYPE_ARRAY}


## Tolerant of missing keys and JSON number types. False (state untouched) on a wrong field type.
## Unknown parts are dropped, a bad loadout entry or location falls back, numbers clamp to >= 0.
func from_dict(d: Dictionary) -> bool:
	for k: String in FIELD_TYPES:
		if d.has(k):
			var t := typeof(d[k])
			var want: int = FIELD_TYPES[k]
			if t != want and not (want == TYPE_FLOAT and t == TYPE_INT) and not (want == TYPE_STRING and t == TYPE_STRING_NAME):
				return false
	new_game()
	rp = maxi(int(d.get("rp", 0)), 0)
	for k: Variant in d.get("materials", {}):
		materials[StringName(k)] = maxi(int(d.materials[k]), 0)
	var owned: Array[StringName] = []
	for id: Variant in d.get("owned_parts", []):
		if typeof(id) in [TYPE_STRING, TYPE_STRING_NAME] and _parts.has(StringName(id)):
			owned.append(StringName(id))
	for id in STARTERS:
		if id not in owned:
			owned.append(id)
	owned_parts = owned
	for slot: Variant in d.get("loadout", {}):
		var id := StringName(str(d.loadout[slot]))
		if id in owned_parts and _slot_key(_parts[id].slot) == slot:
			loadout[slot] = id
	for a: Variant in d.get("abilities", []):
		grant_ability(StringName(str(a)))
	flags = {}
	for k: Variant in d.get("flags", {}):
		flags[StringName(k)] = d.flags[k]
	for p: Variant in d.get("claimed", []):
		if typeof(p) in [TYPE_STRING, TYPE_STRING_NAME]:
			claim_planet(StringName(p))
	var loc := StringName(d.get("location", "mars_dock"))
	location = loc if loc in DOCKS else &"mars_dock"
	for k: Variant in d.get("settings", {}):
		settings[k] = d.settings[k]
	for k in ["left_handed", "show_fps"]:
		settings[k] = typeof(settings.get(k)) == TYPE_BOOL and settings[k]  # anything but a real bool is off
	ad_free = typeof(d.get("ad_free")) == TYPE_BOOL and d.ad_free
	var day: Variant = d.get("ad_day")
	ad_day = day if typeof(day) == TYPE_STRING and (day as String).length() == 10 else ""
	ad_counts = {}
	var counts: Variant = d.get("ad_counts")
	if counts is Dictionary:
		for k: String in AD_KINDS:
			if typeof(counts.get(k)) in [TYPE_INT, TYPE_FLOAT]:
				ad_counts[k] = maxi(int(counts[k]), 0)
	shield = clampf(float(d.get("shield", 0.0)), 0.0, ship_stats().shield_max)
	changed.emit()
	return true
