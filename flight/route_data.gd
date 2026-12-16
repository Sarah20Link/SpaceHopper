class_name RouteData
extends Resource
## One flight route: hazards, spawn tables, length and reward range. Data only.

@export var id: StringName
@export var title := ""
@export var hazards := PackedStringArray()  ## labels for the route card
@export var duration := 100.0
## RP expected from shooting things (arrival bonus is added on top, from balance).
@export var rp_min := 0
@export var rp_max := 0
@export var asteroid_interval := 1.2
@export var asteroid_weights := PackedFloat32Array([0.5, 0.35, 0.15])  ## small, medium, large
@export var weaver_interval := 0.0  ## 0 = no weavers
@export var dark_matter := false
@export var dark_interval := 16.0
@export var dark_slow := 0.5        ## ship speed factor inside a patch
@export var dark_drain := 3.0       ## shield per second inside a patch
@export var black_hole := false
@export var black_interval := 12.0

const DOCK_NAMES := {&"mars_dock": "Mars Colony", &"phobos_dock": "Phobos Relay", &"ice_dock": "Kryo Base", &"verdant_dock": "Verdance Camp"}
## Galaxy map: id -> name, icon, pos (0..1 on the map). Locked ones show as "???" (GameState.is_charted).
## Phobos is the hub near the core; the others sit on separate spiral arms.
const DESTS := {
	&"mars_dock": {"name": "Mars Colony", "icon": &"planet_mars", "pos": Vector2(0.14, 0.72)},
	&"phobos_dock": {"name": "Phobos Relay", "icon": &"planet_phobos", "pos": Vector2(0.42, 0.5)},
	&"ice_dock": {"name": "Kryo Base", "icon": &"planet_kryo", "pos": Vector2(0.78, 0.25)},
	&"verdant_dock": {"name": "Verdance Camp", "icon": &"planet_verdance", "pos": Vector2(0.24, 0.26)},
}
## Uncharted systems for show: never reachable, tap says "Not charted yet".
const DECOR := {&"x1": Vector2(0.8, 0.7), &"x2": Vector2(0.56, 0.1), &"x3": Vector2(0.93, 0.47), &"x4": Vector2(0.42, 0.82)}
## Legs (Phobos is the hub): [dock a, dock b, route ids]. Routes work in both directions.
const LEGS := [
	[&"mars_dock", &"phobos_dock", [&"safe", &"risky"]],
	[&"phobos_dock", &"ice_dock", [&"phobos_kryo"]],
	[&"phobos_dock", &"verdant_dock", [&"phobos_verdance"]],
]


## Route ids for the leg between two docks (either order); empty if they are not neighbours.
static func routes_for(a: Variant, b: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	for l: Array in LEGS:
		if (l[0] == a and l[1] == b) or (l[0] == b and l[1] == a):
			out.assign(l[2])
	return out


## Docks one leg away, in chain order.
static func neighbors(dock: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for l: Array in LEGS:
		if l[0] == dock:
			out.append(l[1])
		elif l[1] == dock:
			out.append(l[0])
	return out


## Known dock key or Mars; never a KeyError on DOCK_NAMES.
static func safe_dock(dock: Variant) -> StringName:
	return StringName(dock) if DOCK_NAMES.has(dock) else &"mars_dock"


## Valid neighbouring destination of `from`, else its first neighbour.
static func dest_for(from: Variant, to: Variant) -> StringName:
	var f := safe_dock(from)
	return StringName(to) if not routes_for(f, to).is_empty() else other_dock(f)


static func other_dock(dock: StringName) -> StringName:
	return neighbors(dock)[0]


static func load_route(route_id: StringName) -> RouteData:
	return load("res://flight/routes/%s.tres" % route_id)
