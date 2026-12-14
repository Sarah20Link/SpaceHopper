extends Node
## Single place where input comes from. Gameplay reads `move` and Godot input
## actions only; touch overlays and keyboard/gamepad both feed into these.

enum PlanetScheme { STICK_BUTTONS, ZONES_SWIPE }

const ACTIONS := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE, KEY_K], "attack": [KEY_J], "ability": [KEY_L],
	"fire": [KEY_J], "special": [KEY_L], "back": [KEY_ESCAPE],
}

var planet_scheme: PlanetScheme = PlanetScheme.STICK_BUTTONS
## Mirror the planet touch layout (stick right, buttons left). Set from GameState.settings.left_handed.
var left_handed := false

## Analog move from a touch stick, -1..1 per axis. Zero when no touch stick is held.
var touch_move := Vector2.ZERO
## Relative-drag scheme: finger movement since last frame, in viewport pixels.
## Consumers read it once per physics frame via take_drag_delta().
var _drag_delta := Vector2.ZERO


func _ready() -> void:
	for action: String in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: Key in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


## Combined move vector: touch stick wins when active, else keyboard/gamepad.
func move() -> Vector2:
	if touch_move != Vector2.ZERO:
		return touch_move.limit_length(1.0)
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func add_drag(delta: Vector2) -> void:
	_drag_delta += delta


func take_drag_delta() -> Vector2:
	var d := _drag_delta
	_drag_delta = Vector2.ZERO
	return d


## Touch buttons call this so gameplay sees ordinary actions.
func set_action(action: StringName, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
