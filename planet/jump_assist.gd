class_name JumpAssist
extends RefCounted
## Coyote time + jump buffer. Call tick() once per physics frame; true = jump now.

var coyote_time := 0.1
var buffer_time := 0.12
var _coyote := 0.0
var _buffer := 0.0


func tick(delta: float, on_floor: bool, jump_pressed: bool) -> bool:
	_coyote = coyote_time if on_floor else maxf(_coyote - delta, 0.0)
	_buffer = buffer_time if jump_pressed else maxf(_buffer - delta, 0.0)
	if _coyote > 0.0 and _buffer > 0.0:
		_coyote = 0.0
		_buffer = 0.0
		return true
	return false
