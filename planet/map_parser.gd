class_name MapParser
extends RefCounted
## ASCII level map -> cells. '#' solid, '=' one-way ledge, '.' or ' ' air; any other
## letter is an entity marker (air) that the level turns into a node.
## Tile choice by neighbours lives here too so it can be tested without a scene.

const TILE := 16


## Returns {size: Vector2i, solid: Dictionary[Vector2i, true], oneway: Dictionary, markers: Dictionary[String, Array[Vector2i]]}.
static func parse(text: String) -> Dictionary:
	var solid := {}
	var oneway := {}
	var markers := {}
	var lines := text.split("\n", false)
	var w := 0
	for y in lines.size():
		var line: String = lines[y].trim_suffix("\r")
		w = maxi(w, line.length())
		for x in line.length():
			var ch := line[x]
			var c := Vector2i(x, y)
			if ch == "#":
				solid[c] = true
			elif ch == "=":
				oneway[c] = true
			elif ch != "." and ch != " ":
				if not markers.has(ch):
					markers[ch] = [] as Array[Vector2i]
				markers[ch].append(c)
	return {"size": Vector2i(w, lines.size()), "solid": solid, "oneway": oneway, "markers": markers}


## World position helpers: bottom-centre of a cell (feet/pivot) and its centre.
static func foot(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE + TILE / 2.0, (c.y + 1) * TILE)


static func centre(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE + TILE / 2.0, c.y * TILE + TILE / 2.0)


## Air cells with solid rock somewhere above them are cave interior (background wall tile).
static func is_cave(map: Dictionary, c: Vector2i) -> bool:
	if map.solid.has(c):
		return false
	for y in c.y:
		if map.solid.has(Vector2i(c.x, y)):
			return true
	return false


## Atlas key (see tileset_mars.json) for the solid cell c. Outside the map counts as solid.
static func tile_for(map: Dictionary, c: Vector2i) -> String:
	var up := _s(map, c + Vector2i.UP)
	var left := _s(map, c + Vector2i.LEFT)
	var right := _s(map, c + Vector2i.RIGHT)
	var v := (c.x * 7 + c.y * 13) % 3
	if not up:
		if not left:
			return "outer_corner_tl"
		if not right:
			return "outer_corner_tr"
		return "top_%d" % v
	if not left:
		return "edge_left"
	if not right:
		return "edge_right"
	if not _s(map, c + Vector2i(-1, -1)):
		return "inner_corner_tl"
	if not _s(map, c + Vector2i(1, -1)):
		return "inner_corner_tr"
	return "fill_%d" % v


static func oneway_key(map: Dictionary, c: Vector2i) -> String:
	if not map.oneway.has(c + Vector2i.LEFT):
		return "oneway_left"
	if not map.oneway.has(c + Vector2i.RIGHT):
		return "oneway_right"
	return "oneway_mid"


static func _s(map: Dictionary, c: Vector2i) -> bool:
	return map.solid.has(c) or c.x < 0 or c.y < 0 or c.x >= map.size.x or c.y >= map.size.y
