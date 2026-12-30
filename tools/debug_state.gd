extends Node
## Prints game state to console every second. Child of Main — uses get_parent().

var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	if _t >= 1.0:
		_t = 0.0
		var main := get_parent()
		if main and main.has_method("get_debug_state"):
			print("STATE: ", main.get_debug_state())
