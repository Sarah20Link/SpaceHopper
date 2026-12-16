extends SceneTree
## Store screenshot helper (run by tools/store/screenshots.sh, not part of the game; tools/store has .gdignore).
## godot --path . -s tools/store/shot.gd --write-movie <dir>/f.png --quit-after N -- <shot> <save_path>
## Sets a mid-game GameState (ad_free, so no banners), points SaveService at <save_path> so the
## player's user://save.json is never touched, then opens the scene for <shot>.


func _initialize() -> void:
	await process_frame  # autoloads exist from here
	var args := OS.get_cmdline_user_args()
	var shot := args[0]
	var gs: Node = root.get_node("GameState")
	var ss: Node = root.get_node("SaveService")
	ss.path = args[1]
	gs.new_game()
	gs.ad_free = true
	gs.rp = 1240
	gs.materials = {&"iron": 86, &"ice": 34, &"bio": 12}
	for p: StringName in [&"hull_hauler", &"engine_ion", &"weapon_scatter", &"weapon_beam", &"paint_teal", &"shield_heavy"]:
		gs.owned_parts.append(p)
	gs.equip(&"weapon_scatter")
	gs.equip(&"engine_ion")
	gs.claimed.assign([&"mars", &"kryo"] as Array[StringName])
	gs.abilities.assign([&"thermal_plating", &"ion_key"] as Array[StringName])
	gs.shield = gs.ship_stats().shield_max * 0.7
	seed(7)
	var scene := ""
	match shot:
		"title":
			ss.save_game()  # so Continue shows; goes to <save_path>
			scene = "res://ui/title.tscn"
		"map":
			gs.location = &"phobos_dock"
			scene = "res://flight/route_select.tscn"
		"flight":
			gs.location = &"phobos_dock"
			Scenes.payload = {"route": &"phobos_kryo", "to": &"ice_dock"}
			scene = "res://flight/flight.tscn"
		"mars", "boss":
			gs.claimed.clear()
			gs.abilities.clear()
			gs.location = &"mars_dock"
			scene = "res://planet/planet.tscn"
		"dock":
			gs.location = &"mars_dock"
			scene = "res://ui/dock.tscn"
	change_scene_to_file(scene)
	for i in 3:
		await process_frame
	var cur := current_scene
	match shot:
		"map":
			cur.call("_pick", &"verdant_dock")
		"dock":
			cur.call("_tab", false)
			cur.call("_pick_slot", 2)  # Weapon
		"flight":
			(cur.get("_ship") as Node2D).position = Vector2(150, 140)
		"boss":  # Rust Warden arena: start the fight, stand the pilot where both are on screen
			var m: Dictionary = cur.get("_map").markers
			var pilot: Node2D = cur.get("_pilot")
			cur.call("_on_arena_entered", pilot)
			pilot.global_position = MapParser.foot(m["T"][0] + Vector2i(16, 0))
			(pilot.find_children("*", "Camera2D", false, false)[0] as Camera2D).reset_smoothing()
