class_name Scenes
extends RefCounted
## Scene paths and the one hand-off value between screens.

const TITLE := "res://ui/title.tscn"
const INTRO := "res://ui/intro.tscn"
const DOCK := "res://ui/dock.tscn"               ## ship screen for GameState.location
const ROUTE_SELECT := "res://flight/route_select.tscn"
const FLIGHT := "res://flight/flight.tscn"
const PLANET := "res://planet/planet.tscn"       ## level for GameState.location (see PlanetData)

## Transient data for the next scene, e.g. {"route": &"risky", "to": &"phobos_dock"}. Not saved.
static var payload: Dictionary = {}


static func go(tree: SceneTree, scene: String, data: Dictionary = {}) -> void:
	payload = data
	tree.change_scene_to_file.call_deferred(scene)
