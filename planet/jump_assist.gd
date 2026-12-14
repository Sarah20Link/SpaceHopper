class_name JumpAssist
extends RefCounted
## Coyote time + jump buffer + air jumps. Call tick() once per physics frame; true = jump now.
## air_jumped says whether that jump was a mid-air one.

var coyote_time := 0.1
var buffer_time := 0.12
var air_jumps := 1
var air_jumped := false
var _air_left := 0
var _coyote := 0.0
var _buffer := 0.0


func tick(delta: float, on_floor: bool, jump_pressed: bool) -> bool:
	air_jumped = false
	if on_floor:
		_air_left = air_jumps
	_coyote = coyote_time if on_floor else maxf(_coyote - delta, 0.0)
	_buffer = buffer_time if jump_pressed else maxf(_buffer - delta, 0.0)
	if _coyote > 0.0 and _buffer > 0.0:
		_coyote = 0.0
		_buffer = 0.0
		return true
	# Air jump: needs a fresh press (not the buffer), so landing never spends it.
	if jump_pressed and not on_floor and _air_left > 0:
		_air_left -= 1
		_buffer = 0.0
		air_jumped = true
		return true
	return false
